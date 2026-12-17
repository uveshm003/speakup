# Hand-scored test set

The Phase 1 gate: the measured metrics must agree with what a person counts by listening. The check is
`test/features/coach/domain/handscored_test_set_test.dart`, run by `flutter test` and CI.

## Adding a real take

1. Record the take in the app (Coach, any scenario). In a debug build, open the take and tap **Export for test set**. It
   shares a JSON file with the words and timings the speech model produced and the voice-activity spans.
2. Listen to the recording and count, by ear:
   - `fillers`: "um", "uh", "basically", "actually", filler "like", "you know", "I mean", "what to say" and the like
   - `hedges`: "I think", "maybe", "probably", "kind of", "sort of", "a bit", "I guess"
   - `longPauses`: silences of 2 seconds or more in the middle of speaking
   - `repeats`: a word said twice in a row by mistake ("the the")
   - `restarts`: a sentence dropped and started again ("we need, we need to")
   - `wpm`: a range you would accept for the pace, for example `[120, 150]`
3. Add those counts as `hand` in the file, set `"synthetic": false`, and save it in `test/fixtures/coach/handscored/`.

Counts may differ by 1 (`countTolerance`). Aim for 30 to 50 takes, students and professionals mixed. The three
`synthetic-*` files are written examples that show the format; delete them once real takes are in.

When a take disagrees, decide whether the speech model misheard (a Phase 0 problem) or a rule in
`lib/features/coach/domain/services/speech_lexicon.dart` is wrong. A change to a rule or threshold bumps
`SpeechMetricsThresholds.version`, so charts never mix old and new numbers.
