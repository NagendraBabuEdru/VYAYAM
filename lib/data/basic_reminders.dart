/// The simple once-a-day reminders shown on the Rhythm tab.
///
/// Lives here (not in the screen) because AppState must re-register them with
/// the OS after a backup restore — the restored toggles are useless otherwise.
class BasicReminder {
  final String key;
  final String title;
  final String emoji;
  final String body;
  final int defaultHour;
  final int defaultMinute;
  const BasicReminder(
    this.key,
    this.title,
    this.emoji,
    this.body,
    this.defaultHour,
    this.defaultMinute,
  );
}

const kBasicReminders = <BasicReminder>[
  BasicReminder(
    'sunlight',
    'Morning sunlight',
    '🌞',
    '10 minutes of gentle morning sun — great for mood and bones.',
    7,
    30,
  ),
  BasicReminder(
    'snack',
    'Healthy snack',
    '🍎',
    'Snack o’clock — reach for something wholesome.',
    17,
    0,
  ),
  BasicReminder(
    'walk',
    'Evening walk',
    '🚶',
    'A short, easy walk — kind to the joints and the mind.',
    18,
    0,
  ),
  BasicReminder(
    'workout',
    'Move time',
    '🏃',
    'Even 5 minutes counts. Let’s move a little.',
    18,
    30,
  ),
  BasicReminder(
    'sleep',
    'Wind down',
    '😴',
    'Time to slow down and get ready for good sleep.',
    22,
    0,
  ),
];
