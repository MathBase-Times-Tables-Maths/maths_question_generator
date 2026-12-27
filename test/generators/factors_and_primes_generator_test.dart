@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:maths_question_generator/src/engine/distractor_pipeline.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

String _kind(Question q) => q.metadata['kind']! as String;

List<int> _numbers(Question q) => (q.metadata['numbers']! as List).cast<int>();

/// The whole numbers printed in [text].
List<int> _printed(String text) => [
      for (final m in RegExp(r'\d[\d,]*').allMatches(text))
        int.parse(m[0]!.replaceAll(',', '')),
    ];

/// The factors, highest common factor and lowest common multiple by trying
/// every number, with no help from the generator.
List<int> _factors(int n) => [
      for (var d = 1; d <= n; d++)
        if (n % d == 0) d,
    ];

int _hcf(List<int> n) =>
    _factors(n.first).lastWhere((d) => n.every((x) => x % d == 0));

int _lcm(List<int> n) {
  var m = n.last;
  while (n.any((x) => m % x != 0)) {
    m += n.last;
  }
  return m;
}

const _digits = '⁰¹²³⁴⁵⁶⁷⁸⁹';

/// Works out a product of powers as printed, such as `2³ × 3`.
int _product(String text) {
  var value = 1;
  for (final factor in text.split(' × ')) {
    final last = factor[factor.length - 1];
    final power = _digits.indexOf(last);
    final base =
        int.parse(power < 0 ? factor : factor.substring(0, factor.length - 1));
    for (var i = 0; i < (power < 0 ? 1 : power); i++) {
      value *= base;
    }
  }
  return value;
}

