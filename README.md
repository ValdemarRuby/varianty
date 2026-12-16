# 🎄 Варіанти

Настільна гра-блеф для компанії (тип «Fibbage») на **Ruby on Rails 7.1**.
Один **ведучий** + до **12 гравців**. Усе працює через браузер телефону, плюс
спільний **екран для проектора** з QR-кодом, таймером і різдвяним оформленням.

## Як грати
1. Ведучий створює гру й відкриває **екран** (`/games/:code/screen`) на проекторі.
2. Гравці сканують **QR-код** телефоном → вводять імʼя + пароль → роблять **селфі**.
3. Ведучий ставить питання. Усі пишуть правдоподібну **вигадану** відповідь (45 с).
   Коли гравець відповів — біля його фото на екрані зʼявляється зелена ✓ (без тексту).
4. Після таймера на екран виводяться **всі варіанти** (брехні гравців + брехня-підступ
   ведучого + **правильна відповідь**), перемішані й пронумеровані.
5. Гравці голосують у телефоні за номером (не за свій варіант).
6. Нарахування балів:
   - **+2** — хто вгадав правильну відповідь;
   - **+1** — автору брехні за **кожен** голос на неї;
   - **−1** — хто повірив у брехню ведучого;
   - **бонус** — якщо чиясь брехня випадково збіглася з правдою.

## Чотири поверхні
| URL | Хто | Що |
|---|---|---|
| `/` | ведучий | створення гри, вхід |
| `/games/:code/screen` | публічно (проектор) | QR, питання, таймер, фото+✓, варіанти, лідери |
| `/games/:code/host` | ведучий | хто/коли відповів, бали, керування раундами |
| `/games/:code/play` | гравець | писати брехню, голосувати, свій рахунок |
| `/join/:code` | з QR | імʼя + пароль + селфі |

## Технології
Rails 7.1, Ruby 3.3, PostgreSQL, Hotwire (Turbo + Stimulus), ActionCable
(realtime), Active Storage (селфі), bcrypt, rqrcode, importmap (без Node-збірки).

---

## Локальний запуск (macOS)

```bash
cd varianty
# 1. Залежності
bundle install

# 2. База (потрібен запущений PostgreSQL)
bin/rails db:create db:migrate db:seed

# 3. Сервер
bin/rails server
```

Відкрийте `http://localhost:3000`.

### Щоб телефони бачили гру по локальній мережі
Запустіть сервер на всіх інтерфейсах і заходьте з телефону за IP ноутбука:
```bash
bin/rails server -b 0.0.0.0
# на телефоні: http://<IP-ноутбука>:3000
```
> ⚠️ Камера для селфі в багатьох браузерах вимагає HTTPS або `localhost`.
> По HTTP на LAN-IP файловий інпут `capture` може не відкрити камеру напряму —
> тоді гравець обере фото з галереї. Для «живої» камери скрізь — деплойте на Heroku (HTTPS).

---

## Деплой на Heroku

```bash
# 0. Логін і створення застосунку
heroku login
heroku create varianty-game        # або своя назва

# 1. PostgreSQL
heroku addons:create heroku-postgresql:essential-0

# 2. Секрет
heroku config:set RAILS_MASTER_KEY=$(cat config/master.key 2>/dev/null) # якщо є; інакше див. нижче
heroku config:set RAILS_LOG_LEVEL=info

# 3. Деплой
git init && git add -A && git commit -m "Варіанти: перша версія"
heroku git:remote -a varianty-game
git push heroku main        # або master

# Міграції виконає release-фаза з Procfile; сиди виконайте вручну:
heroku run bin/rails db:seed
```

### Про `RAILS_MASTER_KEY`
Проєкт згенеровано без `credentials.yml.enc` / `master.key`. Для продакшну
встановіть `SECRET_KEY_BASE`:
```bash
heroku config:set SECRET_KEY_BASE=$(ruby -e "require 'securerandom'; puts SecureRandom.hex(64)")
```
(Rails 7.1 на Heroku бере `SECRET_KEY_BASE` зі змінної середовища.)

### ⚠️ Селфі на Heroku
Файлова система Heroku **ефемерна** — завантажені селфі зникають при рестарті
дино (раз на добу або при деплої). Для однієї вечірки це нормально. Якщо треба,
щоб фото зберігались — підключіть **S3**:

1. `bundle add aws-sdk-s3`
2. У `config/storage.yml` додайте блок `amazon:` з вашими ключами/бакетом.
3. У `config/environments/production.rb` змініть
   `config.active_storage.service = :amazon`.
4. Ключі — через `heroku config:set`.

### ⚠️ Realtime при масштабуванні
За замовчуванням ActionCable використовує `async`-адаптер (працює в межах
**одного** web-дино — цього достатньо для вечірки). Якщо масштабуєте до кількох
дино, додайте Heroku Redis і перемкніть адаптер у `config/cable.yml`
(коментар із прикладом уже там).

---

## Структура
```
app/
  controllers/   sessions, games (фази), rounds (submit/vote)
  models/        user, game, game_player, round, question, answer, vote
  services/      round_builder, voting_preparer, score_calculator, game_broadcaster
  views/         sessions, screen (проектор), host (ведучий), play (гравець)
  javascript/    stimulus: timer (таймер), selfie (камера)
  assets/        varianty.css (різдвяна тема)
db/
  migrate/, seeds.rb (банк питань українською)
```

## Адмінка питань

Окрема захищена паролем панель для керування **глобальним банком питань**
(додати / редагувати / видалити), доступна за `/admin`.

- Пароль задається змінною середовища `ADMIN_PASSWORD`.
- У режимі розробки, якщо змінну не задано, пароль за замовчуванням — `admin`.
- На Heroku: `heroku config:set ADMIN_PASSWORD=ваш_надійний_пароль`

Посилання на адмінку є внизу головної сторінки. Питання, додані тут, одразу
потрапляють у спільний банк і використовуються в наступних раундах.

## Банк питань
~37 питань українською (різдвяні, каверзні факти, діалектизми). Правте в
`db/seeds.rb` і запускайте `bin/rails db:seed`. Можна додавати свої — поле
`correct_answer` є правильною відповіддю, решту вигадують гравці.
