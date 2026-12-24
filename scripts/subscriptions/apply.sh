#!/usr/bin/env bash
set -euo pipefail
umask 077

cfg=/var/lib/private/mihomo/config.yaml
tmp="$(mktemp -d "$(dirname "$cfg")/.apply.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

age --decrypt --identity /etc/ssh/ssh_host_ed25519_key \
  --output "$tmp/config.yaml" "$1"

if qbt_uid="$(id -u qbittorrent 2>/dev/null)"; then
  qbt_uid="$qbt_uid" yq eval \
    '.tun."exclude-uid" = ((.tun."exclude-uid" // []) + [env(qbt_uid)] | unique)' \
    "$tmp/config.yaml" > "$tmp/config.yaml.next"
  mv -f "$tmp/config.yaml.next" "$tmp/config.yaml"
fi

cp -p "$cfg" "$cfg.bak"
mv -f "$tmp/config.yaml" "$cfg"
systemctl restart mihomo.service
