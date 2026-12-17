# Оценки МЭШ — iOS-приложение

Современный SwiftUI-клиент электронного дневника МЭШ (school.mos.ru) с опросом оценок, уведомлениями, панелью средних баллов и сменяемой палитрой дизайна.

> ⚠️ **Настоящий `.ipa` нельзя собрать в этом окружении.** Сборка iOS-приложения требует macOS + Xcode (или облачного macOS-CI). Здесь лежит полный готовый Xcode-проект — откройте его на Mac и соберите IPA по инструкции ниже.

## Что умеет

- **Вход / «регистрация»**: ввод логина и пароля от аккаунта mos.ru, проверка на реальном сайте МЭШ; привязка аккаунта; альтернативный вход по `aupd_token`; демо-режим.
- **Синхронизация**: периодический опрос API дневника (таймер + iOS Background Fetch), получение оценок за последние 60 дней.
- **Push-уведомления**: локальное уведомление при появлении новой оценки (сравнение с уже известными ID оценок); настройка интервала опроса и тестовое уведомление.
- **Панель средних баллов**: общий средний балл с кольцом прогресса, карточки по предметам, список последних оценок, фильтр и поиск.
- **Палитра**: 6 тем (Индиго, Закат, Лес, Океан, Лаванда, Полночь) — выбор в один тап, сохраняется между запусками.
- **Безопасность**: токен/пароль сохраняются в Keychain, а не в UserDefaults.

## Структура

```
MeshGrades.xcodeproj/          Xcode-проект
MeshGrades/
  MeshGradesApp.swift           точка входа + AppDelegate (фоновый опрос)
  ContentView.swift             корневой экран + табы
  Models.swift                  модели, темы, демо-данные
  ThemeManager.swift            управление палитрой
  MeshAPI.swift                 сетевой слой: mos.ru / school.mos.ru
  NotificationManager.swift     локальные уведомления
  GradeStore.swift              состояние, синхронизация, polling
  Views/                        экраны входа, дашборда, оценок, настроек
  Info.plist                    разрешения фонового опроса
  Assets.xcassets               иконка, акцент, фон сплэша
```

## Как собрать IPA

### Вариант 0 — без Mac и без платного аккаунта ⭐

Если Mac'а нет и сертификат Apple Developer покупать не хочется — используйте workflow **`.github/workflows/build-unsigned-ipa.yml`**. Он собирает код на облачном Mac и выдаёт **неподписанный IPA** (секреты не нужны).

1. Зайдите на GitHub → **New repository** → название `meshgrades`, сделайте **Public** (публичные репозитории получают бесплатные минуты macOS) → **Create repository**.
2. На странице репозитория **Add file → Upload files** — перетащите **всё содержимое** папки `MeshGrades` (включая скрытую папку `.github`) → **Commit changes**.
3. Вкладка **Actions** → слева **Build unsigned IPA (без сертификатов)** → **Run workflow** → зелёная кнопка.
4. Через несколько минут откройте завершённый запуск и скачайте артефакт `MeshGrades-unsigned` (это ZIP) — внутри `MeshGrades-unsigned.ipa`.
5. Чтобы поставить на iPhone с Windows: скачайте **Sideloadly** (или AltStore), подключите телефон, выберите этот IPA, введите **бесплатный** Apple ID — программа подпишет приложение и установит его. Сертификат действует 7 дней, потом нужно повторить установку.

Ограничения: в неподписанном виде IPA не установится просто так — шаг 5 обязателен. При бесплатной подписке фоновый опрос работает нестабильно, но локальные уведомления и весь интерфейс — работают.

### Вариант A — Xcode GUI (рекомендуется при наличии Mac)

1. Скопируйте папку `MeshGrades` на Mac.
2. Откройте `MeshGrades.xcodeproj` в Xcode 15+.
3. Выберите target **MeshGrades** → вкладка **Signing & Capabilities** → укажите ваш **Team** (нужен Apple Developer аккаунт; для симулятора — не нужен).
4. Выберите устройство **Any iOS Device (arm64)**.
5. **Product → Archive**.
6. В Organizer: **Distribute App → Development / Ad Hoc / App Store Connect → Export** — получите `.ipa`.

Для запуска в симуляторе просто выберите любой iPhone-симулятор и нажмите **Run** (⌘R).

### Вариант B — командная строка

