# SpeakUp AI speaking coach plan

Dec 16, 2026 · @Menpurwala Muhammad Uvesh Yasinbhai

## Summary

SpeakUp grows into an AI speaking coach. Users rehearse a real scenario out loud, get scored feedback tied to their own words, and practise with an AI roleplay partner. Everything that can run on the phone is free. Pro pays for cloud models.

The split follows the money. Free cloud tiers are shared by every user of the app, so they can carry development and a beta, not a public launch. Subscription revenue pays for cloud calls; on-device AI costs nothing per use.

| Decision | Choice |
| --- | --- |
| Product | Fold into SpeakUp, not a separate app |
| Where AI runs | Hybrid: on-device by default, cloud for deeper feedback when online |
| v1 AI scope | Speech metrics, written LLM feedback, AI roleplay partner, personalised scenarios |
| Platforms | Android and iOS together, one Flutter codebase |
| Business model | Freemium with a subscription |
| Audience | Students and working professionals as two tracks; a third, global track is still open |
| Weakest phone for on-device AI | Mid-range, 6 to 8 GB RAM |
| Time budget | As much as needed, so the roadmap is in phases, not dates |

## Staying original

The concept of rehearse-then-get-feedback is a common app category. [Prehearsal](https://prehearsal.app/)'s name, look, wording and scenario text are not yours to reuse. Apple rejects copycats under [App Review Guideline 4.1](https://developer.apple.com/help/app-review/guideline-reference/4-1-prevent-copycat-rejection), and the founder has a visible following ([about 17K on LinkedIn](https://www.linkedin.com/in/poojabhaumik/)), so a lookalike would be noticed. This is product guidance, not legal advice.

| Area | Common to the category, fine to use | Make your own |
| --- | --- | --- |
| Practice format | Short spoken takes on a set scenario | Scenario library, prompts and talking points written by you |
| Feedback | Clarity, structure, pace, filler words, vocabulary | Rubric names, scoring scale, report layout |
| Progress | Scores tracked across sessions | Charts, streaks, milestones |
| Brand | None | Name stays SpeakUp; own UI, colours, icons, store text; no "Prehearsal" in store keywords |

Where SpeakUp can genuinely differ:

- **Works offline.** Core practice and feedback run on the phone. Prehearsal's release notes mention fixes for logouts during network drops, which suggests it relies on a connection.
- **Indian context.** Campus placements, HR rounds, group discussions, client calls with overseas teams, appraisal talks.
- **A partner that talks back.** Prehearsal's site describes uninterrupted solo delivery, not an interactive interviewer. SpeakUp adds a roleplay partner who asks follow-up questions.
- **Indian pricing.** Priced for students and early-career professionals.

## Feature scope

v1 covers the full practice loop and adds a roleplay partner. Free users get every feature that runs on the phone. SpeakUp's existing offline practice content stays and is sorted into the two tracks.

| Feature | Phase | Free | Pro |
| --- | --- | --- | --- |
| Track and profile: Student or Professional, role, industry, goals, upcoming events | v1 | Yes | Yes |
| Scenario packs you write, per track | v1 | Core packs | All packs |
| Personalised scenarios built from the profile | v1 | On-device | Cloud, better quality |
| Recorded takes of 1 to 3 minutes, with talking points | v1 | Unlimited | Unlimited |
| Speech metrics: pace, pauses, filler words, hedges, repeated words | v1 | On-device | On-device |
| Written feedback on clarity, structure, vocabulary and impact, tied to transcript words, with suggested rewrites | v1 | Short, on-device | Detailed, cloud |
| AI roleplay partner that asks follow-up questions (interviewer, manager, client) | v1 | Push-to-talk, on-device | Real-time voice, cloud |
| Progress across sessions | v1 | Stored on the phone | Stored on the phone |
| In-app button to report AI output (Google Play rule) | v1 | Yes | Yes |
| Practice plan counting down to a real event | v2 | No | Yes |
| Pronunciation feedback for Indian English speakers | v2 | Open | Open |
| Account and cloud backup | v2 | Optional | Yes |
| Web app | Later | Open | Open |

## Hybrid AI architecture

Measurement always happens on the phone; only judgement and roleplay can go to the cloud. A single AiRouter makes that choice per request, so the same screen works for a Pro user on Wi-Fi and a free user in airplane mode.

*Diagram: Every take is measured on the phone; only Pro requests leave it (feedback routing · always-on-phone steps, router, three outcomes)*

Every path ends in the same report shape, so the UI never branches on where the feedback came from.

Routing rules:

1. Metrics run on the phone for every user, online or not.
2. Feedback goes to the cloud if the user is Pro, online and within allowance. Otherwise it uses the on-device model if downloaded. Otherwise it gives a metrics-only report and offers the download.
3. Roleplay uses Gemini Live for Pro users who are online. Otherwise it uses the on-device push-to-talk loop.
4. Scenario writing tries on-device first; Pro falls back to cloud when the on-device answer fails to parse.
5. A cloud error or timeout drops to the next option in the same request.
6. Audio leaves the phone only for a cloud request the user has agreed to.

## Model and package stack

The recommended base is [flutter\_edge\_ai](https://pub.dev/packages/flutter_edge_ai) on the phone and [Firebase AI Logic](https://firebase.google.com/docs/ai-logic/live-api) in the cloud. flutter\_edge\_ai is the new name of [flutter\_gemma](https://pub.dev/packages/flutter_gemma), which is now discontinued. Each row is a starting choice for a Phase 0 spike, not a commitment.

| Job | On the phone (free) | Cloud (Pro and fallback) | Watch out for |
| --- | --- | --- | --- |
| Speech to text | flutter\_edge\_ai\_speech or [sherpa\_onnx](https://pub.dev/packages/sherpa_onnx) (Whisper, Moonshine, Zipformer) | Gemini audio input via Firebase AI Logic; [Groq Whisper](https://console.groq.com/docs/rate-limits) for development | Many models drop "um" and "uh", which breaks filler counting |
| Pauses and speaking time | sherpa\_onnx Silero voice activity detection | Not needed | Needs no transcript, so it also works when speech to text struggles |
| Feedback and scenario writing | Gemma 4 E2B through flutter\_edge\_ai\_litertlm, or the phone's own model through flutter\_edge\_ai\_builtin\_ai | Gemini Flash-class model through Firebase AI Logic | Gemma 4 E2B is a 2.58 GB download |
| Roleplay voice | flutter\_edge\_ai\_speech text to speech, or system voices | Gemini Live native audio | System voices sound robotic in long sessions |
| Roleplay loop | flutter\_edge\_ai\_speech push-to-talk voice loop, joined to the on-device LLM | Gemini Live API, real-time two-way audio | On-device replies are slower than a live call |

Model facts behind the choices:

- **[Gemma 4 E2B](https://developers.google.com/edge/litert-lm/models/gemma-4)** is a 2.58 GB file and needs about [1.1 GB of memory](https://ai.google.dev/gemma/docs/core) in its mobile format (0.84 GB text-only). That fits the 6 to 8 GB phones you chose. Google's published Android numbers are from a Galaxy S26 Ultra (0.3 s to first word on GPU), so measure real mid-range phones yourself.
- **[Gemini Nano](https://developers.google.com/ml-kit/genai)** needs no download, but its custom-prompt API runs on a short list of recent flagships such as Pixel 9 and 10. Use it when present; never depend on it.
- **[Apple Foundation Models](https://developer.apple.com/documentation/foundationmodels)** need an [Apple Intelligence iPhone](https://support.apple.com/en-gb/guide/iphone/aside/iph275f4d617/26/ios/26) (iPhone 15 Pro or newer). Same rule: a bonus, not a base.
- **[Gemini Live](https://firebase.google.com/docs/ai-logic/live-api)** preview models, including gemini-3.1-flash-live-preview, are offered on the Gemini Developer API free tier.
- **flutter\_edge\_ai** has one publisher. Its page confirms a push-to-talk voice loop but not that it feeds the LLM, so Phase 0 checks that. Keep it behind your own interfaces so you can swap to sherpa\_onnx or raw LiteRT-LM.

## Fit with SpeakUp's architecture

The coach is a new feature module on SpeakUp's existing stack (flutter\_bloc, go\_router, ObjectBox, Hive, Clean Architecture). All AI sits behind domain interfaces, so blocs never know whether a model ran on the phone or in the cloud.

| Layer | New pieces |
| --- | --- |
| Domain | Entities: Scenario, Take, Transcript, SpeechMetrics, FeedbackReport, RoleplaySession. Use cases: RecordTake, AnalyseTake, GenerateFeedback, GenerateScenario, RunRoleplayTurn |
| AI interfaces (core) | SpeechToText, VoiceActivity, TextGenerator, SpeechSynth, LiveVoiceSession |
| AI implementations | On-device: flutter\_edge\_ai, sherpa\_onnx. Cloud: firebase\_ai. One AiRouter picks per request, written by you or built on genkit\_hybrid |
| Model manager | Downloads models on Wi-Fi, checks free storage and checksums, shows progress, lets users delete models |
| Data | ObjectBox for takes, metrics and reports; Hive for settings and feature flags; audio files on the phone with an auto-delete setting |
| Entitlements | Store subscription status feeds the AiRouter and the paywall |
| Prompts | Versioned prompt files with a fixed JSON output shape, shared by on-device and cloud models |

Two rules keep it maintainable:

- Metrics are plain Dart, computed in an isolate from transcript timestamps and voice-activity segments. No LLM is involved, so scores stay identical on every phone.
- Every LLM answer is parsed into the same FeedbackReport shape. If parsing fails, retry once, then show metrics-only feedback rather than an error.

## Scoring and feedback

Feedback has two layers: numbers measured by code, and judgements written by an LLM against a fixed rubric. Measured numbers make progress charts trustworthy; the LLM adds the coaching.

| Dimension | How it is produced | Layer |
| --- | --- | --- |
| Pace | Words per minute from transcript timestamps, against a target band per scenario | Measured |
| Pauses | Count and length of silences from voice activity detection | Measured |
| Filler words and hedges | Matches against a list tuned for Indian English (for example "basically", "actually", "you know", "I think") | Measured |
| Repetition | Repeated words and restarted sentences | Measured |
| Time | Spoken time against the scenario's target length | Measured |
| Clarity | 1 to 5, with a quote from the transcript as evidence | Judged |
| Structure | 1 to 5 against a frame named in the scenario (STAR for interview stories, PREP for opinions) | Judged |
| Vocabulary | 1 to 5, weak or vague words flagged with better options | Judged |
| Impact | 1 to 5, plus one rewritten version of the weakest line | Judged |

Keeping scores consistent:

- Each score level has a written description in the prompt, so a 3 means the same thing every time.
- Low temperature, fixed prompt version, and the prompt version saved with every report. Trends only compare reports from the same version.
- Build a test set of 30 to 50 recordings you score by hand, students and professionals mixed. Every prompt or model change is checked against it before release.

The filler-word problem: speech models often clean up "um" and "uh". Research on [non-native English](https://arxiv.org/pdf/2503.06924) notes Whisper has no switch to keep them, and that prompting it to keep them can cause made-up words. Phase 0 tests three ways round this: a model that keeps fillers verbatim, voice-activity gaps that are voiced but wordless, and Gemma 4 E2B listening to the audio directly.

## Freemium and cloud costs

Free cloud tiers fund development and beta only. [Gemini API limits](https://ai.google.dev/gemini-api/docs/rate-limits) apply per project, and [Groq limits](https://community.groq.com/t/what-are-the-rate-limits-for-the-groq-api-for-the-free-and-dev-tier-plans/42) per organisation, so every user of the app shares one quota. On Gemini's free tier, prompts are also [used to improve Google's products](https://ai.google.dev/pricing); the paid tier says they are not. That matters for users' voice and transcripts.

Plan:

- **Free tier:** every on-device feature, unlimited.
- **Pro tier:** cloud feedback, real-time roleplay, all scenario packs, event countdown plan, backup.
- **Beta:** Gemini free tier through Firebase AI Logic, with the data use stated in the consent screen.
- **Public launch:** move cloud calls to the paid tier, paid for by Pro subscriptions.

Cost guards:

- Calls go through Firebase AI Logic with [App Check enforced](https://firebase.google.com/docs/ai-logic/app-check), so no API key ships in the app and only your genuine app can call.
- Set the [per-user rate limit](https://firebase.google.com/docs/ai-logic/security-checklist) (default 100 requests per minute) far lower, plus an in-app monthly allowance per Pro user.
- Cap real-time roleplay in minutes per month, since live audio is the costliest call.
- Pro still uses the on-device model when it is good enough (for example scenario text), and cloud only where quality clearly differs.
- Log the cost per session during beta, then set the Pro price from real numbers.

## Roadmap

Five phases, each closed by a gate you can test. With no fixed weekly hours, gates replace dates: move to the next phase only when the gate passes.

*Diagram: Speech quality is proven first; roleplay waits for a closed beta (roadmap · 5 phases, 4 gates)*

Phase 0 is small but decides the stack. Skip it and a filler-word or speed problem shows up after the UI is built.

## Risks

The biggest risk is speech recognition quality on Indian English, because every metric depends on it. Phase 0 exists to retire it first.

| Risk | What goes wrong | Mitigation |
| --- | --- | --- |
| Speech model drops fillers or mishears Indian accents | Filler and pace scores are wrong | Test candidate models on real recordings in Phase 0; use voice-activity hesitation as a backup signal |
| 2.58 GB model download | Users quit at setup, or run out of storage | Metrics work without it; download only when the user turns on AI feedback, on Wi-Fi, with a storage check; use the phone's built-in model when present |
| Slow replies or heat on mid-range phones | Roleplay feels laggy | Push-to-talk, short replies, streamed text; measure time to first word on two or three real mid-range phones |
| On-device and cloud judgements differ | Progress charts jump when a user upgrades | Charts use measured metrics; judged scores are labelled with the engine that made them |
| Free tier limits or terms change | Cloud features break | AiRouter falls back to on-device; a remote kill switch per cloud feature |
| Store policy | Rejection or removal | In-app report button for AI output ([Google Play](https://support.google.com/googleplay/android-developer/answer/13985936)); original design and copy for Apple 4.1 |
| Single-maintainer packages | A breaking update or abandonment | Own interfaces, pinned versions, willingness to fork |
| Voice data privacy | Loss of trust, legal exposure | Recordings stay on the phone by default; cloud only with consent; one-tap delete; check duties under India's Digital Personal Data Protection Act |
| Scope | v1 is four AI features on two platforms | Ship a closed beta after Phase 2, before roleplay |

## Open decisions

These are yours to make. Each has the options and a suggested lean; none blocks Phase 0.

- [ ] **Third audience track.** Global professionals in v1, or later? Lean: later, since each track needs its own scenario packs.
- [ ] **Pro pricing.** One price, or a cheaper student plan? Lean: a student plan, if the stores' regional pricing allows it cleanly.
- [ ] **Cloud taste for free users.** A few cloud sessions a month, or none? Lean: a small monthly allowance, as the main upgrade hook.
- [ ] **Cloud providers.** Gemini through Firebase AI Logic only, or a second provider as backup? Lean: Gemini only for v1, behind the AiRouter so a second can be added.
- [ ] **Accounts.** Sign-in at v1, or anonymous until the user wants backup? Lean: anonymous, matching SpeakUp's offline-first promise.
- [ ] **Subscription plumbing.** RevenueCat or the in\_app\_purchase plugin directly? Lean: compare fees and effort in Phase 3.
- [ ] **Keeping audio.** Store recordings, or transcripts and scores only? Lean: transcripts by default, audio opt-in.
- [ ] **Pronunciation feedback.** Research it for v2, or drop it?
- [ ] **Scenario writing.** Write every pack yourself, or draft with an LLM and edit? Lean: draft and edit, but every line reviewed by you.

## Sources

Checked on 16 December 2026. Model lists, limits and packages change often; recheck before each phase.

| Source | Used for |
| --- | --- |
| [Prehearsal website](https://prehearsal.app/) | Its features, plans and platforms |
| [Prehearsal on the App Store](https://apps.apple.com/us/app/prehearsal-speaking-coach/id6751113792) | Release notes on connectivity |
| [flutter\_edge\_ai on pub.dev](https://pub.dev/packages/flutter_edge_ai) | Sub-packages, built-in models, voice loop, genkit\_hybrid |
| [flutter\_gemma on pub.dev](https://pub.dev/packages/flutter_gemma) | Discontinued, renamed flutter\_edge\_ai |
| [sherpa\_onnx on pub.dev](https://pub.dev/packages/sherpa_onnx) | Offline speech to text, text to speech, voice activity |
| [Gemma 4 on LiteRT-LM](https://developers.google.com/edge/litert-lm/models/gemma-4) | Model file sizes, Android benchmark |
| [Gemma models overview](https://ai.google.dev/gemma/docs/core) | Memory needed on mobile |
| [ML Kit GenAI APIs](https://developers.google.com/ml-kit/genai) | Gemini Nano device support |
| [Foundation Models framework](https://developer.apple.com/documentation/foundationmodels) | Apple on-device model access |
| [Apple Intelligence iPhones](https://support.apple.com/en-gb/guide/iphone/aside/iph275f4d617/26/ios/26) | Supported iPhone models |
| [Gemini Live API with Firebase AI Logic](https://firebase.google.com/docs/ai-logic/live-api) | Live models on the free tier |
| [Firebase AI Logic security checklist](https://firebase.google.com/docs/ai-logic/security-checklist) | App Check, per-user rate limit |
| [Gemini API rate limits](https://ai.google.dev/gemini-api/docs/rate-limits) | Limits apply per project |
| [Gemini API pricing](https://ai.google.dev/pricing) | Free-tier data used to improve Google's products |
| [Groq rate limits](https://console.groq.com/docs/rate-limits) | Free Whisper limits |
| [ASR for non-native English (arXiv)](https://arxiv.org/pdf/2503.06924) | Whisper and filler words |
| [App Review Guideline 4.1](https://developer.apple.com/help/app-review/guideline-reference/4-1-prevent-copycat-rejection) | Copycat rejections |
| [Google Play AI-generated content policy](https://support.google.com/googleplay/android-developer/answer/13985936) | In-app reporting rule |
