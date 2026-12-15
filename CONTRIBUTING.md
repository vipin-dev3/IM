# Contributing to IM (Inventory Management)

Thank you for contributing to **IM (Inventory Management)**!

## Getting Started

1. Fork and clone the repository:
   ```bash
   git clone https://github.com/vipin-dev3/IM.git
   cd IM
   ```
2. Install dependencies:
   - **Frontend (Flutter 3 / Dart 3.12+):** `flutter pub get`
   - **Backend (Node.js 20+):** `cd backend && npm ci && cp .env.example .env`
3. Enable pre-commit hooks (optional if `pre-commit` is installed):
   ```bash
   pre-commit install
   pre-commit install --hook-type commit-msg
   ```

## Coding & Commit Standards

- **Commits:** Follow [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `docs:`, `test:`, `ci:`, `chore:`, `refactor:`). Keep commits focused and explain *why*, not just *what*.
- **Dart / Flutter:** Zero errors or warnings under `dart analyze --fatal-warnings`. Use `AppColors.*` helpers from `lib/core/theme/app_theme.dart` so both Light and Dark themes remain readable.
- **Node.js Backend:** Keep modules under `backend/src/modules/<feature>/` and pass `npm --prefix backend run lint`.
- **Secrets:** Never commit `.env` files, API keys, passwords, or JWT secrets.

## Running Checks Before Opening a PR

```bash
# Frontend static analysis & tests
dart analyze --fatal-warnings
flutter test --coverage

# Backend lint & tests
cd backend
npm run lint
npm run test:coverage
```
