#!/usr/bin/env bash
#
# backup.sh
# Creates a timestamped, compressed dump of the hotel_bookings database
# running in the local docker-compose Postgres container.
#
# Usage:
#   ./scripts/backup.sh
#
# Output:
#   backups/hotel_bookings_YYYYMMDD_HHMMSS.sql.gz

set -euo pipefail

# ---------------------------------------------------------------------
# Config - override any of these with environment variables if needed
# ---------------------------------------------------------------------
DB_CONTAINER="${DB_CONTAINER:-hotel-booking-db}"
DB_NAME="${DB_NAME:-hotel_bookings}"
DB_USER="${DB_USER:-app_admin}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="${SCRIPT_DIR}/../backups"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
BACKUP_FILE="${BACKUP_DIR}/${DB_NAME}_${TIMESTAMP}.sql.gz"
LOG_FILE="${BACKUP_DIR}/backup.log"

mkdir -p "${BACKUP_DIR}"

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') | $1" | tee -a "${LOG_FILE}"
}

log "Starting backup of database '${DB_NAME}'"

# Make sure the container is actually running before attempting anything
if ! docker ps --format '{{.Names}}' | grep -q "^${DB_CONTAINER}$"; then
    log "ERROR: container '${DB_CONTAINER}' is not running. Start it with 'docker compose up -d' first."
    exit 1
fi

# pg_dump runs inside the container, output is streamed out and gzipped
# on the host side so we don't need extra tools inside the container.
if docker exec -t "${DB_CONTAINER}" pg_dump -U "${DB_USER}" -d "${DB_NAME}" --no-owner --no-privileges \
    | gzip > "${BACKUP_FILE}"; then
    SIZE="$(du -h "${BACKUP_FILE}" | cut -f1)"
    log "Backup completed successfully: ${BACKUP_FILE} (${SIZE})"
else
    log "ERROR: pg_dump failed. Removing incomplete backup file."
    rm -f "${BACKUP_FILE}"
    exit 1
fi

# Keep only the 10 most recent backups so the folder doesn't grow forever
BACKUP_COUNT=$(find "${BACKUP_DIR}" -name "${DB_NAME}_*.sql.gz" | wc -l)
if [ "${BACKUP_COUNT}" -gt 10 ]; then
    log "More than 10 backups found, pruning oldest ones"
    find "${BACKUP_DIR}" -name "${DB_NAME}_*.sql.gz" -printf '%T@ %p\n' \
        | sort -n \
        | head -n -10 \
        | cut -d' ' -f2- \
        | xargs -r rm -v | tee -a "${LOG_FILE}"
fi

log "Backup process finished"
