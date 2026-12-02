# Maths Question Generator — Implementation Spec (rev. 2)

> **For Claude Code:** This is the full brief for an open-source Dart package. Build it milestone by milestone (Section 15). After each milestone, run `dart format`, `dart analyze --fatal-infos` and `dart test`, and fix every issue before you move on. Ask before you add any dependency that is not listed in Section 4. Follow the branching workflow in Section 14.
>
> **Revision 2** folds in the design review held before M1. Section 0 records every decision. Items marked **(proposed)** were recommended in review but not yet explicitly confirmed. Confirm or change them in the review of the PR that introduces this document.

---

## 0. Decision log

| # | Decision | Status | Where |
|---|---|---|---|
| D1 | `args` is a **runtime** dependency (CLI only, never exported). `dart:io` is banned under `lib/`. | Confirmed | §4, §12 |
| D2 | Own PRNG: **xoshiro128\*\*** seeded by **splitmix32**, 32-bit only, web-safe. `dart:math` `Random` is used only to pick a seed when none is given. | Confirmed | §7.4 |
| D3 | **Per-question seeding** from `(seed, topicId, difficulty, index)`. Each topic/difficulty pair has its own counter. Readable ids. `generateAt` and `fromId`. | Confirmed | §7.5 |
| D4 | New answer types `MoneyAnswer`, `DurationAnswer`, `ClockTimeAnswer`. Optional `unit` on `IntegerAnswer` and `DecimalAnswer`. `DecimalAnswer` is stored as a scaled integer. | Confirmed | §6.3 |
| D5 | Batches avoid repeats by default (`unique: true`), by skipping indices. When a pool runs out, repeats are spread evenly. It never throws. | Confirmed | §7.6 |
| D6 | Package `maths_question_generator`, repo `MathBase-Times-Tables-Maths/maths_question_generator`, MIT © MathBase-Times-Tables-Maths. CLI executable `mathgen`. | Confirmed | §1 |
| D7 | Topics are identified by a **string id**. `Topic` enum and custom topics share a `TopicKey` interface. `Question` stores `topicId`. | (proposed) | §6.2, §7.2 |
| D8 | `FractionAnswer.requireSimplest` for "simplify" questions. A distractor is invalid if `answer.matches(distractor.display)` would accept it. | (proposed) | §6.3, §9 |
| D9 | The sign-error distractor is used only when `allowNegatives` is true. With the default (false), equations use other mistake strategies. | (proposed) | §9 |
| D10 | Generators receive a `QuestionContext` object instead of positional parameters, so it can grow without breaking changes. Distractors are produced by a separate generator method that uses a forked RNG. | (proposed) | §7.2 |
| D11 | Concrete number ranges per topic and difficulty are fixed in this spec (§8), so tests can assert them exactly. | (proposed) | §8 |
| D12 | Branching: `feature/*` → `develop` → `main`. One PR per milestone. The maintainer merges. Conventional Commits. | Confirmed | §14 |

---

## 1. Overview

**Package name:** `maths_question_generator`. This was free on pub.dev at the time of the review (2026-12-02). Pub.dev does not reserve names; a name is only yours once you publish.
**Repository:** https://github.com/MathBase-Times-Tables-Maths/maths_question_generator (private until release).
**CLI executable:** `mathgen`.

This is a pure-Dart library that generates maths questions by topic and difficulty. Each question comes with:
- the correct answer
- step-by-step worked solutions written for children
- optional multiple-choice distractors built from **real mistakes**

It is **deterministic**: the same seed and configuration always give the same questions, on every platform. That makes it useful for tests, shareable worksheets and reproducible quizzes.

**Primary consumers:**
- Flutter education apps (for example Numeroo)
- Worksheet and quiz generators
- Server-side Dart (APIs, CLIs)

**Licence:** MIT, © MathBase-Times-Tables-Maths.

**Positioning** (for the README): the closest existing package is `random_math_quiz`. We differ through worked steps for children, mistake-based distractors, a cross-platform determinism guarantee, money and time answers, and a CLI that produces worksheets.

---

## 2. Goals

1. A clean, well-documented public API that is easy to use in a few lines.
2. Deterministic generation with our own seeded PRNG, identical on the VM, web (JS and Wasm) and Flutter.
3. An extensible architecture, so contributors can add a new topic by writing one class. No edits to enums are needed.
4. Worked steps for every question, written for children (ages 5–14) by default.
5. Multiple-choice distractors built from common mistakes, not random numbers.
6. JSON serialisation of questions, for storage and transport. Ids can also rebuild questions.
7. 90%+ test coverage. Zero analyzer issues under `package:lints/recommended.yaml` with `--fatal-infos`.

## 3. Non-goals (v1)

- No Flutter dependency. Widgets can come later as a separate package.
- No symbolic algebra engine and no LaTeX rendering. We expose plain text plus an optional simple LaTeX string.
- No localisation beyond UK English in v1, but the design allows for it (§10).
- No network calls and no AI generation. Everything is local and rule-based.
- No unit conversion in answers (for example "2500 g" for "2.5 kg"). The prompt states the unit expected.

---

## 4. Tech stack

- **Dart SDK:** `>=3.4.0 <4.0.0`. Use records, patterns and sealed classes where they help.
- **Runtime dependencies:**
  - `args`: used only by the CLI code in `lib/src/cli/`, which the public library never exports. Flutter apps therefore never compile it.
  - `meta`: for annotations such as `@immutable`.
