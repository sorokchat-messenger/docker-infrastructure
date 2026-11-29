#!/usr/bin/env bash
set -euo pipefail

PGHOST="${PGHOST:-localhost}"
PGPORT="${PGPORT:-5433}"
PGDATABASE="${PGDATABASE:-sorokchat}"
PGUSER="${PGUSER:-sorokchat}"
BACKUP_DIR="${BACKUP_DIR:-backups/sorokchat}"
RETENTION_DAYS="${RETENTION_DAYS:-7}"

TIMESTAMP="$(date +%Y-%m-%d_%H-%M-%S)"
mkdir -p "${BACKUP_DIR}"

ARCHIVE_NAME="sorokchat_${PGDATABASE}_${TIMESTAMP}.sql.gz"
CHECKSUM_NAME="${ARCHIVE_NAME}.sha256"
ARCHIVE_PATH="${BACKUP_DIR}/${ARCHIVE_NAME}"
CHECKSUM_PATH="${BACKUP_DIR}/${CHECKSUM_NAME}"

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

echo "[INFO] Обчислення та перевірка контрольної суми SHA-256..."
(
  cd "${BACKUP_DIR}"
  sha256sum "${ARCHIVE_NAME}" > "${CHECKSUM_NAME}"
  sha256sum -c "${CHECKSUM_NAME}"
)

echo "[INFO] Очищення щоденних копій старших за ${RETENTION_DAYS} днів..."
find "${BACKUP_DIR}" -type f -name "sorokchat_*.sql.gz*" -mtime "+${RETENTION_DAYS}" -delete

echo "[SUCCESS] Резервну копію створено: ${ARCHIVE_PATH}"
echo "[SUCCESS] Контрольна сума: $(cat "${CHECKSUM_PATH}")"