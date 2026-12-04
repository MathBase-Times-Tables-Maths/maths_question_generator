@Tags(['cross-platform'])
library;

import 'dart:convert';

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

/// One answer and two distinct distractors for every answer type.
final _cases = <String, List<Answer>>{
  'integer': [IntegerAnswer(85), IntegerAnswer(75), IntegerAnswer(58)],
  'integer with unit': [
    IntegerAnswer(250, unit: 'g'),
    IntegerAnswer(25, unit: 'g'),
    IntegerAnswer(2500, unit: 'g'),
  ],
  'decimal': [
    DecimalAnswer(450, 2),
    DecimalAnswer(45, 2),
    DecimalAnswer(405, 2)
  ],
  'fraction': [
    FractionAnswer(3, 4, requireSimplest: true),
    FractionAnswer(6, 8),
    FractionAnswer(4, 3),
  ],
  'mixed fraction': [
    FractionAnswer(3, 2, preferMixed: true),
    FractionAnswer(2, 5, preferMixed: true),
    FractionAnswer(5, 2, preferMixed: true),
  ],
  'quotient remainder': [
    QuotientRemainderAnswer(7, 2),
    QuotientRemainderAnswer(7, 3),
    QuotientRemainderAnswer(2, 7),
  ],
  'money': [MoneyAnswer(565), MoneyAnswer(635), MoneyAnswer(56500)],
  'duration': [DurationAnswer(25), DurationAnswer(65), DurationAnswer(35)],
  'clock time': [
    ClockTimeAnswer.hm(11, 20),
    ClockTimeAnswer.hm(10, 20),
    ClockTimeAnswer.hm(23, 20),
  ],
};

void main() {
  for (final MapEntry(key: name, value: answers) in _cases.entries) {
    test('Question JSON round trip: $name', () {
      final question = Question(
        id: 'v1:42:acme_test:hard:3:neg',
        topicId: 'acme_test',
        difficulty: Difficulty.hard,
        prompt: 'A question with a $name answer?',
        latex: r'\frac{1}{2}',
        answer: answers.first,
        steps: [
          SolutionStep('First.', expression: '1 + 1 = 2', latex: '1 + 1 = 2'),
          SolutionStep('So the answer is ${answers.first.display}.'),
        ],
        distractors: answers.sublist(1),
        metadata: {
          'operands': [47, 38],
          'nested': {'ok': true, 'ratioPercent': 50, 'label': 'x'},
        },
      );

      final text = jsonEncode(question.toJson());
      final back = Question.fromJson(jsonDecode(text) as Map<String, dynamic>);
      expect(back, question);
      expect(jsonEncode(back.toJson()), text, reason: 'byte-for-byte stable');
      expect(back.choices, question.choices);
      expect(back.correctChoiceIndex, question.correctChoiceIndex);
    });
  }
}
