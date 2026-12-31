@Tags(['cross-platform'])
library;

import 'dart:convert';

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

/// Property-based tests: instead of hand-picked examples, thousands of cases
/// are drawn from [SeededRandom] (so every run is reproducible) and checked
/// against rules that must always hold. Each failure message includes the
/// case, so it can be turned into a regular example test.
const int _cases = 2000;

/// Runs [body] for [_cases] cases, each with its own reproducible generator.
void forAll(String description, void Function(SeededRandom rng) body) {
  test(description, () {
    for (var i = 0; i < _cases; i++) {
      body(SeededRandom.fromKey('$description|$i'));
    }
  });
}

/// A random answer of any type, for the type-independent properties.
Answer randomAnswer(SeededRandom rng) => switch (rng.nextInt(10)) {
      0 => IntegerAnswer(
          rng.nextIntInRange(-1000000, 1000000),
          unit: rng.nextBool() ? null : rng.pick(['g', 'kg', 'cm', 'ml', '%']),
        ),
      1 => DecimalAnswer(
          rng.nextIntInRange(-10000000, 10000000),
          rng.nextIntInRange(1, 4),
          unit: rng.nextBool() ? null : rng.pick(['kg', 'm', 'l']),
        ),
      2 => FractionAnswer.of(
          Fraction(rng.nextIntInRange(-200, 200), rng.nextIntInRange(1, 50)),
          requireSimplest: rng.nextBool(),
          preferMixed: rng.nextBool(),
        ),
      3 => QuotientRemainderAnswer(
          rng.nextIntInRange(0, 100000),
          rng.nextIntInRange(0, 100),
        ),
      4 => MoneyAnswer(
          rng.nextIntInRange(-100000, 1000000),
          currency: rng.pick(['GBP', 'GBP', 'EUR', 'USD']),
        ),
      5 => DurationAnswer(rng.nextIntInRange(0, 10000)),
      6 => QuadraticExpressionAnswer(
          rng.nextIntInRange(1, 2000) * (rng.nextBool() ? 1 : -1),
          rng.nextIntInRange(-2000, 2000),
          rng.nextIntInRange(-2000, 2000),
        ),
      7 => FactorisedAnswer(
          [
            for (var i = rng.nextInt(2); i >= 0; i--)
              (rng.nextIntInRange(1, 20), rng.nextIntInRange(1, 40) - 41),
            if (rng.nextInt(4) == 0) (3, 1250),
          ].take(2).toList(),
          factor: rng.nextIntInRange(1, 12),
          timesVariable: rng.nextBool(),
        ),
      8 => SolutionsAnswer(
          {
            Fraction(rng.nextIntInRange(-90, 90), rng.nextIntInRange(1, 9)),
            if (rng.nextBool()) Fraction.whole(rng.nextIntInRange(-90, 90)),
          }.toList(),
        ),
      _ => ClockTimeAnswer(
          rng.nextIntInRange(0, 1439),
          acceptBare12Hour: rng.nextBool(),
        ),
    };

