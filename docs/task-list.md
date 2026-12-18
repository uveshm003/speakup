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

- [~] T-01 STT harness: run WAVs through each candidate speech model and report word error and kept fillers. Built (`integration_test/stt_spike_test.dart`, [guide](phase-0-speech-spike.md)) and smoke-tested on the emulator with synthetic voices. Needs real Indian-English takes from the owner to pick the model.
- [~] T-02 Gemma 4 E2B speed and heat on 2 to 3 phones with 6 to 8 GB. Needs the phones.
- [~] T-03 On-device voice loop delay. Needs the phones.
- [~] T-04 Firebase AI Logic and App Check. Needs a Firebase project (see `docs/cloud-setup.md`).

## Phase 1: offline core loop

- [x] T-10 Coach domain: Scenario, Take, Transcript, SpeechMetrics, FeedbackReport.
- [x] T-11 Speech metrics in plain Dart: pace, pauses, fillers, hedges, repetition, restarts, time. They run inline: under 1 ms for a three-minute take, so an isolate would cost more than it saves. Speech recognition runs in an isolate.
- [~] T-12 Hand-scored test set format and check. Built ([format](handscored-test-set.md), debug export from the report). Real recordings (30 to 50) come from the owner.
- [~] T-13 Scenario packs per track, with talking points, a frame and target length. 8 packs, 40 scenarios drafted; every line needs the owner's read.
- [x] T-14 Track and profile: Student or Professional, role, industry, goals, upcoming event (with a countdown on the coach screen).
- [x] T-15 Record a take of 1 to 3 minutes with talking points on screen.
- [x] T-16 Takes, metrics and reports stored in ObjectBox; progress across sessions.
- [x] T-17 Speech pipeline on the phone: VAD bundled, speech model downloaded on request.

## Phase 2: AI feedback

- [x] T-20 Model manager: Wi-Fi check, free-space check, checksum, progress, delete.
- [x] T-21 Versioned feedback prompt with a fixed JSON shape; parse, retry once, else metrics only.
- [x] T-22 AiRouter with the plan's six routing rules.
- [x] T-23 On-device feedback with Gemma 4 E2B. Speed on real phones is T-02.
- [x] T-24 Cloud feedback through Firebase AI Logic, with consent and App Check. Checking it live is T-04.
- [x] T-25 Personalised scenarios from the profile.
- [x] T-26 Report button for AI output.

## Phase 3: Pro and roleplay

- [x] T-30 Entitlements and paywall (`in_app_purchase`). Store products are part of T-42.
- [x] T-31 Monthly allowances, per-feature kill switches, cost log per cloud call.
- [x] T-32 Roleplay partner, on-device push-to-talk.
- [x] T-33 Roleplay partner, real-time voice for Pro (Gemini Live). Checking it live needs the Firebase project.

## Phase 4: launch

- [~] T-40 Privacy policy and data safety answers (DPDP Act). [Draft](privacy-policy.md); needs the owner's details and a read against the Act's rules.
- [~] T-41 Store listing text, original to SpeakUp. [Draft](store-listing.md); screenshots need a release build.
- [~] T-42 Release checklist: products in the stores, Firebase project, App Check, signing. [Checklist](release-checklist.md); the items are the owner's.

## Follow-ups

- [ ] T-50 Migrate from `package:flutter/material.dart` to `material_ui` in one pass (deprecated in Flutter 3.50; CI runs
      analyze with `--no-fatal-infos` until then).
- [ ] T-51 Server-side receipt verification for Pro (Play Developer API, App Store Server API). Pro is checked on the
      phone for now, with a week's grace.
- [ ] T-52 `flutter_tts` and `record_android` apply the Kotlin Gradle plugin, which future Flutter versions will refuse.
      Update them when fixed versions ship.
- [ ] T-53 Bring the web build back, or drop the `web/` folder: `flutter build web` fails because the folder has no
      `index.html` (web was removed in 7007fec since ObjectBox does not run there). The coach already turns itself off on web.
