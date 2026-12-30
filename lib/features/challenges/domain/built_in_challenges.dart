import 'entities/challenge_def.dart';

/// The master catalogue of built-in challenges.
/// Keep IDs stable — they are used as Hive storage keys.
const List<ChallengeDef> kBuiltInChallenges = <ChallengeDef>[
  ChallengeDef(
    id: 'debate_7',
    title: '7-Day Debate Boot Camp',
    subtitle: 'Sharpen your argument and counter-argument skills every day.',
    durationDays: 7,
    tasksPerDay: 1,
    category: 'Opinion & Debate',
  ),
  ChallengeDef(
    id: 'news_7',
    title: '7-Day Current Affairs',
    subtitle: 'Discuss a fresh news topic each day and expand your world view.',
    durationDays: 7,
    tasksPerDay: 1,
    category: 'Current Affairs',
  ),
  ChallengeDef(
    id: 'growth_15',
    title: '15-Day Growth Sprint',
    subtitle: 'Two sessions a day focused on self-improvement topics.',
    durationDays: 15,
    tasksPerDay: 2,
    category: 'Personal Growth',
  ),
  ChallengeDef(
    id: 'story_15',
    title: '15-Day Storytelling',
    subtitle: 'Craft compelling personal narratives one story at a time.',
    durationDays: 15,
    tasksPerDay: 1,
    category: 'Storytelling & Personal',
  ),
  ChallengeDef(
    id: 'fluency_30',
    title: '30-Day Fluency Challenge',
    subtitle: 'Two sessions a day for a month, on every topic.',
    durationDays: 30,
    tasksPerDay: 2,
    category: null, // random — all categories
  ),
];