void main() {
  group('every answer accepts its own display', () {
    forAll('matches(display) and displayWith(English) agree', (rng) {
      final answer = randomAnswer(rng);
      expect(answer.matches(answer.display), isTrue, reason: '$answer');
      expect(
        answer.displayWith(const EnglishMathsStrings()),
        answer.display,
      );
    });

    forAll('display is accepted with extra spaces and upper case', (rng) {
      final answer = randomAnswer(rng);
      final noisy = '  ${answer.display.toUpperCase()}  ';
      expect(answer.matches(noisy), isTrue, reason: '"$noisy" for $answer');
    });
  });

  group('equivalent forms are all accepted', () {
    forAll('integers: plain ASCII digits and x = n', (rng) {
      final value = rng.nextIntInRange(-1000000, 1000000);
      final answer = IntegerAnswer(value);
      expect(answer.matches('$value'), isTrue, reason: '$value');
      expect(answer.matches('x = $value'), isTrue, reason: '$value');
      expect(answer.matches('${value + 1}'), isFalse, reason: '$value');
    });

    forAll('decimals: extra zeros match, extra digits do not (D85)', (rng) {
      final dp = rng.nextIntInRange(1, 3);
      final scaled = rng.nextIntInRange(-1000000, 1000000);
      final answer = DecimalAnswer(scaled, dp);
      final digits = scaled.abs().toString().padLeft(dp + 1, '0');
      final text = '${scaled < 0 ? '-' : ''}'
          '${digits.substring(0, digits.length - dp)}.'
          '${digits.substring(digits.length - dp)}';
      expect(answer.matches(text), isTrue, reason: text);
      // Extra zeros are the same value; any other extra digit is not.
      final zeros = '0' * rng.nextIntInRange(1, 3);
      expect(answer.matches('$text$zeros'), isTrue, reason: '$text$zeros');
      final extra = rng.nextIntInRange(1, 9);
      expect(answer.matches('$text$extra'), isFalse, reason: '$text$extra');
      expect(answer.matches('${text}0$extra'), isFalse,
          reason: '${text}0$extra');
    });

    forAll('fractions: equivalent, improper and mixed forms', (rng) {
      final value =
          Fraction(rng.nextIntInRange(-200, 200), rng.nextIntInRange(1, 50));
      final lenient = FractionAnswer.of(value);
      final strict = FractionAnswer.of(value, requireSimplest: true);
      final k = rng.nextIntInRange(2, 9);
      final scaled = '${value.numerator * k}/${value.denominator * k}';
      expect(lenient.matches(scaled), isTrue, reason: '$scaled for $value');
      expect(strict.matches(scaled), isFalse, reason: '$scaled for $value');

      final simplest = value.isWhole
          ? '${value.numerator}'
          : '${value.numerator}/${value.denominator}';
      expect(strict.matches(simplest), isTrue, reason: simplest);

      if (value.isImproper) {
        final sign = value.isNegative ? '-' : '';
        final whole = value.wholePart.abs();
        final rest = value.fractionalPart.numerator.abs();
        final mixed = '$sign$whole $rest/${value.denominator}';
        expect(strict.matches(mixed), isTrue, reason: mixed);
        expect(lenient.matches(mixed), isTrue, reason: mixed);
      }
    });

    forAll('quotient and remainder: every separator', (rng) {
      final q = rng.nextIntInRange(0, 100000);
      final r = rng.nextIntInRange(1, 100);
      final answer = QuotientRemainderAnswer(q, r);
      for (final sep in ['r', ' r ', ' R ', ' rem ', ' remainder ']) {
        expect(answer.matches('$q$sep$r'), isTrue, reason: '$q$sep$r');
      }
      expect(answer.matches('$q r ${r + 1}'), isFalse);
    });

    forAll('money: pounds, pence and symbol forms', (rng) {
      final pence = rng.nextIntInRange(0, 1000000);
      final answer = MoneyAnswer(pence);
      final pounds =
          '${pence ~/ 100}.${(pence % 100).toString().padLeft(2, '0')}';
      for (final text in ['£$pounds', pounds, '${pence}p', '$pence p']) {
        expect(answer.matches(text), isTrue, reason: '$text for $pence');
      }
      expect(answer.matches('${pence + 1}p'), isFalse);
    });

    forAll('durations: hours-and-minutes and total minutes', (rng) {
      final minutes = rng.nextIntInRange(0, 10000);
      final answer = DurationAnswer(minutes);
      final h = minutes ~/ 60;
      final m = minutes % 60;
      final forms = [
        '$minutes minutes',
        '${minutes}m',
        '$minutes',
        if (h > 0) ...['${h}h ${m}m', '$h hours $m minutes', '${h}h${m}m'],
      ];
      for (final text in forms) {
        expect(answer.matches(text), isTrue, reason: '$text for $minutes');
      }
      expect(answer.matches('${minutes + 1} minutes'), isFalse);
    });

    forAll('clock times: 12-hour and 24-hour forms', (rng) {
      final t = rng.nextIntInRange(0, 1439);
      final answer = ClockTimeAnswer(t, acceptBare12Hour: false);
      final h = t ~/ 60;
      final mm = (t % 60).toString().padLeft(2, '0');
      final h12 = h % 12 == 0 ? 12 : h % 12;
      final suffix = h < 12 ? 'am' : 'pm';
      final other = h < 12 ? 'pm' : 'am';
      for (final text in [
        '${h.toString().padLeft(2, '0')}:$mm',
        '$h12:$mm $suffix',
        '$h12.$mm$suffix',
      ]) {
        expect(answer.matches(text), isTrue, reason: '$text for $t');
      }
      expect(answer.matches('$h12:$mm $other'), isFalse);
    });
  });

  group('JSON', () {
    forAll('every answer survives a JSON round trip', (rng) {
      final answer = randomAnswer(rng);
      final text = jsonEncode(answer.toJson());
      final back = Answer.fromJson(jsonDecode(text) as Map<String, dynamic>);
      expect(back, answer);
      expect(back.hashCode, answer.hashCode);
      expect(jsonEncode(back.toJson()), text);
    });

    forAll('random questions survive a JSON round trip', (rng) {
      final answer = randomAnswer(rng);
      final question = Question(
        id: 'v1:${rng.nextUint32()}:prop_topic:easy:${rng.nextInt(1000000)}',
        topicId: 'prop_topic',
        difficulty: Difficulty.easy,
        prompt: 'Question ${rng.nextUint32()}?',
        answer: answer,
        steps: [SolutionStep('The answer is ${answer.display}.')],
        metadata: {
          'n': rng.nextIntInRange(-1000, 1000),
          'list': [for (var i = 0; i < rng.nextInt(4); i++) rng.nextUint32()],
        },
      );
      final text = jsonEncode(question.toJson());
      final back = Question.fromJson(jsonDecode(text) as Map<String, dynamic>);
      expect(back, question);
      expect(jsonEncode(back.toJson()), text);
    });
  });

  group('Fraction obeys the laws of arithmetic', () {
    Fraction randomFraction(SeededRandom rng, {bool nonZero = false}) {
      while (true) {
        final f =
            Fraction(rng.nextIntInRange(-50, 50), rng.nextIntInRange(1, 30));
        if (!nonZero || f != Fraction.zero) return f;
      }
    }

    forAll('commutative, associative, distributive, inverses', (rng) {
      final a = randomFraction(rng);
      final b = randomFraction(rng);
      final c = randomFraction(rng);
      final n = randomFraction(rng, nonZero: true);
      expect(a + b, b + a);
      expect(a * b, b * a);
      expect((a + b) + c, a + (b + c));
      expect((a * b) * c, a * (b * c));
      expect(a * (b + c), a * b + a * c);
      expect(a - a, Fraction.zero);
      expect(a + -a, Fraction.zero);
      expect((a / n) * n, a);
      expect(n / n, Fraction.one);
    });

    forAll('always simplified, and ordering matches cross-multiplication',
        (rng) {
      final a = randomFraction(rng);
      final b = randomFraction(rng);
      expect(a.denominator, greaterThan(0));
      final g = a.numerator.abs() == 0 ? a.denominator : null;
      if (g == null) {
        var x = a.numerator.abs();
        var y = a.denominator;
        while (y != 0) {
          final t = x % y;
          x = y;
          y = t;
        }
        expect(x, 1, reason: '$a is not in simplest form');
      } else {
        expect(a.denominator, 1, reason: 'zero is 0/1');
      }
      final cross =
          (a.numerator * b.denominator).compareTo(b.numerator * a.denominator);
      expect(a.compareTo(b).sign, cross.sign);
      expect(a.wholePart * a.denominator + a.fractionalPart.numerator,
          a.numerator);
    });
  });

  group('SeededRandom ranges', () {
    forAll('nextInt stays below any max up to 2^32', (rng) {
      final max = rng.nextIntInRange(1, 0x100000000);
      final value = rng.nextInt(max);
      expect(value, inInclusiveRange(0, max - 1), reason: 'max $max');
    });

    forAll('nextIntInRange stays inside any range', (rng) {
      final a = rng.nextIntInRange(-1000000000, 1000000000);
      final b = a + rng.nextIntInRange(0, 1000000);
      expect(rng.nextIntInRange(a, b), inInclusiveRange(a, b));
    });

    forAll('shuffle is a permutation', (rng) {
      final list = List.generate(rng.nextInt(30), (i) => i);
      final copy = [...list];
      rng.shuffle(copy);
      expect(copy.toList()..sort(), list);
    });
  });

  group('fuzzing matches()', () {
    const alphabet = [
      '0', '1', '2', '5', '9', ' ', ' ', ':', '/', '.', ',', '-', '+', //
      '−', '£', '€', r'$', 'p', 'c', 'r', 'h', 'm', 'x', '=', '%', 'a',
      'am', 'pm', 'hour', 'min', 'rem', ' ', '\t', '½', '١',
    ];

    forAll('never throws on arbitrary input', (rng) {
      final answer = randomAnswer(rng);
      final input = StringBuffer();
      final length = rng.nextInt(16);
      for (var i = 0; i < length; i++) {
        input.write(rng.pick(alphabet));
      }
      expect(() => answer.matches(input.toString()), returnsNormally,
          reason: '"$input" for $answer');
    });

    forAll('never throws on very long numbers', (rng) {
      final answer = randomAnswer(rng);
      final digits =
          List.generate(rng.nextIntInRange(10, 60), (_) => rng.nextInt(10))
              .join();
      for (final input in [
        digits,
        '$digits.$digits',
        '$digits/$digits',
        '£$digits',
        '${digits}p',
        '$digits r $digits',
        '$digits:$digits'
      ]) {
        expect(() => answer.matches(input), returnsNormally,
            reason: '"$input" for $answer');
      }
    });
  });
}
