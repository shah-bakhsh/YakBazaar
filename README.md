# YakBazaar Business

**An early-access Flutter + Dart business app for local merchants.** Built with the official YakBazaar green/orange identity, Supabase Authentication, PostgreSQL, row-level security, and transactional sales.

> **Status:** First implementation / starter release, **not production certified**. Real end-to-end testing, app signing, backup/recovery, accounting reconciliation, and business-user pilots are required before public release. An optional Gemini/OpenAI model-backed Dart gateway is implemented but not deployed; Smart Insights remains rule-based.

## Included screens

- Official-logo landing, email sign-in/sign-up, and public marketplace browsing for guests (email confirmation supported)
- One-shop onboarding (name, city, contact number)
- Dashboard with today's sales, product count, low-stock alerts, credit balance, latest sales
- Product search, add/edit, category, SKU, selling price, cost, on-hand stock, low-stock threshold, archive
- Sales with multi-product cart, discount, cash/credit payments, stock reduction, sale history, item receipts
- Customers with credit ledger and recording payments
- Reports with sales totals, cash totals, stock-cost value, top-selling products
- Explainable inventory alerts (not fake AI)
- Publish products into a separate public discovery catalogue; browse published listings
- Shop settings, sign-out, loading/empty/error states, adaptive mobile bottom tabs and desktop navigation rail

## 1 — Prepare Ubuntu

Required: Flutter 3.50+ / Dart 3.14+, Android Studio/SDK for Android, and Supabase project.

The repository stores all application code and database SQL. Run this once to generate standard Flutter Android/Linux/Web platform runners locally:

```bash
git clone --branch feat/flutter-business-starter https://github.com/shah-bakhsh/YakBazaar.git
cd YakBazaar
bash tool/bootstrap.sh
```

`flutter create .` generates standard platform directories; it does not delete existing `lib/` source files. Verify the diff before committing generated native files. If you already have a Flutter project initialized from this repository, skip bootstrap.

## 2 — Dedicated YakBazaar Supabase is configured

The standalone **yakbazaar** Supabase project in Mumbai is active. Its initial database schema and a marketplace read-policy fix have already been applied. **Do not rerun the initial migration in this existing project.** SQL for future environment setup is in `supabase/migrations/`.

- Project dashboard: https://supabase.com/dashboard/project/rixlmcnthqveeoccmfry
- API URL: `https://rixlmcnthqveeoccmfry.supabase.co`
- All seven tables use row-level security, with customer and accounting records private to shop owners.
- Public visitors can read only published marketplace listings.
- Anonymous API roles have **no SELECT/INSERT grants** on private business tables and **no INSERT grant** on public listings. The sales RPC is not executable by anonymous visitors.
- The Flutter client uses the project's public **publishable** API key by default, never a secret/service-role key.
- Supabase Email/Password sign-in is included in the app. Check **Authentication → Providers → Email** and the project's email confirmation and delivery settings in Supabase Dashboard. Those provider settings are not changed by the repository.

**Run without editing any keys:**

```bash
flutter pub get
flutter run -d linux
# Or use: flutter run -d YOUR_ANDROID_DEVICE_ID
```

For a different Supabase project, override the defaults:

```bash
flutter run -d linux \
  --dart-define=SUPABASE_URL=https://YOUR_OTHER_PROJECT.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_OTHER_KEY
```

