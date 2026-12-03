# IM • Inventory Management, Retail ERP & POS Suite

A full-stack, feature-modular enterprise **Inventory Management**, **Point-of-Sale (POS)**, **Procurement**, **Customer CRM**, **GST Compliance**, and **AI Business Intelligence** web and cross-platform application.

Built with **Flutter 3** (Web / Desktop / Mobile) and **Node.js + Express 5 + PostgreSQL**, featuring a built-in **Interactive Live Demo Mode** so anyone can test the complete ERP suite directly on GitHub Pages without running a backend server.

---

## ✨ Key Features

### 1. Interactive Live Demo Mode (Zero-Backend Sandbox)
- Click **Explore Live Demo** from the landing page or login screen to test every module immediately in your browser.
- Preloaded with realistic retail products, HSN tax codes, wholesale suppliers, pending purchase orders, CRM customers, invoices, and an in-memory POS checkout + BI query engine.

### 2. Core ERP Modules
- **Executive Dashboard**: Live inventory valuation, stock health breakdown, movement charts, and AI prompt launcher.
- **Master Catalog & Bulk CSV Tools**: Fast search/filtering, profit-margin tracking, **Bulk CSV Import**, **CSV Catalog Export**, and **Printable Thermal Barcode Labels** (HTML/SVG).
- **Stock-In Receiving**: Barcode/SKU lookup with bin & tray allocation plus Hive offline queue fallback.
- **Suppliers & Purchase Orders**: Manage wholesale vendors, issue POs from catalog SKUs, and one-click **Receive Shipment & Update Stock** (transactional stock increment).
- **Point-of-Sale (POS) Terminal**: Split-screen retail terminal with barcode scan, CRM customer quick-pick, item discounts, GST calculation, multi-mode payment (Cash/UPI/Card), loyalty point accrual, and HTML/PDF invoice export.
- **Customer CRM & Loyalty Ledger**: Track shoppers, automatic loyalty points (`1 pt / ₹100`), credit/due balances, and per-customer invoice history.
- **Reports, GSTR-1 Tax Summary & Audit Log**:
  - **Portfolio Valuation**: Tied-up cost capital, full MRP turnover potential, gross profit margin, and critical low-stock exposure.
  - **GSTR-1 Tax Summary**: HSN-wise taxable value, 50/50 CGST & SGST split, and CSV export.
  - **Activity Audit Log**: Immutable trail of catalog changes, stock allocations, PO receipts, and POS checkouts.
- **Local AI Business Intelligence**: Deterministic natural-language query engine (`@xenova/transformers` embeddings + template retrieval + read-only SQL validation) that returns tables and Bar Charts without sending DB rows to external LLMs.

---

## 📁 Feature-Modular Project Architecture

```text
erp-inventory/
├── .github/workflows/
│   └── deploy.yml                  # CI/CD: backend & frontend tests + GitHub Pages deploy
├── backend/
│   ├── server.js                   # Express server bootstrap & DB initialization
│   ├── test/                       # Jest unit test suites
│   └── src/
│       ├── app.js                  # Express middleware, API route mounting & static web host
│       ├── shared/
│       │   ├── config/             # Environment & PG connection configuration
│       │   ├── db/                 # PG pool, read-only AI pool, schema & SQL migrations
│       │   ├── middleware/         # JWT auth, rate limiter, read-only SQL validator
│       │   └── utils/              # Structured AppError & activity audit logger
│       └── modules/
│           ├── ai/                 # Local embeddings, NLP utils, query templates & BI endpoint
│           ├── analytics/          # GSTR-1 HSN summary & audit log endpoints
│           ├── auth/               # Signup, login, JWT/refresh tokens & email service
│           ├── customers/          # Customer CRM ledger & order history endpoints
│           ├── inventory/          # Master products, bulk CSV import, stock allocation & HSN
│           ├── invoices/           # Invoice listing, HTML builder & Puppeteer PDF export
│           ├── pos/                # Barcode scan & transactional POS checkout
│           ├── store/              # Multi-tenant store setup & profile management
│           └── suppliers/          # Vendor directory & PO create/receive workflow
└── frontend/
    ├── lib/
    │   ├── main.dart               # App entry, theme builder & Auth/Demo state router
    │   ├── core/
    │   │   ├── config/             # Dynamic baseUrl (--dart-define=API_URL support)
    │   │   ├── demo/               # Client-side Live Demo sandbox store
    │   │   ├── theme/              # Neo-Fintech light/dark tokens & typography
    │   │   └── utils/              # Feedback snackbars, CSV helper, Barcode label & file export
    │   ├── shared/
    │   │   └── widgets/            # Collapsible SaaS shell, Cmd/Ctrl+K palette & notifications
    │   └── features/
    │       ├── ai/                 # AI Copilot chat UI & local/cloud service
    │       ├── analytics/          # Valuation, GSTR-1 tax summary & audit log UI
    │       ├── auth/               # SaaS landing page, Sign-in/Register & store onboarding
    │       ├── customers/          # Customer CRM cards, dues ledger & order history dialog
    │       ├── dashboard/          # Executive overview metrics & charts
    │       ├── inventory/          # Catalog table, CSV import/export, wizard, intake & HSN
    │       ├── invoices/           # Tax invoice register & PDF/HTML viewer
    │       ├── pos/                # Retail POS terminal & cart controller
    │       ├── store/              # Store profile editor & telemetry
    │       └── suppliers/          # Vendor directory & Purchase Order receiving UI
    └── test/                       # Flutter unit tests
```

---

## 🚀 Local Setup & Running

### Prerequisites
- **Node.js** (v18+)
- **Flutter SDK** (v3.44+ / Dart 3.12+)
- **PostgreSQL** (running locally with a database such as `catalog_db`)

### 1. Start the Backend
```bash
cd backend
npm install
cp .env.example .env
# Edit .env with PostgreSQL credentials and secrets
npm start
```

### 2. Run the Frontend Web App
```bash
cd frontend
flutter pub get
flutter run -d chrome
```
*(Or build for unified production hosting via `flutter build web` — the Express backend automatically serves `frontend/build/web` on port `3000`.)*

---

## 🌐 Deploying with GitHub Pages

1. Make sure the repository is **Public** (or on a plan that supports GitHub Pages).
2. In GitHub **Settings → Actions → General → Workflow permissions**, enable **Read and write permissions**.
3. Push to `main` (or trigger **Deploy Flutter Web to GitHub Pages** in the **Actions** tab).
4. In **Settings → Pages**, set **Source** to **Deploy from a branch**, select **`gh-pages`** and **`/(root)`**, and save.
5. *(Optional)* To connect a hosted cloud backend (Render, Railway, Koyeb), add a repository variable `API_URL` (e.g., `https://your-backend.onrender.com/api`) in **Settings → Secrets and variables → Actions → Variables** and re-run the workflow. Without `API_URL`, visitors can still use **Explore Live Demo** immediately!

---

## 🧪 Running Tests

```bash
# Backend Jest test suite
cd backend && npm test

# Frontend Flutter test suite
cd frontend && flutter test
```

---

## 📄 License

Distributed under the [MIT License](LICENSE).