- **Dev dependencies:** `test`, `lints`, `coverage`.
- **Random numbers:** our own `SeededRandom` (§7.4). `dart:math` `Random` may appear in exactly one place: picking a seed when `GeneratorConfig.seed` is null.
- **Platform rule:** nothing under `lib/` may import `dart:io` (or `dart:html`/`dart:ffi`). This keeps every platform supported on pub.dev. Only `bin/mathgen.dart` touches `dart:io`.

---

## 5. Repository structure

```
maths_question_generator/
├── lib/
│   ├── maths_question_generator.dart      # Public exports only (never exports src/cli)
│   └── src/
│       ├── core/
│       │   ├── question.dart              # Question model + JSON
│       │   ├── answer.dart                # Answer types (sealed) + parsing for matches()
│       │   ├── solution_step.dart
│       │   ├── difficulty.dart
│       │   ├── topic.dart                 # TopicKey, Topic enum, CustomTopic
│       │   ├── generator_config.dart
│       │   ├── seeded_random.dart         # xoshiro128** + splitmix32 + FNV-1a
│       │   ├── question_context.dart
│       │   └── question_generator.dart    # Abstract base for topic generators
│       ├── engine/
│       │   ├── maths_generator.dart       # Main facade
│       │   ├── generator_registry.dart
│       │   ├── question_id.dart           # id format / parsing
│       │   └── dedupe.dart
│       ├── generators/
│       │   ├── addition_generator.dart
│       │   ├── subtraction_generator.dart
│       │   ├── multiplication_generator.dart
│       │   ├── division_generator.dart
│       │   ├── times_tables_generator.dart
│       │   ├── fractions_generator.dart
│       │   ├── percentages_generator.dart
│       │   ├── order_of_operations_generator.dart
│       │   ├── linear_equations_generator.dart
│       │   ├── word_problems_generator.dart
│       │   └── word_problem_data.dart     # names, items, templates
│       ├── distractors/
│       │   └── distractor_strategies.dart
│       ├── l10n/
│       │   ├── maths_strings.dart         # abstract MathsStrings
│       │   └── english_maths_strings.dart # UK English default
│       ├── cli/
│       │   └── cli.dart                   # int run(args, out, err): no dart:io
│       └── utils/
│           ├── fraction.dart              # Immutable, always-normalised Fraction
│           └── number_utils.dart          # gcd, lcm, digits, carries/borrows, etc.
├── bin/
│   └── mathgen.dart                       # dart:io glue: calls run(), then exit(code)
├── tool/
│   └── check_coverage.dart                # fails CI below 90%
├── example/
│   └── example.dart
├── test/
│   ├── core/
│   ├── engine/
│   ├── generators/                        # One test file per generator
│   ├── distractors/
│   ├── cli/
│   ├── golden/seed_42.json
│   ├── determinism_test.dart              # tagged `cross-platform`
│   ├── prng_known_answer_test.dart        # tagged `cross-platform`
│   ├── purity_guard_test.dart             # bans Random(/.shuffle(/hashCode in lib/src
│   └── serialization_test.dart
├── .githooks/pre-push                     # blocks direct pushes to main/develop
├── .github/
│   ├── workflows/ci.yml
│   ├── ISSUE_TEMPLATE/{bug_report.md,new_topic.md}
│   └── PULL_REQUEST_TEMPLATE.md
├── dart_test.yaml                         # declares the `cross-platform` tag
├── analysis_options.yaml
├── CHANGELOG.md
├── CONTRIBUTING.md
├── CODE_OF_CONDUCT.md
├── LICENSE
├── README.md
└── pubspec.yaml
```

---

## 6. Core domain model

All model classes are `@immutable`, implement `==` and `hashCode`, and have dartdoc.

### 6.1 Difficulty

```dart
enum Difficulty { easy, medium, hard }
```

Serialised by `name` (`"easy"`), never by `index`.

### 6.2 Topics (D7)

```dart
/// Anything that identifies a topic. Ids match ^[a-z][a-z0-9_]*$.
abstract interface class TopicKey {
  String get id;
}

enum Topic implements TopicKey {
  addition('addition'),
  subtraction('subtraction'),
  multiplication('multiplication'),
  division('division'),
  timesTables('times_tables'),
  fractions('fractions'),
  percentages('percentages'),
  orderOfOperations('order_of_operations'),
  linearEquations('linear_equations'),
  wordProblems('word_problems');

  const Topic(this.id);
  @override
  final String id;

  /// Returns the built-in topic with this id, or null.
  static Topic? fromId(String id);
}

/// For third-party topics. Prefix ids to avoid future clashes, e.g. 'acme_decimals'.
final class CustomTopic implements TopicKey {
  const CustomTopic(this.id);
  @override
  final String id;
}
```

Built-in ids are stable forever. Renaming one is a breaking change.

### 6.3 Answer (sealed) (D4, D8)

```dart
sealed class Answer {
  const Answer();
  String get display;                 // UK English default; see displayWith()
  String displayWith(MathsStrings s);
  Map<String, dynamic> toJson();      // includes "type" discriminator
  factory Answer.fromJson(Map<String, dynamic> json);
  bool matches(String userInput);     // lenient; see rules below
}
```