GitHub Actions runs analysis, tests, a public Supabase API smoke test, and an Android debug build. Passing runs upload an `yakbazaar-android-debug` APK artifact. This is **not** a signed Play Store build or proof of tested authentication/sales flows.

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
flutter build apk --debug
```

Verify in Supabase Table Editor that changes are actually persisted and RLS prevents one shop owner from reading or changing another owner's products, sales, and credit ledger. Run security advisors after deploying the schema.

## Business rules and known limitations

- The first release supports **one shop per account**. Its `businesses.owner_id` is unique.
- `record_sale` takes product IDs and quantities; selling price is read from the database, not trusted from the mobile client.
- Sales, sale items, stock deduction, and credit charges commit atomically. Selling more than available stock raises an error and rolls back the entire sale.
- Reports are limited to **the latest 300 sales** and customer credit display to **the latest 400 credit entries**. This is an early-access limitation: implement paginated or server-side aggregate reporting for larger businesses.
- Inventory editing directly sets stock; a production inventory system should add audit trails and reconciliation events.
- Marketplace supports **public product discovery and authenticated pickup reservation requests**, but not online payments, delivery or instant purchases. Published listings are a snapshot, refreshed on re-publish, and can be unpublished by archiving the product.
- Smart Insights remain rule-based; the separate model-backed Dart gateway exists as an opt-in feature but needs server-only credentials and live validation. OCR, voice assistant, and forecasting services are not connected.
- No offline write queue, payment gateway, invoice PDF generator, push notifications, production backups, support tooling, or Play Store release is included.
- Never store sensitive customer IDs/CNICs or payment details unless truly necessary, with lawful collection, proper authorization, and data retention controls.


## Gemini free-tier integration and cloud deployment (development)

The Dart AI backend now supports **Gemini 3.1 Flash-Lite** through a
server-only `GEMINI_API_KEY`. To run it locally:
`bash tool/run_ai_server.sh` prompts privately for the key.
OpenAI remains optional with `AI_PROVIDER=openai`.

For Railway or Azure Container Apps, follow
[the dedicated deployment guide](docs/deployment/gemini-railway-azure.md).
The Dockerfile is built and smoke-tested in CI. Hosted deployment is **not
complete** until a connected cloud account, private Gemini API key, HTTPS URL
and authorized merchant request are verified.

**Privacy:** Free-tier Gemini may use submitted content to improve Google's
products. YakBazaar filters customer personal details before model requests,
but shop revenue totals can still be commercially sensitive; evaluate the
provider terms before processing real customer/business data.

## Yak Assistant — Genuine LLM integration (v0.4, local/opt-in)

A **separate Dart-only HTTP gateway** now connects merchant AI requests to the
OpenAI Responses API with one authorized **read-only** tool,
`get_shop_metrics`. It verifies the user's Supabase session and shop
ownership before accessing aggregates. AI provider secrets remain in a
separate server environment, never in the Flutter client.

- **More → Yak Assistant · AI model:** model-backed chat UI.
- **More → Yak Assistant:** existing rule-based Smart Insights, works without
  model credentials.
- **Developer setup:** [server/README.md](server/README.md).
- **One-command launcher:** `bash tool/run_ai_server.sh` (prompts privately
  for a server-only AI provider key).
- **Default local address:** `http://127.0.0.1:8088`. This works in Chrome
  on the same Ubuntu laptop after starting the backend. For Android emulator,
  override the Flutter server URL to `http://10.0.2.2:8088`.
- **Tests:** fake-HTTP tool-call tests, auth failure checks, PII filtering,
  tool allowlist, rate limits, Flutter client tests and a local server smoke check.

This new model-backed service **is not deployed**, and live provider
requests cannot be verified until a separately billed provider key is
configured on the Dart server. The app will show an explicit server error
rather than pretending that rule-based output came from a language model.

## Yak Assistant — Smart Insights Preview (v0.3)

**More → Yak Assistant** lets an authenticated shop owner ask a limited set of questions and see answers grounded in **the shop's actual Supabase records**:

- **Today's revenue and sale count** (day boundary: Asia/Karachi).
- **Sales in the rolling last seven days.**
- **Best-selling products** over that seven-day window (units sold).
- **Low-stock and restock checks** using available stock = physical stock minus confirmed pickup holds.
- **Net outstanding customer credit** across the full ledger (no customer names or phone numbers returned).
- **Pending pickup reservations** and a read-only business overview.

These are **deterministic, rule-based analyses**, not generative AI. The interface displays this limitation. Unsupported questions get guidance rather than invented answers. The assistant cannot modify stock, create sales, or update credit. Conversation turns are kept only in widget memory and are cleared on refresh.

The backend is the `assistant_shop_metrics(uuid)` **SECURITY INVOKER** PostgreSQL function. It validates `auth.uid()` and business ownership, inherits the caller's RLS, and returns aggregated metrics without customer PII. Only authenticated clients may execute it.

