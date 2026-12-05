# Yak Assistant v0.4 Dart LLM Gateway Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build the first secure, genuine model-backed Yak Assistant without leaking secrets or enabling money-changing actions.

**Architecture:** Standalone Dart `dart:io` HTTP server with dependency-injected HTTP transport, Supabase Auth verification and caller-scoped read-only metrics, OpenAI Responses function-calling, and optional Flutter client mode. No server code runs in the Flutter browser; no service-role key ever used.

**Tech Stack:** Dart >=3.10, Flutter, Supabase Auth/PostgREST, OpenAI Responses REST, package:http 1.6 for cross-platform Flutter, GitHub Actions.

**Spec:** `docs/superpowers/specs/2026-12-05-yak-assistant-llm.md`.

## Global Constraints
- University practical project remains Flutter and Dart only.
- Server-only `OPENAI_API_KEY` required; never put it into `lib/`, asset files, build args or git.
- Only exact authorized Supabase shop aggregates can reach model.
- No write-capable functions, no arbitrary table names, user IDs, business IDs or SQL from model arguments.
- Model requests use `store:false`, bounded output and context, and only a named allowlisted read tool.
- Preserve live Supabase schema and existing merchant data.
- Do not claim production deployment without a key, hostname and live verification.

## Review Focus
- Missing/expired access token must reject before any provider call.
- Authenticated user querying a different shop must not get model output or metrics.
- Tool injection attempting to run a different function must fail.
- Model-generated response must never be accepted as authorization for a financial write.
- Browser origin, request size, timeouts and provider outages yield bounded errors.

## Tasks
- [ ] Add `test/ai_gateway_test.dart` with failing tests: owner-only metrics, no write tools, max input, rate limit and honest responses.
- [ ] Implement `server/lib/ai_gateway.dart` pure Dart auth/metrics/model tool loop with fake-transport injection. Verify unit tests.
- [ ] Implement `server/bin/server.dart` localhost HTTP endpoint, origin restrictions and bounded input.
- [ ] Add Flutter `lib/src/ai_model_client.dart` and optional AI mode on `lib/src/assistant_screen.dart`; add UI tests.
- [ ] Add `server/README.md`, `server/.env.example` (no real key), Flutter setup and CI instructions.
- [ ] Run fresh analyze/test/web/Android build and verify the server protocol using mocked integration tests.
- [ ] Create a draft PR into `feat/yak-assistant`, and do not merge until real provider request, finance security and merchant smoke tests are complete.

## Release Gates
- All Flutter tests, analyzer, web and Android CI succeed.
- Missing credentials is an explicit disabled state.
- No SQL/schema changes or money-changing operations.
- Real model and paid billing integration not claimed without live verification.
