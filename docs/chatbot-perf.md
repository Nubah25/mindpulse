# Companion chatbot — Bangla understanding and reply speed

Measured with `apps/api/scripts/chat-bench.ts` (30 messages from `apps/api/test/fixtures/chat-eval.json`:
10 English, 10 Bangla script, 10 Banglish/mixed) against the **deployed** API, from Bangladesh, over SSE exactly as
the web app does. Every message also writes one `chat_timing` log line (no message text) with server-side marks.

## Diagnosis

### Bug A — Bangla understanding

| # | Suspected cause | Found? | Where |
|---|---|---|---|
| a | Unicode normalisation / invisible characters | **Partly.** Text sent to Gemini is not NFC-normalised. The crisis matcher's `normalizeText` turns ZWJ/ZWNJ (Unicode `Cf`) into a **space**, splitting conjunct words such as র‍্যাব into two tokens. | `apps/api/src/lib/crisis.ts:18`; `apps/api/src/routes/chat.ts` (`content` used raw) |
| b | ASCII-only `\b`/`\w` in keyword matching | **No.** Matching already uses `\p{L}\p{M}\p{N}` and space boundaries. | `apps/api/src/lib/crisis.ts:18,35` |
| c | Encoding along the pipeline | **Minor.** SSE `Content-Type` had no `charset`. The web client already decodes with `TextDecoderStream` (stateful, safe at byte splits). The mobile app uses the JSON endpoint, so no SSE chunk splitting there. | `apps/api/src/routes/chat.ts` `startSse`; `apps/web/src/api/client.ts:104` |
| d | Prompt and context push toward English | **Yes.** All instructions and private notes are English and sit in the system prompt; the only language cue is one English sentence; remembered facts are English. | `apps/api/src/lib/companion.ts` |
| e | Banglish not treated as Bangla | **Partly.** The analysis call labels `banglish`, but nothing local does: if analysis fails or times out, the reply has no language cue at all. | `apps/api/src/routes/chat.ts` `analyse()` |
| f | Token budget | **No.** `maxOutputTokens` is 2048 (raised earlier); history is by messages (30). | `apps/api/src/lib/llm.ts` |
| g | Classifier prompt English-only | **Yes.** No examples at all, in any language; Bangla and Banglish crisis phrasing relies on the model generalising. | `apps/api/src/lib/llm.ts` `CLASSIFIER_PROMPT`, `ANALYSIS_PROMPT` |
| — | Keyword list coverage | **Yes (safety).** 9 Bangla-script phrases, **no Banglish at all**, and spelling variants missing (`ইচ্ছা` vs `ইচ্ছে`, with/without `ঁ`). | `apps/api/prisma/seed-data.ts` `CRISIS_KEYWORDS` |
| h | Fonts | **No.** Web loads Hind Siliguri; Bangla rendered correctly in the benchmark. | — |

### Bug B — slow replies

| # | Suspected cause | Found? | Where |
|---|---|---|---|
| a | Gemini calls in sequence | **Yes — the biggest cause.** The analysis/classifier call finishes before the reply call starts: two full model round trips per message. | `apps/api/src/routes/chat.ts` (message handler: `analyse` → `assessText` → … → `generateReply`) |
| b | Thinking on | Already reduced (`LOW` for replies, `MINIMAL` for checks). | `apps/api/src/lib/llm.ts` |
| c | Heavy model | No — Flash-Lite. | — |
| d | Stream buffered | **Different problem:** streamed Gemini requests hang inside Vercel functions, so on Vercel replies are fetched in one piece (no word-by-word). | `apps/api/src/lib/llm.ts` `streaming` |
| e | Extra LLM call for context | No (memory extraction rides on the analysis call). | — |
| f | Too much context | Moderate: up to 30 messages. | `apps/api/src/routes/chat.ts` `HISTORY_TURNS` |
| g | Sequential DB work | **Yes.** History, then profile, then risk/check-in/Safe Box, then memories, one after another; plus the user-message transaction, the support payload and memory writes all **awaited before the reply starts**. Each DB round trip from the deployed function costs ~0.5–0.7 s. | `apps/api/src/routes/chat.ts` `chatContext`, message handler |
| h | SDK client per request | No — module-level singleton. | `apps/api/src/lib/llm.ts` `getLlm` |
| i | DB writes before the reply | **Yes** (see g). | `apps/api/src/routes/chat.ts` |
| j | Cold starts | Yes — Vercel serverless; first request after idle is slower. | hosting |

