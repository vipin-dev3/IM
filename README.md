# IM — Inventory Management, Retail ERP & Billing Suite

[![CI](https://github.com/vipin-dev3/IM/actions/workflows/ci.yml/badge.svg)](https://github.com/vipin-dev3/IM/actions/workflows/ci.yml)
[![Deploy GitHub Pages](https://github.com/vipin-dev3/IM/actions/workflows/deploy.yml/badge.svg)](https://github.com/vipin-dev3/IM/actions/workflows/deploy.yml)
[![Version](https://img.shields.io/github/v/tag/vipin-dev3/IM?label=version)](https://github.com/vipin-dev3/IM/tags)
[![License: MIT](https://img.shields.io/github/license/vipin-dev3/IM)](LICENSE)

A full-stack, feature-modular **Inventory Management**, **Billing Desk**, **Procurement**, **Customer Directory**, **Tax Rules**, and **Local Semantic Insights** web and cross-platform retail suite built with **Flutter 3** and **Node.js + Express 5 + PostgreSQL**.

**[Try the Interactive Live Demo on GitHub Pages](https://vipin-dev3.github.io/IM/)** — no backend or database setup required.

---

## What Does It Do?

Small and mid-size retail stores often juggle disconnected spreadsheets for stock levels, separate billing software for GST invoices, manual vendor purchase tracking, and zero visibility into slow-moving inventory. **IM (Inventory Management)** unifies catalog management, barcode billing, tax compliance, procurement, customer loyalty, and read-only natural-language analytics in a single workspace—with an in-browser **Live Demo Sandbox** (`DemoStore`) so evaluators can test every screen immediately.

### Live UI Screenshots

| Landing Page | Executive Command Center |
| :---: | :---: |
| ![Landing Page](docs/screenshots/landing_light.png) | ![Executive Command Center](docs/screenshots/dashboard_light.png) |

| Billing Desk | Product Catalog |
| :---: | :---: |
| ![Billing Desk](docs/screenshots/billing_desk_light.png) | ![Product Catalog](docs/screenshots/catalog_light.png) |

*(Screenshots above are generated reproducibly from the compiled `build/web` bundle using [`docs/generate_screenshots.mjs`](docs/generate_screenshots.mjs).)*

### Core Features
- **Interactive Live Demo Sandbox (`DemoStore`)**: Click **Explore Live Demo** to test Billing Desk checkouts, stock receiving, Purchase Orders, Customer Directory, CSV import/export, thermal barcode labels, Monthly Tax Summary, and Insights queries in memory.
- **Product Catalog & Bulk Tools**: Search/filter by stock health, track cost vs. MRP margin, bulk import/export CSV files, and generate printable HTML/SVG barcode labels.
- **Stock Receiving (with Offline Queue)**: Scan barcodes or look up product variants to assign bin/tray locations, backed by a Hive offline queue when connectivity drops.
- **Billing Desk & Tax Invoices**: Split-screen retail checkout with barcode scan, directory customer lookup, percentage discounts, CGST/SGST tax splits, Cash/UPI/Card payment modes, loyalty points (`1 pt / ₹100`), and HTML/PDF invoice export.
- **Suppliers & Purchase Orders**: Manage wholesale vendors, issue restock Purchase Orders, and receive shipments in a transaction that increments catalog stock and logs an audit event.
- **Tax Rules & Monthly Tax Summary**: Centralized tax code management (`0%`–`28%` GST brackets), historical tax-rate archiving, and Monthly Tax Summary exports.
- **Local Semantic Insights Engine**: Converts plain-English business questions into read-only, `store_id`-scoped PostgreSQL queries using local `Xenova/all-MiniLM-L6-v2` embeddings and strict SQL validation (`SELECT`/`WITH` only)—no external LLM API calls or DB row leaks.

---

## How Does It Work?

```mermaid
flowchart LR
    User["Store Manager / Cashier"] --> UI["Flutter 3 Client (Web / Desktop / Mobile)"]
    UI -- "Demo Mode enabled" --> Demo["In-Memory DemoStore Sandbox"]
    UI -- "Live Mode (HTTPS + JWT Bearer)" --> API["Express 5 REST API (backend/)"]

    subgraph Backend["Node.js + Express 5 Backend"]
        API --> Auth["JWT Auth & Rate Limiter"]
        Auth --> Modules["Domain Modules (Products, POS, Suppliers, Customers, Invoices, Tax)"]
        Auth --> AI["Semantic Insights Pipeline"]
        AI --> Embed["@xenova/transformers (all-MiniLM-L6-v2)"]
        Embed --> SQLGuard["validateSQL (SELECT/WITH only)"]
    end

    Modules --> PG[("PostgreSQL (Primary Pool)")]
    SQLGuard --> ROPG[("PostgreSQL (Read-Only Role, 5s timeout)")]
```

1. **Dual-Execution Frontend**: At startup, `ProductCatalogApp` routes actions through either `DemoStore` (browser sandbox) or `AppConfig.baseUrl` (`--dart-define=API_URL`, defaulting to `http://127.0.0.1:3000/api` in local debug builds).
2. **Express 5 API + Static Web Server**: `backend/src/app.js` mounts public `/api/auth` routes, JWT-protected `/api/*` feature modules, and optionally serves `build/web` from the same origin when built locally.
3. **Private NL-to-SQL Analytics**: `POST /api/ai/query` embeds the prompt locally with `Xenova/all-MiniLM-L6-v2`, matches against role-scoped SQL templates (`cosineSimilarity >= 0.45`), injects clamped numeric/date parameters (`store_id`-scoped), enforces read-only SQL via `validateSQL()`, and executes with a `5000ms` timeout.

---

## How Do I Run It?

### Option 1: 60-Second Instant Demo (No Backend Setup)

Run the Flutter Web app locally and click **Explore Live Demo** on the home screen (or visit https://vipin-dev3.github.io/IM/):

```bash
git clone https://github.com/vipin-dev3/IM.git
cd IM
flutter pub get
flutter run -d chrome
```

### Option 2: Full-Stack Local Setup (Backend + PostgreSQL + Flutter)

**Prerequisites:** Node.js `>= 20`, Flutter `>= 3.44` (Dart `^3.12`), and a running PostgreSQL instance (`catalog_db` created).

```bash
# 1. Configure and start the Express backend
cd backend
npm ci
cp .env.example .env    # Edit with your PostgreSQL password and JWT secrets
npm start

# 2. In a second terminal from the repository root, run the Flutter web client
flutter pub get
flutter run -d chrome
```

*(Unified single-server mode: run `flutter build web --release --base-href "/"` at the repo root, then `cd backend && npm start` — Express serves the compiled web app at `http://localhost:3000`.)*

### Environment Variables (`backend/.env.example`)

| Variable | Default / Example | Purpose |
| :--- | :--- | :--- |
| `PORT` | `3000` | Express HTTP listen port |
| `NODE_ENV` | `development` | Enables stack traces in error responses when `development` |
| `JWT_SECRET` | *(required in prod)* | Secret used by `auth.controller.js` and `auth.js` middleware |
| `ACCESS_TOKEN_SECRET` | *(required by `auth.service.js`)* | Access token signing secret |
| `REFRESH_TOKEN_SECRET` | *(required by `auth.service.js`)* | Refresh token signing secret |
| `PGUSER` / `PGPASSWORD` | `postgres` / `change_this_password` | Primary PostgreSQL user & password |
| `PGDATABASE` / `PGHOST` / `PGPORT` | `catalog_db` / `localhost` / `5432` | PostgreSQL connection target |
| `AI_DB_USER` / `AI_DB_PASSWORD` | `ai_readonly_user` | Dedicated `SELECT`-only PostgreSQL credentials for NL-to-SQL |
| `APP_BASE_URL` | `http://localhost:3000` | Base URL used in verification email links |
| `BREVO_SMTP_LOGIN` / `BREVO_SMTP_KEY` / `EMAIL_FROM` | *(optional)* | Brevo SMTP relay settings for transactional email |

### Sample API Usage (Verified Local Responses)

```bash
# Unauthenticated request is rejected with 401
curl -i http://127.0.0.1:3000/api/products
# HTTP/1.1 401 Unauthorized

# Lookup category & tax unit metadata by tax code
curl -s -H "Authorization: Bearer $TOKEN" \
  "http://127.0.0.1:3000/api/hsn/lookup?code=8518"
# {"category":"Electronics","product_sub_type":"Audio/Earphones","uqc":"PCS","is_suggestion":true}

# Natural-language read-only SQL query via local MiniLM embeddings
curl -s -X POST http://127.0.0.1:3000/api/ai/query \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{"prompt":"Show me items with less than 10 units in stock"}'
# {"answer":"No matching records were found for your request.","context":"Showing items with fewer than 10 units in stock","visualType":"chart","chartable":false,"data":[],"query":"SELECT p.product_name, i.quantity FROM inventory i JOIN products p ON i.product_code = p.product_code WHERE i.store_id = 1 AND i.quantity < 10 ORDER BY i.quantity ASC"}
```

### API Endpoint Reference

| Prefix | Endpoints | Purpose |
| :--- | :--- | :--- |
| `/api/auth` | `POST /signup`, `POST /login`, `POST /refresh`, `GET /verify/:token` | JWT registration, login & token refresh |
| `/api/store` | `GET /`, `POST /`, `PUT /` | Multi-tenant store setup & profile |
| `/api/products` | `GET /`, `GET /search`, `POST /`, `POST /bulk`, `PUT /:code`, `DELETE /:code` | Catalog CRUD & bulk CSV import |
| `/api/inventory` | `POST /` | Batch & bin/tray stock allocation |
| `/api/hsn` | `GET /`, `POST /`, `GET /lookup` | Tax rules CRUD & smart code lookup |
| `/api/pos` | `GET /scan/:code`, `POST /checkout` | Barcode lookup & transactional checkout |
| `/api/invoices` | `GET /`, `GET /:invoiceId`, `GET /:invoiceId/download`, `GET /:invoiceId/pdf` | Invoice register, HTML & PDF download |
| `/api/suppliers` | `GET\|POST /`, `PUT\|DELETE /:id`, `GET\|POST /purchase-orders`, `POST /purchase-orders/:poId/receive` | Vendors & Purchase Order lifecycle |
| `/api/customers` | `GET\|POST /`, `PUT /:id`, `GET /:id/orders` | Customer directory, dues & order history |
| `/api/analytics` | `GET /gst-summary`, `GET /audit-logs` | Monthly Tax Summary & activity audit stream |
| `/api/ai` | `POST /query`, `POST /suggest-product` | Local semantic NL-to-SQL & field suggestions |

---

## What Did You Build It With?

### Frontend (`pubspec.yaml`)
- **`flutter` (`sdk`)**: Cross-platform UI compilation targeting Web (CanvasKit/Wasm), Desktop, and Mobile from one codebase.
- **`http` (`^1.6.0`)**: Lightweight REST client communicating with `/api/*` endpoints.
- **`hive_flutter` (`^1.1.0`)**: Zero-dependency local key-value store for offline stock-receiving sync queues.
- **`flutter_secure_storage` (`^10.3.1`)**: Encrypted platform storage for persisting JWT session credentials.
- **`google_fonts` (`^8.1.0`)**: Loads Plus Jakarta Sans and Poppins typography cleanly across web and native targets.
- **`fl_chart` (`^0.70.0`)**: Renders interactive bar charts for semantic analytics query results.
- **`flutter_animate` (`^4.5.2`)**: Declarative entrance and hover transitions across dashboards and cards.
- **`path_provider` (`^2.1.4`) & `open_filex` (`^4.5.0`)**: Resolves device directories and opens exported PDF/HTML/CSV files on desktop and mobile.
- **`cupertino_icons` (`^1.0.8`)**: Standard iOS icon set required by Flutter Cupertino widgets.

### Backend (`backend/package.json`)
- **`express` (`^5.2.1`) & `cors` (`^2.8.6`) & `body-parser` (`^2.2.2`)**: HTTP routing, CORS handling, JSON body parsing, and static `build/web` hosting.
- **`pg` (`^8.21.0`)**: Direct PostgreSQL connection pooling (separate primary and read-only insights pools).
- **`jsonwebtoken` (`^9.0.3`) & `bcrypt` (`^6.0.0`)**: Stateless JWT authentication and salted password hashing.
- **`helmet` (`^8.0.0`) & `express-rate-limit` (`^8.5.2`)**: HTTP security headers and brute-force rate limiting on auth routes.
- **`@xenova/transformers` (`^2.17.2`)**: Runs `Xenova/all-MiniLM-L6-v2` locally in Node.js for semantic template matching without external API calls.
- **`puppeteer` (`^25.4.0`)**: Renders HTML tax invoices to downloadable PDFs (and powers [`docs/generate_screenshots.mjs`](docs/generate_screenshots.mjs)).
- **`nodemailer` (`^6.9.14`)**: Sends transactional verification emails via Brevo SMTP when configured.
- **`dotenv` (`^16.4.5`)**: Loads local `backend/.env` configuration in development.

---

## Project Structure

```text
erp-inventory/
├── .github/
│   ├── ISSUE_TEMPLATE/             # Bug report & feature request templates
│   ├── workflows/
│   │   ├── ci.yml                  # Cross-OS/Node CI, lint, coverage & npm audit
│   │   ├── deploy.yml              # GitHub Pages build & gh-pages deployment
│   │   └── release.yml             # Tag-triggered v*.*.* release bundle + checksums
│   ├── dependabot.yml              # Weekly npm, pub, and GitHub Actions updates
│   └── pull_request_template.md    # PR verification checklist
├── assets/images/app_icon.png      # IM brand icon
├── backend/
│   ├── .env.example                # Documented environment variables template
│   ├── eslint.config.mjs           # ESLint flat config for src/ and test/
│   ├── package.json                # Node >=20 API scripts & pinned ranges
│   ├── server.js                   # Express bootstrap & DB schema initialization
│   ├── src/
│   │   ├── app.js                  # Express middleware, API routes & static host
│   │   ├── shared/                 # Config, PG pools/migrations, auth/SQL middleware, errors
│   │   └── modules/                # Feature modules (ai, analytics, auth, customers, inventory, invoices, pos, store, suppliers)
│   └── test/                       # Jest unit tests (14/14 passing, 74.83% line coverage)
├── docs/
│   ├── generate_screenshots.mjs    # Reproducible Puppeteer UI screenshot generator
│   └── screenshots/                # Verified PNG screenshots from build/web
├── lib/
│   ├── main.dart                   # App bootstrap, Material 3 themes & session router
│   ├── core/                       # AppConfig, DemoStore, theme tokens, CSV/barcode/export utils
│   ├── shared/widgets/             # Collapsible SaaS shell, Cmd/Ctrl+K palette & notifications
│   └── features/                   # Feature UIs & services (ai, analytics, auth, customers, dashboard, inventory, invoices, pos, store, suppliers)
├── test/                           # Flutter unit tests (17/17 passing, 46.86% line coverage)
├── web/                            # Web entry HTML, PWA manifest & icons
├── analysis_options.yaml           # Dart analyzer lint configuration
├── CHANGELOG.md                    # Keep a Changelog release history
├── CONTRIBUTING.md                 # Local setup, coding & Conventional Commit guidelines
├── LICENSE                         # MIT License
├── pubspec.yaml                    # Flutter dependencies & assets
└── SECURITY.md                     # Private vulnerability disclosure policy
```

---

## Verification & Coverage

| Suite | Command | Result | Coverage |
| :--- | :--- | :--- | :--- |
| **Backend Lint** | `cd backend && npm run lint` | 0 errors, 0 warnings | — |
| **Backend Unit Tests** | `cd backend && npm run test:coverage` | 5 suites, 14/14 passed | `74.83%` lines (`72.83%` stmts) |
| **Flutter Static Analysis** | `dart analyze --fatal-warnings` | 0 errors/warnings | — |
| **Flutter Unit Tests** | `flutter test --coverage` | 17/17 passed | `46.86%` tested lines (`261/557`) |

---

## Roadmap

- [ ] Expand supertest HTTP integration coverage with mocked PostgreSQL pools across all `/api/*` routes.
- [ ] Add multi-warehouse branch transfers and stock-count reconciliation sessions.
- [ ] Support barcode thermal printer ESC/POS raw output alongside browser print/SVG labels.

---

## Contributing & License

- Contributions are welcome! Please read [`CONTRIBUTING.md`](CONTRIBUTING.md) and [`SECURITY.md`](SECURITY.md) before opening a pull request.
- Distributed under the **MIT License** — see [`LICENSE`](LICENSE).
