import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

void main() {
  const s = EnglishMathsStrings();

  test('formatInteger uses thousands separators and a Unicode minus', () {
    expect(s.formatInteger(0), '0');
    expect(s.formatInteger(999), '999');
    expect(s.formatInteger(1000), '1,000');
    expect(s.formatInteger(-1234567), '−1,234,567');
    expect(s.minusSign, '−');
  });

  test('formatDecimal', () {
    expect(s.formatDecimal(450, 2), '4.50');
    expect(s.formatDecimal(5, 3), '0.005');
    expect(s.formatDecimal(-5, 1), '−0.5');
    expect(s.formatDecimal(123456789, 2), '1,234,567.89');
    expect(s.formatDecimal(42, 0), '42');
  });

  test('withUnit', () {
    expect(s.withUnit('15', '%'), '15%');
    expect(s.withUnit('250', 'g'), '250 g');
  });

  test('formatFraction', () {
    expect(s.formatFraction(3, 4), '3/4');
    expect(s.formatFraction(-3, 4), '−3/4');
    expect(s.formatFraction(3, -4), '−3/4');
    expect(s.formatFraction(7, 4, mixed: true), '1 3/4');
    expect(s.formatFraction(8, 4, mixed: true), '2');
    expect(s.formatFraction(3, 4, mixed: true), '3/4');
    expect(s.formatFraction(0, 4), '0/4');
    expect(s.formatFraction(5, 1), '5');
  });

  test('money, duration and clock time', () {
    expect(s.formatMoney(1250, 'GBP'), '£12.50');
    expect(s.formatMoney(99, 'GBP'), '99p');
    expect(s.formatMoney(-99, 'EUR'), '−99c');
    expect(s.formatMoney(1250, 'JPY'), 'JPY 12.50');
    expect(s.formatDuration(150), '2 hours 30 minutes');
    expect(s.formatClockTime(0), '12:00 am');
    expect(s.formatClockTime(13 * 60 + 7), '1:07 pm');
    expect(s.formatClockTime(1439), '11:59 pm');
  });

  test('worksheet words', () {
    const en = EnglishMathsStrings();
    expect([
      for (final t in Topic.values) en.topicName(t.id)
    ], [
      'Addition',
      'Subtraction',
      'Multiplication',
      'Division',
      'Times tables',
      'Fractions',
      'Percentages',
      'Order of operations',
      'Linear equations',
      'Word problems',
      'Decimals',
      'Negative numbers',
      'Ratio',
      'Area and perimeter',
      'Angles',
      'Circles',
      'Statistics',
      'Powers and roots',
      'Factors and primes',
      'Sequences',
      'Expanding brackets',
      'Factorising',
      'Quadratic equations',
    ]);
    expect(en.topicName('my_topic'), 'my_topic');
    expect(en.difficultyName(Difficulty.hard), 'hard');
    expect(en.worksheetTitle(['Addition', 'Fractions'], 'easy'),
        'Addition and Fractions (easy)');
    expect(en.answerKeyHeading, 'Answer key');
    expect(en.worksheetNameLabel, 'Name');
    expect(en.worksheetDateLabel, 'Date');
    expect(en.answerLine('B) 12'), 'Answer: B) 12');
    expect([for (var i = 0; i < 7; i++) en.choiceLabel(i)].join(), 'ABCDEFG');
    expect(() => en.choiceLabel(7), throwsRangeError);
    expect(() => en.choiceLabel(-1), throwsRangeError);
  });

  test('translations extend the English strings and override parts', () {
    const custom = _Custom();
    expect(custom.formatDuration(80), '80 min');
    expect(custom.formatInteger(1000), '1,000', reason: 'falls back');
  });
}

final class _Custom extends EnglishMathsStrings {
  const _Custom();

  @override
  String formatDuration(int minutes) => '$minutes min';
}
