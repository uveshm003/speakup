# Cloud setup (Firebase AI Logic)

SpeakUp works with no cloud at all: without a Firebase project in the build, cloud feedback and real-time roleplay are
switched off and everything runs on the phone. This page turns the cloud on. It covers T-04, T-24 and T-31.

Nothing here is a secret that ships in the app beyond what Firebase expects to be public (API keys for Firebase are
identifiers, not passwords). App Check is what stops other apps from spending your quota.

## 1. Project and apps

1. Create a Firebase project. Link a billing account before the public launch (see step 5).
2. Add an **Android** app with package `com.uveshmenpur.speakup`, and an **Apple** app with the iOS bundle id from
   `ios/Runner.xcodeproj` (`PRODUCT_BUNDLE_IDENTIFIER`).
3. You do not need `google-services.json` or `GoogleService-Info.plist`. The app reads its Firebase settings from
   `--dart-define` values instead, so the files stay out of the repo.

## 2. Firebase AI Logic

1. In the console, open **AI Logic** and choose the **Gemini Developer API** provider.
2. Under **Settings**, set a per-user rate limit far below the default of 100 requests a minute. 10 is plenty: a take
   makes one call, a roleplay turn one call.
3. Note the model names you want. The app defaults to `gemini-2.5-flash` for feedback and scenarios and
   `gemini-live-2.5-flash-preview-native-audio-09-2025` for real-time roleplay. Check the console for newer ones and pass
   them as `GEMINI_TEXT_MODEL` and `GEMINI_LIVE_MODEL`.

## 3. App Check

1. **Android:** register the app with **Play Integrity**. It needs the app's SHA-256 signing certificate from Play Console
   (App integrity page), so it works for builds installed from Play, including internal testing.
2. **iOS:** register with **App Attest**, with DeviceCheck as the fallback.
3. For emulators and local builds, build with `APP_CHECK_DEBUG=true`, run once, copy the debug token from the log
   (`Firebase App Check debug token`) and add it under App Check, **Manage debug tokens**.
4. Turn on **enforcement** for AI Logic once the app's own calls show as verified in the App Check metrics.

## 4. Remote Config: allowances and kill switches

Create these parameters. The values shown are the defaults the app uses before its first fetch, or when the fetch fails.

| Key | Type | Default | What it does |
| --- | --- | --- | --- |
| `cloud_feedback_enabled` | Boolean | true | Kill switch for cloud feedback. Off: feedback comes from the phone. |
| `cloud_live_enabled` | Boolean | true | Kill switch for real-time roleplay. Off: Pro gets push-to-talk. |
| `cloud_scenarios_enabled` | Boolean | true | Kill switch for cloud-written scenarios. |
| `free_cloud_feedback_per_month` | Number | 3 | The free taste. |
| `pro_cloud_feedback_per_month` | Number | 150 | Pro allowance. |
| `pro_live_minutes_per_month` | Number | 60 | Real-time roleplay minutes a month. |
| `live_session_max_minutes` | Number | 10 | One call ends by itself after this. |

The app fetches at most once an hour. Allowances are counted on the phone, per calendar month.

## 5. Cost and data

- **Beta:** the Gemini free tier. Google may use what is sent to improve its products, so the consent screen says so
  while `GEMINI_FREE_TIER` is true (the default).
- **Public launch:** move the project to the paid tier, then build with `GEMINI_FREE_TIER=false`. The consent line about
  product improvement disappears; nothing else changes for users.
- Set a budget alert on the billing account.
- The app keeps a token log of each cloud call (feature, model, input and output tokens, time; no content) in Coach
  settings. Use it during the beta to set the Pro price.

## 6. Build with the cloud on

Copy `cloud.json.example` to `cloud.json` (it is ignored by git), fill in the values from the console's project settings,
then:

```
flutter run --dart-define-from-file=cloud.json
flutter build appbundle --dart-define-from-file=cloud.json
```

| Key | Where to find it |
| --- | --- |
| `FIREBASE_PROJECT_ID` | Project settings, General |
| `FIREBASE_MESSAGING_SENDER_ID` | Project settings, Cloud Messaging (the project number) |
| `FIREBASE_STORAGE_BUCKET` | Optional |
| `FIREBASE_ANDROID_API_KEY`, `FIREBASE_ANDROID_APP_ID` | Project settings, Your apps, Android app |
| `FIREBASE_IOS_API_KEY`, `FIREBASE_IOS_APP_ID`, `FIREBASE_IOS_BUNDLE_ID` | Project settings, Your apps, Apple app |
| `GEMINI_TEXT_MODEL`, `GEMINI_LIVE_MODEL` | Optional; see step 2 |
| `GEMINI_FREE_TIER` | `true` during the beta, `false` once on the paid tier |
| `APP_CHECK_DEBUG` | `true` only for emulator and local builds |

## 7. Check it works (T-04)

1. Build with `APP_CHECK_DEBUG=true` on an emulator, add the debug token, and open Coach settings: the Cloud card shows
   the switch instead of "not set up".
2. Turn on cloud feedback, record a take, and check the report says "Written by Gemini in the cloud".
3. In Coach settings, the month's cloud feedback count goes up by one and the token count is above zero.
4. Set `cloud_feedback_enabled` to false in Remote Config, wait for the fetch (or reinstall), and record again: the report
   now comes from the phone.
