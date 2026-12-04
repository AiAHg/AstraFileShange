#!/usr/bin/env bash
# Запуск файлообменника (DHCP + Web) на Linux (CachyOS / Niri, интерфейс eno1)
set -e
cd "$(dirname "$0")"

PY="$(command -v python3 || command -v python)"
IFACE="${IFACE:-eno1}"
export IFACE

# Проверка прав: порт 67/UDP требует root (или cap_net_bind_service)
if [ "$(id -u)" != "0" ]; then
    echo "[run.sh] Для DHCP-порта 67 нужны права root. Перезапускаю через sudo..."
    # Пробрасываем сессионные переменные, чтобы GUI работал под sudo
    SUDO_ENV=""
    [ -n "$DISPLAY" ] && SUDO_ENV="DISPLAY=$DISPLAY"
    [ -n "$XAUTHORITY" ] && SUDO_ENV="$SUDO_ENV XAUTHORITY=$XAUTHORITY"
    [ -n "$WAYLAND_DISPLAY" ] && SUDO_ENV="$SUDO_ENV WAYLAND_DISPLAY=$WAYLAND_DISPLAY XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR"
    exec sudo $SUDO_ENV IFACE="$IFACE" "$PY" server.py "$@"
fi

echo "[run.sh] Python: $PY ($("$PY" --version 2>&1))"
echo "[run.sh] Интерфейс: $IFACE"

# Проверка, что на интерфейсе есть IP (сервер слушает 0.0.0.0, как и раньше)
if command -v ip >/dev/null; then
    if ! ip -o -4 addr show dev "$IFACE" >/dev/null 2>&1; then
        echo "[run.sh] ВНИМАНИЕ: интерфейс $IFACE не найден. Список интерфейсов:"
        ip -o -4 addr show | awk '{print "   ", $1, $4}'
    fi
fi

exec "$PY" server.py "$@"
