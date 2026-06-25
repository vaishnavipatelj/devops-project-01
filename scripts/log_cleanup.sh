#!/bin/bash
LOG_DIR="/var/log"
ARCHIVE_DIR="/tmp/log_archives"
S3_BUCKET="s3://your-bucket-name/log-archives"
DAYS_OLD=7
SCRIPT_LOG="/var/log/log_cleanup.log"

TIMESTAMP=$(date '+%Y-%m-%d_%H-%M-%S')
DATE_LABEL=$(date '+%Y-%m-%d')

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$SCRIPT_LOG"; }

create_archive() {
    mkdir -p "$ARCHIVE_DIR"
    ARCHIVE_NAME="logs_${DATE_LABEL}.tar.gz"
    ARCHIVE_PATH="${ARCHIVE_DIR}/${ARCHIVE_NAME}"
    OLD_LOGS=$(find "$LOG_DIR" -maxdepth 2 -name "*.log" -mtime +"$DAYS_OLD" 2>/dev/null)
    if [ -z "$OLD_LOGS" ]; then
        log "No old logs found."
        return 1
    fi
    echo "$OLD_LOGS" | xargs tar -czf "$ARCHIVE_PATH" 2>/dev/null
    log "Archive created: ${ARCHIVE_PATH}"
    echo "$ARCHIVE_PATH"
    return 0
}

upload_to_s3() {
    local ARCHIVE_PATH="$1"
    if ! command -v aws &>/dev/null; then
        log "AWS CLI not installed. Skipping S3 upload."
        return 1
    fi
    aws s3 cp "$ARCHIVE_PATH" "${S3_BUCKET}/"
    if [ $? -eq 0 ]; then
        log "Upload successful!"
    else
        log "S3 upload failed!"
    fi
}

delete_old_logs() {
    find "$LOG_DIR" -maxdepth 2 -name "
