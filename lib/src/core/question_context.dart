import '../engine/question_id.dart';
import '../l10n/maths_strings.dart';
import 'answer.dart';
import 'difficulty.dart';
import 'generator_config.dart';
import 'question.dart';
import 'seeded_random.dart';
import 'solution_step.dart';

/// Everything a generator needs to build one question.
///
/// The engine creates a fresh context for every question. New fields may be
/// added in later versions without breaking generators (spec §7.9).
final class QuestionContext {
  /// Creates a context. Normally only the engine does this; tests of custom
  /// generators may create one directly.
  QuestionContext({
    required this.questionId,
    required this.config,
    this.strings = const EnglishMathsStrings(),
  }) : rng = SeededRandom.fromKey(questionId.seedKey);

  QuestionContext._(this.questionId, this.config, this.strings, this.rng);

  /// The most draws a rejection loop in [retry] may make before giving up.
  static const int maxAttempts = 1000;

  /// The parsed identity of the question being built.
  final QuestionId questionId;

  /// The question's own random stream. Use it for every random choice that
  /// affects the question's content.
  final SeededRandom rng;

  /// The generator's configuration. Generators read
  /// [GeneratorConfig.allowNegatives] and [GeneratorConfig.includeLatex];
  /// they must never let `distractorCount` or `includeLatex` change which
  /// random numbers they draw.
  final GeneratorConfig config;

  /// The text to use for prompts and steps.
  final MathsStrings strings;

  /// The question id as a string, for example `v1:42:addition:easy:7`.
  String get id => questionId.toString();

  /// The difficulty of the question being built.
  Difficulty get difficulty => questionId.difficulty;

  /// The index of the question in its topic-and-difficulty sequence.
  int get index => questionId.index;

  /// Whether negative numbers are allowed.
  bool get allowNegatives => config.allowNegatives;

  /// Whether LaTeX should be produced.
  bool get includeLatex => config.includeLatex;

  /// Returns an independent random stream for an optional extra, such as
  /// distractors.
  ///
  /// It is derived from the question's identity and [label] only, so using it
  /// never changes [rng], and calling it twice with the same label gives the
  /// same stream.
  SeededRandom fork(String label) =>
      SeededRandom.fromKey('${questionId.seedKey}|$label');

  /// Returns a copy of this context whose [rng] is `fork(label)`.
  ///
  /// The engine uses it to give `distractorCandidates` its own stream, so
  /// requesting distractors never changes the question itself.
  QuestionContext withForkedRng(String label) =>
      QuestionContext._(questionId, config, strings, fork(label));

  /// Calls [attempt] until it returns a non-null value, at most [maxAttempts]
  /// times.
  ///
  /// Use it for rejection sampling ("draw numbers until they carry"). If no
  /// attempt succeeds, throws a [StateError] naming the question id, so the
  /// failure always reproduces from the id.
  T retry<T extends Object>(T? Function() attempt, {String? what}) {
    for (var i = 0; i < maxAttempts; i++) {
      final result = attempt();
      if (result != null) return result;
    }
    throw StateError(
      'Could not generate $id${what == null ? '' : ' ($what)'} '
      'after $maxAttempts attempts',
    );
  }

  /// Builds the question with this context's id, topic and difficulty filled
  /// in.
  Question question({
    required String prompt,
    required Answer answer,
    required List<SolutionStep> steps,
    Map<String, Object> metadata = const {},
    String? latex,
  }) =>
      Question(
        id: id,
        topicId: questionId.topicId,
        difficulty: difficulty,
        prompt: prompt,
        latex: latex,
        answer: answer,
        steps: steps,
        metadata: metadata,
      );
}
