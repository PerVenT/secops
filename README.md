# Інструкція: Git pre-commit hook із Gitleaks

[![Git pre-commit hook with Gitleaks](https://asciinema.org/a/CiCm4oUZAD1jnfVD.png)](https://asciinema.org/a/CiCm4oUZAD1jnfVD)

## 1. Призначення

Цей документ описує встановлення, налаштування та перевірку git `pre-commit` хука з `gitleaks`.
Хук сканує staged-зміни перед кожним комітом.
Якщо `gitleaks` виявляє секрет, хук виводить повідомлення про помилку та відхиляє коміт.

## 2. Вимоги

Переконайтеся, що в системі встановлені такі інструменти:

- `git`
- `curl`
- `bash`
- `tar` (Linux, macOS) або `unzip` (Windows Git Bash)

Бінарний файл `gitleaks` встановлювати вручну не потрібно.
Скрипт завантажує `gitleaks` автоматично відповідно до ОС та архітектури у `~/.local/bin` і перевіряє SHA-256.

## 3. Встановлення

### 3.1. Через `curl | sh` (рекомендовано)

1. Відкрийте термінал у корені git-репозиторію.
2. Виконайте команду:

```sh
curl -fsSL https://raw.githubusercontent.com/PerVenT/gitleaks/main/scripts/install-gitleaks-hook.sh | sh
```

Для встановлення з іншої гілки задайте змінну `GITLEAKS_HOOK_REF`:

```sh
curl -fsSL https://raw.githubusercontent.com/PerVenT/gitleaks/<branch>/scripts/install-gitleaks-hook.sh | GITLEAKS_HOOK_REF=<branch> sh
```

Інсталятор виконує такі дії:

1. Копіює скрипт у `.git/hooks/pre-commit`.
2. Надає файлу права на виконання (`chmod +x`).
3. Вмикає перевірку командою `git config hooks.gitleaks.enable true`.
4. Встановлює `gitleaks` у `~/.local/bin`, якщо утиліта відсутня у `PATH`.

### 3.2. Локально з репозиторію

1. Відкрийте термінал у корені репозиторію.
2. Виконайте команду:

```sh
sh scripts/install-gitleaks-hook.sh
```

## 4. Керування через `git config`

Хук зчитує параметр `hooks.gitleaks.enable` із конфігурації git.

- Увімкнути перевірку:

```sh
git config hooks.gitleaks.enable true
```

- Вимкнути перевірку:

```sh
git config hooks.gitleaks.enable false
```

- Перевірити поточний стан:

```sh
git config --bool --get hooks.gitleaks.enable
```

## 5. Перевірка роботи (Telegram Bot Token)

Виконайте ці кроки, щоб підтвердити блокування секретів:

1. Створіть тимчасовий файл із тестовим Telegram-токеном (формат: 8–10 цифр, двокрапка, 35 символів):

```sh
printf 'TELEGRAM_BOT_TOKEN=%s:%s\n' '1234567890' 'AAHdqTcvCH1vGWJxfSeofSAs0K5PALDsawX' > ./leak-test.txt
```

2. Додайте файл у staging:

```sh
git add leak-test.txt
```

3. Спробуйте створити коміт:

```sh
git commit -m "test: verify gitleaks hook"
```

4. Переконайтеся, що `gitleaks` виявив правило `telegram-bot-api-token` і відхилив коміт з кодом виходу `1`.
5. Видаліть тестовий файл зі staging і з диска:

```sh
git reset HEAD leak-test.txt
rm -f leak-test.txt
```

## 6. Видалення

1. Видаліть файл хука:

```sh
rm -f "$(git rev-parse --git-path hooks/pre-commit)"
```

2. Видаліть параметр із конфігурації git:

```sh
git config --unset hooks.gitleaks.enable
```