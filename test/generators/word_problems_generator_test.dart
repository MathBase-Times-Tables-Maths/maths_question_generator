@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

List<int> _numbers(Question q) =>
    (q.metadata['numbers']! as List<Object>).cast<int>();

String _kind(Question q) => q.metadata['kind']! as String;

Question _make(String kind, List<int> numbers, Answer answer) => Question(
      id: 'v1:1:word_problems:hard:1',
      topicId: 'word_problems',
      difficulty: Difficulty.hard,
      prompt: '?',
      answer: answer,
      steps: [SolutionStep('.')],
      metadata: {'kind': kind, 'numbers': numbers},
    );

List<Question> _withOptions(
  WordProblemsOptions options,
  Difficulty d, {
  int count = 300,
}) =>
    MathsGenerator(
      config: GeneratorConfig(seed: 4, distractorCount: 3),
      registry: GeneratorRegistry([WordProblemsGenerator(options: options)]),
    ).generateMany(Topic.wordProblems, d, count: count, unique: false);

void main() {
  final generator = WordProblemsGenerator();

  List<String> distractors(Question q) {
    final ctx = QuestionContext(
      questionId: QuestionId.parse(q.id),
      config: GeneratorConfig(seed: 1),
      strings: const EnglishMathsStrings(),
    );
    return [for (final a in generator.distractorCandidates(q, ctx)) a.display];
  }

  group('WordProblemsGenerator', () {
    sharedGeneratorTests(
      Topic.wordProblems,
      generator,
      negativesPossible: (_) => false,
      wordPrompt: (_) => true,
      check: (q, d, negatives) {
        final n = _numbers(q);
        expect(n.every((v) => v >= 0), isTrue, reason: q.prompt);
        expect(q.prompt, endsWith('?'));
        switch (d) {
          case Difficulty.easy:
            expect(_kind(q), anyOf('more', 'away', 'together', 'compare'));
            final answer = intAnswer(q);
            expect([...n, answer].every((v) => v >= 1 && v <= 20), isTrue,
                reason: q.prompt);
            expect((q.answer as IntegerAnswer).unit, isNull);
            expect(q.steps, hasLength(2));
          case Difficulty.medium:
            expect(_kind(q), anyOf('packs', 'share', 'more_then_away', 'rows'));
            final answer = intAnswer(q);
            expect(answer, inInclusiveRange(1, 100));
            expect(n.every((v) => v <= 100), isTrue, reason: q.prompt);
            expect(q.steps, hasLength(3));
            expect((q.answer as IntegerAnswer).unit, isNull);
          case Difficulty.hard:
            switch (_kind(q)) {
              case 'change':
                final [count, price, note] = n;
                expect(count, inInclusiveRange(2, 6));
                expect(note, anyOf(5, 10, 20));
                expect(count * price, lessThan(note * 100));
                expect((q.answer as MoneyAnswer).currency, 'GBP');
              case 'two_items':
                expect(q.answer, isA<MoneyAnswer>());
              case 'end_time':
                final [start, length] = n;
                expect(start % 5, 0);
                expect(length % 5, 0);
                expect(start, greaterThanOrEqualTo(7 * 60));
                expect(start + length, lessThanOrEqualTo(21 * 60));
                expect(q.answer, isA<ClockTimeAnswer>());
              case 'time_between':
                final [start, end] = n;
                expect(start, greaterThanOrEqualTo(7 * 60));
                expect(end, lessThanOrEqualTo(21 * 60));
                expect(end, greaterThan(start));
                expect(q.answer, isA<DurationAnswer>());
              case 'total_time':
                expect(q.answer, isA<DurationAnswer>());
              case 'measure_left' || 'measure_total':
                final unit = (q.answer as IntegerAnswer).unit;
                expect(unit, anyOf('g', 'ml', 'cm'));
                expect(
                    q.prompt,
                    contains(switch (unit) {
                      'g' => 'grams',
                      'ml' => 'millilitres',
                      _ => 'centimetres',
                    }));
              default:
                fail('unexpected kind ${_kind(q)}');
            }
        }
      },
    );

    test('every kind appears', () {
      final kinds = {
        for (final d in Difficulty.values)
          for (final q in sample(Topic.wordProblems, d, count: 400)) _kind(q),
      };
      expect(kinds, hasLength(15));
    });

    test('names are varied and the people in a story are different', () {
      final named = sample(Topic.wordProblems, Difficulty.easy, count: 400);
      final firsts = {
        for (final q in named) q.prompt.split(' ').first,
      };
      expect(firsts.length, greaterThanOrEqualTo(15));
      for (final q in named.where((q) => _kind(q) == 'more')) {
        final words = q.prompt.split(' ');
        expect(words[4], isNot(words.first), reason: q.prompt);
      }
    });

    test('the spec example: change from a £10 note', () {
      final q = _withOptions(
        WordProblemsOptions(contexts: {WordContext.money}),
        Difficulty.hard,
      ).firstWhere((q) => _kind(q) == 'change' && _numbers(q)[2] == 10);
      final [count, price, _] = _numbers(q);
      final cost = count * price;
      expect(q.steps.map((s) => s.explanation).first,
          startsWith('Find the cost of the '));
      expect(q.steps.first.explanation, contains(': $count × '));
      expect(
          q.steps[1].explanation, startsWith('Take the cost away from £10: '));
      expect(q.steps.last.explanation, endsWith('change.'));
      expect((q.answer as MoneyAnswer).minorUnits, 1000 - cost);
      expect(q.prompt, contains('pays with a £10 note'));
    });

    test('a dear extra item is still sold within a £20 note', () {
      final options = WordProblemsOptions(
        contexts: {WordContext.money},
        extraItems: [WordItem('bike', 'bikes', minPrice: 999, maxPrice: 999)],
      );
      final bikes = _withOptions(options, Difficulty.hard, count: 600)
          .where((q) => q.prompt.contains('bikes at') && _kind(q) == 'change');
      expect(bikes, isNotEmpty);
      for (final q in bikes) {
        expect(q.prompt, contains('£20 note'));
      }
    });

    test('measures: the story and the question name the same thing', () {
      final measures = _withOptions(
        WordProblemsOptions(contexts: {WordContext.measures}),
        Difficulty.hard,
      );
      for (final q in measures) {
        final stuff = RegExp(r'How much (\w+)').firstMatch(q.prompt)!.group(1)!;
        final story = q.prompt.substring(0, q.prompt.indexOf('How much'));
        expect(story, contains(stuff), reason: q.prompt);
        expect(q.steps.last.explanation, contains(stuff));
      }
    });

    test('a bare 12-hour end time is accepted', () {
      final q = _withOptions(
        WordProblemsOptions(contexts: {WordContext.time}),
        Difficulty.hard,
      ).firstWhere((q) => _kind(q) == 'end_time');
      final answer = q.answer as ClockTimeAnswer;
      expect(answer.matches(answer.display.split(' ').first), isTrue);
    });

    test('repeats are judged on the numbers only', () {
      final q = sample(Topic.wordProblems, Difficulty.easy, count: 1).single;
      final renamed = Question(
        id: q.id,
        topicId: q.topicId,
        difficulty: q.difficulty,
        prompt: 'Someone else, other things.',
        answer: q.answer,
        steps: q.steps,
        metadata: q.metadata,
      );
      expect(generator.dedupeKey(renamed), generator.dedupeKey(q));
    });

    test('verify rejects wrong answers and broken stories', () {
      expect(
          generator.verify(_make('more', [7, 5], IntegerAnswer(12))), isTrue);
      expect(
          generator.verify(_make('more', [7, 5], IntegerAnswer(13))), isFalse);
      expect(generator.verify(_make('away', [5, 5], IntegerAnswer(0))), isFalse,
          reason: 'never zero');
      expect(generator.verify(_make('share', [10, 3, 1], IntegerAnswer(2))),
          isFalse,
          reason: 'not shared equally');
      expect(generator.verify(_make('share', [10, 0, 1], IntegerAnswer(2))),
          isFalse);
      expect(generator.verify(_make('nope', [1], IntegerAnswer(1))), isFalse);
      expect(
          generator.verify(_make('more', [-1, 5], IntegerAnswer(4))), isFalse);
      expect(
        generator
            .verify(_make('measure_left', [1, 2, 3, 350], IntegerAnswer(950))),
        isFalse,
        reason: 'the answer has its unit',
      );
      expect(
        generator.verify(_make(
            'measure_left', [1, 2, 3, 350], IntegerAnswer(950, unit: 'ml'))),
        isTrue,
      );
      expect(
        generator.verify(_make('change', [3, 145, 10], MoneyAnswer(565))),
        isTrue,
      );
      expect(
        generator.verify(_make('end_time', [915, 110], ClockTimeAnswer(1025))),
        isTrue,
      );
      expect(
        generator
            .verify(_make('time_between', [645, 800], DurationAnswer(155))),
        isTrue,
      );
      expect(
        generator.verify(_make('more', [7, 5], IntegerAnswer(12, unit: 'g'))),
        isFalse,
      );
      expect(
        generator.verify(_make('more', [7, 5], FractionAnswer(12, 1))),
        isFalse,
      );
    });

    test('verify checks the answer type for each kind', () {
      bool v(String kind, List<int> n, Answer a) =>
          generator.verify(_make(kind, n, a));
      expect(v('change', [3, 145, 10], IntegerAnswer(565)), isFalse);
      expect(
          v('change', [3, 145, 10], MoneyAnswer(565, currency: 'USD')), isFalse,
          reason: 'the currency in the options');
      expect(v('two_items', [2, 150, 1, 75], MoneyAnswer(375)), isTrue);
      expect(v('end_time', [915, 110], DurationAnswer(1025)), isFalse);
      expect(v('time_between', [645, 800], ClockTimeAnswer(155)), isFalse);
      expect(v('total_time', [85, 60], DurationAnswer(145)), isTrue);
      expect(v('total_time', [85, 60], IntegerAnswer(145)), isFalse);
      expect(v('more', [7, 5], IntegerAnswer(12, variable: 'x')), isFalse);
      expect(v('measure_total', [0, 1, 2, 300], IntegerAnswer(1600, unit: 'g')),
          isTrue);
      expect(
          v('measure_total', [0, 1, 2, 300], IntegerAnswer(1600, unit: 'ml')),
          isFalse,
          reason: 'grams, not millilitres');
    });

    test('verify returns false for broken metadata instead of throwing', () {
      bool v(String kind, List<int> n) =>
          generator.verify(_make(kind, n, IntegerAnswer(1)));
      expect(v('more', [7]), isFalse);
      expect(v('two_items', [2, 150, 1]), isFalse);
      expect(v('packs', [4, 6, 5, 1]), isFalse);
      expect(v('measure_left', [3, 2, 3, 350]), isFalse);
      expect(v('measure_total', []), isFalse);
      expect(
        generator.verify(Question(
          id: 'v1:1:word_problems:hard:1',
          topicId: 'word_problems',
          difficulty: Difficulty.hard,
          prompt: '?',
          answer: IntegerAnswer(1),
          steps: [SolutionStep('.')],
          metadata: const {'kind': 'more'},
        )),
        isFalse,
      );
      expect(
        generator.verify(Question(
          id: 'v1:1:word_problems:hard:1',
          topicId: 'word_problems',
          difficulty: Difficulty.hard,
          prompt: '?',
          answer: IntegerAnswer(12),
          steps: [SolutionStep('.')],
          metadata: const {
            'kind': 'more',
            'numbers': ['7', 5],
          },
        )),
        isFalse,
      );
    });

    test('time steps have expressions and LaTeX', () {
      final hard = _withOptions(
          WordProblemsOptions(contexts: {WordContext.time}), Difficulty.hard);
      final seen = <String>{};
      for (final q in hard) {
        seen.add(q.metadata['kind']! as String);
        for (final step in q.steps.where((s) => s.expression != null)) {
          expect(step.expression, matches(RegExp(r'(am|pm|minutes?|hours?)$')));
        }
        expect(q.steps.where((s) => s.expression != null), isNotEmpty,
            reason: q.prompt);
      }
      expect(seen, {'end_time', 'time_between', 'total_time'});
    });
  });

  group('options', () {
    test('defaults have an empty variant', () {
      expect(WordProblemsOptions().variant, isEmpty);
      expect(WordProblemsOptions(), WordProblemsOptions.defaults);
    });

    test('variants encode currency, contexts, names and items', () {
      final options = WordProblemsOptions(
        currency: 'EUR',
        contexts: {WordContext.time, WordContext.money},
        extraNames: ['Zoë', 'Ade'],
        extraItems: [WordItem('kite', 'kites', minPrice: 300, maxPrice: 900)],
      );
      expect(options.variant,
          matches(RegExp(r'^ceur-xmt-n[0-9a-f]{8}-i[0-9a-f]{8}$')));
      expect(options.contexts, [WordContext.money, WordContext.time]);
      expect(options.extraNames, ['Ade', 'Zoë']);
      // The order names are given in does not matter.
      expect(
        WordProblemsOptions(
          currency: 'EUR',
          contexts: {WordContext.money, WordContext.time},
          extraNames: ['Ade', 'Zoë'],
          extraItems: [WordItem('kite', 'kites', minPrice: 300, maxPrice: 900)],
        ),
        options,
      );
      expect(WordProblemsOptions(extraNames: ['Ade']).variant,
          isNot(WordProblemsOptions(extraNames: ['Bea']).variant));
      expect(options.toString(), contains('ceur'));
      expect(options.hashCode, options.variant.hashCode);
    });

    test('invalid options throw', () {
      expect(() => WordProblemsOptions(currency: 'XYZ'), throwsArgumentError);
      expect(() => WordProblemsOptions(contexts: {}), throwsArgumentError);
      expect(
          () => WordProblemsOptions(extraNames: ['Ben']), throwsArgumentError,
          reason: 'already built in');
      expect(() => WordProblemsOptions(extraNames: ['Ade', 'Ade']),
          throwsArgumentError);
      expect(() => WordProblemsOptions(extraNames: ['Ade', 'ADE']),
          throwsArgumentError,
          reason: 'case does not make a new name');
      expect(
          () => WordProblemsOptions(extraNames: ['ben']), throwsArgumentError,
          reason: 'Ben is built in');
      for (final bad in ['', ' Ade', 'Ade ', 'R2D2', 'a' * 31, 'Ade!']) {
        expect(
            () => WordProblemsOptions(extraNames: [bad]), throwsArgumentError,
            reason: bad);
      }
      expect(() => WordItem('kite', ''), throwsArgumentError);
      expect(() => WordItem('kite', 'kites', minPrice: 5), throwsArgumentError);
      expect(() => WordItem('kite', 'kites', minPrice: 9, maxPrice: 5),
          throwsArgumentError);
      expect(() => WordItem('kite', 'kites', minPrice: 0, maxPrice: 5),
          throwsArgumentError);
      expect(() => WordItem('bike', 'bikes', minPrice: 1500, maxPrice: 9000),
          throwsArgumentError,
          reason: 'two must cost less than a £20 note');
      expect(WordItem('bike', 'bikes', minPrice: 999, maxPrice: 999).maxPrice,
          999);
      for (final (one, many) in [('apple', 'pears'), ('pear', 'Apples')]) {
        expect(() => WordProblemsOptions(extraItems: [WordItem(one, many)]),
            throwsArgumentError,
            reason: 'apples are built in');
      }
      // Combining marks: Devanagari, and Zoë typed with a separate accent.
      for (final name in ['प्रिया', 'Zoe\u0308']) {
        expect(WordProblemsOptions(extraNames: [name]).extraNames, [name]);
      }
      expect(
        () => WordProblemsOptions(
          extraItems: [WordItem('kite', 'kites'), WordItem('kite', 'kitez')],
        ),
        throwsArgumentError,
      );
      for (final second in [
        WordItem('Kite', 'Kites'),
        WordItem('kitez', 'kites'),
      ]) {
        expect(
          () => WordProblemsOptions(
            extraItems: [WordItem('kite', 'kites'), second],
          ),
          throwsArgumentError,
          reason: '$second',
        );
      }
      expect(
          WordItem("O'Neill-style hat", 'hats').singular, "O'Neill-style hat");
      final kite = WordItem('kite', 'kites', minPrice: 3, maxPrice: 9);
      expect(kite, WordItem('kite', 'kites', minPrice: 3, maxPrice: 9));
      expect(kite, isNot(WordItem('kite', 'kites')));
      expect(kite.hashCode, kite.canonical.hashCode);
      expect(kite.toString(), 'WordItem(kite|kites|3|9)');
      const noun = ItemNoun('kite', 'kites');
      expect(noun, const ItemNoun('kite', 'kites'));
      expect(noun.hashCode, const ItemNoun('kite', 'kites').hashCode);
      expect(noun.toString(), 'ItemNoun(kite, kites)');
      expect(() => const EnglishMathsStrings().itemNoun('dragon'),
          throwsArgumentError);
      expect(const EnglishMathsStrings().formatNote(20, 'USD'), r'$20');
    });

    test('contexts limit hard questions only', () {
      final money = _withOptions(
          WordProblemsOptions(contexts: {WordContext.money}), Difficulty.hard);
      expect(money.map(_kind).toSet(), {'change', 'two_items'});
      final measures = _withOptions(
          WordProblemsOptions(contexts: {WordContext.measures}),
          Difficulty.hard);
      expect(measures.map(_kind).toSet(), {'measure_left', 'measure_total'});
      final easy = _withOptions(
          WordProblemsOptions(contexts: {WordContext.money}), Difficulty.easy);
      expect(easy.map(_kind).toSet(), {'more', 'away', 'together', 'compare'});
    });

    test('currency, extra names and extra items are used', () {
      final options = WordProblemsOptions(
        currency: 'EUR',
        contexts: {WordContext.money},
        extraNames: ['Zoë'],
        extraItems: [WordItem('kite', 'kites', minPrice: 300, maxPrice: 900)],
      );
      final hard = _withOptions(options, Difficulty.hard, count: 500);
      expect(hard.every((q) => (q.answer as MoneyAnswer).currency == 'EUR'),
          isTrue);
      expect(hard.any((q) => q.prompt.contains('€')), isTrue);
      expect(hard.any((q) => q.prompt.contains('kites')), isTrue);
      expect(hard.any((q) => q.prompt.contains('Zoë')), isTrue);
      expect(hard.any((q) => q.prompt.contains('€5 note')), isTrue);
      // An unpriced extra item is counted but never sold.
      final counted = WordProblemsOptions(
        contexts: {WordContext.money},
        extraItems: [WordItem('pebble', 'pebbles')],
      );
      expect(
        _withOptions(counted, Difficulty.medium, count: 500)
            .any((q) => q.prompt.contains('pebbles')),
        isTrue,
      );
      expect(
        _withOptions(counted, Difficulty.hard, count: 500)
            .any((q) => q.prompt.contains('pebble')),
        isFalse,
      );
    });

    test('a price range with no multiple of 5 still gives prices', () {
      final options = WordProblemsOptions(
        contexts: {WordContext.money},
        extraItems: [WordItem('gem', 'gems', minPrice: 1, maxPrice: 3)],
      );
      final gems = _withOptions(options, Difficulty.hard, count: 800)
          .where((q) => q.prompt.contains('gems at'));
      expect(gems, isNotEmpty);
      for (final q in gems) {
        expect(q.prompt, matches(RegExp(r'gems at [123]p each')));
      }
    });

    test('fromId needs the same options', () {
      final custom = MathsGenerator(
        config: GeneratorConfig(seed: 1),
        registry: GeneratorRegistry([
          WordProblemsGenerator(
            options: WordProblemsOptions(extraNames: ['Ade']),
          ),
        ]),
      );
      final q = custom.generate(Topic.wordProblems, Difficulty.easy);
      expect(q.id, contains('word_problems~n'));
      expect(custom.fromId(q.id), q);
      expect(() => MathsGenerator().fromId(q.id), throwsStateError);
    });
  });

  group('word-problem distractors', () {
    test('13 − 5: wrong operation 18 and forgot to exchange 12', () {
      expect(
        distractors(_make('away', [13, 5], IntegerAnswer(8))).take(2),
        ['18', '12'],
      );
    });

    test('4 packs of 6, gives away 5: stopped after the first step is 24', () {
      expect(distractors(_make('packs', [4, 6, 5], IntegerAnswer(19))).first,
          '24');
    });

    test('change: the cost, then the price of one item (D56)', () {
      expect(
        distractors(_make('change', [3, 145, 10], MoneyAnswer(565))),
        ['£4.35', '£8.55', '£565.00'],
      );
    });

    test('two items: forgot to carry pence', () {
      expect(
        distractors(_make('two_items', [1, 375, 1, 150], MoneyAnswer(525))),
        containsAll(['£3.75', '£4.25', '£2.25']),
      );
      // 3 at 50p and 3 at 40p: one of each is 90p (D56).
      expect(
        distractors(_make('two_items', [3, 50, 3, 40], MoneyAnswer(270))),
        contains('90p'),
      );
    });

    test('end time: forgot to change the hour, am/pm, hours only', () {
      // 10:50 am + 1 hour 30 minutes = 12:20 pm.
      expect(
        distractors(_make('end_time', [650, 90], ClockTimeAnswer(740))),
        // Then an hour out and 5 minutes out (D56).
        ['11:20 am', '12:20 am', '11:50 am', '11:20 am', '12:15 pm'],
      );
    });

    test('time between: the 100-minute hour and the first span', () {
      // 1:45 pm to 3:10 pm is 1 hour 25 minutes.
      expect(
        distractors(_make('time_between', [825, 910], DurationAnswer(85))),
        ['2 hours 5 minutes', '15 minutes', '25 minutes', '1 hour 20 minutes'],
      );
    });

    test('total time: subtracted, and minutes carried at 100', () {
      // 55 minutes + 1 hour 50 minutes = 2 hours 45 minutes.
      expect(
        distractors(_make('total_time', [55, 110], DurationAnswer(165))),
        [
          '55 minutes',
          '2 hours 5 minutes',
          '1 hour 45 minutes',
          '2 hours 40 minutes',
        ],
      );
    });

    test('measures: stopped, conversion slip, not converting', () {
      // 2 l − 3 × 350 ml = 950 ml.
      expect(
        distractors(_make(
            'measure_left', [1, 2, 3, 350], IntegerAnswer(950, unit: 'ml'))),
        ['1,050 ml', '−850 ml', '−1,048 ml', '3,050 ml', '949 ml'],
      );
      // 1 m + 4 × 20 cm = 180 cm.
      expect(
        distractors(_make(
            'measure_total', [2, 1, 4, 20], IntegerAnswer(180, unit: 'cm'))),
        ['80 cm', '90 cm', '81 cm', '20 cm', '179 cm'],
      );
    });
  });
}
