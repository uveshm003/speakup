# Phase 0: speech spike

Every coach number depends on the speech model hearing Indian English correctly, fillers included. This spike picks the
model before the beta. It covers T-01; T-02 and T-03 (Gemma speed and the voice loop) need real phones.

## What is compared

| Model | Size | Notes |
| --- | --- | --- |
| `whisper-tiny.en` | 103 MB | The default download. Fast. |
| `whisper-base.en` | 153 MB | "More accurate" in Coach settings. |
| `moonshine-base.en` | 274 MB | Candidate only (debug builds list it). Not offered to users unless it wins. |

For each model and take, the harness reports:

- **WER**: word error rate against what was really said.
- **fillersKept**: the share of spoken "um", "uh", "er" that reached the transcript. Whisper tends to drop them; the
  voice-activity "unheard hesitation" count is the backup signal when it does.
- **realTimeFactor**: analysis time over audio time. Under 0.5 feels fine after a two-minute take.

## Running it

1. Record 30 to 50 takes on a phone: students and professionals, a mix of accents and speeds, with natural fillers. In a
   debug build, the take report's menu has **Export for test set**, which shares the transcript JSON and, with Keep
   recordings on, the WAV. Any 16 kHz mono WAV works.
2. For each `<name>.wav`, write `<name>.txt` with exactly what was said, fillers and restarts included.
3. Install a debug build on the phone (`flutter run`), then copy the folder in:

   ```
   adb push takes /data/local/tmp/stt-spike
   adb shell run-as com.uveshmenpur.speakup cp -r /data/local/tmp/stt-spike files/
   flutter test integration_test/stt_spike_test.dart -d <device>
   ```

   Limit the models with `--dart-define=STT_MODELS=whisper-tiny.en,whisper-base.en`. Models download on the first run.
4. The summary prints per model; the per-take report prints as JSON between `REPORT_JSON_BEGIN` and `REPORT_JSON_END`.

## Gate

Move on to the beta when, on the real takes:

- the chosen model's WER is under 15%;
- it keeps at least half of spoken fillers, or the unheard-hesitation count catches most of the ones it drops (check the
  hand-scored test set: `docs/handscored-test-set.md`);
- its real-time factor is under 0.5 on a mid-range phone.

If Moonshine wins, promote it in `ModelCatalog` (drop `experimental`) and make it the default download.

## First run (emulator, synthetic voices)

A smoke run on 17 December 2026 used four takes made with the macOS Indian English voices (Rishi, Tara, Aman) on the
Android 17 arm64 emulator. Synthetic speech is far cleaner than real takes, so these numbers only prove the pipeline works
end to end (download, checksum, voice activity, decoding, word timing); they do not choose a model.

| Model | WER | Fillers kept | Real-time factor |
| --- | --- | --- | --- |
| whisper-tiny.en | 7.5% | 25% | 0.08 |
| whisper-base.en | 3.5% | 50% | 0.13 |
| moonshine-base.en | 6.2% | 25% | 0.10 |

What it showed:

- All three models download, pass their checksums, and give word timings on Android.
- Whisper dropped most fillers, as expected ("Er, I am" became "AIM"), so the unheard-hesitation count matters.
- Whisper once wrote "um" as "U.M.". The app now counts that as a filler.
- That run's scorer counted "2 hours" against "two hours" as an error. It now reads small numbers as words, so rerun the
  numbers above before quoting them.
- The emulator runs on a fast laptop chip, so real-time factors on phones will be higher.
