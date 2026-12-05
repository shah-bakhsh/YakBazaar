# Yak Assistant v0.4 — Model-backed read-only analytics

**Problem.** Yak Assistant v0.3 explains a small set of real metrics using hard-coded question matching. Shop owners want more flexible questions in plain English while keeping their business data private.

**Selected approach.** Keep the v0.3 rule-based mode. Add an **optional** second mode backed by a standalone **Dart** HTTP service. The service verifies the merchant's Supabase access token, fetches owner-authorized summary metrics with that token through `assistant_shop_metrics`, and uses OpenAI's Responses API to perform a single allowlisted **get_shop_metrics** function call. It returns the model's sourced explanation. The service never holds a Supabase secret key, never executes arbitrary SQL, and offers no write tools.

**Why not a Flutter-direct model API?** It would leak the provider key. **Why not a Supabase Edge Function?** Its primary runtime is TypeScript/Deno, conflicting with the user's Dart-only university assignment. **Why not deploy now?** No provider key or authorized always-on Dart hosting has been supplied. Local demo can be configured using the user's own server-only key.

**Experience.** From More → Yak Assistant, merchant selects *Smart Insights* or *Ask AI (server)*. In AI mode the app calls the server URL; a missing server or key yields a clear error and does not silently fake a model response. The rule-based mode continues to work without any API provider or external model service.

**Data contract.** JSON `POST /v1/assistant/query`: `business_id`, `question`; Authorization: `Bearer <Supabase access token>`. Response: `answer`, `mode:model`, `source:authenticated Supabase shop metrics`. Health: `GET /healthz`.

**Security.** Validate token with Supabase Auth user endpoint; fetch metrics as the caller using the publishable key and token; reject non-owners through the existing RLS + RPC; allow exactly one read-only tool with zero model-supplied parameters; limit request sizes, answer lengths, model tokens, calls and per-user request frequency. No customer names/phones or credit line items sent to the model. No untrusted proxy destinations. Avoid logging tokens, prompts and private metrics. Production deployment requires HTTPS, strict origins, rate limits across instances, spend cap, monitoring and a security audit. 

**Validation.** Fake HTTP transport tests prove rejection of missing tokens, wrong shop, fake write tool, invalid inputs, missing AI configuration and successful bounded tool conversation. CI must analyze/test the Flutter client and run Dart server-side integration tests; web+Android builds must pass. No live model claim without a configured provider key and a successful real request.