| Type | Stored as | JSON `type` | Display (en-GB) |
|---|---|---|---|
| `IntegerAnswer` | `int value`, `String? unit` | `integer` | `42`, `1,250`, `250 g`, `15%` |
| `DecimalAnswer` | `int scaledValue`, `int decimalPlaces`, `String? unit` | `decimal` | `4.50` (dp=2) |
| `FractionAnswer` | `int numerator`, `int denominator`, `bool requireSimplest`, `bool preferMixed` | `fraction` | `3/4`, `1 1/2` |
| `QuotientRemainderAnswer` | `int quotient`, `int remainder` | `quotient_remainder` | `7 r 2` |
| `MoneyAnswer` | `int pence`, `String currency` (default `GBP`) | `money` | `£12.50`, `45p` |
| `DurationAnswer` | `int minutes` | `duration` | `1 hour 20 minutes` |
| `ClockTimeAnswer` | `int minutesSinceMidnight` (0–1439) | `clock_time` | `3:45 pm` |

Notes:
- `DecimalAnswer` exposes `double get value` for convenience only. Equality, JSON and matching all use `scaledValue`. This keeps floats out of determinism.
- A correct `FractionAnswer` is always built in simplest form. **Distractors** may hold unsimplified fractions (for example a partially simplified `6/8`), which is why numerator and denominator are stored as given and not normalised. `Fraction value` returns the normalised value.
- Negative values appear only when `allowNegatives` is true. They display with a Unicode minus `−`.

#### `matches()` rules

All types first trim the input, collapse internal whitespace, ignore case, and treat the Unicode minus `−` as `-`. Then:

| Type | Accepts | Rejects |
|---|---|---|
| Integer | `42`, `+42`, `1,250`, `1 250`; an equation form `x = 5` / `x=5` (any single letter); the unit if present (`250g`, `250 g`, `15 %`) | a wrong unit, decimals such as `42.0` |
| Decimal | any decimal string parsed **exactly** (no `double`), rounded half away from zero to `decimalPlaces`, then compared as scaled integers; optional unit | — |
| Fraction | `3/4`, ` 3 / 4 `, mixed `1 1/2`, whole numbers for whole values (`2`). If `requireSimplest == false`, equivalent forms (`6/8`). If `requireSimplest == true`, **only** the simplest form, in mixed or improper notation (`3/2` or `1 1/2`) | zero denominators; unsimplified forms when `requireSimplest` |
| QuotientRemainder | `7 r 2`, `7r2`, `7 R 2`, `7 remainder 2`, `7 rem 2` | `7.2`, `7 2` |
| Money | `£12.50`, `12.50`, `12.5`, `£12.5`, `1250p`, `£0.45`, `45p`, `.45` | `12.505`, `£1250` (that is a different value) |
| Duration | `1 hour 20 minutes`, `1 hr 20 min`, `1h 20m`, `1h20m`, `80 minutes`, `80 mins`, `80m`; a bare `80` | `1.20`, `1:20` (ambiguous) |
| ClockTime | `3:45 pm`, `3:45pm`, `3.45pm`, `3:45 p.m.`, `15:45`, `15.45`. A bare 12-hour `3:45` is accepted only when the answer has no counterpart 12 hours away on the same day that the question could mean. Generators set `ambiguousBareTimeOk` in metadata (default: accept) | `3:45 am` for `15:45` |

`matches()` parsing is English-only in v1. `MathsStrings` controls display only.

### 6.4 SolutionStep

```dart
class SolutionStep {
  final String explanation; // child-friendly sentence
  final String? expression; // e.g. "24 + 18 = 42"
  final String? latex;      // only when includeLatex
}
```

### 6.5 Question

```dart
class Question {
  final String id;                    // see §7.5, e.g. "v1:42:addition:easy:7"
  final String topicId;               // e.g. "addition"
  final Difficulty difficulty;
  final String prompt;                // "What is 24 + 18?"
  final String? latex;                // only when includeLatex
  final Answer answer;
  final List<SolutionStep> steps;     // never empty
  final List<Answer> distractors;     // same runtime type as answer; empty unless requested
  final Map<String, Object> metadata; // JSON-safe values only (num, String, bool, List, Map)

  Topic? get topic;                   // built-in topic, or null for custom ones

  /// Correct answer plus distractors, shuffled deterministically from the id.
  List<Answer> get choices;
  int get correctChoiceIndex;

  Map<String, dynamic> toJson();      // includes "schemaVersion": 1
  factory Question.fromJson(Map<String, dynamic> json);
}
```

- Equality is deep, including `metadata`, `steps` and `distractors`. It is written by hand, with no `collection` dependency.
- `metadata` values are checked to be JSON-safe in an `assert` when the question is constructed.
- `choices` uses `SeededRandom(hash('${id}|choices'))`, so it works the same after `fromJson`.

### 6.6 GeneratorConfig

```dart
class GeneratorConfig {
  final int? seed;              // 0..0xFFFFFFFF; null = random, exposed via MathsGenerator.seed
  final int distractorCount;    // default 0; 3 gives a 4-option MCQ; max 6
  final bool allowNegatives;    // default false
  final bool includeLatex;      // default false
}
```

A seed outside `0..4294967295` throws `ArgumentError`. Large ints behave differently on the VM and the web, so they are never wrapped silently.

