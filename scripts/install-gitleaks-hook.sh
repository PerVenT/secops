#!/usr/bin/env sh
# Інсталятор git pre-commit hook (gitleaks) за методом "curl | sh".
# Використання:
#   curl -fsSL https://raw.githubusercontent.com/PerVenT/gitleaks/main/scripts/install-gitleaks-hook.sh | sh
set -eu

REPO="${GITLEAKS_HOOK_REPO:-PerVenT/gitleaks}"
REF="${GITLEAKS_HOOK_REF:-main}"
RAW_URL="https://raw.githubusercontent.com/${REPO}/${REF}/scripts/pre-commit-gitleaks.sh"

if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo "[gitleaks-install] Помилка: запустіть команду всередині git-репозиторію." >&2
  exit 1
fi

HOOK_PATH=$(git rev-parse --git-path hooks/pre-commit)
mkdir -p "$(dirname "$HOOK_PATH")"

REPO_ROOT=$(git rev-parse --show-toplevel)
LOCAL_SRC="${REPO_ROOT}/scripts/pre-commit-gitleaks.sh"

if [ -f "$LOCAL_SRC" ]; then
  cp "$LOCAL_SRC" "$HOOK_PATH"
else
  echo "[gitleaks-install] Завантаження хука з ${RAW_URL}..." >&2
  curl -fsSL "$RAW_URL" -o "$HOOK_PATH"
fi

chmod +x "$HOOK_PATH"
git config hooks.gitleaks.enable true

"$HOOK_PATH" --install-only

echo "[gitleaks-install] Готово: хук встановлено у ${HOOK_PATH} (hooks.gitleaks.enable=true)." >&2
