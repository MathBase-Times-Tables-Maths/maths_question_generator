/// The settings for a worksheet or practice set, and their URL query form
/// (spec §18, D70).
library;

import 'package:maths_question_generator/maths_question_generator.dart';

/// The most questions on a worksheet (D69).
const int maxWorksheetQuestions = 50;

/// The default number of questions.
const int defaultCount = 10;

/// The largest seed.
const int maxSeed = 0xFFFFFFFF;

/// Everything that decides which questions a page shows.
///
/// Two equal settings always give the same questions, so [toQuery] is a
/// shareable link.
final class DemoSettings {
  /// Creates settings; [topics] must not be empty and must not repeat.
  DemoSettings({
    required List<Topic> topics,
    this.difficulty = Difficulty.medium,
    this.count = defaultCount,
    this.choices,
    this.negatives = false,
    this.steps = false,
    required this.seed,
  }) : topics = List.unmodifiable(topics) {
    if (topics.isEmpty || topics.toSet().length != topics.length) {
      throw ArgumentError.value(
        topics,
        'topics',
        'must be distinct, not empty',
      );
    }
    if (count < topics.length || count > maxWorksheetQuestions) {
      throw RangeError.range(
        count,
        topics.length,
        maxWorksheetQuestions,
        'count',
      );
    }
    if (choices != null && (choices! < 2 || choices! > 7)) {
      throw RangeError.range(choices!, 2, 7, 'choices');
    }
    if (seed < 0 || seed > maxSeed) {
      throw RangeError.range(seed, 0, maxSeed, 'seed');
    }
  }

  /// Reads settings from a URL [query], using [newSeed] when there is no
  /// valid seed.
  ///
  /// Missing, unknown or out-of-range values fall back to the defaults, so
  /// any link opens something sensible. [DemoSettingsRead.corrected] says
  /// whether the query differs from [toQuery] of the result, in which case
  /// the page rewrites its address.
  static DemoSettingsRead fromQuery(
    Map<String, String> query, {
    required int Function() newSeed,
  }) {
    final topics = <Topic>[];
    for (final name in (query['t'] ?? '').split(',')) {
      final topic = topicFromName(name.trim());
      if (topic != null && !topics.contains(topic)) topics.add(topic);
    }
    if (topics.isEmpty) topics.add(Topic.addition);

    final difficulty =
        Difficulty.values.where((d) => d.name == query['d']).firstOrNull ??
        Difficulty.medium;

    var count = _int(query['n'], 1, maxWorksheetQuestions) ?? defaultCount;
    if (count < topics.length) count = topics.length;

    final settings = DemoSettings(
      topics: topics,
      difficulty: difficulty,
      count: count,
      choices: _int(query['c'], 2, 7),
      negatives: query['neg'] == '1',
      steps: query['steps'] == '1',
      seed: _int(query['s'], 0, maxSeed) ?? newSeed(),
    );
    return (
      settings: settings,
      corrected: !_sameQuery(query, settings.toQuery()),
    );
  }

  /// The topics, in the order chosen.
  final List<Topic> topics;

  /// The difficulty of every question.
  final Difficulty difficulty;

  /// How many questions in all, split between the [topics].
  final int count;

  /// The number of multiple choices (2 to 7), or null for none.
  final int? choices;

  /// Whether negative numbers may appear (`allowNegatives`).
  final bool negatives;

  /// Whether the answer key shows the worked steps.
  final bool steps;

  /// The seed (0 to [maxSeed]).
  final int seed;

  /// The URL query for these settings, with defaults left out.
  Map<String, String> toQuery() => {
    't': [for (final t in topics) t.id].join(','),
    if (difficulty != Difficulty.medium) 'd': difficulty.name,
    if (count != defaultCount) 'n': '$count',
    if (choices != null) 'c': '$choices',
    if (negatives) 'neg': '1',
    if (steps) 'steps': '1',
    's': '$seed',
  };

  /// A copy with the given values changed.
  DemoSettings copyWith({
    List<Topic>? topics,
    Difficulty? difficulty,
    int? count,
    int? Function()? choices,
    bool? negatives,
    bool? steps,
    int? seed,
  }) => DemoSettings(
    topics: topics ?? this.topics,
    difficulty: difficulty ?? this.difficulty,
    count: count ?? this.count,
    choices: choices == null ? this.choices : choices(),
    negatives: negatives ?? this.negatives,
    steps: steps ?? this.steps,
    seed: seed ?? this.seed,
  );

  @override
  bool operator ==(Object other) =>
      other is DemoSettings && _sameQuery(toQuery(), other.toQuery());

  @override
  int get hashCode => Object.hashAllUnordered(
    toQuery().entries.map((e) => '${e.key}=${e.value}'),
  );

  @override
  String toString() => 'DemoSettings(${toQuery()})';
}

/// The result of [DemoSettings.fromQuery].
typedef DemoSettingsRead = ({DemoSettings settings, bool corrected});

/// Reads a URL [query] (without the `?`) leniently: a pair that cannot be
/// decoded, such as one cut off in the middle of `%E0%A4`, is skipped, so a
/// damaged link still opens a worksheet. A repeated key keeps its last value.
Map<String, String> parseQuery(String query) {
  final result = <String, String>{};
  for (final pair in query.split('&')) {
    if (pair.isEmpty) continue;
    final i = pair.indexOf('=');
    try {
      result[Uri.decodeQueryComponent(i < 0 ? pair : pair.substring(0, i))] =
          i < 0 ? '' : Uri.decodeQueryComponent(pair.substring(i + 1));
    } on FormatException {
      // Skipped: not valid percent-encoded UTF-8.
    } on ArgumentError {
      // Skipped: an invalid percent escape.
    }
  }
  return result;
}

/// The question count typed in the form, as URL text: a whole number is
/// brought into 1 to [maxWorksheetQuestions], so typing 60 gives 50; any
/// other text is returned unchanged and falls back to the default.
String countFromInput(String text) {
  final trimmed = text.trim();
  if (!_digits.hasMatch(trimmed)) return trimmed;
  return '${int.parse(trimmed).clamp(1, maxWorksheetQuestions)}';
}

/// The built-in topic with the id or enum name [name], or null.
Topic? topicFromName(String name) {
  for (final topic in Topic.values) {
    if (topic.id == name || topic.name == name) return topic;
  }
  return null;
}

final RegExp _digits = RegExp(r'^[0-9]{1,10}$');

int? _int(String? text, int min, int max) {
  if (text == null || !_digits.hasMatch(text)) return null;
  final value = int.parse(text);
  return value < min || value > max ? null : value;
}

bool _sameQuery(Map<String, String> a, Map<String, String> b) =>
    a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
