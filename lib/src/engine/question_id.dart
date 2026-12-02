import 'package:meta/meta.dart';

import '../core/difficulty.dart';
import '../core/topic.dart';

final RegExp _variantPattern = RegExp(r'^[a-z0-9][a-z0-9._-]*$');

/// Whether [variant] is a valid generator variant string: empty (default
/// options) or lowercase letters, digits, `.`, `_` and `-`.
bool isValidVariant(String variant) =>
    variant.isEmpty || _variantPattern.hasMatch(variant);

/// The identity of a generated question (spec §7.5).
///
/// A question is a pure function of its id, so the id can rebuild it. The
/// string form is `v1:<seed>:<topic>:<difficulty>:<index>`, where `<topic>` is
/// the topic id, followed by `~<variant>` when the generator uses
/// non-default options, and `:neg` is appended when negatives are allowed.
/// For example `v1:42:addition:easy:7` or
/// `v1:42:times_tables~t7.8:hard:3:neg`.
@immutable
final class QuestionId {
  /// Creates an id, validating every part.
  ///
  /// Throws an [ArgumentError] if [seed] is outside 0 to 4294967295, [index]
  /// is negative, or [topicId] or [variant] are malformed.
  QuestionId({
    required this.seed,
    required this.topicId,
    required this.difficulty,
    required this.index,
    this.variant = '',
    this.allowNegatives = false,
  }) {
    if (seed < 0 || seed > 0xFFFFFFFF) {
      throw ArgumentError.value(seed, 'seed', 'must be 0 to 4294967295');
    }
    checkTopicId(topicId, 'topicId');
    if (!isValidVariant(variant)) {
      throw ArgumentError.value(
        variant,
        'variant',
        'must be empty or match ^[a-z0-9][a-z0-9._-]*\$',
      );
    }
    if (index < 0) {
      throw ArgumentError.value(index, 'index', 'must not be negative');
    }
  }

  /// Parses an id produced by [toString].
  ///
  /// Throws a [FormatException] if [id] is malformed.
  factory QuestionId.parse(String id) {
    final parts = id.split(':');
    if (parts.length < 5 || parts.length > 6 || parts[0] != version) {
      throw FormatException('Malformed question id "$id"');
    }
    if (parts.length == 6 && parts[5] != 'neg') {
      throw FormatException('Malformed question id "$id"');
    }
    final seed = _parseNatural(parts[1]);
    final index = _parseNatural(parts[4]);
    final topic = parts[2].split('~');
    if (seed == null || index == null || topic.length > 2) {
      throw FormatException('Malformed question id "$id"');
    }
    if (topic.length == 2 && topic[1].isEmpty) {
      throw FormatException('Malformed question id "$id"');
    }
    try {
      return QuestionId(
        seed: seed,
        topicId: topic[0],
        variant: topic.length == 2 ? topic[1] : '',
        difficulty: Difficulty.fromName(parts[3]),
        index: index,
        allowNegatives: parts.length == 6,
      );
    } on ArgumentError catch (e) {
      throw FormatException('Malformed question id "$id": ${e.message}');
    }
  }

  /// The version of the id and seeding scheme. Changing it is a breaking
  /// change.
  static const String version = 'v1';

  /// The generator seed, 0 to 4294967295.
  final int seed;

  /// The topic id, for example `addition`.
  final String topicId;

  /// The generator's options variant; empty for default options.
  final String variant;

  /// The difficulty.
  final Difficulty difficulty;

  /// The position of the question in its topic-and-difficulty sequence.
  final int index;

  /// Whether negative numbers were allowed.
  final bool allowNegatives;

  /// The topic id plus `~variant` when there is a variant.
  String get topicPart => variant.isEmpty ? topicId : '$topicId~$variant';

  /// The string the question's random seed is derived from
  /// (`v1|<seed>|<topic>|<difficulty>|<index>`).
  ///
  /// `allowNegatives` is deliberately not part of it: generators read the
  /// flag directly, so the same index gives closely related questions.
  String get seedKey => '$version|$seed|$topicPart|${difficulty.name}|$index';

  @override
  String toString() => '$version:$seed:$topicPart:${difficulty.name}:$index'
      '${allowNegatives ? ':neg' : ''}';

  @override
  bool operator ==(Object other) =>
      other is QuestionId && other.toString() == toString();

  @override
  int get hashCode => toString().hashCode;

  static int? _parseNatural(String text) {
    // Canonical form only: no signs, no leading zeros, at most 10 digits.
    if (!RegExp(r'^(0|[1-9]\d{0,9})$').hasMatch(text)) return null;
    return int.parse(text);
  }
}
