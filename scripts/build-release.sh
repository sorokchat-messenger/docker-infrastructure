#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-v1.0.0}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${OUT_DIR:-${ROOT_DIR}/artifacts}"

cd "${ROOT_DIR}"
mkdir -p "${OUT_DIR}"

ARCHIVE_NAME="sorokchat-${VERSION}.tar.gz"
ARCHIVE_PATH="${OUT_DIR}/${ARCHIVE_NAME}"
CHECKSUM_PATH="${ARCHIVE_PATH}.sha256"
STAGE_DIR="$(mktemp -d)"

cleanup() {
  rm -rf "${STAGE_DIR}"
}
trap cleanup EXIT

echo "[INFO] Підготовка релізного пакета версії ${VERSION}..."
mkdir -p "${STAGE_DIR}/sorokchat-${VERSION}"

# Копіюємо ключові файли конфігурації, скриптів, документації та збірок (без секретів і зайвого кешу)
for item in scripts docs docker-compose.yml docker-compose.yaml compose.yml compose.yaml package.json bun.lock pnpm-lock.yaml package-lock.json; do
  if [[ -e "${ROOT_DIR}/${item}" ]]; then
    cp -R "${ROOT_DIR}/${item}" "${STAGE_DIR}/sorokchat-${VERSION}/"
  fi
done

# За наявності зібраних сервісів / клієнта додаємо dist-директорії
while IFS= read -r -d '' dist_dir; do
  rel_path="${dist_dir#${ROOT_DIR}/}"
  mkdir -p "${STAGE_DIR}/sorokchat-${VERSION}/$(dirname "${rel_path}")"
  cp -R "${dist_dir}" "${STAGE_DIR}/sorokchat-${VERSION}/${rel_path}"
done < <(find "${ROOT_DIR}" -maxdepth 4 -type d -name "dist" \
  -not -path "*/node_modules/*" \
  -not -path "*/.git/*" \
  -print0)

echo "[INFO] Формування архіву ${ARCHIVE_PATH}..."
tar -czf "${ARCHIVE_PATH}" -C "${STAGE_DIR}" "sorokchat-${VERSION}"

echo "[INFO] Обчислення контрольної суми SHA-256..."
(cd "${OUT_DIR}" && sha256sum "${ARCHIVE_NAME}" > "$(basename "${CHECKSUM_PATH}")")
(cd "${OUT_DIR}" && sha256sum -c "$(basename "${CHECKSUM_PATH}")")

echo "[SUCCESS] Релізний артефакт готовий: ${ARCHIVE_PATH}"
echo "[SUCCESS] Файл SHA-256: ${CHECKSUM_PATH}"
cat "${CHECKSUM_PATH}"