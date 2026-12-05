# Yak Assistant — Safe Merchant Analytics Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Add a useful read-only merchant assistant that answers a small set of questions using exact authorized shop metrics rather than fabricated figures.

**Architecture:** A SECURITY INVOKER PostgreSQL RPC computes metrics from owner-scoped tables, protected by the existing Supabase RLS rules. Flutter/Dart parses user questions into an explicit allowlist of analytics intents; results are deterministic and marked *Smart Insights Preview*, not falsely described as model-generated. The future generative AI service is a separate, server-only milestone with verified Supabase JWT, tools allowlist, and API secrets outside Flutter.

**Tech Stack:** Flutter/Dart, Supabase Flutter, PostgreSQL 17, GitHub Actions.

**Spec:** YakBazaar master development prompt, AI Assistant and business analytics areas.

## Global Constraints
- Keep the university application Dart-only and avoid storing AI secrets in Flutter.
- Never provide third-party services access to customer names, phone numbers or credit-transaction detail by default.
- Scope ALL metrics to the logged-in shop's `business_id` with server-authorized owner checks.
- Read-only: never alter stock, record sales, or send customer messages through the assistant.
- Preserve existing shop and reservation data, don't migrate unrelated projects.
- Don't present programmed question routing as a trained LLM.

## Review Focus
- Unauthenticated callers / other shop IDs must be rejected.
- Reservation holds must be reflected in available stock calculations.
- Today means Asia/Karachi local day, and last seven days means rolling seven days.
- Empty data should be explained, not replaced by invented example values.
- Backend failures should show retry, not raw database exceptions.
- Merchant questions outside the supported allowlist should respond with useful supported prompts.

## Tasks
- [ ] TDD: add tests for revenue, low stock, top sellers, customer credit, pickup count and unknown questions.
- [ ] Implement a pure Dart analytics question router and readable answers.
- [ ] Add a new read-only RLS-authorized `assistant_shop_metrics(business uuid)` RPC and verify it with rollback-safe SQL tests against other-shop/no-auth callers.
- [ ] Add `BazaarData.assistantMetrics` repository method.
- [ ] Implement attractive responsive assistant screen with question chips, loaded-at indicator, safe user input, error and refresh states.
- [ ] Connect the screen from **More → Yak Assistant** and optionally dashboard.
- [ ] Document honesty/limitations and future hosted LLM architecture. No provider key or service-role key in the client.
- [ ] Run Flutter analyze, unit tests, web build and APK build in PR CI; keep draft until real merchant acceptance test.

## Release Gates
- Database authorization checks pass and Supabase linter reviewed.
- Flutter CI passes on latest commit (not just previous runs).
- Real merchant session tests the queries against Supabase totals.
- Any future model-backed mode requires explicit configured backend and tested guardrails.
