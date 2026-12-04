import 'package:meta/meta.dart';

import '../engine/question_id.dart';
import '../utils/json_utils.dart';
import 'answer.dart';
import 'difficulty.dart';
import 'seeded_random.dart';
import 'solution_step.dart';
import 'topic.dart';

/// A generated maths question with its answer, worked steps and optional
/// multiple-choice distractors.
///
/// Questions are immutable and compare by value, including steps,
/// distractors and metadata.
@immutable
final class Question {
  /// Creates a question, checking every invariant (spec §7.8).
  ///
  /// Throws an [ArgumentError] if:
  /// - [id] is not a valid question id, or disagrees with [topicId] or
  ///   [difficulty];
  /// - [prompt] is empty;
  /// - [steps] is empty;
  /// - a distractor has a different type from [answer], equals it, or
  ///   repeats another distractor;
  /// - [metadata] is not JSON-safe (ints, strings, bools, lists and maps
  ///   only; no doubles and no nulls).
  Question({
    required this.id,
    required this.topicId,
    required this.difficulty,
    required this.prompt,
    required this.answer,
    required List<SolutionStep> steps,
    List<Answer> distractors = const [],
    Map<String, Object> metadata = const {},
    this.latex,
  })  : steps = List.unmodifiable(steps),
        distractors = List.unmodifiable(distractors),
        metadata = _freezeMetadata(metadata) {
    final QuestionId parsed;
    try {
      parsed = QuestionId.parse(id);
    } on FormatException catch (e) {
      throw ArgumentError.value(id, 'id', e.message);
    }
    if (parsed.topicId != topicId) {
      throw ArgumentError.value(
        topicId,
        'topicId',
        'does not match the topic in id "$id"',
      );
    }
    if (parsed.difficulty != difficulty) {
      throw ArgumentError.value(
        difficulty,
        'difficulty',
        'does not match the difficulty in id "$id"',
      );
    }
    if (prompt.trim().isEmpty) {
      throw ArgumentError.value(prompt, 'prompt', 'must not be empty ($id)');
    }
    if (steps.isEmpty) {
      throw ArgumentError.value(steps, 'steps', 'must not be empty ($id)');
    }
    for (final (i, d) in distractors.indexed) {
      if (distractors.indexOf(d) != i) {
        throw ArgumentError.value(
          d,
          'distractors',
          'must not contain duplicates ($id)',
        );
      }
      if (d.runtimeType != answer.runtimeType) {
        throw ArgumentError.value(
          d,
          'distractors',
          'must all be ${answer.runtimeType}, like the answer ($id)',
        );
      }
      if (d == answer) {
        throw ArgumentError.value(
          d,
          'distractors',
          'must not equal the answer ($id)',
        );
      }
    }
  }

  /// Rebuilds a question from [json] produced by [toJson].
  ///
  /// Unknown fields are ignored, so newer versions can add fields. Throws a
  /// [FormatException] for an unsupported `schemaVersion` or for missing or
  /// invalid fields.
  factory Question.fromJson(Map<String, dynamic> json) {
    final version = json['schemaVersion'];
    if (version != schemaVersion) {
      throw FormatException(
        'Unsupported question schemaVersion $version '
        '(this version of the package reads $schemaVersion)',
      );
    }
    try {
      return Question(
        id: _field<String>(json, 'id'),
        topicId: _field<String>(json, 'topicId'),
        difficulty: Difficulty.fromName(_field<String>(json, 'difficulty')),
        prompt: _field<String>(json, 'prompt'),
        latex: _optional<String>(json, 'latex'),
        answer: Answer.fromJson(_map(_field<Object>(json, 'answer'), 'answer')),
        steps: [
          for (final s in _field<List<dynamic>>(json, 'steps'))
            SolutionStep.fromJson(_map(s, 'steps')),
        ],
        distractors: [
          for (final d in _optional<List<dynamic>>(json, 'distractors') ?? [])
            Answer.fromJson(_map(d, 'distractors')),
        ],
        metadata: Map<String, Object>.from(
          _optional<Map<String, dynamic>>(json, 'metadata') ?? const {},
        ),
      );
    } on ArgumentError catch (e) {
      throw FormatException('Invalid question JSON: ${e.message}');
    } on TypeError catch (e) {
      throw FormatException('Invalid question JSON: $e');
    }
  }

