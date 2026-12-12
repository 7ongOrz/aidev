#!/bin/sh
set -eu

case "${1:-}" in
    ''|sshd) [ "$#" -eq 0 ] || shift ;;
    -*) exec /usr/bin/zsh "$@" ;;
    *) exec "$@" ;;
esac

install -d -m 0755 /run/sshd
mkdir -p /etc/aidev
key=/etc/aidev/ssh_host_ed25519_key
if [ -L "$key" ] || [ -L "$key.pub" ]; then
    echo "Refusing symlinks for SSH host key files: $key, $key.pub" >&2
    exit 1
elif [ ! -e "$key" ]; then
    ssh-keygen -q -t ed25519 -N '' -f "$key" </dev/null
elif [ ! -f "$key" ] || [ ! -s "$key" ]; then
    echo "Expected a non-empty SSH host key file: $key" >&2
    exit 1
elif [ "$(stat -c %a "$key")" != 600 ]; then
    chmod 600 "$key"
fi

exec /usr/sbin/sshd -D -e "$@"
