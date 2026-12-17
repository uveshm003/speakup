# Task list

Work for the AI speaking coach ([plan](ai-coach-plan.md)). Commits land on `main`; no GitHub issues.
Status: `[x]` done, `[~]` built but waiting on something only the owner can do, `[ ]` open.

## Decisions taken from the plan's leans (2026-12-17)

| Open decision | Taken |
| --- | --- |
| Third audience track | Later. v1 ships Student and Professional. |
| Pro pricing | One Pro subscription (monthly and yearly). A student plan waits for real regional prices. |
| Cloud taste for free users | 3 cloud feedbacks a month. |
| Cloud providers | Gemini through Firebase AI Logic only, behind the AiRouter. |
| Accounts | None in v1. Everything stays on the phone. |
| Subscription plumbing | The `in_app_purchase` plugin: no third-party account or fee, entitlement checked on the phone. |
| Keeping audio | Transcripts and scores by default; audio only when the user turns it on. |
| Pronunciation feedback | Not in v1. |
| Scenario writing | Packs drafted here; every line to be read by the owner before release. |
| Speech engine | sherpa_onnx (Whisper with word timestamps, Silero VAD). Runs on every Android version the app supports. |
| On-device LLM | Gemma 4 E2B through flutter_edge_ai (LiteRT-LM), offered on Android 11+ arm64, iOS 15+ and desktop. |

## Phase 0: spikes

- [~] T-01 STT harness: run WAVs through each candidate speech model and report word error and kept fillers. Needs real Indian-English takes from the owner.
- [~] T-02 Gemma 4 E2B speed and heat on 2 to 3 phones with 6 to 8 GB. Needs the phones.
- [~] T-03 On-device voice loop delay. Needs the phones.
- [~] T-04 Firebase AI Logic and App Check. Needs a Firebase project (see `docs/cloud-setup.md`).

## Phase 1: offline core loop

- [ ] T-10 Coach domain: Scenario, Take, Transcript, SpeechMetrics, FeedbackReport.
- [ ] T-11 Speech metrics in plain Dart, run in an isolate: pace, pauses, fillers, hedges, repetition, restarts, time.
- [ ] T-12 Hand-scored test set format and check. Real recordings (30 to 50) come from the owner.
- [ ] T-13 Scenario packs per track, with talking points, a frame and target length.
- [ ] T-14 Track and profile: Student or Professional, role, industry, goals, upcoming event.
- [ ] T-15 Record a take of 1 to 3 minutes with talking points on screen.
- [ ] T-16 Takes, metrics and reports stored in ObjectBox; progress across sessions.
- [ ] T-17 Speech pipeline on the phone: VAD bundled, speech model downloaded on request.

## Phase 2: AI feedback

- [ ] T-20 Model manager: Wi-Fi check, free-space check, checksum, progress, delete.
- [ ] T-21 Versioned feedback prompt with a fixed JSON shape; parse, retry once, else metrics only.
- [ ] T-22 AiRouter with the plan's six routing rules.
- [ ] T-23 On-device feedback with Gemma 4 E2B.
- [ ] T-24 Cloud feedback through Firebase AI Logic, with consent and App Check.
- [ ] T-25 Personalised scenarios from the profile.
- [ ] T-26 Report button for AI output.

## Phase 3: Pro and roleplay

- [ ] T-30 Entitlements and paywall (`in_app_purchase`).
- [ ] T-31 Monthly allowances, per-feature kill switches, cost log per cloud call.
- [ ] T-32 Roleplay partner, on-device push-to-talk.
- [ ] T-33 Roleplay partner, real-time voice for Pro (Gemini Live).

## Phase 4: launch

- [ ] T-40 Privacy policy and data safety answers (DPDP Act).
- [ ] T-41 Store listing text, original to SpeakUp.
- [ ] T-42 Release checklist: products in the stores, Firebase project, App Check, signing.
