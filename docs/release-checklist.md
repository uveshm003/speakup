# Release checklist

For T-42. Work down the list before each store release of the coach.

## Owner-only inputs

- [ ] Phase 0 run on real takes from real speakers; speech model chosen (`docs/phase-0-speech-spike.md`).
- [ ] Hand-scored test set recorded and scored (`docs/handscored-test-set.md`); metric tests pass on it.
- [ ] Gemma 4 E2B tried on 2 to 3 phones with 6 to 8 GB: time to first word, heat, battery after 10 minutes of roleplay.
- [ ] Every scenario pack line read and edited (`assets/coach/packs/`). Bump a pack's `version` when its content changes.
- [ ] Firebase project, App Check and Remote Config set up (`docs/cloud-setup.md`).
- [ ] Store products created: `speakup_pro_monthly` and `speakup_pro_yearly` (auto-renewing subscriptions) in Play
      Console and App Store Connect, prices set, and tested with licence testers / sandbox accounts.
- [ ] Privacy policy published at a public URL (`docs/privacy-policy.md`), grievance contact filled in.
- [ ] Data safety (Play) and App Privacy (App Store) forms filled from the privacy policy's tables.

## Build

- [ ] `flutter analyze`, `flutter test` and CI green on `main`.
- [ ] Version bumped in `pubspec.yaml`.
- [ ] Built with the cloud settings: `flutter build appbundle --release --dart-define-from-file=cloud.json`, with
      `APP_CHECK_DEBUG=false` and, after the beta, `GEMINI_FREE_TIER=false`.
- [ ] iOS: built from Xcode with the release scheme; deployment target 15.0.
- [ ] Release signing set up (Android `key.properties`, iOS distribution certificate). Never commit either.

## On a real phone, from the store's internal track

- [ ] Coach card shows on a supported phone and is hidden where the coach cannot run.
- [ ] First run: set-up, speech model download (asks before mobile data), a take, the report.
- [ ] Airplane mode: a take still gets measured feedback.
- [ ] Coach model download, cancel and resume; storage check refuses when the phone is full.
- [ ] Cloud consent, a cloud feedback, the month's count goes up; turning consent off stops cloud calls.
- [ ] Remote Config kill switch: `cloud_feedback_enabled=false` falls back to the phone.
- [ ] Buy Pro, restore Pro on a reinstall, cancel and check Pro ends after the grace week.
- [ ] Roleplay: hold-to-talk on the phone; live call for Pro ends at `live_session_max_minutes`.
- [ ] Report AI output: the sheet saves and shares.
- [ ] Delete all coach data removes takes, recordings, profile and consent.
- [ ] Light and dark theme, largest text size, a small phone and a tablet.

## Known follow-ups

- Pro is checked on the phone only. Add server-side receipt verification (Play Developer API, App Store Server API)
  before relying on revenue at scale.
- The app imports `package:flutter/material.dart`, deprecated in Flutter 3.50 in favour of `material_ui`. Migrate in one
  pass (see the task list).
- `flutter_tts` and `record_android` still apply the Kotlin Gradle plugin; Flutter warns that future versions will fail
  to build with them. Check for updates before each release.
