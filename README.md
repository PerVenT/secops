# SecOps Templates (`PerVenT/secops`)

Центральний репозиторій шаблонів безпеки для локальної розробки та CI/CD (Security as Code).

## 1. Структура репозиторію

- `scripts/` — локальні git-хуки (`pre-commit` із `gitleaks`).
- `.github/workflows/` — Reusable Workflows (`workflow_call`) для GitHub Actions.
- `templates/gitlab/` — шаблони (`include`) для GitLab CI.
- `docs/` — інструкції та демонстрації.

## 2. Локальний `pre-commit` хук (Gitleaks)

Дивіться інструкцію: [docs/gitleaks-pre-commit.md](docs/gitleaks-pre-commit.md).

## 3. GitHub Actions: Reusable Workflow (`secret-scan`)

Образ зафіксовано за версією та SHA-256 дайджестом (`ghcr.io/gitleaks/gitleaks:v8.30.1@sha256:c00b6bd0...`).
Workflow працює з правами `contents: read` (без запису в репозиторій) і автоматично підхоплює `.gitleaks.toml` продуктового репозиторію.

Додайте job у `.github/workflows/ci.yml` продуктового репозиторію:

```yaml
jobs:
  secret-scan:
    uses: PerVenT/secops/.github/workflows/secret-scan.yml@main # або тег @v1
    with:
      log-opts: "" # порожньо = авто (PR/push), або "-n 1" / "--all"
```

## 4. GitLab CI: шаблон `.secret-scan`

Додайте `include` у `.gitlab-ci.yml` продуктового репозиторію:

```yaml
include:
  - project: "PerVenT/secops"
    ref: "main"
    file: "/templates/gitlab/secret-scan.yml"

secret-scan:
  extends: .secret-scan
```
