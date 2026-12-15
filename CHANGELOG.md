# Changelog

All notable changes to **IM (Inventory Management)** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-12-15

### Added
- **Interactive Live Demo Sandbox (`DemoStore`)** enabling zero-backend exploration on GitHub Pages (`https://vipin-dev3.github.io/IM/`).
- **Feature-Modular Architecture** organizing backend modules (`backend/src/modules/*`, `backend/src/shared/*`) and Flutter features (`lib/features/*`, `lib/core/*`, `lib/shared/*`).
- **Core Retail ERP Suite**: Executive Command Center, Product Catalog (bulk CSV import/export + printable thermal barcode labels), Stock Receiving with offline Hive queue, Suppliers & Purchase Orders, Billing Desk, Tax Rules & GST invoice archive, Customer Directory & loyalty ledger, and Monthly Tax Summary + Activity Audit Log.
- **Local Semantic Business Insights**: Read-only PostgreSQL query engine powered by `@xenova/transformers` (`Xenova/all-MiniLM-L6-v2`) with SQL safety validation (`validateSQL`) and `5000ms` statement timeout.
- **CI/CD & Maintenance**: Multi-OS/Node CI workflow (`ci.yml`), automated security audits, Dependabot configuration, tag-triggered GitHub Release workflow (`release.yml`), and reproducible screenshot generator (`docs/generate_screenshots.mjs`).

### Fixed
- Resolved Material 3 Light Theme contrast issues on quick-query pills, primary buttons, and `DataTable` column headings (`#475569` / `#2563EB`).
- Populated missing `answer` property in `backend/src/modules/ai/ai.service.js` and removed unused packages (`axios`, `sharp`, `sqlite3`, `dio`, `flutter_riverpod`) plus all `dart analyze` info diagnostics.
- Documented every environment variable in `backend/.env.example`.

[0.1.0]: https://github.com/vipin-dev3/IM/releases/tag/v0.1.0
