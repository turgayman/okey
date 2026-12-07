#!/usr/bin/env bash
# Okey Salonu sunucusunu Ubuntu/Debian bir VPS'e kurar ve başlatır.
#   Alan adısız:  sudo bash server/install.sh
#   Alan adıyla:  sudo bash server/install.sh okey.alanadiniz.com
# Güncellemek için: git pull && sudo bash server/install.sh [alan adı]
set -euo pipefail
DOMAIN="${1:-}"
cd "$(dirname "$0")/.."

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
