import 'dart:math' show Random; // purity-guard: allow

import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/generator_config.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/seeded_random.dart';
import '../core/solution_step.dart';
import '../core/topic.dart';
import '../generators/addition_generator.dart';
import '../generators/angles_generator.dart';
import '../generators/area_and_perimeter_generator.dart';
import '../generators/circles_generator.dart';
import '../generators/decimals_generator.dart';
import '../generators/division_generator.dart';
import '../generators/expanding_brackets_generator.dart';
import '../generators/factorising_generator.dart';
import '../generators/factors_and_primes_generator.dart';
import '../generators/fractions_generator.dart';
import '../generators/linear_equations_generator.dart';
import '../generators/multiplication_generator.dart';
import '../generators/negative_numbers_generator.dart';
import '../generators/order_of_operations_generator.dart';
import '../generators/percentages_generator.dart';
import '../generators/powers_and_roots_generator.dart';
import '../generators/quadratic_equations_generator.dart';
import '../generators/ratio_generator.dart';
import '../generators/sequences_generator.dart';
import '../generators/statistics_generator.dart';
import '../generators/subtraction_generator.dart';
import '../generators/times_tables_generator.dart';
import '../generators/word_problems_generator.dart';
import '../l10n/maths_strings.dart';
import 'distractor_pipeline.dart';
import 'generator_registry.dart';
import 'question_id.dart';

/// The main entry point: generates questions by topic and difficulty.
///
/// ```dart
/// final gen = MathsGenerator(
///   config: GeneratorConfig(seed: 42, distractorCount: 3),
/// );
/// final q = gen.generate(Topic.addition, Difficulty.easy);
/// print(q.prompt);
/// print(q.answer.matches('42'));
/// ```
///
/// Every question is a pure function of the seed, topic, generator variant,
/// difficulty, index and `allowNegatives` (spec §7.3). The generator keeps
/// one counter per topic and difficulty, so asking for addition questions
/// never changes which fraction questions you get.
final class MathsGenerator {
  /// Creates a generator.
  ///
  /// If [config] has no seed, a random one is chosen; read it from [seed] to
  /// reproduce the output later. [registry] defaults to [builtInGenerators].
  MathsGenerator({
    GeneratorConfig? config,
    this.strings = const EnglishMathsStrings(),
    GeneratorRegistry? registry,
  })  : config = _withSeed(config ?? GeneratorConfig()),
        registry = registry ?? GeneratorRegistry(builtInGenerators());

  /// The configuration, always with a seed.
  final GeneratorConfig config;

  /// The text used for prompts and steps.
  final MathsStrings strings;

  /// The generators this instance uses. Register custom generators here, or
  /// replace built-in ones to change their options.
  final GeneratorRegistry registry;

  /// The next index for each `topicId|difficulty` pair.
  final Map<String, int> _counters = {};

  /// The seed used for every question, from 0 to 4294967295.
  int get seed => config.seed!;

  /// The most consecutive repeats [generateMany] skips before it treats the
  /// pool of distinct questions as used up (spec §7.6).
  static const int maxConsecutiveRepeats = 50;

  /// Returns the next question for [topic] and [difficulty].
  ///
  /// Throws an [ArgumentError] if no generator is registered for [topic].
  Question generate(TopicKey topic, Difficulty difficulty) {
    final generator = registry[topic];
    return _build(generator, difficulty, _takeIndex(topic, difficulty));
  }

  /// Returns the question at position [index] for [topic] and [difficulty],
  /// without using or changing the counters.
  ///
  /// Throws an [ArgumentError] if [index] is negative or no generator is
  /// registered for [topic].
  Question generateAt(
    TopicKey topic,
    Difficulty difficulty, {
    required int index,
  }) {
    if (index < 0) {
      throw ArgumentError.value(index, 'index', 'must not be negative');
    }
    return _build(registry[topic], difficulty, index);
  }

  /// Returns the next [count] questions for [topic] and [difficulty].
  ///
  /// When [unique] is true (the default), a question that repeats an earlier
  /// one in this batch is skipped and the next index is used instead. If a
  /// topic runs out of distinct questions, repeats are allowed again, spread
  /// evenly, so this never fails or loops forever.
  ///
  /// [seenKeys] avoids repeats across calls (spec §7.6, D75): questions
  /// whose [repeatKey] is in it are skipped, and once the call succeeds the
  /// keys of the questions returned are added to it, so passing the same set
  /// to every call keeps a learner from seeing a question twice. It must be
  /// modifiable. A question seen before is let through only after
  /// [maxConsecutiveRepeats] seen ones in a row, which in practice means the
  /// topic has run out of new questions; this costs about that many skipped
  /// questions each time. Without [seenKeys], or with an empty set, the
  /// questions are exactly as before.
  ///
  /// Throws an [ArgumentError] if [count] is negative or no generator is
  /// registered for [topic].
  List<Question> generateMany(
    TopicKey topic,
    Difficulty difficulty, {
    required int count,
    bool unique = true,
    Set<String>? seenKeys,
  }) {
    if (count < 0) {
      throw ArgumentError.value(count, 'count', 'must not be negative');
    }
    final added = <String>{};
    final result = _generateMany(
      topic,
      difficulty,
      count: count,
      unique: unique,
      history: seenKeys,
      added: added,
    );
    seenKeys?.addAll(added);
    return result;
  }