---

## 7. Public API

### 7.1 Main facade

```dart
final gen = MathsGenerator(config: GeneratorConfig(seed: 42, distractorCount: 3));

// Single question (uses and advances the addition/easy counter)
final q = gen.generate(Topic.addition, Difficulty.easy);

// Batch; unique: true is the default
final qs = gen.generateMany(Topic.fractions, Difficulty.medium, count: 20);

// Mixed quiz across topics
final quiz = gen.generateQuiz({
  Topic.addition: 5,
  Topic.multiplication: 5,
  Topic.fractions: 5,
}, difficulty: Difficulty.medium, shuffle: true);

// Random access: no counter involved
final q7 = gen.generateAt(Topic.addition, Difficulty.easy, index: 7);

// Rebuild a question from its id (uses this generator's distractorCount/includeLatex)
final same = gen.fromId(q7.id);

// Checking an answer
final ok = q.answer.matches('42');
```

Every method that takes a topic accepts any `TopicKey`. Unknown topic ids throw `ArgumentError`.

### 7.2 Extensibility (D7, D10)

```dart
abstract class QuestionGenerator {
  TopicKey get topic;

  /// One line per difficulty, used by `mathgen --list-topics` and the README.
  String describe(Difficulty difficulty);

  /// Builds the question (without distractors) from ctx.rng only.
  Question generate(QuestionContext ctx);

  /// Mistake-based candidates. The engine validates, de-duplicates and tops up.
  /// Default: none, so the engine falls back to nearby values.
  List<Answer> distractorCandidates(Question q, QuestionContext ctx) => const [];

  /// Two questions with the same key count as repeats within a batch (§7.6).
  String dedupeKey(Question q) => q.prompt;
}

class QuestionContext {
  final String id;
  final Difficulty difficulty;
  final int index;
  final SeededRandom rng;          // this question's own stream
  final GeneratorConfig config;
  final MathsStrings strings;
  SeededRandom fork(String label); // independent derived stream
}

gen.registry.register(MyCustomGenerator()); // throws if the topic id is already registered
```

The engine calls `distractorCandidates` with a context whose `rng` is `rng.fork('distractors')`, and only when `distractorCount > 0`. The engine, not the generator, enforces the §9 rules.

### 7.3 Determinism contract

> A question is a pure function of `(seed, topicId, difficulty, index, allowNegatives)` and the package version. It does **not** depend on call order, other topics, registered custom generators, `distractorCount` (apart from the distractors themselves) or `includeLatex` (apart from the LaTeX fields).

- Output is identical on the Dart VM, dart2js, dart2wasm and Flutter.
- Any change that alters output for a given seed is a **breaking change**. Before 1.0 that means a minor version bump (0.x → 0.(x+1)). It must be recorded in CHANGELOG and justified in the PR, along with the regenerated golden file.
- Changing the PRNG algorithm, the hash, the seeding scheme or the id format is breaking.
- Use integer arithmetic, `Fraction` and scaled integers. `double` must never influence generation.

### 7.4 PRNG: `SeededRandom` (D2)

**Algorithm:** xoshiro128\*\* (state: 4 × uint32), seeded by expanding a uint32 seed with splitmix32.

**Web-safety rules:**
1. Mask every intermediate with `& 0xFFFFFFFF`. On the VM, `<<` is 64-bit; on the web it is 32-bit.
2. Keep values unsigned, so `>>` behaves the same everywhere.
3. Multiplications in xoshiro are only by 5 and 9, which is safe. splitmix32 and FNV-1a use `_mul32(a, b)`. It multiplies via 16-bit halves (like `Math.imul`), because a full 32×32 product exceeds 2^53 on the web.
4. An all-zero state is impossible in practice after splitmix. Assert against it anyway.

```dart
final class SeededRandom {
  SeededRandom(int seed);                 // 0..0xFFFFFFFF
  int nextUint32();
  int nextInt(int max);                   // 1 <= max <= 2^32; unbiased via rejection sampling
  int nextIntInRange(int min, int max);   // inclusive
  bool nextBool();
  T pick<T>(List<T> items);
  void shuffle<T>(List<T> items);         // own Fisher–Yates; never List.shuffle
  SeededRandom fork(String label);        // SeededRandom(mix(nextState ^ fnv1a(label)))
}

int fnv1a32(String s);                    // over UTF-16 code units, using _mul32
int mix32(int x);                         // splitmix32 finaliser
```

There is deliberately no `nextDouble()`.

**Banned in generation code under `lib/src/`** (enforced by `purity_guard_test.dart`): `Random(`, `.shuffle(` other than `SeededRandom.shuffle`, `hashCode` used as a seed, `DateTime.now`, `double` parsing in `matches()`. The single allowed use of `Random()` is annotated `// purity-guard: allow` in `maths_generator.dart`.

**Known-answer test:** the first 20 outputs for seeds `0`, `1` and `42`, generated from the reference C implementation, are hard-coded in `prng_known_answer_test.dart`. Like the golden test, it runs on the VM and in Chrome.

### 7.5 Per-question seeding and ids (D3)

```
questionSeed = mix32(fnv1a32('v1|<seed>|<topicId>|<difficulty.name>|<index>'))
rng          = SeededRandom(questionSeed)
id           = 'v1:<seed>:<topicId>:<difficulty.name>:<index>'   (+ ':neg' when allowNegatives)
```

