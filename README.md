# IMA - Inventory Management Application

A full-stack ERP Inventory system for small retail stores.

## 🚀 Quick Start for Team Members

### 1. Prerequisites
- **Node.js** (v18+)
<<<<<<< HEAD
- **Flutter SDK** (v3.44+ / Dart 3.12+ — run `flutter upgrade` if your version is older)
- **PostgreSQL** (installed and running locally)
=======
- **Flutter SDK**
- **PostgreSQL** (Installed and running)
>>>>>>> 93a117a63753b89fb90509ced88980623f3359e2

---

### 2. Backend Setup (`/backend`)
1. Open a terminal in the `backend` folder.
2. Install dependencies:
   ```bash
   npm install
   ```
<<<<<<< HEAD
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
5. Start the server:
   ```bash
   node server.js
   ```
   On success you'll see `PostgreSQL Connected and Tables Verified.` and `Backend running on PG Database at http://0.0.0.0:3000`.
=======
3. **Database Configuration**:
   Update `src/config/index.js` with your local PostgreSQL credentials:
   ```javascript
   database: {
       user: 'postgres',
       host: 'localhost',
       database: 'your_db_name',
       password: 'your_password',
       port: 5432,
   }
   ```
4. Start the server:
   ```bash
   node server.js
   ```
>>>>>>> 93a117a63753b89fb90509ced88980623f3359e2

---

### 3. Frontend Setup (`/frontend`)
1. Open a terminal in the `frontend` folder.
2. Fetch dependencies:
   ```bash
   flutter pub get
   ```
<<<<<<< HEAD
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
=======
3. **API Configuration**:
   Open `lib/core/config.dart`.
   - If using **Chrome (Web)**, the app automatically uses `localhost`.
   - If using an **Android Emulator**, set `_hostIp = '10.0.2.2'`.
   - If using a **Physical Phone**, set `_hostIp` to your computer's IPv4 address (e.g., `192.168.1.5`).
4. Run the app:
   ```bash
   flutter run
   ```

---

### 📧 Email Verification Note
This project uses **Local Console Mode** for email verification.
- When you register in the app, look at the **Backend Terminal**.
- Copy the verification link printed in the console and open it in your browser to activate your account.
>>>>>>> 93a117a63753b89fb90509ced88980623f3359e2

---

## 🛠️ Tech Stack
<<<<<<< HEAD
- **Backend**: Node.js, Express, PostgreSQL, JWT, Bcrypt, Nodemailer.
- **Frontend**: Flutter, Hive (Local DB), Google Fonts.
- **Architecture**: MVC (Backend), Stream-based State Management (Frontend).

=======
- **Backend**: Node.js, Express, PostgreSQL, JWT, Bcrypt.
- **Frontend**: Flutter, Hive (Local DB), Google Fonts.
- **Architecture**: MVC (Backend), Stream-based State Management (Frontend).
>>>>>>> 93a117a63753b89fb90509ced88980623f3359e2
