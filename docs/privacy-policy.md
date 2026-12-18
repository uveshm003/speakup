# Privacy policy (draft)

Draft for T-40. Have it read against the Digital Personal Data Protection Act, 2023 and its rules before release, then
publish it at a public URL for the store listings. Fill in the bracketed parts.

---

**SpeakUp privacy policy**

Last updated: [date]

SpeakUp is made by [owner name] ("we"). This policy explains what SpeakUp does with your information. The short version:
your practice stays on your phone, and nothing leaves it unless you turn on a cloud feature.

### What stays on your phone

- Your coach profile (track, role, industry, goals, an upcoming event).
- Your takes: transcripts, timings, measurements and feedback.
- Roleplay transcripts and any reports you make about AI feedback.
- Recordings, only if you turn on **Keep recordings**. Otherwise each recording is deleted as soon as it is analysed.
- Speech and coach models you choose to download.

There is no SpeakUp account. We cannot see any of this.

### What leaves your phone, and when

| When | What is sent | To whom | Why |
| --- | --- | --- | --- |
| You download a model | A normal download request | Hugging Face (speech models), Google (coach model) | To get the model |
| You turn on cloud feedback and finish a take | The transcript of the take, the scenario, and the measured length | Google, through Firebase AI Logic (Gemini) | To write feedback |
| You ask SpeakUp to write a scenario (Pro, when the phone's model cannot) | Your coach profile | Google, as above | To write the scenario |
| You start a real-time roleplay (Pro) | Your voice as you speak, and the scenario | Google, as above | To run the conversation |
| You buy or restore Pro | What the store needs for a purchase | Google Play or the App Store | To handle the subscription |
| Always, while cloud is set up | A device check token | Google (Firebase App Check) | To stop other apps from using SpeakUp's cloud access |

Cloud features are off until you agree to them on the consent screen, and you can turn them off at any time in Coach
settings. [While SpeakUp is in beta, it uses Gemini's free tier, under which Google may use what is sent to improve its
products. Remove this sentence once on the paid tier.]

We do not sell your information, show ads, or use it to train our own models.

### How long it is kept

On your phone: until you delete it. Coach settings has **Delete all coach data**, which removes your takes, recordings,
transcripts, roleplays, reports, profile and cloud consent at once. Uninstalling the app also removes it.

In the cloud: Google processes requests to answer them. See Google's terms for Firebase AI Logic and the Gemini API for
how long it keeps requests.

SpeakUp keeps a count of cloud use per month and a log of token counts per call (no content) on your phone, to enforce
monthly allowances. Deleting coach data keeps these counts so the free allowance cannot be reset by deleting.

### Your rights

Under the Digital Personal Data Protection Act, 2023 you can ask to access, correct or erase your personal data, and
withdraw consent. Because SpeakUp keeps your data on your phone, you can do all of this in the app: edit your profile,
delete takes, turn off cloud feedback, or delete all coach data. For anything else, or to complain, contact our
grievance officer: [name, email].

### Children

SpeakUp is meant for people aged 18 and over [or: for students, with a parent's consent under 18; decide before release
and match the store age rating].

### Changes

If what SpeakUp sends to the cloud changes, the app asks for your consent again before sending anything.

### Contact

[email]

---

## Google Play data safety answers

| Question | Answer |
| --- | --- |
| Does the app collect or share user data? | Yes (only when cloud features are on). |
| Is data encrypted in transit? | Yes (HTTPS to Firebase). |
| Can users request deletion? | Yes, in the app (Delete all coach data). |
| Audio: voice or sound recordings | Collected, optional, not shared. Purpose: app functionality (real-time roleplay, Pro). Processed ephemerally. |
| App activity: other user-generated content (transcripts) | Collected, optional, not shared. Purpose: app functionality (feedback). |
| Personal info: other info (coach profile) | Collected, optional, not shared. Purpose: personalisation (scenario writing). |
| Device or other IDs | Collected (App Check token). Purpose: fraud prevention and security. |
| Financial info: purchase history | Handled by Google Play; not collected by the app. |

"Shared" in Play's sense excludes service providers processing on the developer's behalf, which is what Firebase is here.

## App Store privacy answers

| Data type | Collected | Linked to the user | Tracking | Purpose |
| --- | --- | --- | --- | --- |
| Audio data | Yes (optional, real-time roleplay) | No | No | App functionality |
| Other user content (transcripts) | Yes (optional, cloud feedback) | No | No | App functionality |
| Other data (coach profile) | Yes (optional) | No | No | Product personalisation |
| Device ID (App Check) | Yes | No | No | App functionality (security) |

Also add the iOS privacy manifest entries required by the plugins in use before submitting.