- `v1` versions the scheme. Changing it is breaking (§7.3).
- **Counters:** the facade keeps a separate counter for each `(topicId, difficulty)` pair, starting at 0. `generate` uses one index; `generateMany` uses as many as it needs (including skipped ones, §7.6). `generateAt` uses none.
- `fromId(id)` parses the id. It uses the **id's** seed and negatives flag, and this generator's registry, `distractorCount` and `includeLatex`. A malformed id or unknown topic throws `FormatException` / `ArgumentError`.
- Within a question, extras use forked streams so they never move the main stream. Distractors use `rng.fork('distractors')`. Choice order uses `hash(id|choices)`. Quiz order uses `SeededRandom(fnv1a32(all question ids joined by ','))`.

### 7.6 Repeats within a batch (D5)

`generateMany(..., unique: true)` and `generateQuiz(..., unique: true)` default to `true`.

1. Take the next index, generate the question, and compute `generator.dedupeKey(q)`.
2. If the key was already seen in this call, skip the question. The counter still advances.
3. After **50 skips in a row**, treat the pool as exhausted. Clear the seen-set and continue. Each distinct question then appears once before any appears twice, so the call never throws and never loops forever.
4. `generateQuiz` removes repeats per topic within the call. A single `generate()` does not check for repeats.
5. There is no repeat checking across separate calls (documented).
6. `unique: false` uses consecutive indices.

Default key: `prompt`. Built-in word problems override it to use only their numbers, ignoring names and items. `3 × 4` and `4 × 3` are **not** repeats.

---

## 8. Topic specifications (v1) (D11)

General rules for every generator:
- No trivial questions: no operand `0` (unless stated), no `× 1` or `÷ 1` at medium or above, no `x = 0`, no answer equal to an operand in addition or subtraction at medium or above.
- Every question has at least one step. The last step states the answer.
- Results are non-negative unless `allowNegatives` is true **and** the topic lists negative behaviour.
- Each generator's dartdoc repeats its row of this table.

| Topic | Easy | Medium | Hard | With `allowNegatives` |
|---|---|---|---|---|
| **Addition** | a, b ∈ 1–9 | a, b ∈ 10–99; ones must carry | 3–4 digits each (100–9999); ≥ 2 carries | one operand may be negative (medium/hard) |
| **Subtraction** | 1 ≤ b < a ≤ 9 | a ∈ 20–99, b ∈ 10–(a−1); ones must borrow | a ∈ 100–9999; must borrow across at least one 0 digit in a | result may be negative (medium/hard, about 25%) |
| **Multiplication** | a, b ∈ 2–9 | a ∈ 11–99 (not a multiple of 10) × b ∈ 2–9 | a ∈ 11–999 × b ∈ 11–99; long multiplication steps | one factor may be negative (hard) |
| **Division** | (d × q) ÷ d, d ∈ 2–10, q ∈ 2–10 | dividend 10–999 ÷ d ∈ 2–9, exact, q ≥ 2 | dividend 10–999 ÷ d ∈ 2–9, remainder 1…d−1 → `QuotientRemainderAnswer`; short-division steps | — |
| **Times tables** | tables {1, 2, 5, 10} × 1–10 (`1 × 1` excluded) | tables 2–10 × 2–10 | tables 2–12 × 2–12; 40% missing-factor (`7 × ? = 56`, either position) | — |
| **Fractions** | simplify a/b, b ≤ 10, not already simplest (`requireSimplest`); "identify" as text ("3 of 8 sweets are red. What fraction are red?") | add/subtract, same denominator 2–12; result simplified; subtraction result ≥ 0 | add/subtract with different denominators 2–12; multiply; divide; mixed-number operands (`preferMixed`) | subtraction may go negative (medium/hard) |
| **Percentages** | 10%, 25%, 50% of multiples of 20 (20–400) | p ∈ 1–99% of n, with n chosen so the answer is a whole number | percentage change (old/new whole numbers, answer a whole-number `%` with direction stated in the prompt); reverse percentage (original a whole number or money) | — |
| **Order of operations** | 2 operations, no brackets; at least one × or ÷ that must come first | 3 operations, one pair of brackets | 4–6 operations, nested brackets, powers (squares base ≤ 12, cubes base ≤ 5) | intermediate and final results may be negative |
| **Linear equations** | `x + a = b` or `x − a = b`; x, a ∈ 1–20 | `ax ± b = c`; a ∈ 2–10, x ∈ 1–12, b ∈ 1–30 | `ax + b = cx + d`, a ≠ c, a, c ∈ 2–10, integer x ∈ 1–12 | x ∈ −12…12 (≠ 0); negative coefficients allowed |
| **Word problems** | single-step + or −; values ≤ 20 | two steps; values ≤ 100 | multi-step money (`MoneyAnswer`), time (`DurationAnswer` / `ClockTimeAnswer`) or measures (g/kg, ml/l, cm/m with the answer unit stated in the prompt) | never negative |

All divisions inside order-of-operations questions are exact. Final results satisfy |r| ≤ 1000. Questions are built as expression trees from the answer backwards, not by trial and error. Rejection sampling is allowed elsewhere (it is deterministic), but each generator should normally succeed within a few draws.

### Worked-step examples