```bash
cd MeshGrades
xcodebuild -project MeshGrades.xcodeproj \
  -scheme MeshGrades \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath build \
  DEVELOPMENT_TEAM=YOURTEAMID \
  archive

xcodebuild -exportArchive \
  -archivePath build/Build/Products/Release-iphoneos/MeshGrades.xcarchive \
  -exportPath build/ipa \
  -exportOptionsPlist ExportOptions.plist
```

Готовый файл `ExportOptions.plist` лежит в корне проекта — замените `YOURTEAMID` на ваш Team ID:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>development</string>
  <key>teamID</key><string>YOURTEAMID</string>
  <key>signingStyle</key><string>automatic</string>
</dict>
</plist>
```

### Вариант C — GitHub Actions (сборка прямо из Windows)

В проекте уже лежит готовый workflow `.github/workflows/build-ipa.yml`.

1. Создайте репозиторий на GitHub (можно приватный).
2. Загрузите **содержимое** папки `MeshGrades` в корень репозитория: `MeshGrades.xcodeproj` должен лежать в корне, рядом должны быть папка `MeshGrades/`, файлы `ExportOptions.plist` и `.github/`.
3. В репозитории откройте **Settings → Secrets and variables → Actions → New repository secret** и добавьте:

   | Секрет | Что положить |
   |---|---|
   | `SIGNING_CERTIFICATE_P12_BASE64` | сертификат `.p12` в base64 |
   | `SIGNING_CERTIFICATE_PASSWORD` | пароль от `.p12` |
   | `PROVISIONING_PROFILE_BASE64` | файл `.mobileprovision` в base64 |
   | `PROVISIONING_PROFILE_NAME` | имя профиля **внутри** файла (не имя файла) |
   | `DEVELOPMENT_TEAM` | Team ID, например `A1B2C3D4E5` |

   Получить base64 на Windows (PowerShell):
   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("cert.p12"))
   ```
   На macOS: `base64 -i cert.p12 | tr -d '\n'`.

   Имя профиля можно посмотреть командой:
   ```bash
   security cms -D -i profile.mobileprovision | grep -A1 '<key>Name</key>'
   ```

4. Откройте вкладку **Actions → Build IPA (Оценки МЭШ) → Run workflow** и выберите метод: `development`, `ad-hoc` или `app-store`.
5. После сборки скачайте артефакт `MeshGrades-...` — внутри будет готовый `.ipa`.

Бесплатные минуты macOS-runner для приватных репозиториев ограничены; для публичных сборки бесплатны в рамках правил GitHub. Для установки на реальный iPhone всё равно нужны сертификат и профиль из Apple Developer Program ($99/год).

## Про вход в МЭШ — важное

Используются реальные эндпоинты, которые применяют неофициальные open-source клиенты ([MOSDiary](https://github.com/vra000/MOSDiary), [dnevnik-mos-ru-api](https://github.com/RedGuyRu/DnevnikApi)):

- `POST https://login.mos.ru/sps/login/methods/password` — вход по логину/паролю;
- `GET https://school.mos.ru/api/v1/oauth/userinfo` — профиль;
- `GET https://school.mos.ru/api/family/web/v1/profile` — ID ученика;
- `GET https://school.mos.ru/api/family/web/v1/marks?student_id=...&from=...&to=...` — оценки.

Ограничения, о которых стоит знать:

1. **Двухфакторная защита.** Mos ID часто запрашивает код из SMS/email. Нативный вход тогда вернёт понятную ошибку — используйте вход по токену: авторизуйтесь на school.mos.ru в браузере и скопируйте cookie `aupd_token`.
2. **Внутренний API может измениться** без предупреждения. Если синхронизация не работает — приложение покажет демо-данные с предупреждением.
3. Это **неофициальный** клиент, не связанный с Департаментом образования Москвы.

## Про push-уведомления

Приложение само опрашивает дневник и отправляет **локальные** уведомления через `UNUserNotificationCenter` (поддерживаются также фоновый `BGAppRefreshTask`). Это работает без сервера.

Для настоящих **удалённых** push (APNs) нужен сервер, который хранит device token и шлёт запросы в APNs — в этом проекте его нет. Логика «обнаружил новую оценку → уведомить» уже реализована и с легкостью подключается к такому серверу.

## Требования

- iOS 17.0+
- Xcode 15.0+
- Swift 5.0
- Для установки на устройство — Apple Developer аккаунт (или Ad Hoc/Development сертификат)
