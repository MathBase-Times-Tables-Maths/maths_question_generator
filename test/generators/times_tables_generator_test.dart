@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

(int, int, int) facts(Question q) {
  final [x as int, y as int] = q.metadata['factors']! as List<Object>;
  return (x, y, q.metadata['missing']! as int);
}

void main() {
  final generator = TimesTablesGenerator();

  group('TimesTablesGenerator', () {
    sharedGeneratorTests(
      Topic.timesTables,
      generator,
      negativesPossible: (_) => false,
      check: (q, d, negatives) {
        final (x, y, missing) = facts(q);
        final expected = switch (missing) { 0 => x, 1 => y, _ => x * y };
        expect(intAnswer(q), expected);
        final tables = switch (d) {
          Difficulty.easy => {1, 2, 5, 10},
          Difficulty.medium => {for (var t = 2; t <= 10; t++) t},
          Difficulty.hard => {for (var t = 2; t <= 12; t++) t},
        };
        final maxFactor = d == Difficulty.hard ? 12 : 10;
        final minFactor = d == Difficulty.easy ? 1 : 2;
        expect(
          (tables.contains(x) && y >= minFactor && y <= maxFactor) ||
              (tables.contains(y) && x >= minFactor && x <= maxFactor),
          isTrue,
          reason: q.id,
        );
        expect(x == 1 && y == 1, isFalse);
        if (d != Difficulty.hard) expect(missing, -1);
        if (missing >= 0) expect(q.prompt, contains('?'));
      },
    );

    test('about 40% of hard questions have a missing factor, in both places',
        () {
      final questions = sample(Topic.timesTables, Difficulty.hard);
      final missing = questions.map((q) => facts(q).$3).toList();
      final count = missing.where((m) => m >= 0).length;
      expect(count, inInclusiveRange(340, 460));
      expect(missing, containsAll([0, 1, -1]));
    });

    group('options', () {
      test('only the 7 times table, always missing a factor', () {
        final custom = TimesTablesGenerator(
          options: TimesTablesOptions(
            tables: {7},
            maxFactor: 12,
            missingFactorPercent: 100,
          ),
        );
        expect(custom.variant, 't7-m12-r100');
        expect(custom.describe(Difficulty.easy), contains('7 times table'));
        for (final d in Difficulty.values) {
          for (final q in sample(Topic.timesTables, d,
              registry: GeneratorRegistry([custom]))) {
            final (x, y, missing) = facts(q);
            expect(x == 7 || y == 7, isTrue);
            expect(x * y, lessThanOrEqualTo(84));
            expect(missing, isNot(-1));
            expectWellFormed(q, custom);
          }
        }
      });

      test('the variant is canonical', () {
        expect(
          TimesTablesOptions(tables: {8, 7}).variant,
          TimesTablesOptions(tables: {7, 8}).variant,
        );
        expect(TimesTablesOptions(tables: {7, 8}).variant, 't7.8');
        expect(
          TimesTablesOptions(tables: {8, 7}),
          TimesTablesOptions(tables: {7, 8}),
        );
        expect(TimesTablesOptions(missingFactorPercent: 0).variant, 'r0');
        expect(TimesTablesOptions.defaults.variant, isEmpty);
      });

      test('invalid options are rejected', () {
        expect(() => TimesTablesOptions(tables: {}), throwsArgumentError);
        expect(() => TimesTablesOptions(tables: {0, 2}), throwsArgumentError);
        expect(() => TimesTablesOptions(tables: {101}), throwsArgumentError);
        expect(() => TimesTablesOptions(maxFactor: 1), throwsArgumentError);
        expect(() => TimesTablesOptions(missingFactorPercent: 101),
            throwsArgumentError);
      });
    });
  });
}
