# Merchant-confirmed pickup reservations — implementation plan

> **For agentic workers:** Use superpowers:executing-plans or superpowers:subagent-driven-development and test every checkpoint.

**Goal:** Permit registered customers to request pickup reservations for published products, and permit the shop owner to confirm/reject/cancel/fulfill them without overselling.

**Architecture:** Retain the existing Flutter+Dart+Supabase stack and 7 working business tables. Add an RLS-protected `reservations` table plus an integer `reserved_stock` column on products. All reservation changes run as authorization-checked transactional PostgreSQL functions; ordinary sales must respect reserved stock. UI is split into customer request/history and merchant order-management screens. No Python server, payment gateway, fake inventory, or automatic background scheduler is introduced.

**Spec:** YakBazaar master development prompt sections 12–13, 22–23, 26–27.

## Tasks
- [ ] Add pure Dart status labeling/action rules and Flutter unit tests; see tests fail before implementation.
- [ ] Create additive SQL migration: reservation records, RLS select policies, restricted RPC permissions, stock consistency constraints.
- [ ] Implement `request_reservation(listing, quantity)` for signed-in customers with published listing validation and server-validated price snapshot.
- [ ] Implement `change_reservation(reservation, action)` for merchant and customer with row locking and valid state transitions.
- [ ] Confirmed reservations reserve inventory without selling it. Existing `record_sale` must reject units reserved for pickup.
- [ ] `fulfill` means the merchant explicitly confirms pickup **and cash payment received**; creates sale and line item and releases reservation counter atomically.
- [ ] Add repository wrappers and two Flutter screens: customer requests/history and merchant management; add marketplace call-to-action.
- [ ] Run migration on dedicated `yakbazaar` project only; use rollback-only SQL test for existing inventory and verify RLS.
- [ ] Run Flutter analyze, tests, web release and Android build in CI; open PR and leave draft until real two-account test.
- [ ] No customer private credit details exposed. No customer can approve a reservation.

## Gating
- Never claim electronic payment processed; pickup is cash only.
- Never drop or rewrite existing merchant transactions.
- Never claim expiration automatic until job configured.
- All backend actions must prove owner/customer authorization on server; do not grant direct INSERT/UPDATE/DELETE on reservations.
- Rollback test must leave live customer, product, sale and reservation counts unchanged.
