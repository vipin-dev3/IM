# IMA - Inventory Management Application

A full-stack ERP Inventory system for small retail stores.

## 🚀 Quick Start for Team Members

### 1. Prerequisites
- **Node.js** (v18+)
- **Flutter SDK**
- **PostgreSQL** (Installed and running)

---

### 2. Backend Setup (`/backend`)
1. Open a terminal in the `backend` folder.
2. Install dependencies:
   ```bash
   npm install
   ```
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

---

### 3. Frontend Setup (`/frontend`)
1. Open a terminal in the `frontend` folder.
2. Fetch dependencies:
   ```bash
   flutter pub get
   ```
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

---

## 🛠️ Tech Stack
- **Backend**: Node.js, Express, PostgreSQL, JWT, Bcrypt.
- **Frontend**: Flutter, Hive (Local DB), Google Fonts.
- **Architecture**: MVC (Backend), Stream-based State Management (Frontend).
