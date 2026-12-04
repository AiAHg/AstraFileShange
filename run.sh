#!/usr/bin/env bash
# Запуск файлообменника (DHCP + Web) на Linux (CachyOS / Niri, интерфейс eno1)
set -e
cd "$(dirname "$0")"

PY="${PYTHON:-$(command -v python3 || command -v python)}"
IFACE="${IFACE:-eno1}"
export IFACE

# Проверка прав: порт 67/UDP требует root (или cap_net_bind_service)
if [ "$(id -u)" != "0" ]; then
    echo "[run.sh] Для DHCP-порта 67 нужны права root. Перезапускаю через sudo..."
    # Пробрасываем сессионные переменные (на случай GUI от пользователя),
    # но сервер сам решит: GUI или консольный режим.
    SUDO_ARGS=(env "IFACE=$IFACE")
    [ -n "$DISPLAY" ] && SUDO_ARGS+=("DISPLAY=$DISPLAY")
    [ -n "$XAUTHORITY" ] && SUDO_ARGS+=("XAUTHORITY=$XAUTHORITY")
    [ -n "$WAYLAND_DISPLAY" ] && SUDO_ARGS+=("WAYLAND_DISPLAY=$WAYLAND_DISPLAY" "XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR")
    exec sudo "${SUDO_ARGS[@]}" "$PY" server.py "$@"
fi

echo "[run.sh] Python: $PY ($("$PY" --version 2>&1))"
echo "[run.sh] Интерфейс: $IFACE"

# Проверка, что интерфейс существует (сервер слушает 0.0.0.0, как и раньше)
if command -v ip >/dev/null; then
    if ! ip link show "$IFACE" >/dev/null 2>&1; then
        echo "[run.sh] ВНИМАНИЕ: интерфейс $IFACE не найден. Список интерфейсов:"
        ip -o link show | awk -F': ' '{print "   ", $2}'
    else
        IPADDR=$(ip -o -4 addr show dev "$IFACE" 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -1)
        echo "[run.sh] IP на $IFACE: ${IPADDR:-<нет IPv4 — назначьте адрес!>}"
        [ -n "$IPADDR" ] && echo "[run.sh] Файловый менеджер: http://$IPADDR:${WEB_PORT:-8080}/"
    fi
fi

exec "$PY" server.py "$@"