**Addition (medium), 47 + 38:**
1. "Add the ones: 7 + 8 = 15. Write 5 and carry 1." — `7 + 8 = 15`
2. "Add the tens: 4 + 3 + 1 (carried) = 8." — `40 + 30 + 10 = 80`
3. "So 47 + 38 = 85." — `47 + 38 = 85`

**Linear equation (medium), 3x + 5 = 20:**
1. "Subtract 5 from both sides." — `3x = 15`
2. "Divide both sides by 3." — `x = 5`
3. "Check: 3 × 5 + 5 = 20 ✓"

**Word problem (hard, money):** "Sam buys 3 notebooks at £1.45 each and pays with a £10 note. How much change does Sam get?"
1. "Find the cost of the notebooks: 3 × £1.45 = £4.35." — `3 × 1.45 = 4.35`
2. "Take the cost away from £10: £10.00 − £4.35 = £5.65." — `10.00 − 4.35 = 5.65`
3. "Sam gets £5.65 change."

### Word problems

- Templates use placeholders, for example: `"{name} has {a} {item}. {name2} gives them {b} more. How many {item} does {name} have now?"`
- `word_problem_data.dart` holds a small, diverse, neutral list of names (no gender assumptions: use "they/them" in templates) and items, with singular and plural forms.
- Templates must always produce sensible values: no negative apples, no fractional people, and prices that are realistic for the item.
- Hard word-problem templates are grouped into **money**, **time** and **measures**.

---

## 9. Distractor strategies

Distractors must look like **real mistakes**, so the multiple choice actually teaches something. Implement these in `distractor_strategies.dart`. Each strategy is a pure function from the question's operands (taken from metadata) to candidate answers.

| Strategy | Example | Applies to |
|---|---|---|
| Off by one | 85 → 84, 86 | integer answers |
| Forgot to carry / borrow | 47 + 38 → 75 | addition, subtraction |
| Wrong operation | 12 × 3 → 15 | arithmetic, word problems |
| Digit swap | 85 → 58 | integers ≥ 10 |
| Place-value error | 85 → 805, 8.5 (8.5 only for decimal answers) | integers, decimals |
| Times-table neighbour | 7 × 8 → 48, 63 (adjacent table facts) | times tables, multiplication |
| Remainder errors | 7 r 2 → 7 r 3, 8 r 2, 2 r 7, 7 r 0 | division (hard) |
| Fraction: added denominators | 1/2 + 1/3 → 2/5 | fractions |
| Fraction: numerators only | 2/3 × 3/4 → 6/4 shown as-is; 1/2 ÷ 1/4 not inverted → 1/8 | fractions |
| Fraction: partially simplified | 12/16 → 6/8, **only** when `requireSimplest` (D8) | fractions (easy) |
| Percentage as number | 20% of 50 → 20, 70 | percentages |
| Change on the wrong base | 40 → 50 is +25%, distractor +20% | percentages (hard) |
| Order-of-operations error | evaluated left to right; brackets ignored | order of operations |
| Forgot to divide | 3x + 5 = 20 → x = 15 | linear equations |
| Wrong inverse operation | 3x + 5 = 20 → x = 25/3 (used only when it is a whole number) | linear equations |
| Sign error | x = 5 → x = −5, **only** when `allowNegatives` (D9) | linear equations |
| Pounds/pence confusion | £12.50 → £1250, 12.5p | money |
| Forgot to carry pence | £3.75 + £1.50 → £4.25 | money |
| 100-minute hour | 1:45 to 2:10 subtracted as decimals (2.10 − 1.45 = 0.65) → 65 minutes (correct: 25 minutes) | duration |
| Forgot to change the hour | 10:50 am + 30 minutes → 10:20 am (correct: 11:20 am) | clock time |
| am/pm error | 3:45 pm → 3:45 am | clock time |

**Rules (enforced by the engine, not the strategies):**
- A candidate is dropped if it has a different runtime type from the answer.
- A candidate is dropped if `answer.matches(candidate.display)` is true. This one rule covers equal values, equivalent fractions and the `requireSimplest` exception.
- A candidate is dropped if it duplicates an earlier candidate's `display`.
- A candidate is dropped if it is negative and `allowNegatives` is false.
- Candidates are tried in strategy order, then in order of the forked RNG. If fewer than `distractorCount` remain, the rest are filled with **plausible nearby values** of the same type: integers ±1…±10, nearby fractions with the same denominator, ±1p/±10p/±£1, ±5/±10/±60 minutes.
- The result has exactly `distractorCount` items.

---

## 10. Localisation readiness

All user-facing text goes through `MathsStrings`: prompts, step explanations, word-problem templates and their plurals, answer display words (hour/minutes, am/pm), the currency symbol and number formatting (thousands separators). `EnglishMathsStrings` (UK) is the default.

```dart
MathsGenerator(config: ..., strings: const EnglishMathsStrings());
```

Generators must not contain literal user-facing English. The test suite checks this by running every generator with a `PseudoMathsStrings` that wraps every string in `⟦…⟧` and asserting that no unwrapped words appear in prompts or steps.

Changing the active `MathsStrings` changes text but never numbers. It does not affect the RNG.

---

## 11. CLI (`bin/mathgen.dart`)

