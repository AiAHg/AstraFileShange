# AstraFileShange — DHCP + файловый сервер (Linux)

Локальный файлообменник: сам раздаёт клиентам IP (DHCP) и веб-интерфейс для
загрузки/скачивания файлов. Адаптировано под **CachyOS + Niri (Wayland)**,
интерфейс по умолчанию — **eno1**. Алгоритмика DHCP/WEB не изменена.

---

## Шаг 1. Получение кода

```bash
git clone https://github.com/AiAHg/AstraFileShange.git
cd AstraFileShange
# если репозиторий уже клонирован:
git pull origin master
```

## Шаг 2. Зависимости

Нужен только `scapy` (tkinter/flask опциональны, в консольном режиме не требуются):

```bash
python3 -c "import scapy" || pip install scapy --break-system-packages
```

## Шаг 3. Освобождение порта 67 (DHCP)

Порт 67/UDP должен быть свободен — иначе сервер DHCP не стартует:

```bash
sudo systemctl stop dnsmasq 2>/dev/null; sudo systemctl disable dnsmasq 2>/dev/null
# если DHCP-клиент сидит в NetworkManager и мешает — при необходимости:
# sudo systemctl stop NetworkManager   (вернуть после тестов: start + enable)
```

Проверка: `sudo ss -lunp 'sport = :67'` — вывод должен быть пустой.

## Шаг 4. Настройка интерфейса eno1

Сервер сам назначит адрес шлюза на `eno1`, но можно и вручную:

```bash
sudo ip addr add 10.154.147.1/24 dev eno1
sudo ip link set eno1 up
```

## Шаг 5. Брандмауэр

Открыть порты 67/UDP (DHCP) и 8080/TCP (веб):

```bash
# firewalld (CachyOS по умолчанию часто именно он):
sudo firewall-cmd --permanent --add-port=67/udp --add-port=8080/tcp && sudo firewall-cmd --reload
# либо ufw:
sudo ufw allow 67/udp && sudo ufw allow 8080/tcp
```

## Шаг 6. Запуск

```bash
./run.sh eno1
```

* Скрипт сам перезапустится через `sudo` (нужен порт 67).
* Под Niri/Wayland GUI от root недоступен — сервер автоматически перейдёт
  в **консольный режим** (это нормально, всё работает). Принудительно:
  `sudo python3 server.py --no-gui`; с GUI (только X11): флаг `--gui`.
* Остановка — `Ctrl+C`.

В консоли появятся строки вида `[WEB] Файловый менеджер: http://10.154.147.1:8080/`.

## Шаг 7. Работа

* **Веб-интерфейс:** откройте `http://10.154.147.1:8080/` — загрузка и скачивание файлов.
* **Клиенты:** подключённые к той же сети устройства получат IP из
  `10.154.147.0/24` и смогут открыть тот же адрес.
* **Логи скачивания теперь честные:**
  * `Отдан полностью file: ... (100%)` — файл реально ушёл весь;
  * `Обрыв соединения клиента ... (N%) — файл НЕ передан целиком` — клиент
    отвалился (например, скачалось только ~20 МБ);
  * прогресс пишется раз в ~25 МБ, без спама на каждый чанк.
* **Настройки через переменные окружения:**
  ```bash
  IFACE=eno1 WEB_PORT=8080 DHCP_NETWORK=10.154.147.0/24 ./run.sh
  ```

## Шаг 8. Автозапуск через systemd (опционально)

```bash
sudo cp -r . /opt/fileserver && sudo chmod +x /opt/fileserver/run.sh
sudo cp fileserver.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now fileserver
journalctl -u fileserver -f   # просмотр логов
```

---

## Частые проблемы

| Симптом | Решение |
|---|---|
| `Authorization required / couldn't connect to display` | Это GUI от root под Wayland. Не страшно: сервер сам перешёл в консольный режим. Если нет — запустите `./run.sh eno1 --no-gui`. |
| `OSError: Address already in use` на порту 67 | Шаг 3: освободите порт (dnsmasq/NetworkManager). |
| Клиент не получает IP | Шаги 3 и 5: порт 67 свободен и открыт в брандмауэре; клиент и сервер в одной сети/коммутаторе. |
| Скачивается только ~20 МБ «и всё успешно» | Обновитесь (`git pull`) — исправлено: передача стала блокирующей, обрывы честно пишутся в лог. Проверьте кабель/питание Wi-Fi клиента. |
| Веб не открывается с клиента | Шаги 4–5: IP на eno1 назначен, порт 8080 открыт. |

Подробное руководство по устранению неполадок — в `readme.txt`.
