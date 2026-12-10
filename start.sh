#!/bin/bash
set -Eeuo pipefail

echo "==========================================="
echo "  Railway SSH VPS + Web Manager + WS/WSS"
echo "==========================================="

# Sediakan akaun dan konfigurasi SSH terlebih dahulu.
/app/ssh-user-config.sh

# Jalankan sshd sebagai proses latar yang dipantau oleh skrip ini.
/usr/sbin/sshd -D -e &
SSHD_PID=$!
WEB_PID=""

cleanup() {
    if [[ -n "$WEB_PID" ]]; then
        kill "$WEB_PID" 2>/dev/null || true
    fi
    kill "$SSHD_PID" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

# Tunggu sehingga SSH benar-benar menerima sambungan sebelum UI bermula.
READY=0
for _ in $(seq 1 30); do
    if ! kill -0 "$SSHD_PID" 2>/dev/null; then
        echo "ERROR: sshd berhenti sebelum port 22 sedia." >&2
        wait "$SSHD_PID" || true
        exit 1
    fi
    if (echo > /dev/tcp/127.0.0.1/22) >/dev/null 2>&1; then
        READY=1
        break
    fi
    sleep 1
done

if [[ "$READY" -ne 1 ]]; then
    echo "ERROR: SSH tidak sedia selepas 30 saat." >&2
    exit 1
fi

echo ">>> SSH server ready on 127.0.0.1:22"
echo ">>> Starting Web Manager and WebSocket bridge..."

node /app/webui/server.js &
WEB_PID=$!
wait "$WEB_PID"
