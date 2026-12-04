import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'fakes.dart';

void main() {
  group('GeneratorRegistry', () {
    test('register, lookup and listing', () {
      final r = fakeRegistry();
      expect(r.topicIds, ['addition', 'test_doubling', 'test_tiny_pool']);
      expect(r.generators, hasLength(3));
      expect(r.contains(Topic.addition), isTrue);
      expect(r.contains(Topic.fractions), isFalse);
      expect(r[Topic.addition], isA<FakeAdditionGenerator>());
      expect(r.byId('test_doubling'), isA<FakeDoublingGenerator>());
      expect(() => r.topicIds.add('x'), throwsUnsupportedError);
      expect(() => r.generators.clear(), throwsUnsupportedError);
    });

    test('duplicates are rejected; replace swaps deliberately', () {
      final r = fakeRegistry();
      expect(
        () => r.register(FakeAdditionGenerator(maxOperand: 9)),
        throwsA(isA<ArgumentError>()
            .having((e) => e.message, 'message', contains('replace()'))),
      );
      expect(
          () => GeneratorRegistry([
                const TinyPoolGenerator(),
                const TinyPoolGenerator(),
              ]),
          throwsArgumentError);
      r.replace(FakeAdditionGenerator(maxOperand: 9));
      expect(r[Topic.addition].variant, 'm9');
      r.replace(const WrongAnswerGenerator()); // adds when absent
      expect(r.topicIds, contains('test_wrong_answer'));
    });

    test('unregister', () {
      final r = fakeRegistry();
      expect(r.unregister(Topic.addition), isTrue);
      expect(r.unregister(Topic.addition), isFalse);
      expect(r.contains(Topic.addition), isFalse);
    });

    test('unknown topics list what is registered', () {
      expect(
        () => fakeRegistry().byId('fractions'),
        throwsA(isA<ArgumentError>().having((e) => e.message, 'message',
            contains('addition, test_doubling, test_tiny_pool'))),
      );
      expect(() => GeneratorRegistry()[Topic.addition], throwsArgumentError);
    });

    test('invalid topic ids and variants are rejected', () {
      final r = GeneratorRegistry();
      expect(() => r.register(const BadTopicGenerator()), throwsArgumentError);
      expect(() => r.replace(const BadTopicGenerator()), throwsArgumentError);
      expect(
          () => r.register(const BadVariantGenerator()), throwsArgumentError);
      expect(() => r.replace(const BadVariantGenerator()), throwsArgumentError);
      expect(r.topicIds, isEmpty);
    });
  });

  group('QuestionGenerator defaults', () {
    test('no variant, no candidates, prompt dedupe, verify passes', () {
      const g = FakeDoublingGenerator();
      final ctx = _ctx('test_doubling');
      final q = g.generate(ctx);
      expect(g.variant, '');
      expect(g.distractorCandidates(q, ctx), isEmpty);
      expect(g.dedupeKey(q), q.prompt);
      expect(g.verify(q), isTrue);
      expect(g.describe(Difficulty.easy), isNotEmpty);
    });
  });

  group('QuestionContext', () {
    test('exposes the id, difficulty, index and config', () {
      final ctx =
          _ctx('addition', index: 7, allowNegatives: true, includeLatex: true);
      expect(ctx.id, 'v1:42:addition:hard:7:neg');
      expect(ctx.difficulty, Difficulty.hard);
      expect(ctx.index, 7);
      expect(ctx.allowNegatives, isTrue);
      expect(ctx.includeLatex, isTrue);
      expect(ctx.strings, isA<EnglishMathsStrings>());
    });

    test('rng is derived from the seed key only', () {
      final a = _ctx('addition', includeLatex: true);
      final b = _ctx('addition');
      expect(a.rng.nextUint32(), b.rng.nextUint32());
      expect(_ctx('addition', index: 1).rng.nextUint32(),
          isNot(_ctx('addition').rng.nextUint32()));
    });

    test('fork is stable, independent and does not advance rng', () {
      final ctx = _ctx('addition');
      final reference = _ctx('addition').rng.nextUint32();
      final f1 = ctx.fork('distractors').nextUint32();
      final f2 = ctx.fork('distractors').nextUint32();
      expect(f1, f2);
      expect(ctx.fork('other').nextUint32(), isNot(f1));
      expect(ctx.rng.nextUint32(), reference);
    });

    test('withForkedRng keeps everything but the stream', () {
      final ctx = _ctx('addition', includeLatex: true);
      final forked = ctx.withForkedRng('distractors');
      expect(forked.id, ctx.id);
      expect(forked.config, same(ctx.config));
      expect(forked.strings, same(ctx.strings));
      expect(forked.rng.nextUint32(), ctx.fork('distractors').nextUint32());
    });

    test('retry returns the first success or fails with the id', () {
      final ctx = _ctx('addition');
      var calls = 0;
      expect(ctx.retry(() => ++calls == 3 ? 'ok' : null), 'ok');
      expect(calls, 3);

      calls = 0;
      expect(
        () => ctx.retry<int>(() {
          calls++;
          return null;
        }),
        throwsA(isA<StateError>().having((e) => e.message, 'message',
            'Could not generate v1:42:addition:hard:0 after 1000 attempts')),
      );
      expect(calls, QuestionContext.maxAttempts);
    });

    test('question() fills in the id, topic and difficulty', () {
      final ctx = _ctx('addition', index: 3);
      final q = ctx.question(
        prompt: 'What is 1 + 1?',
        latex: '1 + 1',
        answer: IntegerAnswer(2),
        steps: [SolutionStep('Add.')],
        metadata: {'k': 1},
      );
      expect(q.id, ctx.id);
      expect(q.topicId, 'addition');
      expect(q.difficulty, Difficulty.hard);
      expect(q.latex, '1 + 1');
      expect(q.metadata, {'k': 1});
      expect(q.distractors, isEmpty);
    });
  });
}

QuestionContext _ctx(
  String topicId, {
  int index = 0,
  bool allowNegatives = false,
  bool includeLatex = false,
}) =>
    QuestionContext(
      questionId: QuestionId(
        seed: 42,
        topicId: topicId,
        difficulty: Difficulty.hard,
        index: index,
        allowNegatives: allowNegatives,
      ),
      config: GeneratorConfig(
        seed: 42,
        allowNegatives: allowNegatives,
        includeLatex: includeLatex,
      ),
    );
