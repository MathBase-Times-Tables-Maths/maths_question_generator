@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'generator_test_utils.dart';

/// A small calculator for what the algebra questions print, so the tests
/// check the words a learner sees and never the metadata: it works out
/// expressions such as `4(2x + 3) − 2(x − 4)`, `(2x − 1)²` and `3x² − 5`
/// for a value of x.
final class _Reader {
  _Reader(String text, this.x) : text = text.replaceAll(RegExp('[ ,]'), '');

  final String text;
  final Fraction x;
  int at = 0;

  bool _take(String c) {
    if (at < text.length && text[at] == c) {
      at++;
      return true;
    }
    return false;
  }

  Fraction sum() {
    var value = _take('\u2212') ? -_product() : _product();
    while (true) {
      if (_take('+')) {
        value = value + _product();
      } else if (_take('\u2212')) {
        value = value - _product();
      } else {
        return value;
      }
    }
  }

  Fraction _product() {
    Fraction? value;
    while (at < text.length) {
      final digits = RegExp(r'\d+').matchAsPrefix(text, at);
      Fraction part;
      if (digits != null) {
        at = digits.end;
        part = Fraction.whole(int.parse(digits[0]!));
      } else if (_take('x')) {
        part = x;
      } else if (_take('(')) {
        part = sum();
        expect(_take(')'), isTrue, reason: text);
      } else {
        break;
      }
      if (_take('²')) part = part * part;
      value = value == null ? part : value * part;
    }
    return value ?? (throw FormatException('no number at $at in $text'));
  }
}

Fraction _value(String expression, Fraction x) {
  final reader = _Reader(expression, x);
  final value = reader.sum();
  expect(reader.at, reader.text.length, reason: expression);
  return value;
}

/// The expression in `Expand and simplify ….` or `Factorise fully ….`.
String _expression(Question q) =>
    RegExp(r'^(?:Expand|Factorise)(?: and simplify| fully)? (.+)\.$')
        .firstMatch(q.prompt)![1]!;

/// The two sides of `Solve … = ….`.
(String, String) _sides(Question q) {
  final m = RegExp(r'^Solve (.+) = (.+?)\.(?: |$)').firstMatch(q.prompt)!;
  return (m[1]!, m[2]!);
}

/// Whether two printed expressions are the same for every x: two
/// quadratics that agree for five values are.
void _expectSame(String a, String b) {
  for (final x in [-4, -1, 0, 2, 7]) {
    expect(_value(a, Fraction.whole(x)), _value(b, Fraction.whole(x)),
        reason: '$a and $b when x = $x');
  }
}

String _kind(Question q) => q.metadata['kind']! as String;

Set<String> _kinds(Topic topic, Difficulty d) =>
    {for (final q in sample(topic, d)) _kind(q)};

/// Every printed calculation in the steps is true.
void _expectStepsTrue(Question q) {
  for (final s in q.steps) {
    final e = s.expression;
    if (e == null || e.contains(RegExp('[×÷√…]'))) continue;
    final sides = e.split(' = ');
    if (sides.length != 2 || sides[1] == '0' || e.startsWith('x² =')) continue;
    _expectSame(sides[0], sides[1]);
  }
}

