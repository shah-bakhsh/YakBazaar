# YakBazaar official-brand HCI upgrade — implementation plan

> For agentic workers: implement one verified milestone at a time, preserving production data and current merchant workflows.

**Goal:** Bring the Flutter app into line with the approved YakBazaar visual identity and HCI principles without damaging inventory/sales workflows.

**Current architecture:** One Flutter/Dart application using Supabase Auth + PostgreSQL with RLS, seven business tables, and a transactional sale RPC. The master spec also proposes a Python FastAPI service; that is a future **independent** milestone, not something to silently bolt onto the exam's Dart-only build.

**Source specification:** User-supplied `MASTER DEVELOPMENT PROMPT — YAKBAZAAR`, December 4, 2026.

## Immediate milestone — official identity and usable navigation

- [ ] Restore the **original** official logo from the prior YakBazaar presentation as a binary asset; don't redraw it.
- [ ] Apply Yak Green `#0B5D47`, Yak Orange `#FF7A00`, Baloch Red `#8B1E2D`, Sandy Beige `#F5E9D9`, White `#FFFFFF` consistently with high-contrast text, Material 3, and ≥48px primary tap targets.
- [ ] Display the brand tagline: **Every Shop Digital. Every Customer Connected.**
- [ ] Make shop-owner navigation adaptive: mobile bottom bar and desktop navigation rail.
- [ ] Let guests browse **only published** marketplace listings, without signing in or accessing private merchant screens.
- [ ] Replace raw database exceptions with helpful retry text; require confirmation before archiving products.
- [ ] Add widget tests for branding/navigation and run GitHub Actions analyze/test/APK build.
- [ ] Verify existing shop, product, sales and customer operations remain intact.

## Subsequent independent milestones (not claimed complete)

- [ ] Recovery flows, shop profile, responsive forms and keyboard access.
- [ ] Transaction-safe stock movements, audit trails, idempotency and integer minor-unit financial calculations.
- [ ] Customer accounts and reservations with merchant approval and concurrent-stock checks.
- [ ] Agent service and backend with real authorized tool calls (only once a secure server deployment is available).
- [ ] Administration, RBAC/staff, notifications and subscription entitlements.
- [ ] Full end-to-end test suite, accessibility audit, monitoring, backup/deployment and pilot verification.

**Release gate:** Do not label the application production-ready until Flutter analyze/test/build pass and multi-user RLS, sale, credit, and reservation workflows pass real end-to-end tests.
