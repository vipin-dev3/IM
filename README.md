# IMA - Intelligent Retail ERP & POS Suite

A full-stack enterprise ERP Inventory and Point-of-Sale (POS) platform designed for modern retail stores, equipped with real-time stock control, automated GST/HSN invoicing, and AI business forecasting.

---

## 🌟 What's New: Web Platform & Smooth Animations
- **Executive SaaS Website Landing Page**: High-impact public landing page with interactive ERP previews, live metrics, feature matrix, and architectural specs.
- **Buttery-Smooth Page Transitions**: Animated cross-fades and slide transitions between modules (Linear/Stripe-style) powered by Flutter Animate and `AnimatedSwitcher`.
- **Collapsible Responsive Sidebar**: Fluid 250px <-> 76px animated collapse with tooltip mode for maximum desktop screen real estate.
- **Interactive Micro-Interactions**: Hover-elevated metric cards with physics lift (`-4px`), glowing dynamic shadows, and live sync indicators.
- **Unified Web Server**: Node.js/Express backend automatically serves the Flutter Web production build at `http://localhost:3000` with zero extra configuration.

---

## 🚀 Quick Start Guide

### 1. Prerequisites
- **Node.js** (v18+)
- **Flutter SDK** (v3.44+ / Dart 3.12+)
- **PostgreSQL** (installed and running locally)

---

### 2. Backend Setup (`/backend`)
1. Open a terminal in the `backend` folder:
   ```bash
   cd backend
   npm install
   ```
2. **Create the database** (using `psql` or pgAdmin):
   ```sql
   CREATE DATABASE catalog_db;
   ```
3. **Configure your environment**:
   ```bash
   cp .env.example .env
   ```
   Open `.env` and fill in your PostgreSQL credentials, optional Gmail App Password for SMTP emails, and Groq API key:
   ```env
   GROQ_API_KEY=your_groq_api_key_here
   ```
4. Start the server:
   ```bash
   npm start
   ```
   *Note: If the Flutter web app has been built, the backend will automatically serve the full website at `http://localhost:3000`!*

---

### 3. Running as a Website (`/frontend`)

#### Option A: Production Web Mode (Unified Server - Recommended)
1. Build the web application:
   ```bash
   cd frontend
   flutter build web
   ```
2. Start the backend:
   ```bash
   cd ../backend
   npm start
   ```
3. Open your browser and navigate to:
   ```
   http://localhost:3000
   ```
   The complete website and API work seamlessly from a single unified port!

#### Option B: Development Mode (Hot Reload)
1. Start the backend server (`npm start` in `/backend`).
2. Run Flutter directly in your browser:
   ```bash
   cd frontend
   flutter run -d chrome
   ```
   *(or `flutter run -d edge` for Microsoft Edge)*

---

### 📧 Email Verification
Verification emails are sent via SMTP when `.env` is configured. If credentials are empty during development, the backend automatically prints the activation link directly to the terminal for quick testing.

---

## 🛠️ Tech Stack & Architecture
- **Web & Client**: Flutter 3 (WebAssembly / CanvasKit ready), Google Fonts, Hive (offline-first local database), Flutter Animate.
- **Backend**: Node.js, Express 5, PostgreSQL, Helmet, JWT, Bcrypt, Nodemailer.
- **AI Analytics**: Groq LLM API with sub-second inference.
