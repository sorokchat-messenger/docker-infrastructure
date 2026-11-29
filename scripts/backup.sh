#!/usr/bin/env bash
set -euo pipefail
PGHOST="${PGHOST:-localhost}"
PGPORT="${PGPORT:-5432}"
PGDATABASE="${PGDATABASE:-sorokchat}"
PGUSER="${PGUSER:-sorokchat_user}"
BACKUP_DIR="${BACKUP_DIR:-/var/backups/sorokchat}"
RETENTION_DAYS="${RETENTION_DAYS:-7}"
TIMESTAMP="$(date +%Y-%m-%d_%H-%M-%S)"
mkdir -p "${BACKUP_DIR}"
ARCHIVE_PATH="${BACKUP_DIR}/sorokchat_${PGDATABASE}_${TIMESTAMP}.sql.gz"
CHECKSUM_PATH="${ARCHIVE_PATH}.sha256"
echo "[INFO] Створення резервної копії бази даних '${PGDATABASE}' (${PGHOST}:${PGPORT})..."
pg_dump \
  --host="${PGHOST}" \
  --port="${PGPORT}" \
  --username="${PGUSER}" \
  --dbname="${PGDATABASE}" \
  --format=plain \
  --no-owner \
  --no-privileges \
  | gzip -9 > "${ARCHIVE_PATH}"
echo "[INFO] Обчислення контрольної суми SHA-256..."
sha256sum "${ARCHIVE_PATH}" > "${CHECKSUM_PATH}"
echo "[INFO] Перевірка цілісності створеного архіву..."
(cd "${BACKUP_DIR}" && sha256sum -c "$(basename "${CHECKSUM_PATH}")")
echo "[INFO] Очищення щоденних копій старших за ${RETENTION_DAYS} днів..."
find "${BACKUP_DIR}" -type f -name "sorokchat_*.sql.gz*" -mtime "+${RETENTION_DAYS}" -delete
echo "[SUCCESS] Резервну копію створено: ${ARCHIVE_PATH}"
echo "[SUCCESS] Контрольна сума: $(cat "${CHECKSUM_PATH}")"