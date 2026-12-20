@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:maths_question_generator/src/distractors/distractor_strategies.dart';
import 'package:test/test.dart';

void main() {
  group('whole numbers (spec §9 examples)', () {
    test('off by one picks one direction', () {
      final seen = <int>{};
      for (var seed = 0; seed < 50; seed++) {
        final v = offByOne(85, SeededRandom(seed));
        expect(v, anyOf(84, 86));
        seen.add(v);
      }
      expect(seen, {84, 86});
    });

    test('forgot to carry: 47 + 38 → 75', () {
      expect(forgotToCarry(47, 38), 75);
      expect(forgotToCarry(999, 1), 990);
      expect(forgotToCarry(6936, 5701), 1637);
      expect(forgotToCarry(12, 34), isNull, reason: 'no carry');
      expect(forgotToCarry(-5, 7), isNull);
    });

    test('forgot to exchange: 52 − 17 → 45', () {
      expect(forgotToBorrow(52, 17), 45);
      expect(forgotToBorrow(503, 128), 425);
      expect(forgotToBorrow(58, 17), isNull, reason: 'no exchange');
      expect(forgotToBorrow(17, 52), isNull);
      expect(forgotToBorrow(5, -1), isNull);
    });

    test('digit swap: 85 → 58', () {
      expect(digitSwap(85), 58);
      expect(digitSwap(-85), -58);
      expect(digitSwap(123), 321);
      expect(digitSwap(7), isNull);
      expect(digitSwap(80), isNull, reason: 'would start with 0');
      expect(digitSwap(55), isNull);
      expect(digitSwap(121), isNull);
    });

    test('place-value error: 85 → 805', () {
      expect(placeValueError(85), 805);
      expect(placeValueError(1234), 12304);
      expect(placeValueError(-85), -805);
      expect(placeValueError(9), isNull);
    });

    test('dropped zero: 102 → 12, only zeros inside the number', () {
      expect(droppedZero(102), 12);
      expect(droppedZero(1020), 120);
      expect(droppedZero(10203), 123);
      expect(droppedZero(-102), -12);
      expect(droppedZero(1200), isNull, reason: 'trailing zeros only');
      expect(droppedZero(120), isNull);
      expect(droppedZero(100), isNull);
      expect(droppedZero(7), isNull);
    });

    test('sign error', () {
      expect(signError(9), -9);
      expect(signError(-9), 9);
      expect(signError(0), isNull);
    });

    test('times-table neighbours: 7 × 8 → 48, 63', () {
      expect(timesTableNeighbours(7, 8), [48, 64, 49, 63]);
      expect(timesTableNeighbours(1, 5), [10, 4, 6]);
      expect(timesTableNeighbours(-7, 8), [-48, -64, -49, -63]);
    });
  });

  group('remainders', () {
    test('7 r 2 → 7 r 3, 8 r 2, 2 r 7, 7 r 0', () {
      final errors = remainderErrors(7, 2, 5);
      expect(errors.take(4), [
        QuotientRemainderAnswer(7, 3),
        QuotientRemainderAnswer(8, 2),
        QuotientRemainderAnswer(2, 7),
        QuotientRemainderAnswer(7, 0),
      ]);
      expect(errors.length, greaterThanOrEqualTo(6));
    });

    test('never offers a remainder that is too big by one', () {
      expect(
        remainderErrors(335, 1, 2),
        isNot(contains(QuotientRemainderAnswer(335, 2))),
      );
    });

    test('there are always at least six distinct errors', () {
      for (var divisor = 2; divisor <= 12; divisor++) {
        for (var r = 1; r < divisor; r++) {
          for (final q in [1, 2, 8, 99]) {
            final errors = remainderErrors(q, r, divisor)
                .map((e) => e.display)
                .where((d) => d != '$q r $r')
                .toSet();
            expect(errors.length, greaterThanOrEqualTo(6), reason: '$q r $r');
          }
        }
      }
    });
  });

  group('decimals', () {
    test('8.5 → 85.0 and 0.85', () {
      expect(decimalPlaceValueErrors(DecimalAnswer(85, 1)), [
        DecimalAnswer(850, 1),
        DecimalAnswer(85, 2),
      ]);
    });

    test('never builds more than 6 decimal places (review finding)', () {
      expect(decimalPlaceValueErrors(DecimalAnswer(1234567, 6)), [
        DecimalAnswer(12345670, 6),
      ]);
    });
  });

  group('money', () {
    test('£12.50 → £1,250; £12 → 12p', () {
      expect(poundsPenceConfusion(MoneyAnswer(1250)), [MoneyAnswer(125000)]);
      expect(poundsPenceConfusion(MoneyAnswer(1200)), [
        MoneyAnswer(120000),
        MoneyAnswer(12),
      ]);
      expect(
        poundsPenceConfusion(MoneyAnswer(500, currency: 'EUR')).last,
        MoneyAnswer(5, currency: 'EUR'),
      );
    });

    test('£3.75 + £1.50 → £4.25', () {
      expect(forgotToCarryPence(375, 150), MoneyAnswer(425));
      expect(forgotToCarryPence(320, 150), isNull);
      expect(
        forgotToCarryPence(99, 1, currency: 'USD'),
        MoneyAnswer(0, currency: 'USD'),
      );
    });
  });

  group('time', () {
    test('1:45 to 2:10 → 65 minutes', () {
      expect(hundredMinuteHour(105, 130), DurationAnswer(65));
      // 3.10 − 1.45 = 1.65 → 1 hour 65 minutes (review finding).
      expect(hundredMinuteHour(105, 190), DurationAnswer(125));
      // No exchange: the decimal method is right, so no mistake.
      expect(hundredMinuteHour(70, 165), isNull);
      expect(hundredMinuteHour(100, 115), isNull, reason: 'same hour');
      expect(hundredMinuteHour(130, 105), isNull);
    });

    test('10:50 am + 30 minutes → 10:20 am', () {
      expect(
        forgotToChangeHour(650, 30),
        ClockTimeAnswer.hm(10, 20),
      );
      expect(forgotToChangeHour(600, 30), isNull);
      // Whole hours are still added (review finding): 10:50 + 90 → 11:20.
      expect(forgotToChangeHour(650, 90), ClockTimeAnswer.hm(11, 20));
      expect(forgotToChangeHour(600, 60), isNull);
      expect(forgotToChangeHour(1430, 30), ClockTimeAnswer.hm(23, 20));
    });

    test('3:45 pm → 3:45 am', () {
      expect(amPmError(ClockTimeAnswer.hm(15, 45)), ClockTimeAnswer.hm(3, 45));
      expect(amPmError(ClockTimeAnswer.hm(3, 45)), ClockTimeAnswer.hm(15, 45));
      final strict = ClockTimeAnswer(100, acceptBare12Hour: false);
      expect(amPmError(strict).acceptBare12Hour, isFalse);
    });

    test('clock and duration slips (D56)', () {
      final seen = <ClockTimeAnswer>{};
      final lengths = <int?>{};
      for (var seed = 0; seed < 40; seed++) {
        final rng = SeededRandom(seed);
        seen.add(clockSlip(ClockTimeAnswer.hm(23, 30), 60, rng));
        lengths.add(durationSlip(DurationAnswer(85), 60, rng)?.minutes);
      }
      expect(seen, {ClockTimeAnswer.hm(0, 30), ClockTimeAnswer.hm(22, 30)},
          reason: 'wraps round midnight');
      expect(lengths, {145, 25});
      final strict = ClockTimeAnswer.hm(9, 0, acceptBare12Hour: false);
      expect(clockSlip(strict, 5, SeededRandom(1)).acceptBare12Hour, isFalse);
      final short = {
        for (var seed = 0; seed < 40; seed++)
          durationSlip(DurationAnswer(5), 5, SeededRandom(seed))?.minutes,
      };
      expect(short, {10, null}, reason: 'never 0 minutes');
    });
  });

  group('D86 whole-number mistakes', () {
    test('exchangedTwice takes one ten too many', () {
      expect(exchangedTwice(52, 17), 25);
      expect(exchangedTwice(503, 128), 365);
      expect(exchangedTwice(58, 17), isNull, reason: 'no exchange');
      expect(exchangedTwice(12, 5), isNull, reason: 'answer below 10');
      expect(exchangedTwice(17, 52), isNull);
    });

    test('remainderNotCarried drops each remainder', () {
      expect(remainderNotCarried(96, 4), 21);
      expect(remainderNotCarried(75, 5), 11, reason: '7 ÷ 5 = 1, 5 ÷ 5 = 1');
      expect(remainderNotCarried(256, 8), isNull, reason: 'gives 0');
      expect(remainderNotCarried(84, 4), isNull, reason: 'nothing carried');
      expect(remainderNotCarried(36, 4), 1);
      expect(remainderNotCarried(3, 4), isNull, reason: 'gives 0');
      expect(remainderNotCarried(0, 4), isNull);
      expect(remainderNotCarried(9, 1), isNull);
    });
  });
}
