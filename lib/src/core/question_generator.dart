import '../l10n/maths_strings.dart';
import 'answer.dart';
import 'difficulty.dart';
import 'question.dart';
import 'question_context.dart';
import 'topic.dart';

/// The base class for every topic generator, built-in or custom.
///
/// To add a topic, extend this class, implement [topic], [describe] and
/// [generate], and register an instance:
///
/// ```dart
/// final class DoublingGenerator extends QuestionGenerator {
///   @override
///   TopicKey get topic => const CustomTopic('acme_doubling');
///
///   @override
///   String describe(Difficulty difficulty) => 'Double a number up to 50.';
///
///   @override
///   Question generate(QuestionContext ctx) {
///     final n = ctx.rng.nextIntInRange(2, 50);
///     return ctx.question(
///       prompt: 'What is double $n?',
///       answer: IntegerAnswer(2 * n),
///       steps: [SolutionStep('Double $n is $n + $n = ${2 * n}.')],
///     );
///   }
/// }
///
/// gen.registry.register(DoublingGenerator());
/// ```
///
/// This is a `base` class: generators must extend it, so members added in
/// later versions come with default implementations and never break them
/// (spec §7.9).
abstract base class QuestionGenerator {
  /// Allows subclasses to be constant.
  const QuestionGenerator();

  /// The topic this generator produces.
  TopicKey get topic;

  /// A canonical, stable description of non-default options, used in seeds
  /// and question ids (spec §7.7). Empty (the default) when the generator
  /// uses its default options.
  ///
  /// It must match `^[a-z0-9][a-z0-9._-]*$` when not empty, and two
  /// generators with different options must have different variants.
  String get variant => '';

  /// One line describing what [difficulty] means for this topic, for example
  /// "2-digit + 2-digit, with carrying". Used by `mathgen --list-topics`.
  String describe(Difficulty difficulty);

  /// [describe] in the language of [strings]. Used by `mathgen
  /// --list-topics` and anything else that shows descriptions to learners.
  ///
  /// Built-in generators take their text from [strings]. The default
  /// returns [describe], so custom generators only need to override this
  /// if they want translated descriptions.
  String describeWith(Difficulty difficulty, MathsStrings strings) =>
      describe(difficulty);

  /// Builds one question, without distractors, using only `ctx.rng` for
  /// random choices. Use [QuestionContext.question] to build the result.
  ///
  /// Must be deterministic: the same context always gives the same question.
  Question generate(QuestionContext ctx);

  /// Plausible wrong answers built from common mistakes, best first.
  ///
  /// The engine drops invalid candidates (wrong type, equal to the answer,
  /// duplicates, negatives when not allowed) and tops up with nearby values,
  /// so this may return any number of candidates, including none (the
  /// default). Use `ctx.rng` for any random choices here: in this call it is
  /// a separate stream reserved for distractors.
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) =>
      const [];

  /// Whether this generator's topic is about negative numbers, so its
  /// questions use them whatever `allowNegatives` says (spec D78).
  ///
  /// When it is `true`, the engine offers negative distractors even with
  /// `allowNegatives` off, still subject to [negativeAnswersPossible];
  /// otherwise a negative answer would be the only negative choice. The
  /// default is `false`.
  bool get alwaysUsesNegatives => false;

  /// Whether [distractorCandidates] already ends with nearby values on both
  /// sides of the answer, which the engine should use instead of its own
  /// (spec D86). Set it when the choices must follow a rule the engine's
  /// nearby values do not know, such as never ending in 0. The engine then
  /// gives up an even place for the answer, rather than filling a side with
  /// its own values, when the candidates cannot fill that side. The default
  /// is `false`.
  bool get suppliesNearbyValues => false;

  /// Whether the first of the [distractorCandidates] of [question] must be
  /// among the choices, even though the answer's place is then less even
  /// (spec D86, D90). Use it only for a mistake too common to leave out,
  /// such as 0 for `5⁰`. The default is `false`.
  bool alwaysOffersFirstCandidate(Question question) => false;

  /// Whether a negative answer is plausible for [question] when negative
  /// numbers are in use, that is when `allowNegatives` is on or
  /// [alwaysUsesNegatives] is `true` (spec D33, D78): for the built-in
  /// generators, when the question involves a negative number.
  ///
  /// When it returns `false`, the engine never offers a negative
  /// distractor for [question], because a negative choice for a question
  /// whose answer cannot be negative gives the answer away. The default is
  /// `true`, so negative distractors follow `allowNegatives` (or
  /// [alwaysUsesNegatives]) alone.
  bool negativeAnswersPossible(Question question) => true;

  /// Whether zero is a plausible answer for [question] (spec D33).
  ///
  /// When it returns `false`, the engine never offers zero as a distractor
  /// (no `0`, `0%` or `£0.00` for a question whose answer cannot be zero).
  /// The default is `true`.
  bool zeroAnswersPossible(Question question) => true;

  /// Two questions with the same key count as repeats within a batch
  /// (spec §7.6). Defaults to the prompt.
  String dedupeKey(Question question) => question.prompt;

  /// Independently re-checks that [question]'s answer is correct.
  ///
  /// Runs inside `assert` after every question is generated, so debug builds
  /// catch generator bugs, and over every sample in the test suite. Built-in
  /// generators recompute the answer from the question's metadata. The
  /// default returns `true`.
  bool verify(Question question) => true;
}