  /// [generateMany] without the checks: [history] is only read, and the keys
  /// of the questions returned are added to [added].
  List<Question> _generateMany(
    TopicKey topic,
    Difficulty difficulty, {
    required int count,
    required bool unique,
    required Set<String>? history,
    required Set<String> added,
  }) {
    final generator = registry[topic];
    final result = <Question>[];
    final seen = <String>{};
    // Consecutive skips, and how many of them were only in the history.
    var repeats = 0;
    var historyOnly = 0;
    // Whether the next question may be one seen in an earlier call.
    var allowSeen = false;
    while (result.length < count) {
      final question =
          _build(generator, difficulty, _takeIndex(topic, difficulty));
      if (unique || history != null) {
        final key = _repeatKey(generator, question);
        final inBatch = unique && seen.contains(key);
        final inHistory = !allowSeen && (history?.contains(key) ?? false);
        if (inBatch || inHistory) {
          if (!inBatch) historyOnly++;
          if (++repeats < maxConsecutiveRepeats) continue;
          // Out of new questions.
          if (inBatch) {
            if (historyOnly > 0 && !allowSeen) {
              // Some questions not yet in this batch were seen in an
              // earlier call: let one of those through first.
              allowSeen = true;
              repeats = historyOnly = 0;
              continue;
            }
            // Everything is in this batch: start a new round.
            seen.clear();
          }
          // Otherwise this one was only seen in an earlier call: let it in.
        }
        seen.add(key);
        added.add(key);
        repeats = historyOnly = 0;
        allowSeen = false;
      }
      result.add(question);
    }
    return List.unmodifiable(result);
  }

  /// Returns a quiz with the given number of questions per topic, all at
  /// [difficulty].
  ///
  /// Questions are generated topic by topic in the map's order, each topic
  /// using its own counter. When [shuffle] is true (the default), the quiz is
  /// shuffled deterministically from the questions' ids. [unique] works as in
  /// [generateMany], per topic, and so does [seenKeys], shared by all the
  /// topics; it is only changed if the whole quiz is made.
  ///
  /// Throws an [ArgumentError] if a count is negative or a topic has no
  /// generator.
  List<Question> generateQuiz(
    Map<TopicKey, int> questionsPerTopic, {
    required Difficulty difficulty,
    bool shuffle = true,
    bool unique = true,
    Set<String>? seenKeys,
  }) {
    for (final MapEntry(key: topic, value: count)
        in questionsPerTopic.entries) {
      if (count < 0) {
        throw ArgumentError.value(
          count,
          'questionsPerTopic[${topic.id}]',
          'must not be negative',
        );
      }
      registry.byId(topic.id); // fail before generating anything
    }
    final added = <String>{};
    final quiz = [
      for (final MapEntry(key: topic, value: count)
          in questionsPerTopic.entries)
        ..._generateMany(
          topic,
          difficulty,
          count: count,
          unique: unique,
          history: seenKeys,
          added: added,
        ),
    ];
    seenKeys?.addAll(added);
    if (shuffle && quiz.length > 1) {
      SeededRandom(fnv1a32(quiz.map((q) => q.id).join(','))).shuffle(quiz);
    }
    return List.unmodifiable(quiz);
  }

  /// Rebuilds the question with the given [id].
  ///
  /// Uses the seed and `allowNegatives` recorded in the id, and this
  /// generator's registry, `distractorCount`, `includeLatex` and [strings].
  ///
  /// Throws a [FormatException] if [id] is malformed, an [ArgumentError] if
  /// its topic has no generator, and a [StateError] if the registered
  /// generator's options (variant) differ from the ones in the id, which
  /// would otherwise silently give a different question.
  Question fromId(String id) {
    final parsed = QuestionId.parse(id);
    final generator = registry.byId(parsed.topicId);
    if (generator.variant != parsed.variant) {
      throw StateError(
        'Question $id was made with options "${parsed.variant}", but the '
        'registered ${parsed.topicId} generator has options '
        '"${generator.variant}". Register a generator with the same options '
        '(registry.replace) to rebuild it.',
      );
    }
    return _buildFromId(
      generator,
      parsed,
      config.copyWith(seed: parsed.seed, allowNegatives: parsed.allowNegatives),
    );
  }

  /// The key that marks [question] as a repeat (spec §7.6, D75): its topic
  /// id, `|`, and the generator's `dedupeKey` (the prompt for most topics).
  ///
  /// Two questions with the same key count as the same question, whatever
  /// their difficulty or seed. Keys depend on the wording, so questions in
  /// another language (other [MathsStrings]) have other keys. Store these
  /// keys to remember what a learner has seen and pass them as `seenKeys`.
  ///
  /// Throws an [ArgumentError] if no generator is registered for the
  /// question's topic.
  String repeatKey(Question question) =>
      _repeatKey(registry.byId(question.topicId), question);

