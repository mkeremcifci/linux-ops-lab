#!/usr/bin/env bash
set -u

LOG_FILE="/var/log/portal-monitor.log"
API_URL="http://127.0.0.1:8000/health"
SERVICE_NAME="app.service"
DISK_MOUNT="/"
DISK_THRESHOLD=85

timestamp() {
    date -u +"%Y-%m-%dT%H:%M:%SZ"
}

log_msg() {
    local level="$1"
    local msg="$2"
    echo "$(timestamp) [$level] $msg" >> "$LOG_FILE"
}

# 1. Durum API kontrolü
http_code=$(curl -sS -m 5 -o /dev/null -w "%{http_code}" "$API_URL" 2>/dev/null)
curl_exit=$?

if [ "$curl_exit" -ne 0 ] || [ "$http_code" -ne 200 ]; then
    log_msg "ALERT" "Status API check failed (curl_exit=${curl_exit}, http_code=${http_code}). Restarting ${SERVICE_NAME}."
    if systemctl restart "$SERVICE_NAME" >/dev/null 2>&1; then
        log_msg "INFO" "Restarted ${SERVICE_NAME} successfully."
    else
        log_msg "ALERT" "Failed to restart ${SERVICE_NAME}."
    fi
    api_status="FAIL(${http_code})"
else
    api_status="OK(200)"
fi

# 2. Disk doluluk kontrolü (%85 üzeri)
disk_usage=$(df -P "$DISK_MOUNT" | awk 'NR==2 {gsub("%","",$5); print $5}')

if [ -n "$disk_usage" ] && [ "$disk_usage" -gt "$DISK_THRESHOLD" ]; then
    log_msg "WARN" "Disk usage on ${DISK_MOUNT} is ${disk_usage}% (threshold: ${DISK_THRESHOLD}%)."
    disk_status="WARN(${disk_usage}%)"
else
    disk_status="OK(${disk_usage}%)"
fi

# 3. Özet log
log_msg "INFO" "api=${api_status} disk=${disk_status}"

