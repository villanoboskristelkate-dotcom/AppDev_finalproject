# MindMender

A lightweight student wellbeing app with breathing exercises, daily affirmations, a private mood journal, and a calm-sound player. The PHP web experience and Flutter app share the same MySQL database through the JSON API.

## 1. Create the database

1. Start **Apache** and **MySQL** from the XAMPP Control Panel.
2. Open `http://localhost/phpmyadmin`, select **SQL**, and run [`database/mindmender.sql`](database/mindmender.sql). It creates the `mindmender` database, its tables, starter categories, breathing practices, 28 affirmations, and eight calm sounds.
3. [`database/mindmender.sql`](database/mindmender.sql) is the importable schema/seed script. [`database/mindmender_export.sql`](database/mindmender_export.sql) is the current exported backup from the local database; refresh it via phpMyAdmin **Export → SQL** or `mysqldump` after changing stored data.

## 2. Configure and run the web app

The custom PHP MVC-style app requires PHP 8+, PDO MySQL, and MySQL. Copy `.env.example` to `.env` if you need to change the defaults. The checked-in local `.env` is configured for this workspace’s XAMPP folder and the default XAMPP `root` account with no password. Change those values if your MySQL setup differs.

Open:

`http://localhost/Appdev/AppDev_finalproject/`

The web app provides registration/login, category CRUD, a personal journal with create/read/update/delete, a breathing timer, daily affirmations, and a sound player. Add active sound rows to `sound_tracks` with a reachable `audio_url` to populate the player. There is intentionally no expense feature because it does not match the MindMender wellness brief.

## 3. API

All endpoints are under `/api/v1` and return the same envelope:

`{"success":true,"data":...,"message":"..."}`

Errors use `success: false`, a `message`, and an appropriate HTTP status. Send JSON request bodies. Registration/login return a bearer token; send it as `Authorization: Bearer <token>` for protected operations. The Flutter app stores its token in platform secure storage. Journal queries and writes are scoped to the authenticated user.

| Method | Endpoint | Purpose |
| --- | --- | --- |
| GET | `/health` | API status |
| POST | `/auth/register` | Create account (`name`, `email`, `password`) |
| POST | `/auth/login` | Sign in (`email`, `password`) |
| POST | `/auth/logout` | Revoke current token |
| GET | `/auth/me` | Current account (bearer token) |
| GET, POST | `/categories` | List categories; create (write requires token) |
| PUT, PATCH, DELETE | `/categories/{id}` | Update or remove category (token required) |
| GET | `/breathing` | Active breathing practices |
| GET | `/affirmations` | Active affirmations |
| GET | `/affirmations/daily` | One daily-style affirmation |
| GET | `/sounds` | Active sound tracks |
| GET, POST | `/journal` | List the signed-in user’s entries; create one |
| GET, PUT, PATCH, DELETE | `/journal/{id}` | Read, update, or remove an owned entry |

Journal values: `mood` is `great`, `good`, `okay`, `low`, or `stressed`; `entry_text` is required; `entry_date` is `YYYY-MM-DD` (defaults to today on create).

The web and mobile apps include a library of original, deterministic calm sounds: gentle rain, slow ocean waves, brown noise, pink noise, fan hum, flowing stream, night crickets, and crackling fireplace. Each is synthesized by `GET /api/v1/sounds/{slug}` as a short seamless WAV loop; no external audio files or third-party music are required. These generated tones are original to this project, not copied recordings.

## 4. Flutter mobile app

The Flutter project lives in [`mobileapp`](mobileapp). From that folder run `flutter pub get`, then run on an Android device/emulator with:

`flutter run --dart-define=API_BASE_URL=http://YOUR_SERVER_IP/Appdev/AppDev_finalproject/api/v1`

Replace `YOUR_SERVER_IP` with the computer’s LAN IPv4 address. The current XAMPP machine is reachable at `10.0.25.226` on its Wi-Fi, so that is the mobile app’s default server address here; if DHCP changes it, update the URL in the app. The sign-in screen’s **Connect to your server** dialog can save and test `http://YOUR_SERVER_IP/Appdev/AppDev_finalproject/api/v1`, and **Use default** restores the configured default address. Do not use `localhost` on a physical phone; it refers to the phone itself. Keep both devices on the same Wi-Fi and leave Apache/MySQL running. Verify connectivity on the phone by opening `http://YOUR_SERVER_IP/Appdev/AppDev_finalproject/api/v1/health` in its browser; it should show a JSON status. For local HTTP development, Android cleartext traffic is enabled; use HTTPS in a deployed environment.

## Validation and limitations

- PHP files were syntax-checked with the XAMPP PHP executable; the database schema and seed were imported successfully into MySQL.
- The live web page and public API health/breathing/affirmation/sound endpoints returned HTTP 200 in local XAMPP tests. All eight calm-sound endpoints return valid 10-second `audio/wav` responses.
- Authenticated smoke tests passed for registration, login/current-account lookup, category create/update/delete, and journal create/list/read/update/delete. Temporary test users and tokens were removed.
- Flutter static analysis and the sign-in widget test passed. An Android debug APK was built, and Chrome runtime/hot reload completed without runtime errors. A physical phone is still required for final device/network testing.
- This is a lightweight wellbeing companion, not clinical advice or treatment. The journal is account-scoped by the API; use HTTPS and a trusted server before storing sensitive personal writing in production.