## Before (deployed, 9 Dec 2026)

24 of 30 messages measured before the run hit a 10-minute limit.

| Metric | Before | Target |
|---|---|---|
| Time to first visible text, p50 | **~19 s** | ≤ 1.5 s |
| Time to first visible text, p95 | **~29 s** (42 s worst) | ≤ 3 s |
| Fallback ("Try again") rate | **6 / 24 (25 %)** | — |
| Bangla-script messages answered in Bangla script | 7/7 real replies ≥ 99 % Bangla | ≥ 90 % |

## After (deployed, 9 Dec 2026)

Fixes, one commit each: instrumentation → Bangla text handling and keywords → bilingual prompts and classifier →
safety-gated parallel pipeline → client streaming. Every code path is covered by tests (API 165, web, mobile 43).

Live runs were cut short twice — once by the tester's internet connection, once because the **free Gemini
plan's daily quota ran out** (Google then answers `429` instantly). The numbers below use only real replies.

| Metric | Before | After | Target | Met? |
|---|---|---|---|---|
| Time to first visible text, p50 (live) | ~19 s | **~5 s** (11 real replies, first run) | ≤ 1.5 s | ✗ |
| — when Gemini answers normally (server timing log) | — | **1.2–2.5 s** to first token | ≤ 1.5 s | close |
| Time to first visible text, p95 (live) | ~29 s | ~7.5 s | ≤ 3 s | ✗ |
| Fallback rate | 25 % | 3/14 in the first run, all `429` quota | — | — |
| Crisis (fixed safety message), keyword hit | waited for 2 model calls | **1.3–1.8 s** live (EN/BN/Banglish alike, warm), ~3 s on a cold start; 32 ms locally; no model call | ≤ 1.5 s | ≈ (warm) |
| Bangla-script message → Bangla-script reply | 100 % | 100 % (3/3 live, all local probes) | ≥ 90 % | ✓ |
| Banglish crisis phrases caught by keywords | 0 / 5 | **5 / 5** (unit test) | 100 % | ✓ |
| Look-alike sentences flagged | — | **0 / 9** (unit test) | 0 | ✓ |

Server-side timing (from `chat_timing` logs) shows where the time goes now:
- database context: **0.45–0.7 s** (one parallel round; was several sequential rounds);
- classifier: 1.3–1.8 s when Google answers normally — the reply is gated on it, so the first token can't come
  sooner; when it times out (4 s, counted as *concern*) the gate opens at ~4.5 s;
- reply model first token: 1.2–3.5 s (Flash-Lite, minimal thinking);
- crisis path: no model call. All safety writes (message, emergency event, moderation flag, safety reply) go in
  **one atomic SQL statement**, in parallel with the support payload — server time ~0.9–1.3 s warm (was 6 sequential
  round trips). A cold serverless start adds ~0.5 s to load the keyword list and ~1–2 s overall.

**Why the 1.5 s target isn't met yet, and what would meet it:**
1. **Free Gemini plan** — rate and daily limits cause `429`s, slow retries and fallbacks. Enabling billing on the
   key's Google Cloud project removes this; it is the single biggest remaining factor.
2. **Serverless hosting** — Vercel functions can't stream from Gemini (the stream never opens), so replies arrive in
   one piece, and every database round trip crosses regions (~0.5 s). An always-on server (the Docker stack, or
   any VM/container host near the database) would stream word by word and cut the database time.
3. The safety gate means the first word can never come before the classifier verdict (≈1.3 s at best) — by design.

### Still needed from the team
- **Native-speaker review** of the Bangla/Banglish crisis keywords, the classifier examples, the Bangla few-shot
  examples and the eval set (`test/fixtures/chat-eval.json`).
- **Manual rating** of 20 Bangla/Banglish replies by two native speakers (understanding, naturalness, warmth, 1–5;
  target ≥ 4) — to be recorded here.
- Re-run `scripts/chat-bench.ts` and `scripts/classifier-eval.ts` after the daily quota resets (or with billing on).