void main() {
  final generator = FactorsAndPrimesGenerator();

  Question made(
    Map<String, Object> metadata,
    int answer, {
    int? powerBase,
    String? unit,
  }) {
    final real =
        sample(Topic.factorsAndPrimes, Difficulty.easy, count: 1).single;
    return Question(
      id: real.id,
      topicId: real.topicId,
      difficulty: real.difficulty,
      prompt: real.prompt,
      answer: IntegerAnswer(answer, powerBase: powerBase, unit: unit),
      steps: real.steps,
      metadata: metadata,
    );
  }

  List<String> candidatesOf(Question q) {
    final ctx = QuestionContext(
      questionId: q.parsedId,
      config: GeneratorConfig(seed: 1),
    ).withForkedRng('distractors');
    return [for (final c in generator.distractorCandidates(q, ctx)) c.display];
  }

  List<String> candidates(Map<String, Object> metadata, int answer) =>
      candidatesOf(made(metadata, answer));

  group('FactorsAndPrimesGenerator', () {
    sharedGeneratorTests(
      Topic.factorsAndPrimes,
      generator,
      negativesPossible: (d) => false,
      wordPrompt: (q) => true,
      check: (q, d, negatives) {
        final answer = intAnswer(q);
        expect(answer, greaterThan(0), reason: q.id);
        expect(
          _kind(q),
          switch (d) {
            Difficulty.easy => anyOf('hcf', 'lcm', 'next_prime'),
            Difficulty.medium => anyOf('hcf', 'lcm', 'factor_count'),
            Difficulty.hard =>
              anyOf('hcf', 'lcm', 'prime_factors', 'missing_power', 'story'),
          },
          reason: q.id,
        );
        final printed = _printed(q.prompt);
        switch (_kind(q)) {
          case 'hcf':
            expect(printed, _numbers(q), reason: q.prompt);
            expect(q.prompt, contains('highest common factor'));
            expect(answer, _hcf(printed), reason: q.prompt);
            expect(answer, inExclusiveRange(1, printed.first));
          case 'lcm':
            expect(printed, _numbers(q), reason: q.prompt);
            expect(q.prompt, contains('lowest common multiple'));
            expect(answer, _lcm(printed), reason: q.prompt);
            expect(answer, greaterThan(printed.last), reason: q.prompt);
          case 'story':
            expect(printed, _numbers(q), reason: q.prompt);
            final lcm = q.prompt.contains('together');
            expect(answer, lcm ? _lcm(printed) : _hcf(printed));
          case 'next_prime':
            final n = printed.single;
            expect(n, inInclusiveRange(4, 50));
            expect(_factors(answer), [1, answer]);
            for (var x = n + 1; x < answer; x++) {
              expect(_factors(x).length, greaterThan(2), reason: q.prompt);
            }
          case 'factor_count':
            expect(answer, _factors(printed.single).length, reason: q.prompt);
          case 'prime_factors':
            final m = RegExp(r'^A = (.+) and B = (.+?)\. ').firstMatch(
              q.prompt,
            )!;
            final n = [_product(m[1]!), _product(m[2]!)]..sort();
            expect(answer, q.prompt.contains('highest') ? _hcf(n) : _lcm(n),
                reason: q.prompt);
            // Neither number is the answer.
            expect(n, isNot(contains(answer)), reason: q.prompt);
          default:
            final m = RegExp(r'^([\d,]+) = (.+) × (\d) to the power of what\?$')
                .firstMatch(q.prompt)!;
            var value = _product(m[2]!);
            for (var i = 0; i < answer; i++) {
              value *= int.parse(m[3]!);
            }
            expect(value, _printed(m[1]!).single, reason: q.prompt);
        }
        final limit = switch ((d, _kind(q))) {
          (Difficulty.easy, 'hcf') => 30,
          (Difficulty.easy, 'lcm') => 10,
          (Difficulty.medium, 'lcm') => 20,
          (_, 'hcf' || 'lcm' || 'story') => 100,
          _ => null,
        };
        if (limit != null) {
          expect(_numbers(q).last, lessThanOrEqualTo(limit), reason: q.prompt);
        }
      },
    );

    test('three numbers are never answered by the smallest two', () {
      var three = 0;
      for (final q in sample(Topic.factorsAndPrimes, Difficulty.hard)) {
        if (_kind(q) != 'hcf' && _kind(q) != 'lcm') continue;
        three++;
        final n = _numbers(q);
        expect(n.toSet(), hasLength(3), reason: q.prompt);
        final two = n.sublist(0, 2);
        expect(_kind(q) == 'hcf' ? _hcf(two) : _lcm(two), isNot(intAnswer(q)),
            reason: q.prompt);
      }
      expect(three, greaterThan(200));
    });

    test('every kind of question and story appears', () {
      Set<String> kinds(Difficulty d) => {
            for (final q in sample(Topic.factorsAndPrimes, d))
              '${_kind(q)} ${q.metadata['story'] ?? q.metadata['find'] ?? ''}'
                  .trim(),
          };
      expect(kinds(Difficulty.easy), {'hcf', 'lcm', 'next_prime'});
      expect(kinds(Difficulty.medium), {'hcf', 'lcm', 'factor_count'});
      expect(kinds(Difficulty.hard), {
        'hcf',
        'lcm',
        'prime_factors hcf',
        'prime_factors lcm',
        'missing_power',
        'story buses',
        'story lights',
        'story bags',
        'story ribbons',
      });
    });

    test('distractors', () {
      final hcf = candidates({
        'kind': 'hcf',
        'numbers': [12, 18],
      }, 6);
      expect(hcf.take(2), ['36', '3']);
      expect(hcf.skip(2).toSet(), {'2', '1', '12', '9', '18'});

      final lcm = candidates({
        'kind': 'lcm',
        'numbers': [4, 6],
      }, 12);
      expect(lcm.take(2), ['24', '2']);
      expect(lcm.skip(2).toSet(), {'24', '8', '16', '6', '18'});

      // The LCM of 3 and 5, and of 5 and 12.
      expect(
        candidates({
          'kind': 'lcm',
          'numbers': [3, 5, 12],
        }, 60),
        containsAll(['180', '15', '12']),
      );
      expect(
        candidates({
          'kind': 'hcf',
          'numbers': [12, 24, 30],
        }, 6),
        contains('12'),
      );

      final prime = candidates({'kind': 'next_prime', 'number': 13}, 17);
      expect(prime.take(2), ['15', '19']);
      expect(prime.skip(2), containsAll(['13', '21']));

      final count = candidates({'kind': 'factor_count', 'number': 24}, 8);
      expect(count.take(2), ['6', '4']);

      Map<String, Object> primes(String find) => {
            'kind': 'prime_factors',
            'find': find,
            'primes': [2, 3],
            'a': [3, 1],
            'b': [2, 2],
          };
      expect(candidates(primes('hcf'), 12).first, '72');
      expect(candidates(primes('lcm'), 72).first, '12');
      // The powers added, 2⁵ × 3³.
      expect(candidates(primes('lcm'), 72), contains('864'));

      final power = candidates({
        'kind': 'missing_power',
        'number': 72,
        'base': 2,
        'other': [3, 2],
      }, 3);
      expect(power.first, '8');
      expect(power.skip(1).toSet(), {'4', '2', '5'});
    });

    test('mixing up HCF and LCM is always the first mistake offered', () {
      var hcfs = 0;
      var chosen = 0;
      for (final d in Difficulty.values) {
        for (final q in sample(Topic.factorsAndPrimes, d, distractorCount: 3)) {
          if (!q.prompt.contains('highest common factor')) continue;
          hcfs++;
          final m = RegExp(r'^A = (.+) and B = (.+?)\. ').firstMatch(q.prompt);
          final numbers = m == null
              ? _numbers(q)
              : ([_product(m[1]!), _product(m[2]!)]..sort());
          final lcm = IntegerAnswer(_lcm(numbers));
          expect(candidatesOf(q).first, lcm.display, reason: q.prompt);
          // It is offered whenever a choice is larger than the answer.
          final larger = q.distractors
              .where((x) => compareToAnswer(q.answer, x)! > 0)
              .toList();
          if (larger.isNotEmpty) {
            chosen++;
            expect(larger, contains(lcm), reason: q.prompt);
          }
        }
      }
      expect(chosen, greaterThan(hcfs * 6 ~/ 10));
    });

    test('a mistake never gives the right answer', () {
      for (final d in Difficulty.values) {
        for (final q in sample(Topic.factorsAndPrimes, d)) {
          expect(candidatesOf(q), isNot(contains(q.answer.display)),
              reason: q.prompt);
        }
      }
    });

    test('the answer is spread among the sorted choices', () {
      for (final d in Difficulty.values) {
        final places = List.filled(4, 0);
        for (final q in sample(Topic.factorsAndPrimes, d, distractorCount: 3)) {
          places[q.distractors
              .where((x) => compareToAnswer(q.answer, x)! < 0)
              .length]++;
        }
        for (final n in places) {
          expect(n, inInclusiveRange(150, 370), reason: '${d.name}: $places');
        }
      }
    });

    test('typed answers', () {
      final hard = sample(Topic.factorsAndPrimes, Difficulty.hard);
      Question story(String name) =>
          hard.firstWhere((q) => q.metadata['story'] == name);
      for (final (name, unit) in [
        ('buses', 'minutes'),
        ('lights', 'seconds'),
        ('ribbons', 'centimetres'),
      ]) {
        final q = story(name);
        expect(q.answer.matches('${intAnswer(q)} $unit'), isTrue);
        expect(q.answer.matches('${intAnswer(q)}'), isTrue);
        expect(q.answer.matches('${intAnswer(q)} kg'), isFalse);
      }
      final power = hard.firstWhere((q) => _kind(q) == 'missing_power');
      final base = power.metadata['base'];
      expect(power.answer.matches('$base^${intAnswer(power)}'), isTrue);
    });

    test('worked steps', () {
      List<String> texts(Question q) =>
          [for (final s in q.steps) s.explanation];
      Question find(Difficulty d, bool Function(Question) test) =>
          sample(Topic.factorsAndPrimes, d, count: 4000).firstWhere(test);

      expect(
        texts(find(Difficulty.easy,
            (q) => _kind(q) == 'hcf' && '${_numbers(q)}' == '[12, 18]')),
        [
          'The factors of 12 are 1, 2, 3, 4, 6 and 12.',
          'The factors of 18 are 1, 2, 3, 6, 9 and 18.',
          'The factors in every list are 1, 2, 3 and 6.',
          'So the highest common factor is 6.',
        ],
      );
      expect(
        texts(find(Difficulty.easy,
            (q) => _kind(q) == 'lcm' && '${_numbers(q)}' == '[4, 6]')),
        [
          'Count up in 6s: 6, 12.',
          '12 is the first of these that is also a multiple of 4.',
          'So the lowest common multiple is 12.',
        ],
      );
      final prime = find(Difficulty.easy, (q) => q.metadata['number'] == 13);
      expect(texts(prime), [
        '14 is not prime, because it can be divided by 2.',
        '15 is not prime, because it can be divided by 3.',
        '16 is not prime, because it can be divided by 2.',
        '17 is prime: its only factors are 1 and 17.',
      ]);
      expect(prime.steps[1].expression, '15 ÷ 3 = 5');

      final square = find(Difficulty.medium, (q) => q.metadata['number'] == 36);
      expect(texts(square), [
        'Find the pairs that multiply to make 36: 1 × 36, 2 × 18, 3 × 12, '
            '4 × 9 and 6 × 6.',
        '6 × 6 gives only one factor, 6.',
        'Count the numbers in the pairs: 36 has 9 factors.',
      ]);
      expect(square.steps.last.expression, '4 × 2 + 1 = 9');

      final bus = find(Difficulty.hard, (q) => q.metadata['story'] == 'buses');
      expect(texts(bus).last,
          'So they next leave together after ${intAnswer(bus)} min.');
    });

    test('verify rejects wrong questions', () {
      const hcf = {
        'kind': 'hcf',
        'numbers': [12, 18],
      };
      expect(generator.verify(made(hcf, 6)), isTrue);
      expect(generator.verify(made(hcf, 36)), isFalse);
      const power = {
        'kind': 'missing_power',
        'number': 72,
        'base': 2,
        'other': [3, 2],
      };
      expect(generator.verify(made(power, 3, powerBase: 2)), isTrue);
      expect(generator.verify(made(power, 3)), isFalse);
      expect(
        generator.verify(made({...power, 'number': 70}, 3, powerBase: 2)),
        isFalse,
      );
      const buses = {
        'kind': 'story',
        'story': 'buses',
        'numbers': [12, 18],
      };
      expect(generator.verify(made(buses, 36, unit: 'min')), isTrue);
      expect(generator.verify(made(buses, 36)), isFalse);
      expect(generator.verify(made({'kind': 'other'}, 1)), isFalse);
    });
  });
}
