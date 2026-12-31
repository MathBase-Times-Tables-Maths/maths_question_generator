@Tags(['cross-platform'])
library;

import 'dart:convert';

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'fakes.dart';

const _addition = Topic.addition;
const _doubling = CustomTopic('test_doubling');
const _tiny = CustomTopic('test_tiny_pool');
const _easy = Difficulty.easy;

/// Prompt, answer, steps (without LaTeX) and metadata: the parts of a
/// question that must not depend on distractorCount or includeLatex.
Map<String, Object?> content(Question q) => {
      'id': q.id,
      'prompt': q.prompt,
      'answer': q.answer.toJson(),
      'steps': [
        for (final s in q.steps) [s.explanation, s.expression],
      ],
      'metadata': q.metadata,
    };

void main() {
  group('seed', () {
    test('uses the configured seed', () {
      expect(fakeGenerator(seed: 7).seed, 7);
      expect(fakeGenerator(seed: 7).config.seed, 7);
    });

    test('picks and exposes a random seed when none is given', () {
      final gen = MathsGenerator(registry: fakeRegistry());
      expect(gen.seed, inInclusiveRange(0, 0xFFFFFFFF));
      final first = gen.generate(_addition, _easy);
      expect(first.parsedId.seed, gen.seed);
      final again = MathsGenerator(
        config: GeneratorConfig(seed: gen.seed),
        registry: fakeRegistry(),
      ).generate(_addition, _easy);
      expect(again, first, reason: 'the exposed seed reproduces the output');
    });
  });

  group('determinism and isolation (spec §7.3)', () {
    test('the same seed gives identical JSON', () {
      String run() => jsonEncode([
            for (final q in fakeGenerator(distractorCount: 3)
                .generateMany(_addition, Difficulty.medium, count: 30))
              q.toJson(),
          ]);
      expect(run(), run());
    });

    test('different seeds give different questions', () {
      final a = fakeGenerator(seed: 1).generateMany(_addition, _easy, count: 5);
      final b = fakeGenerator(seed: 2).generateMany(_addition, _easy, count: 5);
      expect(a.map((q) => q.prompt), isNot(b.map((q) => q.prompt)));
    });

    test('order independence: other topics never change a topic', () {
      final alone = fakeGenerator().generateMany(_addition, _easy, count: 10);
      final mixed = fakeGenerator();
      mixed.generateMany(_doubling, _easy, count: 7);
      mixed.generate(_addition, Difficulty.hard);
      final afterOthers = mixed.generateMany(_addition, _easy, count: 10);
      expect(afterOthers, alone);
    });

    test('difficulties have separate counters', () {
      final gen = fakeGenerator();
      gen.generateMany(_addition, Difficulty.hard, count: 3);
      expect(gen.generate(_addition, _easy).parsedId.index, 0);
      expect(gen.nextIndexFor(_addition, Difficulty.hard), 3);
      expect(gen.nextIndexFor(_addition, _easy), 1);
      expect(gen.nextIndexFor(_doubling, _easy), 0);
    });

    test('config independence: distractors and LaTeX never change content', () {
      final plain =
          fakeGenerator().generateMany(_addition, _easy, count: 20).toList();
      final rich = fakeGenerator(distractorCount: 3, includeLatex: true)
          .generateMany(_addition, _easy, count: 20);
      expect(rich.map(content), plain.map(content));
      for (final q in rich) {
        expect(q.distractors, hasLength(3));
        expect(q.latex, isNotNull);
        expect(q.steps.first.latex, isNotNull);
      }
      for (final q in plain) {
        expect(q.distractors, isEmpty);
      }
    });

    test('LaTeX is stripped when not requested, even if a generator adds it',
        () {
      final gen = MathsGenerator(
        config: GeneratorConfig(seed: 3),
        registry: GeneratorRegistry([_AlwaysLatexGenerator()]),
      );
      final q = gen.generate(Topic.addition, _easy);
      expect(q.latex, isNull);
      expect(q.steps.single.latex, isNull);
      expect(q.steps.single.expression, '1 + 1 = 2');
    });

    test('allowNegatives is recorded in the id', () {
      final q = fakeGenerator(allowNegatives: true).generate(_addition, _easy);
      expect(q.id, endsWith(':neg'));
      expect(fakeGenerator().generate(_addition, _easy).id,
          isNot(endsWith(':neg')));
    });
  });

  group('random access (spec §7.5)', () {
    test('generateAt matches the sequence and leaves counters alone', () {
      final gen = fakeGenerator(distractorCount: 2);
      final sequence = fakeGenerator(distractorCount: 2)
          .generateMany(_addition, _easy, count: 10, unique: false);
      for (var i = 0; i < 10; i++) {
        expect(gen.generateAt(_addition, _easy, index: i), sequence[i]);
      }
      expect(gen.nextIndexFor(_addition, _easy), 0);
      expect(() => gen.generateAt(_addition, _easy, index: -1),
          throwsArgumentError);
    });

    test('fromId rebuilds every question exactly', () {
      final gen = fakeGenerator(distractorCount: 3, includeLatex: true);
      final questions = [
        ...gen.generateMany(_addition, _easy, count: 20),
        ...gen.generateMany(_doubling, Difficulty.hard, count: 5),
        ...fakeGenerator(
                allowNegatives: true, distractorCount: 3, includeLatex: true)
            .generateMany(_addition, Difficulty.medium, count: 5),
      ];
      for (final q in questions) {
        expect(gen.fromId(q.id), q, reason: q.id);
      }
    });

    test('fromId uses the seed in the id, not the generator seed', () {
      final q = fakeGenerator(seed: 1234).generate(_addition, _easy);
      expect(fakeGenerator(seed: 99).fromId(q.id), q);
    });

    test('fromId uses this generator\'s distractor and LaTeX settings', () {
      final q = fakeGenerator(distractorCount: 3).generate(_addition, _easy);
      final plain = fakeGenerator().fromId(q.id);
      expect(content(plain), content(q));
      expect(plain.distractors, isEmpty);
    });

    test('fromId errors', () {
      final gen = fakeGenerator();
      expect(() => gen.fromId('nonsense'), throwsFormatException);
      expect(() => gen.fromId('v1:42:fractions:easy:0'), throwsArgumentError);
    });
  });

  group('variants (spec §7.7)', () {
    test('options change the seed and the id', () {
      final custom = MathsGenerator(
        config: GeneratorConfig(seed: 42),
        registry: GeneratorRegistry([FakeAdditionGenerator(maxOperand: 9)]),
      );
      final q = custom.generate(_addition, _easy);
      expect(q.id, 'v1:42:addition~m9:easy:0');
      final ops = q.metadata['operands']! as List<Object>;
      expect(ops.every((o) => (o as int) <= 9), isTrue);
      expect(custom.fromId(q.id), q);
    });

    test('fromId refuses a variant mismatch instead of guessing', () {
      final custom = MathsGenerator(
        config: GeneratorConfig(seed: 42),
        registry: GeneratorRegistry([FakeAdditionGenerator(maxOperand: 9)]),
      );
      final q = custom.generate(_addition, _easy);
      expect(
        () => fakeGenerator().fromId(q.id),
        throwsA(isA<StateError>()
            .having((e) => e.message, 'message', contains('m9'))),
      );
      final defaultQ = fakeGenerator().generate(_addition, _easy);
      expect(() => custom.fromId(defaultQ.id), throwsStateError);
    });

    test('registry.replace switches options', () {
      final gen = fakeGenerator();
      gen.registry.replace(FakeAdditionGenerator(maxOperand: 5));
      expect(gen.generate(_addition, _easy).id, contains('addition~m5'));
    });
  });

  group('repeats within a batch (spec §7.6)', () {
    test('unique batches have no repeats and skip indices', () {
      final gen = fakeGenerator();
      final batch = gen.generateMany(_addition, _easy, count: 200);
      expect(batch.map((q) => q.prompt).toSet(), hasLength(200));
      expect(gen.nextIndexFor(_addition, _easy), greaterThanOrEqualTo(200));
    });

    test('unique: false uses consecutive indices', () {
      final gen = fakeGenerator();
      final batch = gen.generateMany(_tiny, _easy, count: 10, unique: false);
      expect([for (final q in batch) q.parsedId.index],
          List.generate(10, (i) => i));
      expect(gen.nextIndexFor(_tiny, _easy), 10);
    });

    test('an exhausted pool repeats evenly and never loops forever', () {
      final batch = fakeGenerator().generateMany(_tiny, _easy, count: 30);
      expect(batch, hasLength(30));
      final counts = <String, int>{};
      for (final q in batch) {
        counts[q.prompt] = (counts[q.prompt] ?? 0) + 1;
      }
      expect(counts.keys, hasLength(3));
      expect(counts.values, everyElement(10));
      // Every block of three is the full set of distinct questions.
      for (var i = 0; i < 30; i += 3) {
        expect(
            batch.sublist(i, i + 3).map((q) => q.prompt).toSet(), hasLength(3));
      }
    });

    test('the next batch continues after the skipped indices', () {
      final gen = fakeGenerator();
      final first = gen.generateMany(_addition, _easy, count: 20);
      final second = gen.generateMany(_addition, _easy, count: 20);
      final lastIndex = first.last.parsedId.index;
      expect(second.first.parsedId.index, greaterThan(lastIndex));
    });

    test('count validation', () {
      final gen = fakeGenerator();
      expect(gen.generateMany(_addition, _easy, count: 0), isEmpty);
      expect(() => gen.generateMany(_addition, _easy, count: -1),
          throwsArgumentError);
      expect(
          gen.generateMany(_addition, _easy, count: 3),
          isA<List<Question>>()
              .having((l) => () => l.clear(), 'clear', throwsUnsupportedError));
    });
  });

  group('repeats across calls (spec §7.6, D75)', () {
    test('an empty or missing history changes nothing', () {
      for (final (topic, count, unique) in [
        (_addition, 20, true),
        (_tiny, 9, true), // runs out of questions
        (_tiny, 5, false),
      ]) {
        final plain = fakeGenerator()
            .generateMany(topic, _easy, count: count, unique: unique);
        final gen = fakeGenerator();
        final empty = gen.generateMany(topic, _easy,
            count: count, unique: unique, seenKeys: <String>{});
        expect(empty.map((q) => q.id), plain.map((q) => q.id),
            reason: '${topic.id} $count $unique');
        final next = fakeGenerator()
          ..generateMany(topic, _easy, count: count, unique: unique);
        expect(gen.nextIndexFor(topic, _easy), next.nextIndexFor(topic, _easy));
      }
    });

    test('the history is only changed when the whole call succeeds', () {
      final seen = <String>{'kept'};
      final gen = fakeGenerator();
      expect(
        () => gen.generateQuiz({_addition: 3, const CustomTopic('nope'): 1},
            difficulty: _easy, seenKeys: seen),
        throwsArgumentError,
      );
      expect(seen, {'kept'});
      expect(
        () => gen.generateMany(_addition, _easy,
            count: 2, seenKeys: const <String>{}),
        throwsUnsupportedError,
      );
    });

    test('questions seen before are skipped, and new ones are recorded', () {
      final seen = <String>{};
      final first = fakeGenerator()
          .generateMany(_addition, _easy, count: 20, seenKeys: seen);
      expect(seen, {for (final q in first) 'addition|${q.prompt}'});
      // The same seed again would give the same questions; the history
      // keeps them out.
      final gen = fakeGenerator();
      final second =
          gen.generateMany(_addition, _easy, count: 20, seenKeys: seen);
      final firstPrompts = first.map((q) => q.prompt).toSet();
      expect(second.where((q) => firstPrompts.contains(q.prompt)), isEmpty);
      expect(seen, hasLength(40));
      expect(second.map(gen.repeatKey).toSet(), hasLength(20));
    });

    test('repeatKey is the topic id and the dedupe key', () {
      final gen = fakeGenerator();
      final q = gen.generate(_addition, _easy);
      expect(gen.repeatKey(q), 'addition|${q.prompt}');
      expect(
        () => MathsGenerator(
          config: GeneratorConfig(seed: 1),
          registry: GeneratorRegistry(),
        ).repeatKey(q),
        throwsArgumentError,
      );
    });

    test('when everything has been seen, it allows them again but not twice',
        () {
      final seen = <String>{};
      fakeGenerator().generateMany(_tiny, _easy, count: 3, seenKeys: seen);
      expect(seen, hasLength(3));
      // Some questions are new, the rest seen: the new ones come first.
      final partial = {seen.first};
      final mixed = fakeGenerator()
          .generateMany(_tiny, _easy, count: 3, seenKeys: partial);
      final gen = fakeGenerator();
      expect(mixed.take(2).map(gen.repeatKey), isNot(contains(seen.first)));
      expect(mixed.map((q) => q.prompt).toSet(), hasLength(3));
      final again =
          fakeGenerator().generateMany(_tiny, _easy, count: 3, seenKeys: seen);
      expect(again, hasLength(3));
      expect(again.map((q) => q.prompt).toSet(), hasLength(3));
      // Longer than the pool: repeats spread evenly, as without a history.
      final long =
          fakeGenerator().generateMany(_tiny, _easy, count: 9, seenKeys: seen);
      final counts = <String, int>{};
      for (final q in long) {
        counts[q.prompt] = (counts[q.prompt] ?? 0) + 1;
      }
      expect(counts.values, everyElement(3));
    });

    test('unique: false still avoids the history, but not the batch', () {
      final seen = <String>{};
      final first =
          fakeGenerator().generateMany(_tiny, _easy, count: 1, seenKeys: seen);
      final rest = fakeGenerator()
          .generateMany(_tiny, _easy, count: 6, unique: false, seenKeys: seen);
      expect(rest, hasLength(6));
      expect(rest.map((q) => q.prompt), isNot(contains(first.single.prompt)));
      // Repeats within the batch are allowed, so the other two recur.
      expect(rest.map((q) => q.prompt).toSet(), hasLength(2));
    });

    test('a mostly seen pool still prefers the unseen questions', () {
      // 1,000 distinct additions; 980 of them already seen.
      final gen = fakeGenerator();
      final pool = gen.generateMany(_addition, _easy, count: 1000);
      final seen = {for (final q in pool.skip(20)) gen.repeatKey(q)};
      final unseen = {for (final q in pool.take(20)) gen.repeatKey(q)};
      final batch = fakeGenerator()
          .generateMany(_addition, _easy, count: 5, seenKeys: seen);
      expect(batch.map(gen.repeatKey).every(unseen.contains), isTrue);
    });

    test('generateQuiz shares one history between its topics', () {
      final seen = <String>{};
      final quiz = {_addition: 5, _doubling: 3, _tiny: 2};
      final a =
          fakeGenerator().generateQuiz(quiz, difficulty: _easy, seenKeys: seen);
      expect(seen, hasLength(10));
      final gen = fakeGenerator();
      final b = gen.generateQuiz(quiz, difficulty: _easy, seenKeys: seen);
      final keysA = a.map(gen.repeatKey).toSet();
      // The tiny pool has only 3 questions, so it may repeat; others not.
      expect(
        b
            .where((q) => q.topicId != _tiny.id)
            .map(gen.repeatKey)
            .where(keysA.contains),
        isEmpty,
      );
    });

    test('built-in topics: five calls of 10 never repeat a question', () {
      for (final topic in Topic.values) {
        final seen = <String>{};
        final gen = MathsGenerator(config: GeneratorConfig(seed: 75));
        for (var i = 0; i < 5; i++) {
          gen.generateMany(topic, Difficulty.medium, count: 10, seenKeys: seen);
        }
        expect(seen, hasLength(50), reason: topic.id);
      }
    });
  });

  group('generateQuiz', () {
    test('has the requested questions per topic, shuffled deterministically',
        () {
      List<Question> quiz({bool shuffle = true}) =>
          fakeGenerator().generateQuiz(
            {_addition: 5, _doubling: 3, _tiny: 2},
            difficulty: Difficulty.medium,
            shuffle: shuffle,
          );
      final q = quiz();
      expect(q, hasLength(10));
      expect(q.where((x) => x.topicId == 'addition'), hasLength(5));
      expect(q.where((x) => x.topicId == 'test_doubling'), hasLength(3));
      expect(q.where((x) => x.topicId == 'test_tiny_pool'), hasLength(2));
      expect(q.every((x) => x.difficulty == Difficulty.medium), isTrue);
      expect(quiz(), q, reason: 'deterministic');

      final ordered = quiz(shuffle: false);
      expect(ordered.map((x) => x.topicId).toList(), [
        ...List.filled(5, 'addition'),
        ...List.filled(3, 'test_doubling'),
        ...List.filled(2, 'test_tiny_pool'),
      ]);
      expect(q.toSet(), ordered.toSet());
      expect(q, isNot(ordered));
    });

    test('validates before generating anything', () {
      final gen = fakeGenerator();
      expect(
        () =>
            gen.generateQuiz({_addition: 2, _doubling: -1}, difficulty: _easy),
        throwsArgumentError,
      );
      expect(
        () => gen.generateQuiz(
          {_addition: 2, Topic.fractions: 1},
          difficulty: _easy,
        ),
        throwsArgumentError,
      );
      expect(gen.nextIndexFor(_addition, _easy), 0);
      expect(gen.generateQuiz({}, difficulty: _easy), isEmpty);
    });
  });

  group('distractors through the engine', () {
    for (var count = 1; count <= GeneratorConfig.maxDistractors; count++) {
      test('distractorCount $count', () {
        final gen = fakeGenerator(distractorCount: count);
        for (final q in gen.generateMany(_addition, _easy, count: 50)) {
          expect(q.distractors, hasLength(count));
          expect(q.distractors.map((d) => d.display).toSet(), hasLength(count));
          for (final d in q.distractors) {
            expect(d, isA<IntegerAnswer>());
            expect(q.answer.matches(d.display), isFalse);
            expect((d as IntegerAnswer).value, greaterThanOrEqualTo(0));
          }
          expect(q.choices, hasLength(count + 1));
          expect(q.choices[q.correctChoiceIndex], q.answer);
        }
      });
    }

    test('mistake-based candidates come first', () {
      final q = fakeGenerator(distractorCount: 1).generate(_addition, _easy);
      final sum = (q.answer as IntegerAnswer).value;
      expect(q.distractors.single, IntegerAnswer(sum + 10));
    });

    test('negative candidates are used only when negatives are allowed', () {
      final q = fakeGenerator(distractorCount: 6, allowNegatives: true)
          .generateMany(_addition, _easy, count: 20)
          .firstWhere((q) => (q.answer as IntegerAnswer).value > 0);
      final sum = (q.answer as IntegerAnswer).value;
      expect(q.distractors, contains(IntegerAnswer(-sum)));
    });

    test('generators without candidates get nearby values', () {
      final gen = MathsGenerator(
        config: GeneratorConfig(seed: 5, distractorCount: 6),
        registry: GeneratorRegistry([const FakeDoublingGenerator()]),
      );
      final q = gen.generate(_doubling, _easy);
      final value = (q.answer as IntegerAnswer).value;
      for (final d in q.distractors) {
        expect(
            ((d as IntegerAnswer).value - value).abs(), lessThanOrEqualTo(10));
      }
    });
  });

  group('fail fast (spec §7.8)', () {
    MathsGenerator withGenerator(QuestionGenerator g) => MathsGenerator(
          config: GeneratorConfig(seed: 1),
          registry: GeneratorRegistry([g]),
        );

    test('a generator returning the wrong id is a StateError', () {
      expect(
        () => withGenerator(const WrongIdGenerator())
            .generate(const CustomTopic('test_wrong_id'), _easy),
        throwsA(isA<StateError>()
            .having((e) => e.message, 'message', contains('ctx.question'))),
      );
    });

    test('bounded generation throws with the question id', () {
      expect(
        () => withGenerator(const ImpossibleGenerator())
            .generate(const CustomTopic('test_impossible'), _easy),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          allOf(contains('v1:1:test_impossible:easy:0'),
              contains('a number above 10')),
        )),
      );
    });

    test('verify() failures are caught in debug builds', () {
      expect(
        () => withGenerator(const WrongAnswerGenerator())
            .generate(const CustomTopic('test_wrong_answer'), _easy),
        throwsA(isA<AssertionError>()),
      );
    }, testOn: '!browser || chrome');

    test('unknown topics', () {
      final gen = fakeGenerator();
      expect(() => gen.generate(Topic.fractions, _easy), throwsArgumentError);
      expect(() => gen.generateMany(Topic.fractions, _easy, count: 1),
          throwsArgumentError);
    });

    test('the available built-in generators are registered by default', () {
      const available = [
        'addition',
        'subtraction',
        'multiplication',
        'division',
        'times_tables',
        'fractions',
        'percentages',
        'order_of_operations',
        'linear_equations',
        'word_problems',
        'decimals',
        'negative_numbers',
        'ratio',
        'area_and_perimeter',
        'angles',
        'circles',
        'statistics',
        'powers_and_roots',
        'factors_and_primes',
        'sequences',
        'expanding_brackets',
        'factorising',
        'quadratic_equations',
      ];
      expect(builtInGenerators().map((g) => g.topic.id), available);
      expect(MathsGenerator().registry.topicIds, available);
      expect(
        builtInGenerators().map((g) => g.variant),
        everyElement(isEmpty),
      );
      // Each call gives a fresh list, so registries never share state.
      expect(builtInGenerators(), isNot(same(builtInGenerators())));
    });
  });

  group('property: any question can be rebuilt from its id', () {
    test('random seeds, topics, difficulties and indices', () {
      final rng = SeededRandom(2026);
      for (var i = 0; i < 300; i++) {
        final gen = fakeGenerator(
          seed: rng.nextUint32(),
          distractorCount: rng.nextIntInRange(0, 6),
          allowNegatives: rng.nextBool(),
          includeLatex: rng.nextBool(),
        );
        final topic = rng.pick(<TopicKey>[_addition, _doubling, _tiny]);
        final difficulty = rng.pick(Difficulty.values);
        final q = gen.generateAt(topic, difficulty,
            index: rng.nextIntInRange(0, 1000000));
        expect(gen.fromId(q.id), q);
        final json = jsonDecode(jsonEncode(q.toJson())) as Map<String, dynamic>;
        expect(Question.fromJson(json), q);
      }
    });
  });
}

/// Always adds LaTeX, to check the engine strips it when not requested.
final class _AlwaysLatexGenerator extends QuestionGenerator {
  @override
  TopicKey get topic => Topic.addition;

  @override
  String describe(Difficulty difficulty) => '';

  @override
  Question generate(QuestionContext ctx) => ctx.question(
        prompt: 'What is 1 + 1?',
        latex: '1 + 1',
        answer: IntegerAnswer(2),
        steps: [SolutionStep('Add.', expression: '1 + 1 = 2', latex: '1+1=2')],
      );
}