void main() {
  Question made(Topic topic, Map<String, Object> metadata, Answer answer) {
    final real = sample(topic, Difficulty.easy, count: 1).single;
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

  List<String> candidates(
    QuestionGenerator generator,
    Map<String, Object> metadata,
    Answer answer,
  ) {
    final q = made(generator.topic as Topic, metadata, answer);
    final ctx = QuestionContext(
      questionId: q.parsedId,
      config: GeneratorConfig(seed: 1),
    ).withForkedRng('distractors');
    return [for (final c in generator.distractorCandidates(q, ctx)) c.display];
  }

  group('ExpandingBracketsGenerator (D97)', () {
    const generator = ExpandingBracketsGenerator();
    sharedGeneratorTests(
      Topic.expandingBrackets,
      generator,
      negativesPossible: (d) => false,
      check: (q, d, negatives) {
        _expectSame(_expression(q), q.answer.display);
        _expectStepsTrue(q);
        expect(q.answer.display, isNot(contains('(')));
        expect(q.answer.display, isNot(startsWith('\u2212')));
        expect(
          q.prompt.contains('simplify'),
          _kind(q) == 'two_singles' || _kind(q) == 'double',
        );
      },
    );

    test('every kind of question appears', () {
      const topic = Topic.expandingBrackets;
      expect(_kinds(topic, Difficulty.easy), {'single'});
      expect(_kinds(topic, Difficulty.medium), {'single_x', 'two_singles'});
      expect(_kinds(topic, Difficulty.hard), {'double'});
      final hard = sample(topic, Difficulty.hard);
      int count(bool Function(Question q) test) => hard.where(test).length;
      expect(
          count((q) => q.prompt.contains(')².')), inInclusiveRange(130, 270));
      expect(
        count((q) => (q.answer as QuadraticExpressionAnswer).b == 0),
        inInclusiveRange(50, 150),
      );
      expect(
        count((q) => (q.answer as QuadraticExpressionAnswer).a > 1),
        greaterThan(200),
      );
    });

    test('distractors', () {
      final single = candidates(
        generator,
        {
          'kind': 'single',
          'numbers': [3, 2, 5],
        },
        LinearExpressionAnswer(6, 15, variable: 'x'),
      );
      expect(single.first, '6x + 5');
      expect(
          single.skip(1).toSet(), {'6x − 15', '6x + 8', '5x + 15', '2x + 15'});

      final withX = candidates(
        generator,
        {
          'kind': 'single_x',
          'numbers': [2, 3, -4],
        },
        QuadraticExpressionAnswer(6, -8, 0),
      );
      expect(withX.first, '6x² − 4');
      expect(withX, containsAll(['6x² + 8x', '6x² − 4x', '6x² − 8']));

      // 4(2x + 3) − 2(x − 4): −2 × −4 taken as −8.
      final two = candidates(
        generator,
        {
          'kind': 'two_singles',
          'numbers': [4, 2, 3, -2, 1, -4],
        },
        LinearExpressionAnswer(6, 20, variable: 'x'),
      );
      expect(two.first, '6x + 4');
      expect(two, containsAll(['6x + 7', '10x + 20', '10x + 4']));

      final square = candidates(
        generator,
        {
          'kind': 'double',
          'numbers': [1, 3, 1, 3],
        },
        QuadraticExpressionAnswer(1, 6, 9),
      );
      expect(square.first, 'x² + 9');

      final squares = candidates(
        generator,
        {
          'kind': 'double',
          'numbers': [1, 7, 1, -7],
        },
        QuadraticExpressionAnswer(1, 0, -49),
      );
      expect(squares.first, 'x² + 14x − 49');
      expect(squares, contains('x² + 49'));
    });

    test('verify() rejects wrong answers and metadata', () {
      const topic = Topic.expandingBrackets;
      const m = {
        'kind': 'double',
        'numbers': [1, 2, 1, 3],
      };
      bool ok(Map<String, Object> m, Answer a) =>
          generator.verify(made(topic, m, a));
      expect(ok(m, QuadraticExpressionAnswer(1, 5, 6)), isTrue);
      expect(ok(m, QuadraticExpressionAnswer(1, 6, 5)), isFalse);
      expect(ok(m, IntegerAnswer(6)), isFalse);
      expect(
        ok(
          {
            'kind': 'other',
            'numbers': [1, 2, 1, 3],
          },
          QuadraticExpressionAnswer(1, 5, 6),
        ),
        isFalse,
      );
    });
  });

  group('FactorisingGenerator (D99)', () {
    const generator = FactorisingGenerator();
    sharedGeneratorTests(
      Topic.factorising,
      generator,
      negativesPossible: (d) => false,
      check: (q, d, negatives) {
        _expectSame(_expression(q), q.answer.display);
        _expectStepsTrue(q);
        final answer = q.answer as FactorisedAnswer;
        for (final (a, b) in answer.brackets) {
          for (var n = 2; n <= a; n++) {
            expect(a % n == 0 && b % n == 0, isFalse,
                reason: '${answer.display} is not finished');
          }
        }
        expect(q.prompt.contains('fully'), answer.brackets.length == 1);
        // Only the hard level needs minus signs in a quadratic.
        if (d == Difficulty.medium && _kind(q) == 'quadratic') {
          expect(q.prompt, isNot(contains('\u2212')));
        }
      },
    );

    test('every kind of question appears', () {
      const topic = Topic.factorising;
      expect(_kinds(topic, Difficulty.easy), {'common'});
      expect(_kinds(topic, Difficulty.medium), {'common', 'quadratic'});
      expect(_kinds(topic, Difficulty.hard), {'quadratic', 'squares'});
    });

    test('distractors', () {
      final number = candidates(
        generator,
        {'kind': 'common', 'a': 0, 'b': 12, 'c': 18},
        FactorisedAnswer([(2, 3)], factor: 6),
      );
      expect(number.first, '6(2x + 18)');
      expect(number, containsAll(['6(2x − 3)', '2(6x + 9)', '3(4x + 6)']));

      final withX = candidates(
        generator,
        {'kind': 'common', 'a': 12, 'b': 18, 'c': 0},
        FactorisedAnswer([(2, 3)], factor: 6, timesVariable: true),
      );
      expect(withX, containsAll(['x(12x + 18)', '6(2x + 3)']));

      final quadratic = candidates(
        generator,
        {'kind': 'quadratic', 'a': 1, 'b': 5, 'c': 6},
        FactorisedAnswer([(1, 2), (1, 3)]),
      );
      expect(quadratic.first, '(x − 3)(x − 2)');
      expect(quadratic, containsAll(['(x + 1)(x + 6)', '(x − 2)(x + 3)']));
      expect(quadratic, isNot(contains('(x + 2)(x + 3)')));

      final squares = candidates(
        generator,
        {'kind': 'squares', 'a': 1, 'b': 0, 'c': -49},
        FactorisedAnswer([(1, 7), (1, -7)]),
      );
      expect(squares.first, '(x − 7)²');
      expect(squares, containsAll(['(x + 7)²', '(x − 49)(x + 49)']));
    });

    test('verify() rejects answers that are wrong or not finished', () {
      bool ok(Answer a) => generator.verify(
            made(
              Topic.factorising,
              {'kind': 'common', 'a': 0, 'b': 12, 'c': 18},
              a,
            ),
          );
      expect(ok(FactorisedAnswer([(2, 3)], factor: 6)), isTrue);
      expect(ok(FactorisedAnswer([(6, 9)], factor: 2)), isFalse);
      expect(ok(FactorisedAnswer([(3, 2)], factor: 6)), isFalse);
      expect(ok(IntegerAnswer(6)), isFalse);
    });
  });

  group('QuadraticEquationsGenerator (D101)', () {
    const generator = QuadraticEquationsGenerator();
    sharedGeneratorTests(
      Topic.quadraticEquations,
      generator,
      negativesPossible: (d) => true,
      alwaysNegative: true,
      check: (q, d, negatives) {
        final (left, right) = _sides(q);
        final answer = q.answer as SolutionsAnswer;
        Fraction gap(Fraction x) => _value(left, x) - _value(right, x);
        if (answer.decimalPlaces == null) {
          for (final x in answer.values) {
            expect(gap(x), Fraction.zero, reason: '${q.prompt} $x');
          }
        } else {
          expect(q.prompt, endsWith('Give your answers to 2 decimal places.'));
          // The true solution is within half of the last place.
          final half = Fraction(1, 200);
          for (final x in answer.values) {
            expect((gap(x - half) * gap(x + half)).isNegative, isTrue,
                reason: '${q.prompt} $x');
          }
        }
        // One solution only when the brackets are the same.
        if (answer.values.length == 1) {
          expect(
            [for (final s in q.steps) s.expression ?? ''].join(' '),
            contains(')² = 0'),
          );
        }
        _expectStepsTrue(q);
      },
    );

    test('every kind of question appears', () {
      const topic = Topic.quadraticEquations;
      expect(_kinds(topic, Difficulty.easy), {'square', 'brackets'});
      expect(_kinds(topic, Difficulty.medium), {'factorise', 'no_constant'});
      expect(
        _kinds(topic, Difficulty.hard),
        {'factorise', 'rearrange', 'formula'},
      );
    });

    test('the formula steps show the working', () {
      final q = sample(Topic.quadraticEquations, Difficulty.hard)
          .firstWhere((q) => _kind(q) == 'formula');
      final m = q.metadata;
      final [a, b, c] = [
        for (final k in const ['a', 'b', 'c']) m[k]! as int
      ];
      expect(q.steps[1].expression, endsWith(' = ${b * b - 4 * a * c}'));
      expect(q.steps[2].expression, contains('√${b * b - 4 * a * c}'));
      expect(q.steps[2].expression, endsWith('…'));
    });

    test('distractors', () {
      SolutionsAnswer whole(List<int> v) =>
          SolutionsAnswer([for (final n in v) Fraction.whole(n)]);
      final square = candidates(
        generator,
        {'kind': 'square', 'a': 1, 'b': 0, 'c': -36},
        whole([-6, 6]),
      );
      expect(square.first, 'x = 6');
      expect(square, contains('x = −18 or x = 18'));

      final factorise = candidates(
        generator,
        {'kind': 'factorise', 'a': 1, 'b': 1, 'c': -6},
        whole([-3, 2]),
      );
      expect(factorise.first, 'x = −2 or x = 3');
      expect(factorise, containsAll(['x = 2', 'x = −3', 'x = −6 or x = 1']));

      final noConstant = candidates(
        generator,
        {'kind': 'no_constant', 'a': 1, 'b': -4, 'c': 0},
        whole([0, 4]),
      );
      expect(noConstant.first, 'x = 4');
      expect(noConstant, contains('x = −4 or x = 0'));

      // 2x² + 7x + 3 = 0
      final number = candidates(
        generator,
        {'kind': 'factorise', 'a': 2, 'b': 7, 'c': 3},
        SolutionsAnswer([Fraction(-1, 2), const Fraction.whole(-3)]),
      );
      expect(number.first, 'x = 1/2 or x = 3');
      expect(number, containsAll(['x = −3 or x = −1', 'x = −3 or x = −2']));

      // x² + 3x − 5 = 0
      final formula = candidates(
        generator,
        {'kind': 'formula', 'a': 1, 'b': 3, 'c': -5},
        SolutionsAnswer(
          [Fraction(119, 100), Fraction(-419, 100)],
          decimalPlaces: 2,
        ),
      );
      expect(formula.first, 'x = −1.19 or x = 4.19');
      expect(formula, contains('x = −8.39 or x = 2.39'));
    });

    test('verify() rejects wrong answers', () {
      bool ok(int a, int b, int c, Answer answer) => generator.verify(
            made(
              Topic.quadraticEquations,
              {'kind': 'factorise', 'a': a, 'b': b, 'c': c},
              answer,
            ),
          );
      SolutionsAnswer rounded(int x, int y) => SolutionsAnswer(
            [Fraction(x, 100), Fraction(y, 100)],
            decimalPlaces: 2,
          );
      final two =
          SolutionsAnswer([const Fraction.whole(-2), const Fraction.whole(-3)]);
      expect(ok(1, 5, 6, two), isTrue);
      expect(ok(1, -5, 6, two), isFalse);
      expect(ok(1, 5, 6, SolutionsAnswer([const Fraction.whole(-2)])), isFalse);
      expect(ok(1, 5, 7, two), isFalse);
      expect(ok(1, 5, 6, IntegerAnswer(-2)), isFalse);
      expect(ok(1, 3, -5, rounded(119, -419)), isTrue);
      expect(ok(1, 3, -5, rounded(120, -419)), isFalse);
    });
  });
}