The migration `supabase/migrations/20261205143000_assistant_metrics.sql` **has been applied** to the dedicated YakBazaar project. **Do not rerun it there.** SQL authentication checks rejected another user and verified summary values against stored sales and credit. Existing shop and sales data were not changed.

### Future real LLM integration (not yet enabled)

For an actual model-backed Yak Assistant, add a **separate hosted Dart backend** that:

1. Accepts a Supabase access token, validates it server-side, identifies the merchant and verifies shop ownership.
2. Runs only approved read-only business tools and passes minimal aggregated data to the model.
3. Keeps AI-provider API keys, rate limits, model budget caps, and audit logs **on the server**, never in Flutter or the public GitHub repository.
4. Requires an explicit user confirmation for all proposed write actions, and executes them via existing secured RPCs — the model never writes arbitrary SQL.
5. Handles prompt injection, unavailable model endpoints, authorization failures and incorrect suggested actions with safe fallbacks.

An AI provider, model and secure hosting have not been connected yet, and no model API costs have been incurred. This preview can be used for the Dart-only exam project while model deployment is evaluated separately.

## Merchant-confirmed pickup reservations (v0.2)

- **Customers:** Open a published listing, sign in or create a free account, select quantity (1–20), request pickup, and track the request under **My reservations**.
- **Merchants:** Open **More → Pickup requests**, confirm/reject pending requests, cancel a confirmed request to release held stock, or mark a pickup complete **only after cash payment and item handover**.
- Confirmation atomically holds stock in the new `products.reserved_stock` counter. The existing POS `record_sale` function excludes reserved units from ordinary sales. Completing a cash pickup atomically creates one sale and sale item and reduces both stock and held quantity; repeated completion is rejected.
- Database migration `supabase/migrations/20261205110000_market_reservations.sql` has already been applied to the dedicated YakBazaar Supabase project. **Do not rerun it there.** The original shop and transactions remain intact.
- Reservation table has RLS. Customers can view their own requests; merchants can see requests for their business. Client users cannot directly change reservation rows. Database RPCs enforce permission checks and legal state transitions.
- Pickup reservations are **not paid online**. No automatic expiration or delivery workflow exists yet. The customer requests pickup; merchants must explicitly confirm.
- The schema uses a single-SKU reservation. Multiple products per reservation and full customer profile/contact verification are outside this milestone.
- There is no claim of a full real-two-account end-to-end test until the customer and merchant flows are run on actual devices/accounts.

## Official branding and HCI

- **Yak Green:** `#0B5D47` primary; **Yak Orange:** `#FF7A00` secondary; **Baloch Red:** `#8B1E2D` cultural accent; **Sandy Beige:** `#F5E9D9`; **Cloud White:** `#FFFFFF`.
- Official original YakBazaar logo asset recovered from the competition presentation: `assets/branding/yakbazaar_official.webp`. Do not redraw the mark. This asset has its original light background, so it is not described as a transparent icon.
- Tagline: **Every Shop Digital. Every Customer Connected.**
- Material 3 with visible input labels, readable text, clear feedback, safe archive confirmation, and ≥48px primary buttons.
- Merchants use mobile bottom navigation or a desktop navigation rail. Public visitors can browse *published listings* without registering; protected business data still requires an authorized account.
- Multi-role staff management, a hosted and verified model-backed service, automatic notifications, reservation expiry, and formal accessibility testing remain release gates; do not describe them as working yet.
- Upgrade plan: `docs/superpowers/plans/2026-12-04-yakbazaar-hci-upgrade.md`.

## Roadmap

- v0.2: customer-order requests, publish/unpublish controls, invoice PDF, searchable sales, returns/refunds and audit logs
- v0.3: role-based staff permissions, multi-shop operations, offline sync, subscription and billing model
- v0.4: secure Dart-based LLM assistant using tool calls with human confirmation, evaluated on synthetic shop data
- v1.0: production verification, penetration testing, analytics, billing, privacy/legal review, Play Store publication
