#!/usr/bin/env bash
set -euo pipefail
if [[ $# -lt 1 ]]; then
  echo "Використання: $0 <шлях_до_архіву.sql.gz>" >&2
  exit 1
fi
ARCHIVE_PATH="$1"
CHECKSUM_PATH="${ARCHIVE_PATH}.sha256"
PGHOST="${PGHOST:-localhost}"
PGPORT="${PGPORT:-5432}"
PGDATABASE="${PGDATABASE:-sorokchat}"
PGUSER="${PGUSER:-sorokchat_user}"
if [[ ! -f "${ARCHIVE_PATH}" ]]; then
  echo "[ERROR] Файл резервної копії не знайдено: ${ARCHIVE_PATH}" >&2
  exit 1
fi
if [[ ! -f "${CHECKSUM_PATH}" ]]; then
  echo "[ERROR] Файл контрольної суми не знайдено: ${CHECKSUM_PATH}" >&2
  exit 1
fi
echo "[INFO] Перевірка цілісності архіву за SHA-256..."
ARCHIVE_DIR="$(cd "$(dirname "${ARCHIVE_PATH}")" && pwd)"
(cd "${ARCHIVE_DIR}" && sha256sum -c "$(basename "${CHECKSUM_PATH}")")
echo "[INFO] Перепідготовка схеми public у базі '${PGDATABASE}'..."
psql \
  --host="${PGHOST}" \
  --port="${PGPORT}" \
  --username="${PGUSER}" \
  --dbname="${PGDATABASE}" \
  --command="DROP SCHEMA IF EXISTS public CASCADE; CREATE SCHEMA public;"
echo "[INFO] Відновлення даних із резервної копії..."
gunzip -c "${ARCHIVE_PATH}" | psql \
  --host="${PGHOST}" \
  --port="${PGPORT}" \
  --username="${PGUSER}" \
  --dbname="${PGDATABASE}" \
  --set=ON_ERROR_STOP=on
echo "[SUCCESS] Базу даних '${PGDATABASE}' успішно відновлено з '${ARCHIVE_PATH}'."