# Okey Salonu adanmış sunucusu
# Derleme:  docker build -f server/Dockerfile -t okey-server .
# Çalıştır: docker run -d -p 9080:9080 --name okey okey-server
FROM debian:bookworm-slim

ARG GODOT_VERSION=4.7-stable
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates wget unzip libfontconfig1 \
    && rm -rf /var/lib/apt/lists/*
RUN wget -q "https://github.com/godotengine/godot-builds/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip" -O /tmp/godot.zip \
    && unzip /tmp/godot.zip -d /tmp/godot \
    && mv /tmp/godot/Godot_v${GODOT_VERSION}_linux.x86_64 /usr/local/bin/godot \
    && rm -rf /tmp/godot /tmp/godot.zip

RUN useradd -m okey
WORKDIR /app
COPY --chown=okey:okey . /app
USER okey
# Betik sınıf önbelleğini oluştur (.godot klasörü)
RUN godot --headless --path /app --import || true

ENV OKEY_PORT=9080
EXPOSE 9080
CMD ["godot", "--headless", "--path", "/app", "--", "--server"]
