# maths_question_generator

[![pub package](https://img.shields.io/pub/v/maths_question_generator.svg)](https://pub.dev/packages/maths_question_generator)
[![CI](https://github.com/MathBase-Times-Tables-Maths/maths_question_generator/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/MathBase-Times-Tables-Maths/maths_question_generator/actions/workflows/ci.yml)
[![codecov](https://codecov.io/gh/MathBase-Times-Tables-Maths/maths_question_generator/branch/main/graph/badge.svg)](https://codecov.io/gh/MathBase-Times-Tables-Maths/maths_question_generator)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Deterministic maths question generator for Dart and Flutter. Generate questions
by topic and difficulty, each with the correct answer, step-by-step worked
solutions written for children, and optional multiple-choice distractors built
from the mistakes children actually make. The same seed always gives the same
questions, on every platform.

## Install

```sh
dart pub add maths_question_generator     # Dart
flutter pub add maths_question_generator  # Flutter
```

It has no Flutter dependency and runs on every platform: Android, iOS, web
(JavaScript and Wasm), Windows, macOS and Linux.

## Quick start

<!-- quick-start:start -->
```dart
import 'package:maths_question_generator/maths_question_generator.dart';

void main() {
  final gen =
      MathsGenerator(config: GeneratorConfig(seed: 42, distractorCount: 3));
  final q = gen.generate(Topic.addition, Difficulty.medium);
  print(q.prompt); // What is 15 + 56?
  print(q.choices.map((c) => c.display).join(', ')); // 72, 74, 71, 701
  print(q.answer.matches(' 71 ')); // true
  print(q.steps[0].explanation); // Add the ones: 5 + 6 = 11. …
}
```
<!-- quick-start:end -->

Batches, quizzes and rebuilding a question from its id:

```dart
final batch = gen.generateMany(Topic.division, Difficulty.medium, count: 20);
final quiz = gen.generateQuiz(
  {Topic.addition: 5, Topic.timesTables: 5},
  difficulty: Difficulty.medium,
);
final again = gen.fromId(q.id); // equal to q
final json = q.toJson(); // and Question.fromJson(json)
```

All topics are built in: arithmetic (addition, subtraction, multiplication,
division and times tables), fractions, percentages, order of operations,
linear equations, word problems, decimals, negative numbers, ratio, area
and perimeter, angles, circles, statistics, powers and roots, factors and
primes, sequences, expanding brackets, factorising, and quadratic equations. See
[`example/example.dart`](example/example.dart) for more.

## Topics

Generated from each generator's `describe()`:

<!-- topics:start -->
| Topic | Easy | Medium | Hard |
|---|---|---|---|
| `addition` | Add two numbers from 1 to 9. | Add two 2-digit numbers, carrying from the ones (47 + 38). | Add 3- and 4-digit numbers with at least two carries. |
| `subtraction` | Subtract numbers up to 9. | Subtract 2-digit numbers, exchanging in the ones (52 − 17). | Subtract from 3- and 4-digit numbers, exchanging across a zero (503 − 128). |
| `multiplication` | Multiply two numbers from 2 to 9. | Multiply a 2-digit number by a 1-digit number. | Long multiplication: up to 3 digits × 2 digits (347 × 26). |
| `division` | Division facts from the 2 to 10 times tables. | Divide up to 999 by 2 to 9 exactly. | Divide up to 9,999 by 2 to 12 with a remainder (1,234 ÷ 7). |
| `times_tables` | The 1, 2, 5 and 10 times tables × 1 to 10. | The 2, 3, 4, 5, 6, 7, 8, 9 and 10 times tables × 2 to 10. | The 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 and 12 times tables × 2 to 12; 40% missing factor (12 × ? = 96). |
| `fractions` | Simplify fractions with denominators up to 10, and say what fraction of a group has a property. | Add and subtract fractions with the same denominator (2 to 12). | Add, subtract, multiply and divide fractions with different denominators (2 to 12), including mixed numbers. |
| `percentages` | Find 10%, 25% or 50% of a multiple of 20. | Find any whole-number percentage of an amount (7% of 300). | Percentage increase and decrease, and finding the original amount after a change (including prices). |
| `order_of_operations` | Two operations where × or ÷ comes first (3 + 4 × 2). | Three operations with one pair of brackets ((3 + 4) × 2 − 5). | Five or six operations with nested brackets, squares and cubes. |
| `linear_equations` | Solve x + a = b and x − a = b. | Solve two-step equations such as 3x + 5 = 20. | Solve equations with x on both sides, such as 5x + 3 = 2x + 12. |
| `word_problems` | One-step + or − stories with numbers up to 20. | Two-step stories with numbers up to 100, including × and ÷. | Multi-step stories about money (change, two items), time (clock times, lengths of time) and measures (g/kg, ml/l, cm/m). |
| `decimals` | Add or subtract numbers with 1 decimal place, carrying or exchanging (3.4 + 2.7). | Multiply or divide by 10, 100 or 1,000, and add or subtract numbers with 1 and 2 decimal places (4.5 + 2.37). | Multiply a decimal by a whole number or a decimal (0.3 × 0.4), and divide a decimal by a whole number (7.2 ÷ 4). |
| `negative_numbers` | Add or subtract across zero with numbers from −10 to 10, including temperature changes (−3 + 5). | Add and subtract negative numbers from −20 to 20, including subtracting a negative (4 − (−6)). | Multiply and divide with negative numbers up to 12 × 12 (−6 × 4, −24 ÷ (−3)). |
| `ratio` | Simplify a ratio (12:18 = 2:3) and scale a "for every" ratio up. | Share an amount in a ratio (£40 in the ratio 3:5), and find the total or another share from one share. | Share in a three-part ratio, share from a difference, and write a ratio as a fraction (3:5 → 3/8). |
| `area_and_perimeter` | The area or perimeter of a rectangle or square with sides up to 12. | A missing side from the area or perimeter, and the area of a triangle. | The area or perimeter of an L-shape, and the area of a parallelogram or trapezium. |
| `angles` | The missing angle on a straight line, around a point or in a right angle. | Angles in triangles (including isosceles) and quadrilaterals, and where two lines cross. | Angles with parallel lines, the angles of regular polygons and the sum of interior angles. |
| `circles` | The diameter from the radius, or the radius from the diameter. | The circumference from the radius or diameter, to 1 decimal place. | The area of a circle, the radius or diameter from the circumference, and the area or perimeter of a semicircle. |
| `statistics` | The mode or range of up to 7 numbers, or the median of 5. | The mean of 4 to 6 numbers, or the median of an even count. | A missing number from the mean, the new mean when a number is added, and the mean from frequencies. |
| `powers_and_roots` | Squares up to 12², cubes up to 5³ and square roots up to √144. | Higher powers (2⁵), cube roots (∛64), and adding or subtracting powers and roots (3² + √16). | The index laws (2³ × 2⁴), missing powers, powers of 0 and 1, and order of operations with powers and roots. |
| `factors_and_primes` | The highest common factor of two numbers up to 30, the lowest common multiple of two numbers up to 10, and the next prime number. | The highest common factor of two numbers up to 100, the lowest common multiple of two numbers up to 20, and how many factors a number has. | Highest common factors and lowest common multiples of three numbers, from prime factors (2³ × 3) and in stories, and missing powers. |
| `sequences` | The next or a missing number in a sequence that adds or subtracts up to 10 each time. | Bigger steps, sequences that multiply or divide, and a term from the nth term rule (3n + 2). | Finding the nth term rule, the 20th or 50th term, and which term a number is. |
| `expanding_brackets` | One bracket with a number outside (3(2x + 5)). | One bracket with an x outside (2x(3x − 4)), and two brackets to expand and simplify. | Two brackets multiplied ((x + 2)(x − 3)), a bracket squared, and brackets with a number in front of x. |
| `factorising` | Taking out a number (6x + 15). | Taking out an x as well (12x² + 18x), and quadratics with only plus signs (x² + 5x + 6). | Quadratics with minus signs, the difference of two squares, and quadratics with a number in front of x². |
| `quadratic_equations` | Square roots (x² = 49) and equations already in brackets. | Factorising to solve x² + 5x + 6 = 0 and x² − 4x = 0. | A number in front of x², equations to rearrange first, and the quadratic formula to 2 decimal places. |
<!-- topics:end -->

With `allowNegatives: true`, addition, subtraction and fraction subtraction
(medium and hard) and multiplication (hard) sometimes use negative numbers;
order of operations may have negative numbers and results, linear
equations have x from −12 to 12 with negative coefficients and constants,
and decimal subtraction (medium) sometimes has a negative answer. The
negative numbers topic always uses negative numbers, whatever the setting.
Linear equation answers are shown as `x = 5`; `5` is accepted too.

The arithmetic and times-tables generators take options. For example, to practise only the 7
and 8 times tables:

```dart
gen.registry.replace(TimesTablesGenerator(
  options: TimesTablesOptions(tables: {7, 8}, missingFactorPercent: 50),
));
```

Options change the question ids (for example `times_tables~t7.8-r50`), so a
question can only be rebuilt by a generator with the same options.

Word problems take options too: the currency, which groups of hard
questions to ask, and extra names and items (an item with a price range is
also sold in money questions):

```dart
gen.registry.replace(WordProblemsGenerator(
  options: WordProblemsOptions(
    currency: 'EUR',
    contexts: {WordContext.money, WordContext.time},
    extraNames: ['Zoë'],
    extraItems: [WordItem('kite', 'kites', minPrice: 300, maxPrice: 900)],
  ),
));
```

Ratio sharing questions use `RatioOptions(currency: 'EUR')` the same way.
Simplified ratios are answered with a `RatioAnswer`, which accepts `2:3`,
`2 : 3` or `2 to 3`, but not an equivalent ratio such as `4:6`.
Area and perimeter answers carry their unit (`28 cm²`); typed answers may
leave it out or write it as `cm2`, `cm^2`, `sq cm` or `square cm`.
Angles are in degrees (`35°`); `35`, `35 degrees` and `35 deg` are
accepted too. Circle answers use the calculator's π and are rounded to
1 decimal place (`78.5 cm²`); typed answers must match to 1 decimal
place, so `78.54` is marked wrong. Whole-number answers accept zeros after
the point (`16.0` for 16), and whole-number and decimal answers accept the
name of what was asked for (`mean = 16`). An nth term rule is a
`LinearExpressionAnswer`: `3n + 2` also matches `2 + 3n`, `3×n+2` or
`nth term = 3n + 2`, but not a rule that is not simplified, such as
`3(n + 1) − 1`. Algebra answers accept the usual ways of typing them: `x^2`
for `x²`, brackets in either order, and `2, -3` for `x = −3 or x = 2`.

## Determinism

A question is a pure function of the seed, topic, generator options,
difficulty, index and `allowNegatives`. It does not depend on call order,
other topics, `distractorCount` or `includeLatex`, and it is identical on the
Dart VM, the web (dart2js and Wasm) and Flutter.

- Every question has an id such as `v1:42:addition:easy:7`. `gen.fromId(id)`
  rebuilds it exactly, and `gen.generateAt(topic, difficulty, index: 7)` jumps
  straight to it.
- Without a seed, a random one is chosen; read it from `gen.seed` to
  reproduce the output later.
- `generateMany` and `generateQuiz` skip repeats within a call by default
  (`unique: true`). If a topic runs out of distinct questions, repeats come
  back evenly instead of failing.
- To avoid repeats across calls, keep one set and pass it as `seenKeys`.
  Each call skips the questions in it and adds the ones it returns, so a
  learner pressing "new questions" again and again never sees one twice
  until a topic runs out. `gen.repeatKey(question)` gives the key to store.

## CLI

The `mathgen` command prints questions as text, JSON or a markdown worksheet
with an answer key.

```sh
dart run maths_question_generator:mathgen --topic times_tables --difficulty easy \
  --count 2 --seed 42 --choices 4 --show-answers
```

```text
1. What is 4 × 1?
   A) 4
   B) 8
   C) 6
   D) 3
   Answer: A) 4

2. What is 2 × 5?
   A) 10
   B) 7
   C) 5
   D) 12
   Answer: A) 10
```

After `dart pub global activate maths_question_generator`, the command is just
`mathgen`.

| Option | Meaning |
| --- | --- |
| `-t`, `--topic` | A topic id (`times_tables`) or name (`timesTables`). Repeat it for a mixed quiz; `--count` is then the total, split between the topics. |
| `-d`, `--difficulty` | `easy`, `medium` (default) or `hard`. |
| `-n`, `--count` | How many questions, 1 to 1,000 (default 10). |
| `-s`, `--seed` | 0 to 4294967295. Without it a random seed is used and printed (to stderr, or in the JSON), so the output can be reproduced. |
| `-c`, `--choices` | Multiple choice with N options (2 to 7), labelled A to G. |
| `-f`, `--format` | `text` (default), `json` (`{"seed": …, "questions": […]}`) or `markdown` (a worksheet that always ends with an answer key). |
| `--show-answers`, `--show-steps` | Answers in text; worked steps in text and in the markdown answer key. |
| `--allow-negatives`, `--latex`, `--no-unique` | Negative numbers where a topic allows them; LaTeX in markdown and JSON; allow repeated questions. |
| `--list-topics`, `--version`, `--help` | List the topics with what each difficulty covers; print the version; show the help. |

Exit codes: `0` success, `64` usage error (unknown flag or topic, bad value),
`70` internal error.

## Writing a custom generator

```dart
final class DoublingGenerator extends QuestionGenerator {
  const DoublingGenerator();

  @override
  TopicKey get topic => const CustomTopic('doubling');

  @override
  String describe(Difficulty difficulty) => 'Double a number up to 100.';

  @override
  Question generate(QuestionContext ctx) {
    final n = ctx.rng.nextIntInRange(2, 100); // only ever use ctx.rng
    return ctx.question(
      prompt: 'What is double $n?',
      answer: IntegerAnswer(2 * n),
      steps: [SolutionStep('Double $n is $n + $n = ${2 * n}.')],
    );
  }

  // Optional: mistake-based distractors, best first. The engine checks them
  // and tops up with nearby values.
  @override
  List<Answer> distractorCandidates(Question q, QuestionContext ctx) =>
      [IntegerAnswer((q.answer as IntegerAnswer).value ~/ 2 * 3)];
}

gen.registry.register(const DoublingGenerator());
```

Rules: draw every random number from `ctx.rng`, never let `distractorCount`
or `includeLatex` change what you draw, use `ctx.retry` for rejection
sampling (it stops after 1,000 attempts), and override `verify` to recompute
the answer independently (checked in debug builds).

## How this compares

The closest package is
[`random_math_quiz`](https://pub.dev/packages/random_math_quiz), which
generates the four operations on integers, fractions and decimals with exact
rational answers. This package aims at children's practice apps and
worksheets:

| | `maths_question_generator` | `random_math_quiz` |
|---|---|---|
| Topics | 23, from times tables to linear equations, decimals, negative numbers, ratio, area and perimeter, angles, circles, statistics, powers and roots, factors and primes, sequences, expanding brackets, factorising and quadratic equations | +, −, ×, ÷ on integers, fractions and decimals |
| Worked steps for children | Yes, with LaTeX | No |
| Multiple choice | Wrong answers from real mistakes (forgot to carry, 100-minute hour, …), with the answer evenly spread among the choices | No |
| Same seed, same questions on every platform | Yes, its own PRNG, checked on the VM, JavaScript and Wasm | Uses `dart:math` `Random`, which does not promise that |
| Money, time and measures answers | Yes | No |
| Question ids, JSON, CLI worksheets | Yes | No |
| Exact fractions | Yes (`Fraction`) | Yes (`Rational`) |

## Roadmap

Ideas for future versions (spec §17):

- `maths_question_widgets`: Flutter question cards, multiple-choice widgets
  and step-by-step reveal.
- Adaptive difficulty from a learner's answer history.
- Translations (Hindi, Telugu, Spanish and more) through `MathsStrings`,
  including answer checking that understands each locale's numbers.
- `QuantityAnswer` with unit conversion.
- Curriculum tags (for example UK National Curriculum year groups).
- CLI flags for generator options (times tables, currency, word contexts,
  ratio currency).
- A Java/Kotlin port for JVM back ends, sharing the PRNG test vectors and
  golden files.

## Contributing

Contributions are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md) for the
setup, the branching workflow and a checklist for adding a topic, and
[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).

## Licence

MIT © MathBase-Times-Tables-Maths. See [LICENSE](LICENSE).
