# Gemini Free-Tier Provider and Railway Deployment Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Make the Dart-only Yak Assistant backend support a Gemini API key with Gemini 3.1 Flash-Lite as the preferred cost-conscious model, and prepare verified Railway deployment with an Azure alternative.

**Architecture:** Keep the existing Supabase Auth user verification and owner-scoped RPC. Add a Gemini `generateContent` request that receives **only allowlisted, aggregated metrics**, not arbitrary table rows or customer identifiers. Preserve the separately tested OpenAI Responses function-calling path for existing users. Railway builds the existing non-root Docker image; Azure Container Apps is documented as a fallback.

**Tech Stack:** Dart 3.14, Flutter 3.50, Google Gemini Developer REST API, Supabase, Railway Docker, Azure Container Apps.

**Spec:** User request on 2026-12-05 for a free Gemini API key and Railway/Azure deployment.

## Global Constraints
- Only server environment may contain `GEMINI_API_KEY` or `OPENAI_API_KEY`; never put secrets in GitHub, Flutter, or Docker image.
- Model default `gemini-3.1-flash-lite`; Gemini free tier is limited and may use prompts for product improvement.
- No production claims until actual provider API call with user's own key and hosted HTTPS smoke test.
- Do not mutate customer, stock, sales, reservation or credit data.
- Preserve existing OpenAI provider tests and compatibility.
- Do not deploy to a paid account without verifying ownership, region and billing settings.

## Review Focus
- No credentials: return explicit 503 instead of pretending rule-based output is Gemini.
- Unauthorized/mismatched shop: no Gemini call.
- Raw customer PII or extra fields in metrics: never send to Gemini.
- Unexpected/blocked Gemini API response: safe error; do not expose key or provider response.
- Hosted Flutter web origin must be allowlisted and backend URL HTTPS.

## Tasks
- [ ] Add failing Gemini integration tests for request protocol, PII removal, 403 owner rejection, 429 quota and invalid response.
- [ ] Implement Gemini provider branch while preserving existing OpenAI tests.
- [ ] Update Dart server to select Gemini by default when `GEMINI_API_KEY` is configured and permit explicit `AI_PROVIDER=openai`.
- [ ] Update hidden-key local launcher to prompt for Gemini by default.
- [ ] Add Railway config, official deployment guide, and an Azure Container Apps alternative.
- [ ] Update runbook, Flutter integration instructions, and any model-provider status labels.
- [ ] GitHub Actions: `flutter analyze`, `dart analyze server`, `flutter test`, local server health, Docker build/health, web build and Android build.
- [ ] Confirm hosting connection. If unavailable, leave draft with explicit user-authorization blocker and no invented URL.

## Release Gates
- Gemini fake transport tests and security tests green.
- Latest CI run green; build must be for exact branch head.
- Real Gemini provider test not claimed until key provided server-side.
- Actual Railway/Azure deployment not claimed until URL and live health response verified.
