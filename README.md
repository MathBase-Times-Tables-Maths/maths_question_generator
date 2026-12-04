# maths_question_generator

[![CI](https://github.com/MathBase-Times-Tables-Maths/maths_question_generator/actions/workflows/ci.yml/badge.svg?branch=develop)](https://github.com/MathBase-Times-Tables-Maths/maths_question_generator/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
<!-- pub version and coverage badges are added at release (M8). -->

> 🚧 **Work in progress.** Not yet published to pub.dev. The design is in
> [`MATHS_QUESTION_GENERATOR_SPEC.md`](MATHS_QUESTION_GENERATOR_SPEC.md).

Deterministic maths question generator for Dart and Flutter. Generate questions
by topic and difficulty, each with the correct answer, step-by-step worked
solutions written for children, and optional multiple-choice distractors built
from the mistakes children actually make. The same seed always gives the same
questions, on every platform.

## Install

_Coming with the first release._

## Quick start

```dart
import 'package:maths_question_generator/maths_question_generator.dart';

final gen = MathsGenerator(
  config: GeneratorConfig(seed: 42, distractorCount: 3),
);

final q = gen.generate(Topic.addition, Difficulty.easy);
print(q.prompt);               // the question
print(q.answer.matches('42')); // lenient answer checking
print(q.choices);              // answer plus distractors, in a fixed order

final batch = gen.generateMany(Topic.division, Difficulty.medium, count: 20);
final quiz = gen.generateQuiz(
  {Topic.addition: 5, Topic.timesTables: 5},
  difficulty: Difficulty.medium,
);
final again = gen.fromId(q.id); // equal to q
```

All topics are built in: arithmetic (addition, subtraction, multiplication,
division and times tables), fractions, percentages, order of operations,
linear equations and word problems. See
[`example/example.dart`](example/example.dart) for more.

## Topics

| Topic | Easy | Medium | Hard |
|---|---|---|---|
| `addition` | Two numbers from 1 to 9 | Two 2-digit numbers, carrying from the ones | 3- and 4-digit numbers, at least two carries |
| `subtraction` | Numbers up to 9 | 2-digit numbers, exchanging in the ones | 3- and 4-digit numbers, exchanging across a zero |
| `multiplication` | Two numbers from 2 to 9 | 2-digit × 1-digit | Long multiplication, up to 3 digits × 2 digits |
| `division` | Facts from the 2–10 times tables | Up to 999 ÷ 2–9, exact | Up to 9,999 ÷ 2–12 with a remainder |
| `times_tables` | 1, 2, 5 and 10 tables | 2–10 tables | 2–12 tables, 40% missing factor (`7 × ? = 56`) |
| `fractions` | Simplify (denominators up to 10); "what fraction?" stories | Add and subtract with the same denominator | Different denominators, ×, ÷ and mixed numbers |
| `percentages` | 10%, 25% or 50% of multiples of 20 | Any whole percentage of an amount | Percentage change; reverse percentages (numbers and prices) |
| `order_of_operations` | `4 + 9 × 10`: numbers 1–12, answers 0–100 | `9 × (13 + 3) − 6`: one pair of brackets, answers 0–200 | `(45 ÷ (16 − 7) + 2²) × 7`: nested brackets and a power, results within ±1,000 |
| `linear_equations` | `x + 9 = 11` | `3x + 5 = 20` | `9x + 7 = 4x + 17` |
| `word_problems` | One-step + or − stories, numbers up to 20 | Two-step stories up to 100, with × and ÷ | Money (change, two items), time (end time, time between, total time) and measures (g/kg, ml/l, cm/m) |

With `allowNegatives: true`, addition, subtraction and fraction subtraction
(medium and hard) and multiplication (hard) sometimes use negative numbers;
order of operations may have negative numbers and results, and linear
equations have x from −12 to 12 with negative coefficients and constants.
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

_Coming in M8._

## Roadmap

_Coming in M8._

## Contributing

_A full guide arrives in M8. In short: branch from `develop` as `feature/<name>`,
use Conventional Commits, and open a pull request into `develop`._

Enable the local pre-push hook once per clone:

```sh
git config core.hooksPath .githooks
```

## Licence

MIT © MathBase-Times-Tables-Maths. See [LICENSE](LICENSE).
