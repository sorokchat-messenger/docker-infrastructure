#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

echo "[1/5] Перевірка відстежуваних файлів та можливих секретів у репозиторії..."
if git ls-files | grep -E '(^|/)\.env($|\.)|\.pem$|\.key$|\.p12$|\.pfx$' >/dev/null; then
  echo "[FAIL] У відстежуваних файлах Git виявлено потенційні файли секретів/ключів." >&2
  exit 1
fi

if grep -rnE --exclude-dir={.git,node_modules,dist,coverage} \
  -iE '(password\s*[:=]\s*["'\''][^"'\'']+["'\'']|secret\s*[:=]\s*["'\''][^"'\'']+["'\'']|private_key|api[_-]?key\s*[:=]\s*["'\''][^"'\'']+["'\''])' . >/dev/null 2>&1; then
  echo "[WARN] Знайдено потенційні рядки з секретами/ключами у коді — перевірте вручну."
fi

echo "[2/5] Перевірка наявності lock-файлів для фіксації залежностей..."
if [[ ! -f "bun.lock" && ! -f "bun.lockb" && ! -f "package-lock.json" && ! -f "pnpm-lock.yaml" ]]; then
  echo "[FAIL] Не знайдено lock-файл залежностей." >&2
  exit 1
fi

echo "[3/5] Аудит залежностей на відомі вразливості..."
if command -v bun >/dev/null 2>&1 && [[ -f "bun.lock" || -f "bun.lockb" ]]; then
  bun audit || true
elif command -v npm >/dev/null 2>&1 && [[ -f "package-lock.json" ]]; then
  npm audit --audit-level=high || true
elif command -v pnpm >/dev/null 2>&1 && [[ -f "pnpm-lock.yaml" ]]; then
  pnpm audit --audit-level=high || true
fi

echo "[4/5] Перевірка конфігурації розгортання..."
if [[ ! -f "docker-compose.yml" && ! -f "docker-compose.yaml" && ! -f "compose.yml" && ! -f "compose.yaml" ]]; then
  echo "[WARN] Файл Docker Compose у корені проєкту не знайдено."
fi

echo "[5/5] Перевірка відтворюваного складання..."
if command -v bun >/dev/null 2>&1 && [[ -f "package.json" ]]; then
  bun run build
elif command -v npm >/dev/null 2>&1 && [[ -f "package.json" ]]; then
  NODE_ENV=production npm run build
fi

echo "[SUCCESS] Базову перевірку готовності до релізу завершено."