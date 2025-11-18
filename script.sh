script.sh
#!/bin/bash

LOG_FILE="/var/log/monitoring.log"
URL="https://test.com/monitoring/test/api"
PROCESS_NAME="test"
PID_FILE="/var/run/monitor-test.pid"

log_message() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') [monitor-test] $1" >> "$LOG_FILE"
}

# Проверяем наличие процесса
PIDS=$(pgrep -x "$PROCESS_NAME")

if [ -z "$PIDS" ]; then
    # Процесс не запущен — удаляем старый PID файл, если был
    [ -f "$PID_FILE" ] && rm -f "$PID_FILE"
    exit 0
fi

# Берем первый PID (обычно достаточно)
CURRENT_PID=$(echo "$PIDS" | head -1)

# Проверяем перезапуск
if [ -f "$PID_FILE" ]; then
    OLD_PID=$(cat "$PID_FILE")
    if [ "$CURRENT_PID" != "$OLD_PID" ]; then
        log_message "Process $PROCESS_NAME RESTARTED (old PID: $OLD_PID → new PID: $CURRENT_PID)"
    fi
else
    log_message "Process $PROCESS_NAME is running for the first time (PID: $CURRENT_PID)"
fi

# Сохраняем новый PID
echo "$CURRENT_PID" > "$PID_FILE"

# Проверяем доступность сервера мониторинга
if curl -k --silent --connect-timeout 10 --max-time 15 "$URL" > /dev/null 2>&1; then
    log_message "Health check OK (PID: $CURRENT_PID)"
else
    CURL_EXIT=$?
    if [ $CURL_EXIT -eq 7 ]; then
        log_message "ERROR: Monitoring server unreachable (connection failed)"
    elif [ $CURL_EXIT -eq 28 ]; then
        log_message "ERROR: Monitoring server timeout"
    else
        log_message "ERROR: Health check failed (curl exit code: $CURL_EXIT)"
    fi
fi