# IMA - Inventory Management Application

A full-stack ERP Inventory system for small retail stores.

## 🚀 Quick Start for Team Members

### 1. Prerequisites
- **Node.js** (v18+)
- **Flutter SDK** (v3.44+ / Dart 3.12+ — run `flutter upgrade` if your version is older)
- **PostgreSQL** (installed and running locally)

---

### 2. Backend Setup (`/backend`)
1. Open a terminal in the `backend` folder.
2. Install dependencies:
   ```bash
   npm install
   ```
3. **Create the database** (one-time, using `psql` or pgAdmin):
   ```sql
   CREATE DATABASE catalog_db;
   ```
4. **Configure your environment**:
   Copy the example env file and fill in your own values — do **not** edit source files directly, and never commit your `.env`:
   ```bash
   cp .env.example .env
   ```
   Open `.env` and set:
   - Your local Postgres user/password (only if different from the defaults already in the file)
   - Your own Gmail address + [Gmail App Password](https://myaccount.google.com/apppasswords) for `EMAIL_USER` / `EMAIL_PASS` (needed to send real verification emails — each teammate uses their **own** Gmail account for this, not a shared one)
   - Your **Groq API Key** for AI features: `GROQ_API_KEY=your_key_here`
5. Start the server:
   ```bash
   node server.js
   ```
   On success you'll see `PostgreSQL Connected and Tables Verified.` and `Backend running on PG Database at http://0.0.0.0:3000`.

---

### 3. Frontend Setup (`/frontend`)
1. Open a terminal in the `frontend` folder.
2. Fetch dependencies:
   ```bash
   flutter pub get
   ```
3. **API Configuration** — open `lib/core/config.dart`:
   - **Chrome (Web)** → works out of the box, no edit needed (uses `localhost`).
   - **Android Emulator** → works out of the box (`_hostIp` is already `10.0.2.2`).
   - **Physical Phone** → edit `_hostIp` to your computer's IPv4 address (e.g. `192.168.1.5`), and make sure your phone is on the same Wi-Fi network as your PC. You may also need to allow Node.js through your firewall.
4. Run the app:
   ```bash
   flutter run -d chrome
   ```
   (or `flutter run` to pick a connected device/emulator)

---

### 📧 Email Verification
Verification emails are sent for real via SMTP (Gmail) once `.env` is configured. If `.env` is missing or `EMAIL_USER`/`EMAIL_PASS` are blank, the backend automatically falls back to printing the verification link in the **backend terminal** instead — useful for quick local testing without setting up email.

---

## 🛠️ Tech Stack
- **Backend**: Node.js, Express, PostgreSQL, JWT, Bcrypt, Nodemailer, Groq SDK.
- **Frontend**: Flutter, Hive (Local DB), Google Fonts.
- **Architecture**: MVC (Backend), Stream-based State Management (Frontend).
