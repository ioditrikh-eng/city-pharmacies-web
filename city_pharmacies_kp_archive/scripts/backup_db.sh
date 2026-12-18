#!/usr/bin/env bash
BACKUP_DIR="/var/backups/city_pharmacies"
mkdir -p "$BACKUP_DIR"
DATE_TAG=$(date +"%Y-%m-%d_%H-%M")
mysqldump -u root -p"${DB_PASS:-}" --routines --events --triggers city_pharmacies | gzip > "$BACKUP_DIR/city_pharmacies_${DATE_TAG}.sql.gz"
find "$BACKUP_DIR" -type f -name "*.sql.gz" -mtime +14 -delete
