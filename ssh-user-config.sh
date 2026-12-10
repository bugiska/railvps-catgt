#!/bin/bash
set -Eeuo pipefail

: "${AUTHORIZED_KEYS:=}"

if [[ -z "${SSH_USERNAME:-}" || -z "${SSH_PASSWORD:-}" || -z "${ROOT_PASSWORD:-}" ]]; then
    echo "ERROR: Tetapkan SSH_USERNAME, SSH_PASSWORD dan ROOT_PASSWORD di Railway Variables." >&2
    exit 1
fi

if ! [[ "$SSH_USERNAME" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
    echo "ERROR: SSH_USERNAME tidak sah. Gunakan huruf kecil, nombor, _ atau -." >&2
    exit 1
fi

# Elak input chpasswd memecahkan format username:password.
if [[ "$SSH_PASSWORD" == *$'\n'* || "$SSH_PASSWORD" == *:* || "$ROOT_PASSWORD" == *$'\n'* || "$ROOT_PASSWORD" == *:* ]]; then
    echo "ERROR: Password tidak boleh mengandungi newline atau tanda titik bertindih (:)." >&2
    exit 1
fi

echo ">>> SSH setup: user=$SSH_USERNAME"

mkdir -p /var/run/sshd
ssh-keygen -A

# Pastikan pengesahan kata laluan tersedia untuk akaun SSH.
if grep -qE '^[#[:space:]]*PermitRootLogin' /etc/ssh/sshd_config; then
    sed -i -E 's/^[#[:space:]]*PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
else
    echo 'PermitRootLogin yes' >> /etc/ssh/sshd_config
fi

if grep -qE '^[#[:space:]]*PasswordAuthentication' /etc/ssh/sshd_config; then
    sed -i -E 's/^[#[:space:]]*PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
else
    echo 'PasswordAuthentication yes' >> /etc/ssh/sshd_config
fi

if grep -qE '^[#[:space:]]*PubkeyAuthentication' /etc/ssh/sshd_config; then
    sed -i -E 's/^[#[:space:]]*PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config
else
    echo 'PubkeyAuthentication yes' >> /etc/ssh/sshd_config
fi

echo "root:${ROOT_PASSWORD}" | chpasswd

if id "$SSH_USERNAME" >/dev/null 2>&1; then
    echo ">>> User $SSH_USERNAME sudah wujud; kemas kini password"
else
    useradd -m -s /bin/bash "$SSH_USERNAME"
    echo ">>> User $SSH_USERNAME berjaya dibuat"
fi

echo "${SSH_USERNAME}:${SSH_PASSWORD}" | chpasswd
usermod -aG sudo "$SSH_USERNAME" 2>/dev/null || true

if [[ -n "$AUTHORIZED_KEYS" ]]; then
    install -d -m 700 -o "$SSH_USERNAME" -g "$SSH_USERNAME" "/home/$SSH_USERNAME/.ssh"
    printf '%s\\n' "$AUTHORIZED_KEYS" > "/home/$SSH_USERNAME/.ssh/authorized_keys"
    chown "$SSH_USERNAME:$SSH_USERNAME" "/home/$SSH_USERNAME/.ssh/authorized_keys"
    chmod 600 "/home/$SSH_USERNAME/.ssh/authorized_keys"
fi

# Semak konfigurasi sebelum proses sshd dijalankan oleh start.sh.
/usr/sbin/sshd -t
echo ">>> SSH configuration ready; port 22"
