#!/usr/bin/env bash
# Git pre-commit hook: перевірка staged-змін на секрети через gitleaks.
# Автоматично встановлює gitleaks у ~/.local/bin залежно від ОС та архітектури.
# Керування: git config hooks.gitleaks.enable true|false
set -euo pipefail

GITLEAKS_FALLBACK_VERSION="8.30.1"
INSTALL_DIR="${GITLEAKS_INSTALL_DIR:-$HOME/.local/bin}"
export PATH="$INSTALL_DIR:$PATH"

is_enabled() {
  local val
  val=$(git config --bool --get hooks.gitleaks.enable 2>/dev/null || echo "true")
  [ "$val" = "true" ]
}

detect_os() {
  case "$(uname -s)" in
    Linux*)                 echo "linux" ;;
    Darwin*)                echo "darwin" ;;
    MINGW*|MSYS*|CYGWIN*)   echo "windows" ;;
    *)
      echo "[gitleaks] Помилка: непідтримувана ОС '$(uname -s)'." >&2
      exit 1
      ;;
  esac
}

detect_arch() {
  case "$(uname -m)" in
    x86_64|amd64)           echo "x64" ;;
    aarch64|arm64)          echo "arm64" ;;
    armv7l|armv7)           echo "armv7" ;;
    armv6l|armv6)           echo "armv6" ;;
    i386|i686)              echo "x32" ;;
    *)
      echo "[gitleaks] Помилка: непідтримувана архітектура '$(uname -m)'." >&2
      exit 1
      ;;
  esac
}

latest_version() {
  local tag=""
  if command -v curl >/dev/null 2>&1; then
    tag=$(curl -fsSL --max-time 10 "https://api.github.com/repos/gitleaks/gitleaks/releases/latest" 2>/dev/null \
      | sed -n 's/.*"tag_name":[[:space:]]*"v\([^"]*\)".*/\1/p' | head -n 1 || true)
  fi
  echo "${tag:-$GITLEAKS_FALLBACK_VERSION}"
}

verify_sha256() {
  local file="$1"
  local checksums="$2"
  local expected actual
  expected=$(grep " $(basename "$file")\$" "$checksums" | awk '{print $1}')
  [ -n "$expected" ] || { echo "[gitleaks] Помилка: контрольна сума для $(basename "$file") не знайдена." >&2; return 1; }

  if command -v sha256sum >/dev/null 2>&1; then
    actual=$(sha256sum "$file" | awk '{print $1}')
  elif command -v shasum >/dev/null 2>&1; then
    actual=$(shasum -a 256 "$file" | awk '{print $1}')
  else
    echo "[gitleaks] Попередження: sha256sum/shasum не знайдено, пропуск перевірки суми." >&2
    return 0
  fi

  if [ "$actual" != "$expected" ]; then
    echo "[gitleaks] Помилка: неспівпадіння SHA-256 (очікувано $expected, отримано $actual)." >&2
    return 1
  fi
}

install_gitleaks() {
  local os arch ver ext archive base_url bin_name
  os=$(detect_os)
  arch=$(detect_arch)
  ver="${GITLEAKS_VERSION:-$(latest_version)}"
  ext="tar.gz"
  bin_name="gitleaks"
  if [ "$os" = "windows" ]; then
    ext="zip"
    bin_name="gitleaks.exe"
  fi

  archive="gitleaks_${ver}_${os}_${arch}.${ext}"
  base_url="https://github.com/gitleaks/gitleaks/releases/download/v${ver}"
  GITLEAKS_TMPDIR=$(mktemp -d)
  trap 'rm -rf "${GITLEAKS_TMPDIR:-}"' EXIT

  echo "[gitleaks] Встановлення gitleaks v${ver} (${os}/${arch}) у ${INSTALL_DIR}..." >&2
  mkdir -p "$INSTALL_DIR"

  curl -fsSL "${base_url}/${archive}" -o "${GITLEAKS_TMPDIR}/${archive}"
  curl -fsSL "${base_url}/gitleaks_${ver}_checksums.txt" -o "${GITLEAKS_TMPDIR}/checksums.txt"
  verify_sha256 "${GITLEAKS_TMPDIR}/${archive}" "${GITLEAKS_TMPDIR}/checksums.txt"

  if [ "$ext" = "zip" ]; then
    unzip -qo "${GITLEAKS_TMPDIR}/${archive}" "$bin_name" -d "$GITLEAKS_TMPDIR"
  else
    tar -xzf "${GITLEAKS_TMPDIR}/${archive}" -C "$GITLEAKS_TMPDIR" "$bin_name"
  fi

  install -m 0755 "${GITLEAKS_TMPDIR}/${bin_name}" "${INSTALL_DIR}/${bin_name}"
  rm -rf "$GITLEAKS_TMPDIR"
  GITLEAKS_TMPDIR=""
  echo "[gitleaks] Встановлено: $("${INSTALL_DIR}/${bin_name}" version)" >&2
}

ensure_gitleaks() {
  if ! command -v gitleaks >/dev/null 2>&1; then
    install_gitleaks
  fi
}

if [ "${1:-}" = "--install-only" ]; then
  ensure_gitleaks
  exit 0
fi

if ! is_enabled; then
  echo "[gitleaks] Перевірку вимкнено (git config hooks.gitleaks.enable = false)." >&2
  exit 0
fi

ensure_gitleaks

if ! gitleaks git --pre-commit --staged --redact --verbose; then
  cat >&2 <<'EOF'

[gitleaks] ПОМИЛКА: виявлено секрети у staged-файлах. Коміт відхилено.
Видаліть секрет із коду, перенесіть його у gitignored state/ або SOPS і повторіть коміт.
EOF
  exit 1
fi
