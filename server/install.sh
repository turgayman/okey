#!/usr/bin/env bash
# Okey Salonu sunucusunu Ubuntu/Debian bir VPS'e kurar ve başlatır.
#   Alan adısız:  sudo bash server/install.sh
#   Alan adıyla:  sudo bash server/install.sh okey.alanadiniz.com
# Güncellemek için aynı komutu tekrar çalıştırmak yeterli.
#
# Tek satırla kurulum (depoyu kendisi indirir). Depo gizli (private) olduğu için GitHub'da
# yalnızca okuma izinli bir erişim anahtarı (token) gerekir; önce OKEY_TOKEN olarak verilir:
#   read -s OKEY_TOKEN; export OKEY_TOKEN
#   curl -fsSL -H "Authorization: token $OKEY_TOKEN" https://raw.githubusercontent.com/turgayman/okey/ccr-bfe2673d-3m5omh/server/install.sh | sudo -E bash
#   ... | sudo -E bash -s -- okey.alanadiniz.com
# Anahtar diske yazılmaz; yalnızca indirme sırasında kullanılır.
set -euo pipefail
DOMAIN="${1:-}"
REPO_URL="${OKEY_REPO:-https://github.com/turgayman/okey.git}"
BRANCH="${OKEY_BRANCH:-ccr-bfe2673d-3m5omh}"  # ana dala birleşince: main
DIR="${OKEY_DIR:-/opt/okey}"
TOKEN="${OKEY_TOKEN:-}"

# Gizli depo için anahtar, git ayar dosyasına yazılmadan yalnızca bu komutlara verilir
git_auth() {
	if [ -n "$TOKEN" ]; then
		local b64
		b64="$(printf 'x-access-token:%s' "$TOKEN" | base64 -w0)"
		git -c "http.https://github.com/.extraheader=AUTHORIZATION: basic $b64" "$@"
	else
		git "$@"
	fi
}

# Betik depo dışından (curl | bash) çalıştırıldıysa depoyu indir/güncelle ve oradan devam et
SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || echo /)"
if [ ! -f "$SELF_DIR/docker-compose.yml" ]; then
	if ! command -v git >/dev/null 2>&1; then
		echo ">> git kuruluyor..."
		apt-get update -qq && apt-get install -y -qq git
	fi
	if [ -d "$DIR/.git" ]; then
		echo ">> Oyun kodu güncelleniyor: $DIR"
		git_auth -C "$DIR" fetch -q origin "$BRANCH"
		git -C "$DIR" checkout -q -B "$BRANCH" FETCH_HEAD
	else
		echo ">> Oyun kodu indiriliyor: $DIR"
		if ! git_auth clone -q -b "$BRANCH" "$REPO_URL" "$DIR"; then
			echo "!! Oyun kodu indirilemedi. Depo gizliyse OKEY_TOKEN ile okuma anahtarı verin (rehber 2.3)."
			exit 1
		fi
	fi
	exec bash "$DIR/server/install.sh" "$@"
fi
cd "$SELF_DIR/.."

if ! command -v docker >/dev/null 2>&1; then
	echo ">> Docker kuruluyor..."
	curl -fsSL https://get.docker.com | sh
fi

if command -v ufw >/dev/null 2>&1; then
	ufw allow 22/tcp >/dev/null || true
	ufw allow 9080/tcp >/dev/null || true
	if [ -n "$DOMAIN" ]; then
		ufw allow 80/tcp >/dev/null || true
		ufw allow 443/tcp >/dev/null || true
	fi
fi

if [ -n "$DOMAIN" ]; then
	echo ">> Sunucu (TLS ile) derleniyor ve başlatılıyor: $DOMAIN"
	OKEY_DOMAIN="$DOMAIN" docker compose -f server/docker-compose.yml --profile tls up -d --build
	ADDR="wss://$DOMAIN"
else
	echo ">> Sunucu derleniyor ve başlatılıyor..."
	docker compose -f server/docker-compose.yml up -d --build
	ADDR="ws://$(hostname -I | awk '{print $1}'):9080"
fi

echo
echo "========================================================"
echo " Okey sunucusu çalışıyor."
echo " Oyunda Ayarlar > Sunucu alanına şunu yazın:"
echo "   $ADDR"
echo " Kayıtları görmek için: docker compose -f server/docker-compose.yml logs -f okey"
echo "========================================================"
