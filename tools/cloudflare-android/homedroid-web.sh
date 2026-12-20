#!/system/bin/sh
set -eu

umask 077
base=/data/adb/homedroid-caddy

is_running() {
    pid=$(cat "$1" 2>/dev/null) || return 1
    case "$pid" in
        ''|*[!0-9]*|0|1) return 1 ;;
    esac
    [ -r "/proc/$pid/cmdline" ] || return 1
    tr '\000' '\n' < "/proc/$pid/cmdline" | grep -Fxq "$2"
}

launcher="$base/run-caddy.sh"
if [ -x "$launcher" ] && ! is_running "$base/caddy-loop.pid" "$launcher"; then
    setsid "$launcher" </dev/null >/dev/null 2>&1 &
fi
