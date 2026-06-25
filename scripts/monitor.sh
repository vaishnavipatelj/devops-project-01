#!/bin/bash
CPU_THRESHOLD=80
MEM_THRESHOLD=80
DISK_THRESHOLD=80
LOG_FILE="/var/log/system_monitor.log"
ALERT_FILE="/var/log/system_alerts.log"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

log() { echo "[$TIMESTAMP] $1" | tee -a "$LOG_FILE"; }
alert() { echo "[$TIMESTAMP] ALERT: $1" | tee -a "$ALERT_FILE"; echo "[ALERT] $1"; }
ok() { echo "[OK] $1"; }

check_cpu() {
    CPU_USAGE=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1 | cut -d'.' -f1)
    log "CPU Usage: ${CPU_USAGE}%"
    if [ "$CPU_USAGE" -ge "$CPU_THRESHOLD" ]; then
        alert "CPU HIGH: ${CPU_USAGE}%"
    else
        ok "CPU Usage: ${CPU_USAGE}%"
    fi
}

check_memory() {
    TOTAL=$(free -m | awk '/^Mem:/{print $2}')
    USED=$(free -m | awk '/^Mem:/{print $3}')
    MEM_USAGE=$(( USED * 100 / TOTAL ))
    log "Memory: ${MEM_USAGE}%"
    if [ "$MEM_USAGE" -ge "$MEM_THRESHOLD" ]; then
        alert "Memory HIGH: ${MEM_USAGE}%"
    else
        ok "Memory Usage: ${MEM_USAGE}% (${USED}MB / ${TOTAL}MB)"
    fi
}

check_disk() {
    while IFS= read -r line; do
        USAGE=$(echo "$line" | awk '{print $5}' | cut -d'%' -f1)
        MOUNT=$(echo "$line" | awk '{print $6}')
        log "Disk ${MOUNT}: ${USAGE}%"
        if [ "$USAGE" -ge "$DISK_THRESHOLD" ]; then
            alert "Disk HIGH on ${MOUNT}: ${USAGE}%"
        else
            ok "Disk ${MOUNT}: ${USAGE}%"
        fi
    done < <(df -h | grep -vE '^Filesystem|tmpfs|udev|overlay' | awk 'NF==6')
}

echo "========================================"
echo "  System Monitor - $TIMESTAMP"
echo "========================================"
check_cpu
check_memory
check_disk
echo ""
log "Health check complete"
