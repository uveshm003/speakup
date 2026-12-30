<div align="center">

# 🎤 SpeakUp

### Speak with confidence. Every day.

A fully offline Flutter app for English communication practice through guided card-draw sessions — built for mobile and desktop from a single codebase.

<br/>

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![License: Apache 2.0](https://img.shields.io/badge/License-Apache%202.0-7C1D3F?style=for-the-badge)](LICENSE)
[![Platform](https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20Windows%20%7C%20macOS%20%7C%20Linux-7C1D3F?style=for-the-badge)]()
[![Offline](https://img.shields.io/badge/100%25-Offline-7C1D3F?style=for-the-badge)]()

<br/>

[Features](#-features) · [Tech Stack](#-tech-stack) · [Architecture](#-architecture) · [Getting Started](#-getting-started) · [Screens](#-app-screens) · [Roadmap](#-roadmap)

</div>

---

| A practice session | Practice | Progress | Speaking |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/demo.webp" width="190" alt="Reading the notes of a prompt, choosing a length and speaking"> | <img src="docs/screenshots/home.webp" width="190" alt="Today's prompt, the button to speak on it, and the week so far"> | <img src="docs/screenshots/progress.webp" width="190" alt="Past sessions, each with a line as long as the time spoken"> | <img src="docs/screenshots/timer.webp" width="190" alt="Speaking from the talking points, with the time left and the voice drawn under them"> |

---

## 📖 Table of Contents

- [Overview](#-overview)
- [Features](#-features)
- [Tech Stack](#-tech-stack)
- [Architecture](#-architecture)
- [Project Structure](#-project-structure)
- [Getting Started](#-getting-started)
- [Running on All Platforms](#-running-on-all-platforms)
- [App Screens](#-app-screens)
- [Data Models](#-data-models)
- [State Management](#-state-management)
- [Navigation](#-navigation)
- [Local Storage Strategy](#-local-storage-strategy)
- [Built-in Card Deck](#-built-in-card-deck)
- [Contributing](#-contributing)
- [Roadmap](#-roadmap)
- [License](#-license)

---

## 🧠 Overview

**SpeakUp** is a fully offline Flutter application that helps beginners practice spoken English and communication skills through a guided card-draw experience. Unlike generic flashcard or topic-picker tools, SpeakUp equips users with contextual guidance and vocabulary support *before* they speak — reducing intimidation and enabling confident daily practice.

> **The core loop:** Pick a category → Draw a card → Read the Mini Guide → Practice with a timer → Build your streak.

### Who is SpeakUp for?

| User | Goal |
|------|------|
| 🌍 Non-native English speakers | Building conversational fluency |
| 🎓 Students | Preparing for IELTS, TOEFL, debates, or public speaking |
| 💼 Working professionals | Improving business communication and presentation skills |
| 👩‍🏫 Educators | Creating guided speaking exercises using custom topic cards |

---

## ✨ Features

### Core Features

| Feature | Description |
|---------|-------------|
| 🃏 **Card Draw System** | Draw random topic cards from 11 built-in categories, or start from the prompt the app picks for the day |
| 📖 **Mini Guide** | Every card includes 3–5 structured bullet points — context, arguments, and angles to think about before speaking |
| 📚 **Vocabulary Boost** | 5 topic-relevant, intermediate-to-advanced English words with definitions per card — curated, not generic |
| ⏱ **Practice Timer** | Preset durations (30s, 1m, 2m, 3m, 5m) or custom input. The time left stays large on screen while you speak |
| 👀 **Split Practice View** | The talking points and useful words stay on screen, above the timer, while you speak |
| 📅 **Session History** | Every session is kept on the device, drawn as a line as long as the time you spoke |
| 🔥 **Streak Tracking** | Consecutive daily practice streak with bars for the week and a calendar for each month |
| 🏆 **Challenges** | Enroll in spaced/repeated learning challenges with pre-assigned daily prompts |
| 🔖 **Saved cards** | Keep any card and come back to it, or have one picked for you |
| 🏷 **Difficulty Filtering** | Filter cards by Beginner, Intermediate, or Advanced before drawing |
| ✏️ **Custom Categories** | Create your own topic decks with custom cards, optional guide bullets, and vocabulary — saved locally |
| 🎯 **Onboarding** | Three short steps, shown only on first launch |
| ⚙️ **Settings** | Default timer, backup and restore, delete all data. Text size and dark mode follow the device |

### Platform Support

| Android | iOS | Windows | macOS | Linux |
|:-------:|:---:|:-------:|:-----:|:-----:|
| ✅ | ✅ | ✅ | ✅ | ✅ |

All platforms share a single codebase. The four tabs sit along the bottom on a phone and down the left on anything wider than 768 px, where a prompt's notes open beside it.

---

## 🛠 Tech Stack

| Category | Package | Purpose |
|----------|---------|---------|
| **State Management** | `flutter_bloc` + `bloc` | Predictable, event-driven state across all features |
| **Navigation** | `go_router` | Declarative routing with `StatefulShellRoute` for the four tabs |
| **Structured Storage** | `objectbox` | High-performance local DB for cards, sessions, categories |
| **Preferences** | `hive` + `hive_flutter` | Lightweight key-value store for user settings & challenge progress |
| **Code Generation** | `build_runner` + `freezed` | Immutable models, union types, JSON serialization |
| **Fonts** | Literata, Hanken Grotesk | Literata sets the words people say aloud, Hanken Grotesk the app around them. Bundled in `assets/fonts/` |
| **Platform Sizing** | `window_manager` | Minimum window size control on desktop platforms |
| **App Info** | `package_info_plus` | App version display in Settings |
| **Equality** | `equatable` | Value equality for BLoC states and domain entities |

---

## 🏗 Architecture

SpeakUp follows **Feature-Driven Clean Architecture**. Each feature is self-contained and composed of three distinct layers:

```
UI Event  →  BLoC  →  Use Case  →  Repository Interface  →  Repository Impl  →  ObjectBox / Hive / JSON Asset
```

### Layers

**`data/`** — Data access and persistence. Contains ObjectBox entity models, repository implementations, and data sources (bundled JSON asset loader for built-in cards, ObjectBox queries for user data).

**`domain/`** — Pure Dart, zero Flutter dependencies. Contains abstract repository interfaces, domain entity classes, and use case classes. Each use case encapsulates a single business action.

**`presentation/`** — Flutter widgets, screens, and BLoC classes. BLoC handles all business logic triggered by UI events and emits states the UI rebuilds from. No `setState()` in any screen that has a BLoC.

---

## 📁 Project Structure

```
lib/
├── config/
│   ├── router/            # GoRouter configuration & route constants
│   ├── theme/             # AppTheme, AppColors, AppTextStyles, AppRadius, AppSpacing
│   └── app.dart           # Root App widget, MultiBlocProvider setup
├── core/
│   ├── constants/         # AppStrings, AppAssets, AppConstants
│   ├── errors/            # Failure base classes
│   ├── extensions/        # BuildContext, String, DateTime helpers
│   ├── utils/             # ObjectBoxStore, StreakCalculator
│   └── widgets/           # AppShell, PageBody, RuledRow, WordTabs, SpokenLine
├── features/
│   ├── home/              # Today's prompt and the week
│   ├── card_draw/         # Library, Shuffle algorithm, DTOs
│   ├── practice/          # Timer Setup & Active Practice loop
│   ├── challenges/        # Streak-based learning track features
│   ├── history/           # Completed session logs & Heatmaps
│   ├── favorites/         # Wishlist management
│   ├── custom_categories/ # User-uploaded prompt entries 
│   ├── navigation/        # Persistent AppShell handling
│   ├── onboarding/        # First-time app tutorials
│   ├── splash/            # Pre-load routing logic
│   └── settings/          # Design token preferences & app cache management
└── main.dart
```

For more details on the structural breakdown, refer to the [PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md) file.

---

## 🚀 Getting Started

### Prerequisites

- [Flutter 3.19+](https://docs.flutter.dev/get-started/install)
- Dart 3.3+ *(bundled with Flutter)*
- Git
- Android Studio or VS Code with the Flutter extension

### Installation

**1. Clone the repository**

```bash
git clone https://github.com/uveshm003/speakup.git
cd speakup
```

**2. Install dependencies**

```bash
flutter pub get
```

**3. Generate code**

ObjectBox, Hive TypeAdapters, and Freezed models are all generated. Run this before the first build and after any model changes:

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

**4. Run the app**

```bash
flutter run                     # connected device or emulator
flutter run -d windows          # Windows desktop
flutter run -d macos            # macOS desktop
flutter run -d linux            # Linux desktop
```

---

## 📦 Running on All Platforms

```bash
# Android
flutter build apk --release
flutter build appbundle --release

# iOS  (requires macOS + Xcode)
flutter build ios --release

# Windows
flutter build windows --release

# macOS  (requires macOS)
flutter build macos --release

# Linux
flutter build linux --release
```

> **Note:** iOS and macOS builds require a Mac with Xcode installed. Linux builds require GTK development libraries (`libgtk-3-dev`).

---

## 📱 App Screens

| Screen | Route | Description |
|--------|-------|-------------|
| Splash | `/` | The name, while the app works out where to start |
| Onboarding | `/onboarding` | Three steps, shown only on first launch |
| Practice | `/home` | Today's prompt, your week, the challenge under way and the coach |
| Card Draw | `/home/card-draw` | A random prompt with its talking points and useful words. Swipe or press for another |
| Card Detail | `/home/card-detail` | One card, opened from a list or a past session |
| Timer Setup | `/home/timer-setup` | Preset lengths or your own |
| Active Practice | `/home/active-practice` | The prompt and its notes, your voice as a line, the time left, and pause, record and stop |
| Session End | `/home/session-end` | How long you spoke, your week, and what to do next |
| Coach | `/coach` | Rehearse a real scenario or a roleplay, with your pace, fillers and pauses measured |
| Topics | `/library/topics` | Draw from one topic, at the level you choose |
| Saved | `/library/saved` | The cards you kept |
| My cards | `/library/my-cards` | Your own cards, in groups you name |
| Challenges | `/library/challenges` | A prompt a day for 7, 15 or 30 days |
| Sessions | `/progress/sessions` | Every session by day, with its recording |
| Calendar | `/progress/calendar` | The days you practised |
| Coach takes | `/progress/coach-takes` | Pace and fillers over time, and every take and roleplay |
| Settings | `/settings` | Default timer, backup, restore and deleting data |

---

## 🗂 Data Models

### `TopicCard` *(ObjectBox Entity)*

```dart
class TopicCard {
  String cardId;           // UUID
  String title;            // The speaking topic / prompt
  String category;         // One of 11 built-in categories, or custom
  Difficulty difficulty;   // beginner | intermediate | advanced
  List<String> guide;      // 3–5 structured bullet hints
  List<VocabWord> vocab;   // 4–6 word + meaning pairs
  bool isCustom;           // false for built-in, true for user-created
  bool isFavorite;         // persisted favorite state
}
```

### `PracticeSession` *(ObjectBox Entity)*

```dart
class PracticeSession {
  String sessionId;        // UUID
  String cardId;           // Reference to TopicCard
  String cardTitle;        // Denormalized for history display
  String category;
  int durationSeconds;     // Actual practiced duration
  bool wasCompleted;       // true = timer hit zero, false = manually ended
  DateTime completedAt;
}
```

### `ChallengeProgress` *(Hive)*

```dart
class ChallengeProgress {
  String challengeId;      // UUID maps to Challenge course
  int currentLevel;
  Map<String, String> dailyPromptIds; // Dynamic prompts mapped contextually
}
```

---

## 🔄 State Management

SpeakUp uses **flutter_bloc** throughout. Every screen is driven by a dedicated BLoC — no `setState()` is used in any screen with business logic.

### BLoC Inventory

| BLoC | Responsibility |
|------|---------------|
| `HomeBloc` | Today's prompt, streak, time spoken on each day of the week |
| `CategoryBloc` | Category list, difficulty filtering |
| `CardDrawBloc` | Current card, redraw, saved state |
| `ChallengesBloc` | Challenge tracking, daily progression, prompt assignment |
| `TimerBloc` | Countdown, pause/resume/stop |
| `SessionEndBloc` | Session persistence, streak recalculation |
| `HistoryBloc` | Session log, totals, days with practice |
| `FavoritesBloc` | Saved cards |
| `CustomCategoryBloc` | CRUD for user categories |
| `SettingsBloc` | Read/write all user settings |
| `ThemeBloc` | App-wide theme mode |

---

## 🧭 Navigation

Navigation uses **go_router** with a `StatefulShellRoute` around four tabs: Practice, Coach, Library and Progress. Library and Progress each hold a few pages, which are routes of their own. The practice flow screens (Card Draw → Timer → Active Practice → Session End) push full-screen over the shell with no bottom nav visible.

**Responsive navigation:** the tabs are words, along the bottom on a phone and down the left on screens wider than 768 px.

---

## 💾 Local Storage Strategy

| Store | Used For | Why |
|-------|----------|-----|
| **ObjectBox** | `TopicCard`, `PracticeSession`, `CustomCategory` entities | High-performance reactive queries; indexed on `category` and `completedAt` |
| **Hive** | `UserSettings`, `ChallengeProgress` | Lightweight key-value store for preferences and tracked progression models |
| **JSON Asset** | Built-in card deck (`assets/data/cards.json`) | Bundled at build time; seeded into ObjectBox on first launch via a `cardsSeeded` Hive flag |

---

## 🃏 Built-in Card Deck

SpeakUp ships with **110+ curated topic cards** across 11 categories. Each card includes a Mini Guide and Vocabulary Boost authored specifically for that topic — not generated at runtime.

| Category | Topics Include |
|----------|---------------|
| 💬 Opinion & Debate | Social media age limits, remote work vs office, free speech |
| 📰 Current Affairs | AI in everyday life, climate responsibility, digital privacy |
| 🌱 Personal Growth | Overcoming failure, building habits, dealing with criticism |
| 💻 Technology | Smartphones and human connection, coding in schools, automation |
| 🌍 Culture & Society | Beauty standards, second languages, generational differences |
| 💼 Business & Work | What makes a great leader, gig economy, workplace communication |
| 📖 Storytelling & Personal | Moments that changed you, someone who influenced you, life goals |
| 🤔 Big Questions | Existence, philosophy of happiness, moral thought experiments |
| 🧘 Health & Lifestyle | Mental wellness, holistic diets, fitness disciplines |
| 🤝 Relationships & People | Maintaining trust, navigating conflicts, psychology of friendship |
| ✨ Imagine & What If | Time travel ethics, surviving mars, rewriting history |

---

## 🗺 Roadmap

### v1.0 — MVP *(Current)*
- [x] 110+ built-in cards across 11 categories with Mini Guide + Vocabulary
- [x] Random prompts with difficulty filtering, and a new one for each day
- [x] Guided Challenges Pathways integrated efficiently
- [x] Practice timer with the talking points on screen
- [x] Session history, streak tracking, calendar
- [x] Custom categories and cards locally via ObjectBox
- [x] Voice recording with playback
- [x] Saved cards, onboarding, light and dark themes that follow the device
- [x] Android, iOS, Windows, macOS and Linux supported

### v1.1 — Post-MVP
- [ ] Daily practice reminders (push notifications)
- [ ] Exportable session history (CSV)

---

## 📄 License

Copyright 2026 SpeakUp Contributors

Licensed under the [Apache License 2.0](LICENSE).

<div align="center">

Made with ♥ by developers who believe everyone deserves a confident voice.

**SpeakUp — Speak with confidence. Every day.**

</div>