#!/system/bin/sh
set -eu

umask 077
base=/data/adb/homedroid-caddy
export HOME="$base"
export XDG_DATA_HOME="$base/data"
export XDG_CONFIG_HOME="$base/config"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME"
printf '%s\n' "$$" > "$base/caddy-loop.pid"

while true; do
    (
        CLOUDFLARE_API_TOKEN=$(cat "$base/cloudflare-token") || exit 1
        [ -n "$CLOUDFLARE_API_TOKEN" ] || exit 1
        export CLOUDFLARE_API_TOKEN
        exec "$base/caddy" run --config "$base/Caddyfile" --adapter caddyfile
    ) >> "$base/caddy.log" 2>&1 || :
    sleep 5
done
