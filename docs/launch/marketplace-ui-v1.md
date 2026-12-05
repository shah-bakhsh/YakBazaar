# YakBazaar — Marketplace & Merchant Experience Release Checklist

This change **updates the existing YakBazaar Flutter/Dart repository**, not an
unrelated app-builder project. It builds on the live Supabase marketplace and
Azure-hosted Yak Assistant, preserving existing shop, POS, credit, and pickup
reservation workflows.

## What's in the feature branch

- Responsive welcome / discovery landing screen using the **existing official
  YakBazaar logo**, rather than fabricated identity.
- Public marketplace with real Supabase `market_listings` data: product cards,
  real upload photos, city/shop identity, prices, category filtering, search,
  and merchant descriptions.
- Shopper accounts with **no forced shop creation**. Customers can open a
  marketplace view and view their reservation history.
- Shop creation, product editor and inventory editor; product photos upload
  from Android and web browser through Supabase Storage.
- Product photo validation: max **4 MB**, JPEG/PNG/WebP signatures checked,
  owner-scoped storage path and INSERT/SELECT/DELETE RLS policies.
- Merchant edits refresh their already published listing image, name, price,
  category and description. Publishing requires explicit merchant action;
  there are no invented merchants or fictitious public orders.
- On product pages the pickup action is visible without excessive scrolling.
  Reservations still require owner confirmation; no online payments.

## Current real data

On 2026-12-05 the connected **dedicated YakBazaar** Supabase project reported:
**1 existing business, 2 products and 2 published listings**.

Do not seed fictional shops/brands/images into the public marketplace and
present them as live merchant offerings. If a merchant has not yet uploaded a
product photo, the UI honestly shows **Photo coming soon**. The public
database only displays items a real merchant has published.

## Database migration

The additive migration was applied to the live YakBazaar Supabase project:
`supabase/migrations/20261205190000_product_images_marketplace_ui.sql`.

Verified afterward:
- `products.image_url` exists.
- `market_listings.image_url` exists.
- Public `yakbazaar-product-images` bucket exists, limited to 4 MB.
- Three merchant-owner-scoped Storage object RLS policies exist.
- Preexisting 1 shop, 2 products and 2 published listings were preserved.

Other Supabase projects (Diwanjah, Tibnex, etc.) are **not touched**.

Before syncing to any additional Supabase project, inspect its schema and
migration history. **Do not blindly re-run a create-policy migration** on a
database that has already applied it.

## Run the integrated Flutter project on Ubuntu

```bash
cd ~/AppDevelopment/FlutterApps/YakBazaar
git fetch origin --prune
git switch --track origin/feat/marketplace-ui-launch
# Or, if the branch already exists: git switch feat/marketplace-ui-launch
git pull --ff-only origin feat/marketplace-ui-launch
flutter pub get
flutter analyze
flutter test
flutter run -d chrome --web-port=8080 \
  --dart-define=YAK_AI_SERVER_URL=https://yakbazaar-ai-dev.delightfulbeach-ffc70ed3.malaysiawest.azurecontainerapps.io
```

If Git complains about working-tree changes, commit or stash them **before**
changing branches. The new feature branch contains all previous stacked
merchant reservations, AI assistant, Gemini and Azure changes; no PR merge
into `main` is necessary to test the branch.

## Manual acceptance checks

1. Guest: open the landing page, browse products, search, filter categories,
   view details, and verify all data comes from published records.
2. Customer: create/sign in to an account without creating a shop; request a
   reservation; verify shop can confirm and customer can see updates.
3. Merchant: create a shop; add a product with real photo and description;
   ensure it appears in private inventory but **not** in the public market
   before publishing.
4. Merchant: publish the product, then check customer marketplace photo,
   category, price and shop city match the merchant's record.
5. Merchant: edit a listed item; verify the published listing synchronizes;
   archive it and verify it disappears from public discovery.
6. Merchant: perform a real test sale, inventory decrement and credit payment
   under the correct owner account; test access with an unrelated account to
   verify RLS denial.
7. Device tests: narrow Android, browser, slow network, missing product
   image, broken public image, unauthenticated account, and offline recovery.
8. AI: verify actual Azure `/healthz`, then make an authenticated query
   as the shop owner. Never expose `GEMINI_API_KEY` in Flutter.

## Remaining launch gates (not represented as finished)

- Finish web/Android CI and hands-on customer/merchant testing.
- Audit public data accuracy, stock/reservation race conditions and account
  security. The existing Supabase security advisor reports that leaked
  password protection is disabled, and intentionally authenticated
  SECURITY DEFINER reservation RPCs need careful ongoing review.
- Account deletion and official terms/privacy policy, contact/support and
  content moderation must be prepared before public app-store launch.
- Product photography has to be supplied by actual shop owners; there are
  **no fabricated photo listings**.
- If launching an iOS app, create and test iOS native files/permissions
  separately. The repository CI currently validates Flutter web and Android,
  not Apple App Store submissions.
- Set up CI/CD deployment targets, app monitoring, error reporting, backup
  and recovery, rate limits, expenses/credits and legal requirements.

**Never call this release production-ready solely because CI passes.**