```
dart run maths_question_generator:mathgen \
  --topic fractions --difficulty medium --count 10 \
  --seed 42 --choices 4 --format text|json|markdown \
  --show-answers --show-steps [--allow-negatives] [--latex] [--no-unique]

mathgen --list-topics
mathgen --help
```

After `dart pub global activate maths_question_generator`, the command is just `mathgen`.

- The parser lives in `lib/src/cli/cli.dart` as `int run(List<String> args, StringSink out, StringSink err)`. It uses `args` and no `dart:io`. `bin/mathgen.dart` only wires up stdout/stderr and calls `exit(run(...))`.
- `--topic` accepts built-in ids and the enum names (`times_tables` or `timesTables`). It can be repeated to build a mixed quiz.
- `--choices N` means `distractorCount = N − 1`. N must be between 2 and 7.
- `--format markdown` prints a worksheet: a title, numbered questions, choices labelled A–D when requested, and an **Answer key** section at the end (plus steps with `--show-steps`).
- `--format json` prints `{"seed": 42, "questions": [...]}`.
- `--list-topics` prints each topic id with `describe()` for each difficulty.
- If no seed is given, the CLI prints the chosen seed (to stderr in text and markdown formats; in the JSON output for json), so the output can be reproduced.
- Exit codes: `0` success, `64` usage error (unknown flag, bad value), `70` internal error.

---

## 12. Quality requirements

### Testing
- **One test file per generator**, covering every difficulty:
  - 1,000 questions per difficulty with fixed seeds, both with and without `allowNegatives`. Assert that every answer is correct (recomputed independently in the test), that number ranges match §8, and that no question is trivial.
  - Every question has at least one step, and the last step contains the answer's display.
  - With `distractorCount` from 1 to 6: distractors are unique, the count matches, the type matches, and none matches the answer.
- **Determinism (`cross-platform` tag):** the same seed gives identical JSON. **Golden file** `test/golden/seed_42.json`, generated by a documented script. It covers every topic × difficulty × {negatives off, on} × 5 questions, with `distractorCount: 3` and `includeLatex: true`.
- **PRNG known-answer test (`cross-platform`).**
- **Isolation:**
  - Order independence: generating fractions then addition gives the same addition questions as generating addition alone.
  - Config independence: `distractorCount` 0 vs 3 and `includeLatex` on vs off give the same prompts, answers and steps.
  - Random access: `fromId(q.id) == q` for every question from `generateMany`.
- **Repeats:** with 1,000 batches of 20 per topic and difficulty, no repeats within a batch. Exhaustion: easy addition with `count: 200` completes, and no key appears more than ⌈200 / pool size⌉ times.
- **Serialisation:** `Question.fromJson(q.toJson()) == q` for every topic and every answer type.
- **`matches()`:** a table-driven test of every accept and reject form in §6.3.
- **Purity guard:** described in §7.4.
- **Localisation guard:** described in §10.
- **CLI:** through `run()` with sinks: exit code 64 cases, valid markdown with an answer key, JSON that parses back into questions.

### CI (`.github/workflows/ci.yml`)
- Runs on push and on PRs to `develop` and `main`.
- Matrix: Dart `3.4.0` (minimum supported), `stable` and `beta`.
- Steps: `dart pub get`; `dart format --output=none --set-exit-if-changed .` and `dart analyze --fatal-infos` (both on `stable` only, because formatter output varies by SDK); `dart test`; then `dart test -p chrome -t cross-platform` (stable only).
- Coverage (stable only): `dart test --coverage=coverage` → `format_coverage --lcov` → `dart run tool/check_coverage.dart --min 90`, which fails the build below 90% (`bin/` excluded). The lcov file is uploaded as an artifact. A Codecov upload and badge can be added once the repo is public; that needs a `CODECOV_TOKEN` secret set by the maintainer.

### Documentation
- Dartdoc on every public API member (`public_member_api_docs` lint enabled).
- **README.md:** badges (pub version, CI, coverage, licence); a one-paragraph pitch; install instructions; a quick start of 5–10 lines that is compiled in CI (copied into `example/readme_quick_start.dart`); a topics table generated from `describe()`; determinism notes; CLI usage; a "Writing a custom generator" section; "How this compares"; the roadmap (§17); a contributing link.
- **CONTRIBUTING.md:** dev setup (including `git config core.hooksPath .githooks`); the branching workflow (§14); a "How to add a new topic" checklist (generator class, `describe()`, register it, `MathsStrings` entries, tests, README table); commit style (Conventional Commits); and the rule that golden-file changes need justification and a CHANGELOG entry.
- `example/example.dart` shows single, batch, quiz, multiple-choice, `generateAt`/`fromId` and answer checking.

### pub.dev readiness
- Aim for a full pana score: a description of 60–180 characters, `repository`, `issue_tracker`, `topics` (`math`, `education`, `quiz`, `generator`, `flutter`), `executables: {mathgen: mathgen}`, an example and a CHANGELOG.
- All platforms must be supported (this follows from the `dart:io` ban in §4).

---

## 13. JSON format (schemaVersion 1)

```json
{
  "schemaVersion": 1,
  "id": "v1:42:addition:medium:0",
  "topicId": "addition",
  "difficulty": "medium",
  "prompt": "What is 47 + 38?",
  "latex": "47 + 38",
  "answer": {"type": "integer", "value": 85},
  "steps": [{"explanation": "Add the ones: ...", "expression": "7 + 8 = 15"}],
  "distractors": [{"type": "integer", "value": 75}],
  "metadata": {"operands": [47, 38]}
}
```

