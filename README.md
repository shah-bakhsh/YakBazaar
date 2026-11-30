# YakBazaar Business

**An early-access Flutter + Dart business app for local merchants.** Built with an orange-to-red YakBazaar brand, Supabase Authentication, PostgreSQL, row-level security, and transactional sales.

> **Status:** First implementation / starter release, **not production certified**. Real end-to-end testing, app signing, backup/recovery, accounting reconciliation, and business-user pilots are required before public release. No real LLM service is connected; Smart Insights contains explainable rules.

## Included screens

- Welcome/landing and email sign-in/sign-up (email confirmation supported)
- One-shop onboarding (name, city, contact number)
- Dashboard with today's sales, product count, low-stock alerts, credit balance, latest sales
- Product search, add/edit, category, SKU, selling price, cost, on-hand stock, low-stock threshold, archive
- Sales with multi-product cart, discount, cash/credit payments, stock reduction, sale history, item receipts
- Customers with credit ledger and recording payments
- Reports with sales totals, cash totals, stock-cost value, top-selling products
- Explainable inventory alerts (not fake AI)
- Publish products into a separate public discovery catalogue; browse published listings
- Shop settings, sign-out, loading/empty/error states, adaptive scroll layouts

## 1 — Prepare Ubuntu

Required: Flutter 3.50+ / Dart 3.14+, Android Studio/SDK for Android, and Supabase project.

The repository stores all application code and database SQL. Run this once to generate standard Flutter Android/Linux/Web platform runners locally:

```bash
git clone --branch feat/flutter-business-starter https://github.com/shah-bakhsh/YakBazaar.git
cd YakBazaar
bash tool/bootstrap.sh
```

`flutter create .` generates standard platform directories; it does not delete existing `lib/` source files. Verify the diff before committing generated native files. If you already have a Flutter project initialized from this repository, skip bootstrap.

## 2 — Connect a NEW YakBazaar Supabase project

1. Create a dedicated Supabase project in your chosen organization (do **not** reuse your Zentry or CareerOS production databases).
2. In Supabase **SQL Editor**, run `supabase/migrations/001_yakbazaar_initial.sql` **once** on this new project. It creates tables, RLS policies, and the transactional `record_sale` function. For a managed migration workflow use the Supabase CLI to create and apply a named migration instead.
3. In Supabase **Authentication → Providers**, enable Email; configure email confirmation and redirect URLs for your app.
4. Obtain **Project URL** and **publishable key** (never embed a secret/service role key in Flutter).
5. Create an untracked `.env.local` in the repository root:

```text
SUPABASE_URL=https://YOUR_PROJECT.supabase.co
SUPABASE_PUBLISHABLE_KEY=sb_publishable_YOUR_KEY
```

6. Launch the app with these settings:

```bash
flutter pub get
flutter run -d linux --dart-define-from-file=.env.local
flutter devices
flutter run -d YOUR_ANDROID_DEVICE_ID --dart-define-from-file=.env.local
```

The app intentionally shows a setup screen until both fields are supplied.

## 3 — Demonstrate a complete sale

1. Create/sign in to an account and confirm email if enabled.
2. Create a shop, add a product with stock 20 and unit selling price 300.
3. Make a cash sale of 3 units. The server-side RPC writes the sale, receipt item, and reduces inventory to 17 in one database transaction.
4. Add a customer and sell on credit; record partial payment and inspect their ledger.
5. View dashboard totals, low stock alerts, and reports.
6. Use Products → overflow menu → Publish to Market, then More → YakBazaar Market to view the product.

## 4 — Verification

```bash
flutter analyze
flutter test
flutter build apk --debug --dart-define-from-file=.env.local
```

Verify in Supabase Table Editor that changes are actually persisted and RLS prevents one shop owner from reading or changing another owner's products, sales, and credit ledger. Run security advisors after deploying the schema.

## Business rules and known limitations

- The first release supports **one shop per account**. Its `businesses.owner_id` is unique.
- `record_sale` takes product IDs and quantities; selling price is read from the database, not trusted from the mobile client.
- Sales, sale items, stock deduction, and credit charges commit atomically. Selling more than available stock raises an error and rolls back the entire sale.
- Reports are limited to **the latest 300 sales** and customer credit display to **the latest 400 credit entries**. This is an early-access limitation: implement paginated or server-side aggregate reporting for larger businesses.
- Inventory editing directly sets stock; a production inventory system should add audit trails and reconciliation events.
- Marketplace is **public product discovery only**, not online payments, reservations, delivery or live purchasing. Published listings are a snapshot, refreshed on re-publish, and can be unpublished by archiving the product.
- Smart Insights are rule-based low-stock suggestions; no AI model, OCR, voice assistant, or forecasting service has been connected.
- No offline write queue, payment gateway, invoice PDF generator, push notifications, production backups, support tooling, or Play Store release is included.
- Never store sensitive customer IDs/CNICs or payment details unless truly necessary, with lawful collection, proper authorization, and data retention controls.

## Branding

Orange `#F36B37`, red `#D94440`, ink `#1D2433`, ivory `#FFFAF6`. The in-app logo is a scalable `CustomPainter` storefront mark rather than a bitmap asset.

## Roadmap

- v0.2: customer-order requests, publish/unpublish controls, invoice PDF, searchable sales, returns/refunds and audit logs
- v0.3: role-based staff permissions, multi-shop operations, offline sync, subscription and billing model
- v0.4: secure Dart-based LLM assistant using tool calls with human confirmation, evaluated on synthetic shop data
- v1.0: production verification, penetration testing, analytics, billing, privacy/legal review, Play Store publication
