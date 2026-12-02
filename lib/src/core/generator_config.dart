import 'package:meta/meta.dart';

/// Settings that apply to every question a generator produces.
@immutable
final class GeneratorConfig {
  /// Creates a configuration, validating every value.
  ///
  /// Throws an [ArgumentError] if [seed] is outside 0 to 4294967295 or
  /// [distractorCount] is outside 0 to [maxDistractors].
  GeneratorConfig({
    this.seed,
    this.distractorCount = 0,
    this.allowNegatives = false,
    this.includeLatex = false,
  }) {
    final s = seed;
    if (s != null && (s < 0 || s > 0xFFFFFFFF)) {
      throw ArgumentError.value(
        s,
        'seed',
        'must be between 0 and 4294967295 (inclusive)',
      );
    }
    if (distractorCount < 0 || distractorCount > maxDistractors) {
      throw ArgumentError.value(
        distractorCount,
        'distractorCount',
        'must be between 0 and $maxDistractors',
      );
    }
  }

  /// The most distractors a question can have (a 7-option multiple choice).
  static const int maxDistractors = 6;

  /// The seed for all questions, from 0 to 4294967295.
  ///
  /// When `null`, the generator picks a random seed and exposes it, so the
  /// output can still be reproduced.
  final int? seed;

  /// How many wrong answers to add to each question. 0 (the default) means
  /// no multiple choice; 3 gives four options.
  final int distractorCount;

  /// Whether questions may involve negative numbers. Defaults to `false`.
  final bool allowNegatives;

  /// Whether to add LaTeX versions of prompts and steps. Defaults to
  /// `false`.
  final bool includeLatex;

  /// Returns a copy with the given values replaced.
  ///
  /// To clear the seed, pass `clearSeed: true`.
  GeneratorConfig copyWith({
    int? seed,
    bool clearSeed = false,
    int? distractorCount,
    bool? allowNegatives,
    bool? includeLatex,
  }) =>
      GeneratorConfig(
        seed: clearSeed ? null : seed ?? this.seed,
        distractorCount: distractorCount ?? this.distractorCount,
        allowNegatives: allowNegatives ?? this.allowNegatives,
        includeLatex: includeLatex ?? this.includeLatex,
      );

  @override
  bool operator ==(Object other) =>
      other is GeneratorConfig &&
      other.seed == seed &&
      other.distractorCount == distractorCount &&
      other.allowNegatives == allowNegatives &&
      other.includeLatex == includeLatex;

  @override
  int get hashCode =>
      Object.hash(seed, distractorCount, allowNegatives, includeLatex);

  @override
  String toString() => 'GeneratorConfig(seed: $seed, '
      'distractorCount: $distractorCount, allowNegatives: $allowNegatives, '
      'includeLatex: $includeLatex)';
}