  /// The version of the JSON format written by [toJson].
  static const int schemaVersion = 1;

  /// The deterministic id, for example `v1:42:addition:easy:7`. See
  /// [QuestionId].
  final String id;

  /// The topic id, for example `addition`.
  final String topicId;

  /// The difficulty.
  final Difficulty difficulty;

  /// The question as plain text, for example "What is 24 + 18?".
  final String prompt;

  /// The question as simple LaTeX, present only when LaTeX was requested.
  final String? latex;

  /// The correct answer.
  final Answer answer;

  /// The worked solution; never empty. The last step states the answer.
  final List<SolutionStep> steps;

  /// Wrong answers for multiple choice, built from common mistakes. Empty
  /// unless distractors were requested. Each has the same type as [answer]
  /// and none equals it.
  final List<Answer> distractors;

  /// Extra facts about the question (for example the operands), useful for
  /// analytics. Holds only ints, strings, bools, lists and maps. Unmodifiable.
  final Map<String, Object> metadata;

  /// The built-in topic, or `null` for a custom topic.
  Topic? get topic => Topic.fromId(topicId);

  /// The parsed [id].
  QuestionId get parsedId => QuestionId.parse(id);

  /// The correct answer and the distractors in a deterministic shuffled
  /// order.
  ///
  /// The order depends only on [id], so it is the same after a JSON round
  /// trip. Without distractors this is just `[answer]`.
  late final List<Answer> choices = _shuffledChoices();

  /// The position of [answer] in [choices].
  int get correctChoiceIndex =>
      choices.indexWhere((choice) => identical(choice, answer));

  List<Answer> _shuffledChoices() {
    final all = [answer, ...distractors];
    SeededRandom.fromKey('$id|choices').shuffle(all);
    return List.unmodifiable(all);
  }

  /// Serialises this question in the format of spec §13.
  ///
  /// Keys always appear in the same order and `null` fields are omitted, so
  /// the output can be compared byte for byte.
  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'id': id,
        'topicId': topicId,
        'difficulty': difficulty.name,
        'prompt': prompt,
        if (latex != null) 'latex': latex,
        'answer': answer.toJson(),
        'steps': [for (final s in steps) s.toJson()],
        'distractors': [for (final d in distractors) d.toJson()],
        'metadata': metadata,
      };

  @override
  bool operator ==(Object other) =>
      other is Question &&
      other.id == id &&
      other.topicId == topicId &&
      other.difficulty == difficulty &&
      other.prompt == prompt &&
      other.latex == latex &&
      other.answer == answer &&
      deepEquals(other.steps, steps) &&
      deepEquals(other.distractors, distractors) &&
      deepEquals(other.metadata, metadata);

  @override
  int get hashCode => Object.hash(
        id,
        topicId,
        difficulty,
        prompt,
        latex,
        answer,
        deepHash(steps),
        deepHash(distractors),
        deepHash(metadata),
      );

  @override
  String toString() => 'Question($id: $prompt = ${answer.display})';

  static Map<String, Object> _freezeMetadata(Map<String, Object> metadata) {
    checkJsonSafe(metadata, 'metadata');
    return deepFreeze(metadata) as Map<String, Object>;
  }
}

T _field<T extends Object>(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is T) return value;
  throw FormatException('Field "$key" must be a $T, got $value');
}

T? _optional<T extends Object>(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null || value is T) return value as T?;
  throw FormatException('Field "$key" must be a $T, got $value');
}

Map<String, dynamic> _map(Object? value, String key) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    try {
      return Map<String, dynamic>.from(value);
    } on TypeError {
      // Fall through to the error below.
    }
  }
  throw FormatException('Entries of "$key" must be JSON objects, got $value');
}
