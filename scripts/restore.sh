#!/usr/bin/env bash
#
# restore.sh
# Restores a database dump created by backup.sh into the local
# docker-compose Postgres container.
#
# Usage:
#   ./scripts/restore.sh backups/hotel_bookings_20260705_120000.sql.gz
#
# What it does:
#   1. Validates the backup file exists and looks like a real dump
#   2. Drops and recreates the target database (fresh restore)
#   3. Loads the dump back in
#   4. Runs a row-count check so you can confirm the restore worked

set -euo pipefail

DB_CONTAINER="${DB_CONTAINER:-hotel-booking-db}"
DB_NAME="${DB_NAME:-hotel_bookings}"
DB_USER="${DB_USER:-app_admin}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="${SCRIPT_DIR}/../backups/restore.log"

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') | $1" | tee -a "${LOG_FILE}"
}

if [ $# -ne 1 ]; then
    echo "Usage: $0 <path-to-backup-file.sql.gz>"
    exit 1
fi

BACKUP_FILE="$1"

if [ ! -f "${BACKUP_FILE}" ]; then
    log "ERROR: backup file not found: ${BACKUP_FILE}"
    exit 1
fi

if ! docker ps --format '{{.Names}}' | grep -q "^${DB_CONTAINER}$"; then
    log "ERROR: container '${DB_CONTAINER}' is not running. Start it with 'docker compose up -d' first."
    exit 1
fi

# Basic sanity check that this is a gzip file before we try to decompress it
if ! gzip -t "${BACKUP_FILE}" 2>/dev/null; then
    log "ERROR: '${BACKUP_FILE}' does not look like a valid gzip file"
    exit 1
fi

log "Starting restore of '${BACKUP_FILE}' into database '${DB_NAME}'"

# Terminate any active connections so DROP DATABASE doesn't fail
docker exec -t "${DB_CONTAINER}" psql -U "${DB_USER}" -d postgres -c \
    "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = '${DB_NAME}' AND pid <> pg_backend_pid();" \
    > /dev/null

log "Dropping existing database (if present)"
docker exec -t "${DB_CONTAINER}" psql -U "${DB_USER}" -d postgres -c "DROP DATABASE IF EXISTS ${DB_NAME};"

log "Creating fresh database"
docker exec -t "${DB_CONTAINER}" psql -U "${DB_USER}" -d postgres -c "CREATE DATABASE ${DB_NAME};"

log "Loading dump into fresh database"
if gunzip -c "${BACKUP_FILE}" | docker exec -i "${DB_CONTAINER}" psql -U "${DB_USER}" -d "${DB_NAME}" > /dev/null; then
    log "Dump loaded successfully"
else
    log "ERROR: failed to load dump into database"
    exit 1
fi

# Verification - count rows in the main tables so you can eyeball that
# the restore actually brought data back
log "Verifying restore..."
BOOKINGS_COUNT=$(docker exec "${DB_CONTAINER}" psql -U "${DB_USER}" -d "${DB_NAME}" -t -c "SELECT COUNT(*) FROM hotel_bookings;" | tr -d '[:space:]')
EVENTS_COUNT=$(docker exec "${DB_CONTAINER}" psql -U "${DB_USER}" -d "${DB_NAME}" -t -c "SELECT COUNT(*) FROM booking_events;" | tr -d '[:space:]')

log "hotel_bookings rows: ${BOOKINGS_COUNT}"
log "booking_events rows: ${EVENTS_COUNT}"

if [ "${BOOKINGS_COUNT}" -gt 0 ]; then
    log "Restore verified: hotel_bookings has data"
else
    log "WARNING: hotel_bookings has 0 rows after restore - check the backup file used"
fi

log "Restore process finished"
