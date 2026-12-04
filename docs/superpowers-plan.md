# YakBazaar Early Access Implementation Plan

**Goal:** Build a clean Flutter application for one shop per user with working Supabase-backed core business workflows.

**Architecture:** Flutter screens delegate to `BazaarData`, which uses the Supabase Flutter SDK. Private rows use owner-scoped RLS. PostgreSQL `record_sale` records sale, stock deduction and credit charge atomically.

**Tech Stack:** Flutter, Dart 3, Supabase Flutter 2.18.3, PostgreSQL, Supabase Authentication.

**Spec:** `docs/product-spec.md`

## Tasks

- [x] Define brand palette and small reusable UI primitives.
- [x] Define Supabase schema and owner-scoped RLS.
- [x] Define transactional sales RPC.
- [x] Add onboarding, email auth and shop registration screens.
- [x] Add inventory, sales, credit, dashboard and report screens.
- [x] Add public product listing discovery and explainable alerts.
- [x] Add repository setup guide and representative domain unit tests.
- [ ] Run full Flutter analysis, widget tests and Android build on machine with Flutter SDK.
- [ ] Provision dedicated Supabase project (requires owner organization selection).
- [ ] Apply database migrations, verify policies and test complete flows against real backend.
- [ ] Obtain user pilot feedback and validate production requirements.
