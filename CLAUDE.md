# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

**SpeakUp** — a fully offline Flutter app for English communication practice via guided card-draw sessions. Single codebase targeting Android, iOS, Windows, macOS and Linux (no web build: ObjectBox does not support it). No network calls are part of core functionality; keep it offline-first.

## Commands

```bash
flutter pub get                                                # install deps
flutter pub run build_runner build --delete-conflicting-outputs # codegen (see below)
flutter run                                                    # device/emulator (-d windows|macos|linux)
flutter analyze                                                # lint (uses package:flutter_lints)
flutter test                                                   # all tests
flutter test test/features/settings/presentation/bloc/settings_bloc_test.dart  # single file
flutter test --name "substring of test name"                  # single test by name
```

### Testing screens without a phone

`test/ui/` builds every screen with the real fonts on phones, tablets and landscape, in light and dark, at text sizes up to 2x. It fails on overflows, cut or broken words, controls under the system bars, unnamed buttons and weak contrast. The `monkey_*` files tap, drag, type, go back and rotate at random from fixed seeds. Add a new screen or sheet to the matching `sweep_*_test.dart`.

```bash
flutter test -j 6                                         # everything, files in parallel
UI_SHOTS=/tmp/shots flutter test test/ui                  # also write a PNG of each screen
MONKEY_RUNS=60 flutter test -j 2 test/ui/monkey_even_test.dart test/ui/monkey_odd_test.dart
```

`build_runner` is **required before the first build and after any change** to Freezed models (`*.freezed.dart`), ObjectBox entities (regenerates `lib/objectbox.g.dart` + `lib/objectbox-model.json`), or Hive adapters (`*.g.dart`). Note: `hive_generator_io` is used instead of the classic `hive_generator` because the latter conflicts with `objectbox_generator` over `source_gen`.

## Architecture

Feature-Driven Clean Architecture. `lib/` has three roots:

- **`lib/config/`** — app startup (`app.dart`), GoRouter (`router/`), theme design tokens (`theme/`).
- **`lib/core/`** — cross-feature utilities, constants, errors, and shared widgets (`AppShell`, buttons, etc.).
- **`lib/features/`** — one directory per feature, each split into Clean Architecture layers.

Features: `card_draw`, `challenges`, `coach`, `custom_categories`, `favorites`, `history`, `home`, `navigation`, `onboarding`, `practice`, `settings`, `splash`.

Each non-trivial feature follows:
```
feature/
 ├── data/          # models (ObjectBox/Hive wrappers), mappers, repository implementations
 ├── domain/        # pure Dart: entities, abstract repository interfaces, usecases
 └── presentation/  # bloc/ (events, states, BLoC), screens/, widgets/
```

### Rules (enforce in reviews and new code)
- **`presentation/` must not import `data/` directly.** UI talks only to its BLoC or reads `domain/` entities.
- Single-feature widgets → that feature's `presentation/widgets/`. Widgets shared across features → `lib/core/widgets/`.
- Use design tokens from `lib/config/theme/` (colors, spacing, radius, typography) — never hardcode Flutter colors/sizes.
- **Look:** words are the interface. Literata (`headline*`, `display*`) sets what people say or have said; Hanken Grotesk (`title*`, `body*`, `label*`) sets the app talking about it. White paper, near-black ink, and one claret for the main action, the current tab and time spoken. The speaking page (`LivePage`) is claret in both themes.
- No cards, chips, icon tiles, gradients or shadows. Things are set apart by space first, then by one hairline (`RuledRow`). Buttons and fields have a 10 px corner; the microphone is the only circle. Choices are words (`WordOptions`), or a `ChoiceField` when there are many.
- Time spoken is always drawn as a line or bar as long as the time (`SpokenLine`, `WeekBars`, `DayBars`), paler when a session was cut short. State is never shown by colour alone.
- Empty, loading and failed states are a sentence and one action (`EmptyStateWidget`, `LoadingWidget`). Deleting a session or taking a card out of Saved offers Undo.
- New BLoC or Repository → register it in the `MultiRepositoryProvider` / `MultiBlocProvider` in `lib/config/app.dart`.
- Most directories have a barrel file (e.g. `card_draw.dart`, `domain.dart`, `widgets.dart`) — add new public exports there.

## State, Persistence & Startup

- **State management:** `flutter_bloc` everywhere. No `setState()` for business logic. Global/persistent BLoCs live in `lib/config/app.dart`; screen-scoped ones are provided locally.
- **ObjectBox** — high-performance store for heavy entities (`TopicCard`, `PracticeSession`, `CustomCategory`). Accessed via `ObjectBoxStore`. Has a web/io conditional split (`objectbox_store_web.dart` / `objectbox_store_io.dart`).
- **Hive** — lightweight key-value store for `UserSettings` and `ChallengeProgress`. Box names are constants in `lib/core/constants/app_constants.dart`.
- **Startup** (`lib/main.dart` → `bootstrapDataLayer`): registers Hive adapters, opens boxes, and on non-web initializes ObjectBox + seeds the built-in deck from `assets/data/cards.json`. **ObjectBox is disabled on web** (`enableObjectBox: !kIsWeb`) — guard ObjectBox-dependent code paths accordingly. Both fonts are variable and bundled under `assets/fonts/`.

## Navigation

GoRouter with a `StatefulShellRoute`/`AppShell`: four word tabs along the bottom, or down the left when `AppLayout.isWide` (over 768 px). Branches: `/home` (Practice), `/coach`, `/library/{topics,saved,my-cards,challenges}` and `/progress/{sessions,calendar,coach-takes}`. The pages inside Library and Progress share a header (`LibraryHeader`, `ProgressHeader`) and switch with `context.go`. `/settings`, the practice flow (`timer-setup` → `active-practice` → `session-end`), cards and the coach's own pages push full-screen over the shell. `AppShell._refresh` reloads a tab's BLoC whenever that tab comes back into view. Routes are defined in `lib/config/router/`; draw from a topic or level with `AppRoutes.drawFrom`.

## Key Entities

- **TopicCard** — core practice unit (prompt, category, difficulty, guide points, vocab). ObjectBox; initial deck seeded from `assets/data/cards.json`.
- **PracticeSession** — practice log (duration, timestamp, completion). ObjectBox; drives history and streak heatmaps (`streak_calculator.dart`).
- **ChallengeProgress** — spaced/repeated learning pathways. Hive.