  static String _repeatKey(QuestionGenerator generator, Question question) =>
      '${generator.topic.id}|${generator.dedupeKey(question)}';

  /// The index the next [generate] call for [topic] and [difficulty] will
  /// use.
  int nextIndexFor(TopicKey topic, Difficulty difficulty) =>
      _counters[_counterKey(topic, difficulty)] ?? 0;

  int _takeIndex(TopicKey topic, Difficulty difficulty) {
    final key = _counterKey(topic, difficulty);
    final index = _counters[key] ?? 0;
    _counters[key] = index + 1;
    return index;
  }

  static String _counterKey(TopicKey topic, Difficulty difficulty) =>
      '${topic.id}|${difficulty.name}';

  Question _build(
    QuestionGenerator generator,
    Difficulty difficulty,
    int index,
  ) =>
      _buildFromId(
        generator,
        QuestionId(
          seed: seed,
          topicId: generator.topic.id,
          variant: generator.variant,
          difficulty: difficulty,
          index: index,
          allowNegatives: config.allowNegatives,
        ),
        config,
      );

  Question _buildFromId(
    QuestionGenerator generator,
    QuestionId id,
    GeneratorConfig config,
  ) {
    final ctx =
        QuestionContext(questionId: id, config: config, strings: strings);
    var question = generator.generate(ctx);

    if (question.id != ctx.id) {
      throw StateError(
        '${generator.runtimeType} returned a question with id '
        '"${question.id}" instead of "${ctx.id}". Build questions with '
        'ctx.question(...).',
      );
    }
    assert(
      generator.verify(question),
      '${generator.runtimeType}.verify() rejected ${question.id}: $question',
    );

    if (!config.includeLatex) question = _withoutLatex(question);
    if (config.distractorCount > 0) {
      final distractorCtx = ctx.withForkedRng('distractors');
      question = _withDistractors(
        question,
        selectDistractors(
          answer: question.answer,
          candidates: generator.distractorCandidates(question, distractorCtx),
          count: config.distractorCount,
          allowNegatives:
              (config.allowNegatives || generator.alwaysUsesNegatives) &&
                  generator.negativeAnswersPossible(question),
          allowZero: generator.zeroAnswersPossible(question),
          ownNearbyValues: generator.suppliesNearbyValues,
          keepFirst: generator.alwaysOffersFirstCandidate(question),
          rng: distractorCtx.rng,
        ),
      );
    }
    return question;
  }

  static Question _withoutLatex(Question q) {
    final hasLatex = q.latex != null || q.steps.any((s) => s.latex != null);
    if (!hasLatex) return q;
    return Question(
      id: q.id,
      topicId: q.topicId,
      difficulty: q.difficulty,
      prompt: q.prompt,
      answer: q.answer,
      steps: [
        for (final s in q.steps)
          SolutionStep(s.explanation, expression: s.expression),
      ],
      distractors: q.distractors,
      metadata: q.metadata,
    );
  }

  static Question _withDistractors(Question q, List<Answer> distractors) =>
      Question(
        id: q.id,
        topicId: q.topicId,
        difficulty: q.difficulty,
        prompt: q.prompt,
        latex: q.latex,
        answer: q.answer,
        steps: q.steps,
        distractors: distractors,
        metadata: q.metadata,
      );

  static GeneratorConfig _withSeed(GeneratorConfig config) {
    if (config.seed != null) return config;
    // The only use of dart:math Random: picking a seed when none is given. It
    // needs to be unpredictable, not reproducible; the chosen seed is exposed
    // through [seed].
    final seed = Random().nextInt(0x100000000); // purity-guard: allow
    return config.copyWith(seed: seed);
  }
}

/// The generators registered by default, with default options: one per
/// built-in [Topic], in the order of [Topic.values].
List<QuestionGenerator> builtInGenerators() => [
      const AdditionGenerator(),
      SubtractionGenerator(),
      MultiplicationGenerator(),
      DivisionGenerator(),
      TimesTablesGenerator(),
      const FractionsGenerator(),
      const PercentagesGenerator(),
      const OrderOfOperationsGenerator(),
      const LinearEquationsGenerator(),
      WordProblemsGenerator(),
      const DecimalsGenerator(),
      const NegativeNumbersGenerator(),
      RatioGenerator(),
      AreaAndPerimeterGenerator(),
      AnglesGenerator(),
      CirclesGenerator(),
      StatisticsGenerator(),
      PowersAndRootsGenerator(),
      FactorsAndPrimesGenerator(),
      SequencesGenerator(),
      const ExpandingBracketsGenerator(),
      const FactorisingGenerator(),
      const QuadraticEquationsGenerator(),
    ];
