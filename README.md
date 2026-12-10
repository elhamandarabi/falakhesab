# Falak Hesab

Online double-entry accounting for small businesses and travel agencies, in English, Dari, Pashto and Turkish.
Live at [falakhesab.com](https://falakhesab.com) · demo with sample data: [falakhesab.com/?demo](https://falakhesab.com/?demo)

Graduation project – SWE497 Software Engineering Graduation Project, Altınbaş University (2026–2027).
Student: Elhamuddin Andarabi · Instructor: Dr. F. Kuzey Edes Huyal

- **Final report:** [docs/report/](docs/report/)
- **Design diagrams (Figures 3.1–3.3):** [docs/design/](docs/design/)
- **Screenshots (Figures 4.1–4.11, demo data only):** [docs/screenshots/](docs/screenshots/)

![Summary page](docs/screenshots/01-summary.png)

## Features
- Sales, purchases, bank and cash, payroll, inventory, fixed assets, journal entries
- Reports: balance sheet, profit and loss, trial balance, general ledger, cash flow, aged receivables/payables, statements
- Travel: tickets with profit per ticket, refunds, sub-agent and airline balances, Travel overview, cargo with per-kg pricing
- Team members with roles (administrator, limited user, view only), live updates
- Four languages (Dari and Pashto right-to-left), multiple currencies
- Two-step login, change history, recycle bin, lock date, attachments, JSON backup
- Free, Basic and Pro plans with a 30-day trial; help assistant

## Stack
- Browser app: plain JavaScript (`js/`), page and styles in `shell.html`, translations in `i18n/dict.txt`
- Database, sign-in, files: Supabase (PostgreSQL with Row Level Security), setup in `database/`
- Help assistant: Supabase Edge Function (`chatbot/`, `supabase/functions/falak-chat/`)
- Hosting: Netlify (static files)

## Project structure
```
js/          15 source files (core, accounting engine, UI, views, router, translations)
i18n/        dict.txt – English | Dari | Pashto | Turkish
database/    supabase-setup.sql and migration steps 3–13, each with an undo file
chatbot/     help assistant Edge Function and knowledge base
tests/       Playwright browser tests and database tests (tests/db)
tools/       prerender, backup and import helpers
docs/        report, design diagrams, design decisions, screenshots, weekly progress
config/      config.example.js (placeholders only)
```

## Build
1. Copy `config/config.example.js` to `site/config.js` and fill in your Supabase URL and anon (public) key, or leave them empty for demo mode.
2. Run `bash build.sh`. The website is written to `site/`.
3. Upload the `site/` folder to Netlify.

Never commit real keys. The service-role key and the Anthropic key are kept only as Supabase secrets.

## Database
Run `database/supabase-setup.sql` once in the Supabase SQL Editor (safe to run again). Single steps and their undo files are in `database/`.
In production: steps 3–10, 12 (SEC-1 fix) and 13 (SEC-2 fix). `step11-bank-payments.sql` (bank-transfer billing) is built but intentionally not switched on.

## Tests
Run from the project root after `bash build.sh` (see `PACKAGE-NOTES.txt`):
```
node tests/test-travel2.js
```
Database tests (local PostgreSQL 16 with a Supabase stand-in) are in `tests/db/`.
Results on 6 December 2026: 257 of 258 browser checks pass (the open item is realised exchange gain/loss); database security suites: SEC-1 30/30, SEC-2 15/15, isolation suite 123 passed, 7 open findings.

## Known limitations
Realised exchange gain/loss is not posted yet; limited users can read (not edit) other tabs; no e-Fatura/e-Arşiv, card payments or native mobile app. See Chapter 6 of the report.
