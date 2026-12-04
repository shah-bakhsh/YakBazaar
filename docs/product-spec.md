# YakBazaar Business — product specification

## Audience
A small shop owner managing a single retail store and needing products, sales, customer credit and daily visibility on an Android phone.

## Core promise
Save time recording stock and sales; reduce forgotten credit balances; quickly find low-stock products; browse opt-in public product listings.

## Visual design
Warm ivory app canvas, deep-ink typographic hierarchy, orange/red identity, soft rounded white cards, restrained Material 3 components, strong empty states, large tap targets and responsive width for Android, Linux and web.

## User flow
Landing → Create account / Sign in → Email verification (if enabled) → Create shop → Dashboard → Products / Sales / Customers / More. Product overflow action → Publish to Market. More → Reports, Smart Insights, Market and Shop Settings.

## Data model
`businesses` owns `products`, `customers`, `sales`, `credit_entries`, and marketplace listings. `sales` owns `sale_items`. RLS policies limit private data to the business owner. Public marketplace listings are stored separately to avoid publishing product costs and inventory.

## Invariants
- Users cannot access another account's business rows.
- Product stock may not go below zero.
- A credit sale requires a customer from the same business.
- A sale and inventory reduction happen atomically.
- Price and quantity must be validated server-side.
- Public reads expose only explicitly published marketplace listings.

## Delivery boundary
A functional early-access business operations app with clearly labeled non-integrated future AI and customer-checkout features; no claim of complete commercial readiness.