- Null fields are omitted.
- Map key order is fixed (as above), so golden files compare byte for byte.
- `fromJson` rejects unknown `schemaVersion` values with `FormatException`.

---

## 14. Branching and workflow (D12)

- **Branches:** `main` (releases only) ← `develop` (integration) ← `feature/*` (one per milestone or fix).
- **Feature branch names:** `feature/spec-revision`, `feature/m1-scaffold`, `feature/m2-core-model`, … `feature/m8-release-prep`.
- **PRs:** every feature branch is opened as a PR into `develop`. The maintainer reviews and merges. The next milestone starts from the updated `develop`.
- **Releases:** a PR from `develop` → `main`, then tag `vX.Y.Z` on `main`, then `dart pub publish`. Before the first publish, the repo is made public.
- **Commits:** Conventional Commits (`feat:`, `fix:`, `docs:`, `test:`, `chore:`, `refactor:`, `ci:`). Output-changing commits are marked `feat!:` / `fix!:` with a `BREAKING CHANGE:` footer.
- **Local guard:** `.githooks/pre-push` blocks direct pushes to `main` and `develop`. Enable it once per clone with `git config core.hooksPath .githooks`. GitHub branch protection should also be turned on once the repo is public (or on a paid plan).

---

## 15. Milestones

Complete each milestone fully, with CI green, on its own feature branch and PR before starting the next one.

0. **M0: Spec revision.** This document, plus `.githooks/pre-push`.
1. **M1: Scaffold.** `pubspec.yaml` (deps per §4, `executables`, topics), folder structure, `analysis_options.yaml` (recommended + `public_member_api_docs`), `dart_test.yaml`, CI workflow, `tool/check_coverage.dart`, README skeleton, `.gitignore` additions (`pubspec.lock` is not committed for packages).
2. **M2: Core model and PRNG.** `Difficulty`, `TopicKey`/`Topic`/`CustomTopic`, all 7 `Answer` types with `matches()` and JSON, `Fraction`, `SolutionStep`, `Question` (JSON, deep equality, `choices`), `GeneratorConfig`, `SeededRandom` with the known-answer test, `MathsStrings` skeleton, purity guard test.
3. **M3: Engine.** `QuestionGenerator`, `QuestionContext`, `GeneratorRegistry`, `MathsGenerator` (`generate`, `generateMany`, `generateQuiz`, `generateAt`, `fromId`), seeding and id scheme, repeat removal, the distractor validation and top-up pipeline (strategies come in M5), isolation tests using a fake generator.
4. **M4: Arithmetic generators.** Addition, subtraction, multiplication, division, times tables, each with steps, `describe()` and tests.
5. **M5: Distractors.** All §9 strategies for the M4 topics, plus the money and time strategies (ready for M6), wired in and tested.
6. **M6: Advanced generators.** Fractions, percentages, order of operations, linear equations, word problems (including money, time and measures), with their distractor strategies.
7. **M7: CLI.** `lib/src/cli/cli.dart` and `bin/mathgen.dart` with text, JSON and markdown output, plus tests.
8. **M8: Polish and release prep.** Golden file, localisation guard, full dartdoc, README, CONTRIBUTING, CODE_OF_CONDUCT (Contributor Covenant 2.1), issue and PR templates, CHANGELOG `0.1.0`, `dart pub publish --dry-run` clean. Then a release PR `develop` → `main`.

---

## 16. Acceptance criteria (v0.1.0)

- [ ] All 10 topics work at all 3 difficulties, with and without `allowNegatives`.
- [ ] Every generated answer is verified correct by the tests (1,000+ samples per topic, difficulty and negatives setting).
- [ ] Same seed gives identical output on the VM and in Chrome (golden and known-answer tests pass on both).
- [ ] Isolation tests pass (order, config, `fromId`).
- [ ] No repeats within batches; exhausted pools are handled without errors.
- [ ] Distractors are unique, plausible, of the correct type and never match the answer.
- [ ] `dart analyze --fatal-infos` is clean; `dart format` makes no changes; the purity and localisation guards pass.
- [ ] Coverage is 90% or higher (enforced in CI).
- [ ] The CLI prints a valid markdown worksheet with an answer key; usage errors exit with 64.
- [ ] `dart pub publish --dry-run` has no warnings; pana reports all platforms supported.
- [ ] The README quick-start code compiles and runs as written (checked in CI).

---

## 17. Future ideas (not for v1, listed in the README roadmap)

- `maths_question_widgets`: a companion Flutter package with question cards, MCQ widgets and step reveal.
- Adaptive difficulty: suggest the next difficulty from a learner's answer history.
- More topics: decimals, ratio, area and perimeter, angles, simple statistics, negative numbers, BIDMAS with indices.
- Localisation (Hindi, Telugu, Spanish and more) through `MathsStrings`, including locale-aware `matches()` parsing.
- `QuantityAnswer` with unit conversion.
- Curriculum tagging (for example UK National Curriculum year groups) in question metadata.
- Repeat avoidance across calls (`seenKeys` parameter).
- A Java/Kotlin port for JVM back ends, sharing the PRNG known-answer vectors and golden files.
