@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:maths_question_generator/src/engine/distractor_pipeline.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

String _kind(Question q) => q.metadata['kind']! as String;

List<int> _list(Question q, String key) =>
    [...(q.metadata[key]! as List).cast<int>()];

int _sum(Iterable<int> numbers) => numbers.fold(0, (a, b) => a + b);

/// Twice [q]'s answer, read from its display.
int _twice(Question q) => switch (q.answer) {
      IntegerAnswer(:final value) => 2 * value,
      DecimalAnswer(:final scaledValue, decimalPlaces: 1) => scaledValue ~/ 5,
      _ => fail('unexpected answer type for ${q.id}'),
    };

void main() {
  final generator = StatisticsGenerator();

  /// A question with this [metadata] built on the id of a real question.
  Question made(Map<String, Object> metadata, Answer answer) {
    final real = sample(Topic.statistics, Difficulty.easy, count: 1).single;
    return Question(
      id: real.id,
      topicId: real.topicId,
      difficulty: real.difficulty,
      prompt: real.prompt,
      answer: answer,
      steps: real.steps,
      metadata: metadata,
    );
  }

  /// The displays of the first [take] candidates for this question.
  List<String> candidates(
    Map<String, Object> metadata,
    Answer answer,
    int take,
  ) {
    final q = made(metadata, answer);
    final ctx = QuestionContext(
      questionId: q.parsedId,
      config: GeneratorConfig(seed: 1),
    ).withForkedRng('distractors');
    return [
      for (final c in generator.distractorCandidates(q, ctx).take(take))
        c.display,
    ];
  }

  /// The first question of this [kind] that passes [test].
  Question find(Difficulty d, String kind, [bool Function(Question)? test]) =>
      sample(Topic.statistics, d).firstWhere(
        (q) => _kind(q) == kind && (test == null || test(q)),
      );

  group('StatisticsGenerator', () {
    sharedGeneratorTests(
      Topic.statistics,
      generator,
      negativesPossible: (d) => false,
      wordPrompt: (q) => true,
      check: (q, d, negatives) {
        final kind = _kind(q);
        final twice = _twice(q);
        expect(twice, greaterThan(0), reason: q.id);
        // Whole answers are IntegerAnswers, so a decimal always ends in .5.
        expect(q.answer is DecimalAnswer, twice.isOdd, reason: q.id);
        expect(
          kind,
          switch (d) {
            Difficulty.easy => anyOf('mode', 'range', 'median'),
            Difficulty.medium => anyOf('mean', 'median'),
            Difficulty.hard =>
              anyOf('missing_number', 'new_mean', 'frequency_mean'),
          },
          reason: q.id,
        );
        // The answers are worked out again here, independently.
        switch (kind) {
          case 'mode':
            final n = _list(q, 'numbers');
            expect(n.length, inInclusiveRange(6, 7));
            int times(int v) => n.where((x) => x == v).length;
            final mode = twice ~/ 2;
            expect(times(mode), 2, reason: q.id);
            for (final v in n.where((v) => v != mode)) {
              expect(times(v), 1, reason: 'one mode only: ${q.prompt}');
            }
          case 'range':
            final n = _list(q, 'numbers')..sort();
            expect(n.length, inInclusiveRange(5, 7));
            expect(twice, 2 * (n.last - n.first), reason: q.id);
          case 'median':
            final written = _list(q, 'numbers');
            final n = [...written]..sort();
            expect(n.length, d == Difficulty.easy ? 5 : anyOf(4, 6));
            // As many numbers below the median as above it.
            final below = n.where((v) => 2 * v < twice).length;
            final above = n.where((v) => 2 * v > twice).length;
            if (n.length.isEven) {
              expect((below, above), (n.length ~/ 2, n.length ~/ 2));
              expect(twice, n[n.length ~/ 2 - 1] + n[n.length ~/ 2]);
            } else {
              expect(twice, 2 * n[2], reason: q.id);
              expect(2 * written[2], isNot(twice), reason: 'order matters');
            }
          case 'mean':
            final n = _list(q, 'numbers');
            expect(n.length, inInclusiveRange(4, 6));
            expect(q.answer, isA<IntegerAnswer>(), reason: 'always whole');
            expect(twice * n.length, 2 * _sum(n), reason: q.id);
          case 'missing_number':
            final known = _list(q, 'numbers');
            final count = q.metadata['count']! as int;
            final total = q.metadata['total']! as int;
            expect(known, hasLength(count - 1));
            expect(_sum(known) + twice ~/ 2, total, reason: q.id);
            expect(2 * total % count, 0, reason: 'mean whole or .5');
          case 'new_mean':
            final count = q.metadata['count']! as int;
            final total = q.metadata['total']! as int;
            final added = q.metadata['added']! as int;
            expect(total % count, 0, reason: 'the old mean is whole');
            expect(twice * (count + 1), 2 * (total + added), reason: q.id);
            expect(twice * count, isNot(2 * total), reason: 'it changes');
            expect(
              (twice * count - 2 * total).abs(),
              greaterThan(2 * count),
              reason: 'by more than 1',
            );
          case 'frequency_mean':
            final values = _list(q, 'values');
            final frequencies = _list(q, 'frequencies');
            final all = [
              for (var i = 0; i < 3; i++)
                for (var j = 0; j < frequencies[i]; j++) values[i],
            ];
            expect(values.toSet(), hasLength(3));
            expect(twice * all.length, 2 * _sum(all), reason: q.id);
            expect(3 * twice, isNot(2 * _sum(values)), reason: q.id);
        }
      },
    );

    test('each kind appears about equally often at its difficulty', () {
      for (final (d, kinds) in [
        (Difficulty.easy, {'mode', 'range', 'median'}),
        (Difficulty.medium, {'mean', 'median'}),
        (Difficulty.hard, {'missing_number', 'new_mean', 'frequency_mean'}),
      ]) {
        final counts = <String, int>{};
        for (final q in sample(Topic.statistics, d, count: 600)) {
          counts[_kind(q)] = (counts[_kind(q)] ?? 0) + 1;
        }
        expect(counts.keys.toSet(), kinds);
        for (final n in counts.values) {
          expect(n, greaterThan(600 ~/ kinds.length * 3 ~/ 4));
        }
      }
    });

    test('medians of an even count and hard means can end in .5', () {
      for (final (d, kind) in [
        (Difficulty.medium, 'median'),
        (Difficulty.hard, 'new_mean'),
        (Difficulty.hard, 'frequency_mean'),
      ]) {
        expect(find(d, kind, (q) => q.answer is DecimalAnswer), isNotNull);
        expect(find(d, kind, (q) => q.answer is IntegerAnswer), isNotNull);
      }
    });

    test('worked steps for a median of an even count', () {
      final q = find(
        Difficulty.medium,
        'median',
        (q) => q.answer is DecimalAnswer,
      );
      final n = _list(q, 'numbers')..sort();
      final a = n[n.length ~/ 2 - 1];
      final b = n[n.length ~/ 2];
      expect([
        for (final s in q.steps) s.explanation
      ], [
        'Put the numbers in order: ${n.join(', ')}.',
        'There are two middle numbers, $a and $b, so find the number '
            'halfway between them.',
        'So the median is ${q.answer.display}.',
      ]);
      expect(q.steps[1].expression, '($a + $b) ÷ 2 = ${q.answer.display}');
      expect(q.steps[1].latex, contains(r'\div 2'));
    });

    test('worked steps for a missing number', () {
      final q = find(Difficulty.hard, 'missing_number');
      final known = _list(q, 'numbers');
      final total = q.metadata['total']! as int;
      final count = q.metadata['count']! as int;
      expect(q.steps, hasLength(4));
      expect(q.steps[0].expression, endsWith('× $count = $total'));
      expect(
        q.steps[1].expression,
        '${known.join(' + ')} = ${_sum(known)}',
      );
      expect(q.steps[2].explanation, 'Take that away from $total.');
      expect(
        q.steps.last.explanation,
        'So the missing number is ${q.answer.display}.',
      );
    });

    test('prompts', () {
      const s = EnglishMathsStrings();
      expect(
        s.promptAverage('median', ['7', '3', '9', '4', '8']),
        'Find the median of these numbers: 7, 3, 9, 4, 8.',
      );
      expect(
        s.promptMissingFromMean(5, '8', ['6', '9', '7', '10']),
        'The mean of 5 numbers is 8. Four of them are 6, 9, 7 and 10. What '
        'is the fifth number?',
      );
      expect(
        s.promptNewMean(4, '6', '11'),
        'The mean of 4 numbers is 6. A fifth number, 11, is added to the '
        'list. What is the new mean?',
      );
      expect(
        s.promptFrequencyMean([(3, 5), (4, 6), (1, 9)]),
        'In a quiz, 3 pupils scored 5, 4 pupils scored 6 and 1 pupil scored '
        '9. What was the mean score?',
      );
    });

    test('distractors: easy kinds', () {
      // Mode 3, between 4 and 2 (also how many times it appears); then
      // median 4, mean 5, range 7 and largest 9.
      final mode = candidates(
        {
          'kind': 'mode',
          'numbers': [3, 9, 4, 3, 6, 2, 8],
        },
        IntegerAnswer(3),
        7,
      );
      expect(mode.take(3), ['4', '2', '2']);
      expect(mode.skip(3).toSet(), {'4', '5', '7', '9'});

      // Range 8: the largest number first; last − first as written is 1.
      final range = candidates(
        {
          'kind': 'range',
          'numbers': [7, 3, 11, 4, 8],
        },
        IntegerAnswer(8),
        4,
      );
      expect(range.first, '11');
      expect(range.skip(1).toSet(), {'1', '7'});

      // Median 7: 9 is in the middle as written.
      final median = candidates(
        {
          'kind': 'median',
          'numbers': [7, 3, 9, 4, 8],
        },
        IntegerAnswer(7),
        3,
      );
      expect(median.first, '9');
      expect(median.skip(1).toSet(), {'6'}); // mean 6.2 and range 6
    });

    test('distractors: medium kinds', () {
      final median = candidates(
        {
          'kind': 'median',
          'numbers': [8, 3, 10, 5],
        },
        DecimalAnswer(65, 1),
        2,
      );
      // One of the two middle numbers, then never a second whole one.
      expect(median.first, anyOf('5.0', '8.0'));
      expect(median.last, isNot(endsWith('.0')));

      // Total 30: ÷ 4 = 7.5, ÷ 6 = 5, not divided; median 6, range 8.
      final mean = candidates(
        {
          'kind': 'mean',
          'numbers': [2, 10, 6, 5, 7],
        },
        IntegerAnswer(6),
        5,
      );
      expect(mean.toSet(), {'8', '5', '30', '6'});
    });

    test('distractors: hard kinds', () {
      final missing = candidates(
        {
          'kind': 'missing_number',
          'numbers': [6, 9, 7, 13],
          'count': 5,
          'total': 40,
        },
        IntegerAnswer(5),
        4,
      );
      expect(missing.first, '8');
      expect(missing.skip(1).toSet(), {'40', '35', '9'});

      final added = candidates(
        {'kind': 'new_mean', 'count': 4, 'total': 24, 'added': 16},
        IntegerAnswer(8),
        5,
      );
      expect(added.take(3), ['6', '11', '7']);
      expect(added.skip(3).toSet(), {'10', '40'});

      final frequencies = candidates(
        {
          'kind': 'frequency_mean',
          'values': [5, 6, 9],
          'frequencies': [3, 4, 1],
        },
        IntegerAnswer(6),
        5,
      );
      // 48 ÷ 8: the scores alone average 6.67 → 7; ÷ 9, ÷ 7, ÷ 3, total.
      expect(frequencies.first, '7');
      expect(
          frequencies.toSet().difference({'7', '5', '16', '48', '6'}), isEmpty);
    });

    test('an answer ending in .5 is never the only choice that is not whole',
        () {
      for (final d in [Difficulty.medium, Difficulty.hard]) {
        for (var count = 1; count <= 3; count++) {
          for (final q in sample(
            Topic.statistics,
            d,
            distractorCount: count,
          ).where((q) => q.answer is DecimalAnswer)) {
            expect(
              q.distractors.where((x) => !x.display.endsWith('.0')).length,
              greaterThanOrEqualTo(count == 1 ? 1 : count - 1),
              reason: '$count: ${q.id}',
            );
          }
        }
      }
    });

    test('mixing up the averages never gives the right answer', () {
      for (final d in [Difficulty.easy, Difficulty.medium]) {
        for (final q in sample(Topic.statistics, d)) {
          final written = _list(q, 'numbers');
          final n = [...written]..sort();
          final half = n.length ~/ 2;
          final repeated = {
            for (final v in n) v: n.where((x) => x == v).length,
          };
          final most = repeated.values.reduce((a, b) => a > b ? a : b);
          final modes = [
            for (final e in repeated.entries)
              if (e.value == most) e.key,
          ];
          // Each average × 2 × how many numbers there are.
          final averages = {
            'mean': 2 * _sum(n),
            'median': n.length *
                (n.length.isOdd ? 2 * n[half] : n[half - 1] + n[half]),
            'range': 2 * n.length * (n.last - n.first),
            // Any of several that tie could be taken for the mode.
            if (most > 1)
              for (final (i, mode) in modes.indexed)
                i == 0 ? 'mode' : 'mode $i': 2 * n.length * mode,
          };
          final answer = _twice(q) * n.length;
          expect(averages.remove(_kind(q)), answer, reason: q.prompt);
          expect(averages.values, isNot(contains(answer)), reason: q.prompt);
          if (_kind(q) == 'range') {
            expect(
              2 * (written.last - written.first).abs(),
              isNot(_twice(q)),
              reason: q.prompt,
            );
          }
        }
      }
    });

    test('the mode is never the only choice that is in the list', () {
      for (final count in [3, 4, 5, 6]) {
        for (final q in sample(
          Topic.statistics,
          Difficulty.easy,
          distractorCount: count,
        ).where((q) => _kind(q) == 'mode')) {
          expect(
            q.distractors.where(
              (x) => _list(q, 'numbers').contains((x as IntegerAnswer).value),
            ),
            isNotEmpty,
            reason: '${q.prompt} ${q.distractors}',
          );
        }
      }
    });

    test('a wrong new mean is between the old mean and the new number', () {
      for (final q in sample(
        Topic.statistics,
        Difficulty.hard,
        distractorCount: 3,
      ).where((q) => _kind(q) == 'new_mean')) {
        final old =
            (q.metadata['total']! as int) ~/ (q.metadata['count']! as int);
        final added = q.metadata['added']! as int;
        expect(
          q.distractors.any((x) {
            final tenths = switch (x) {
              IntegerAnswer(:final value) => 10 * value,
              DecimalAnswer(:final scaledValue) => scaledValue,
              _ => fail(q.id),
            };
            return (tenths - 10 * old) * (tenths - 10 * added) < 0;
          }),
          isTrue,
          reason: '${q.prompt} ${[for (final x in q.distractors) x.display]}',
        );
      }
    });

    test('the answer is spread evenly among the sorted choices', () {
      for (final d in Difficulty.values) {
        final places = List.filled(4, 0);
        for (final q in sample(Topic.statistics, d, distractorCount: 3)) {
          places[q.distractors
              .where((x) => compareToAnswer(q.answer, x)! < 0)
              .length]++;
        }
        for (final n in places) {
          expect(n, inInclusiveRange(180, 340), reason: '${d.name}: $places');
        }
      }
    });

    test('the same numbers in another order are a repeat', () {
      Question median(List<int> numbers) =>
          made({'kind': 'median', 'numbers': numbers}, IntegerAnswer(7));
      expect(
        generator.dedupeKey(median([7, 3, 9, 4, 8])),
        generator.dedupeKey(median([3, 4, 7, 8, 9])),
      );
      expect(
        generator.dedupeKey(median([7, 3, 9, 4, 8])),
        isNot(generator.dedupeKey(median([7, 3, 9, 4, 6]))),
      );
    });

    test('verify rejects wrong questions', () {
      final numbers = {
        'kind': 'mean',
        'numbers': [3, 5, 8, 8],
      };
      expect(generator.verify(made(numbers, IntegerAnswer(6))), isTrue);
      expect(generator.verify(made(numbers, IntegerAnswer(7))), isFalse);
      // Two modes, a mean that is not whole or .5, a missing number that
      // does not fit the count, and an unknown kind.
      for (final m in <Map<String, Object>>[
        {
          'kind': 'mode',
          'numbers': [1, 1, 2, 2],
        },
        {
          'kind': 'mean',
          'numbers': [1, 1, 2],
        },
        {
          'kind': 'missing_number',
          'numbers': [1, 2],
          'count': 5,
          'total': 4,
        },
        {'kind': 'other'},
      ]) {
        expect(generator.verify(made(m, IntegerAnswer(1))), isFalse);
      }
    });
  });
}
