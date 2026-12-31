# Changelog

All notable changes to this package are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the package uses
[Semantic Versioning](https://semver.org/). Before 1.0.0, any change to the
questions generated for a given seed is breaking and bumps the minor version.

## 0.12.0

Three algebra topics, with three new answer types. Breaking for exhaustive
`switch`es over `Topic` and over `Answer` (three new values each); the
questions for every existing topic and seed are the same as in 0.11.0.

- New topic: **expanding brackets** (`Topic.expandingBrackets`,
  `ExpandingBracketsGenerator`, D97). Easy: `3(2x + 5)`. Medium: `2x(3x − 4)`,
  and two brackets to expand and simplify. Hard: `(x + 2)(x − 3)`, a bracket
  squared, and brackets with a number in front of x.
- New topic: **factorising** (`Topic.factorising`, `FactorisingGenerator`,
  D99). Easy: `6x + 15`. Medium: `12x² + 18x` and `x² + 5x + 6`. Hard: minus
  signs, the difference of two squares, and a number in front of x².
- New topic: **quadratic equations** (`Topic.quadraticEquations`,
  `QuadraticEquationsGenerator`, D101). Easy: `x² = 49` and equations already
  in brackets. Medium: factorising to solve. Hard: a number in front of x²,
  equations to rearrange first, and the quadratic formula.
- New answer types: **`QuadraticExpressionAnswer`** (`x² + 5x + 6`; also
  accepts `x^2`, D98), **`FactorisedAnswer`** (`3(2x + 5)`,
  `(x + 2)(x − 3)`; the factors in any order, D99) and **`SolutionsAnswer`**
  (`x = −3 or x = 2`; also accepts `2, -3` and `±7`, D100).
- `MathsStrings` gains `formatQuadraticExpression`, `formatProduct`,
  `formatSolutions` and the prompts, steps and descriptions of the three
  topics.

## 0.11.0

A new topic, sequences, with a new answer type. Breaking for exhaustive
`switch`es over `Topic` and over `Answer` (one new value each); the questions
for every existing topic and seed are the same as in 0.10.0.

- New topic: **sequences** (`Topic.sequences`, `SequencesGenerator`, D94).
  Easy: the next or a missing number when the same number is added or
  subtracted. Medium: bigger steps, sequences that multiply or divide, and a
  term from the nth term rule. Hard: finding the nth term rule, the 20th or 50th term,
  and which term a number is. Wrong answers come from real mistakes such as
  using the first number as the constant, and counting one step too many, and
  never repeat a number the sequence shows.
- New answer type **`LinearExpressionAnswer`** (D95, JSON type
  `linear_expression`), displayed `3n + 2`, `4n − 1` or `23 − 3n`. It accepts
  the parts in either order, a multiplication sign, `nth term =`, brackets
  round the rule or a negative part (`53 + (−7n)`), and a full stop.
- `matches()` accepts a position for whole-number answers without a unit:
  `20th`, `the 20th`, `20th term`, `term 20` or `position 20` for 20 (D96).
- `MathsStrings` gains `formatLinearExpression`, `formatOrdinal`,
  `describeSequences` and the sequences prompts and steps.

## 0.10.0

A new topic, factors and primes. Breaking for exhaustive `switch`es over
`Topic` (one new value); the questions for every existing topic and seed
are the same as in 0.9.0.

- New topic: **factors and primes** (`Topic.factorsAndPrimes`,
  `FactorsAndPrimesGenerator`, D92). Easy: the highest common factor (HCF)
  and lowest common multiple (LCM) of two numbers, and the next prime.
  Medium: larger numbers, and how many factors a number has. Hard: three
  numbers, numbers given as prime factors, missing powers, and stories.
  Wrong answers come from real mistakes such as mixing up HCF and LCM, and
  multiplying the numbers for the LCM.
- `matches()` accepts `minutes`, `mins`, `seconds`, `secs` and similar for
  the units `min` and `s`, and `HCF =` or `LCM =` before a number (D93).
- `MathsStrings` gains `describeFactorsAndPrimes` and the factors and primes
  prompts and steps.

## 0.9.0

A new topic, powers and roots. Breaking for exhaustive `switch`es over
`Topic` (one new value); the questions for every existing topic and seed
are the same as in 0.8.0.

- New topic: **powers and roots** (`Topic.powersAndRoots`,
  `PowersAndRootsGenerator`, D90). Easy: squares, cubes and square roots.
  Medium: higher powers, cube roots, and adding or subtracting powers and
  roots. Hard: the index laws, missing powers, order of operations with
  powers and roots, and powers of 0 and 1. Wrong answers come from real
  mistakes such as 7² = 14, halving for a square root and multiplying the
  powers in 2³ × 2⁴.
- `IntegerAnswer` gains `powerBase`: when a question asks for a power, the
  whole power (`2^7`, `2⁷`, `2 to the power of 7`) is accepted as well as
  `7` (D91).
- `QuestionGenerator` gains `alwaysOffersFirstCandidate`, for a mistake that
  must always be among the choices, such as 0 for 5⁰.
- `MathsStrings` gains `formatRoot`, `describePowersAndRoots`,
  `promptIndexLaw`, `promptMissingPower` and the powers and roots steps.

## 0.8.0

A new topic, statistics, and π's value in the circles steps. Breaking for
exhaustive `switch`es over `Topic` (one new value) and because the worked
steps of circles questions change; the questions, answers and choices for
every existing topic and seed are the same as in 0.7.0.

- New topic: **statistics** (`Topic.statistics`, `StatisticsGenerator`,
  D88). Easy: the mode or range of up to 7 numbers, or the median of 5.
  Medium: the mean of 4 to 6 numbers, or the median of an even count.
  Hard: a missing number from the mean, the new mean when a number is
  added, and the mean from frequencies. Answers are whole or end in .5, so
  nothing is rounded. Wrong answers come from real mistakes such as mixing
  up the averages, not putting the numbers in order and ignoring the
  frequencies.
- `MathsStrings` gains `describeStatistics`, four statistics prompts
  (`promptAverage`, `promptMissingFromMean`, `promptNewMean`,
  `promptFrequencyMean`) and the statistics steps.
- Circles: the worked steps now give π's value, so a learner who has
  forgotten it sees it: "Multiply by π, which is 3.14159… (use the π button
  on a calculator).", and "(π is 3.14159…)" in the steps for a diameter
  from the circumference and for a semicircle's curved edge. Every circles
  question that uses π shows it once.
- Typed whole-number answers may end in zeros after the point: `16.0` is
  accepted for 16 (D89). `16.5` is still wrong.
- Typed whole-number and decimal answers may start with what was asked for,
  such as `mean = 16` or `area = 28 cm²` (D89), as `x = 16` already could.

## 0.7.0

A new topic, circles. Breaking for exhaustive `switch`es over `Topic` (one
new value); the questions for every existing topic and seed are the same
as in 0.6.0.

- New topic: **circles** (`Topic.circles`, `CirclesGenerator`, D87).
  Easy: the diameter from the radius or the radius from the diameter.
  Medium: the circumference from the radius or diameter. Hard: the area
  of a circle, the radius or diameter from the circumference, and the
  area or perimeter of a semicircle. Medium and hard answers use the
  calculator's π, rounded to 1 decimal place (`78.5 cm²`), and typed
  answers must match to 1 decimal place. π and rounding use integers
  only, so answers are the same on every platform. Wrong answers come
  from real mistakes such as mixing up the radius and diameter, using
  the wrong formula, cutting off instead of rounding and forgetting the
  straight edge of a semicircle.
- `MathsStrings` gains `describeCircles`, five circle prompts,
  `unroundedValue` and the circle steps (`stepTimesPi`,
  `stepRoundToOneDecimalPlace` and others).

## 0.6.0

The correct answer no longer gives itself away by its place among the
choices. Breaking: the wrong choices change for every topic and seed; the
questions, correct answers and worked steps are the same as in 0.5.0.

- Each question now picks at random how many wrong answers go below the
  answer and how many above (D86), so when the choices are sorted the
  answer is equally likely to be in any place. Before, each topic listed
  its mistakes in a fixed order, and in multiplication the answer was the
  third-smallest of four choices almost every time. When a topic has no
  real mistake on one side, that side gets nearby values instead.
- New `QuestionGenerator.suppliesNearbyValues` (default `false`). A
  generator whose candidates end with its own nearby values sets it, and
  the engine then never adds its generic ±1 values. Decimals, ratio and
  angles set it.
- New mistakes, so more wrong answers stay real mistakes on both sides:
  - subtraction: exchanged twice (63 − 27 → 26);
  - division: remainder not carried (75 ÷ 5 → 11);
  - percentages of an amount: stopped at 10% or 1% (30% of 60 → 6);
  - order of operations: multiplication before division and addition
    before subtraction (12 ÷ 2 × 3 → 2), and stopped one step early (the
    value before the last operation).

## 0.5.0

Two new topics, area and perimeter and angles, and exact matching for
typed decimals. Breaking for exhaustive `switch`es over `Topic` (two new
values) and for apps that relied on typed decimals being rounded; the
questions for every existing topic and seed are the same as in 0.4.0.

- New topic: **area and perimeter** (`Topic.areaAndPerimeter`,
  `AreaAndPerimeterGenerator`, D81). Easy: the area or perimeter of a
  rectangle or square. Medium: a rectangle's missing side from its area or
  perimeter, and the area of a triangle. Hard: the area or perimeter of an
  L-shape, and the area of a parallelogram or trapezium. Lengths are in cm
  or m, and answers carry their unit (`28 cm²`). Wrong answers come from
  real mistakes such as giving the perimeter for the area, not halving a
  triangle and adding the cut-out of an L-shape instead of taking it away.
- Typed answers accept length and area units in more forms (D82): `cm2`,
  `cm^2`, `sq cm`, `square centimetres`, `metres` and so on.
- New topic: **angles** (`Topic.angles`, `AnglesGenerator`, D83). Easy:
  the missing angle on a straight line, around a point or in a right
  angle. Medium: triangles (including isosceles), quadrilaterals and
  crossing lines. Hard: alternate, corresponding and co-interior angles,
  the exterior and interior angles of regular polygons and interior angle
  sums. Answers are in degrees (`35°`), and `35`, `35 degrees` and
  `35 deg` are accepted (D84). Wrong answers come from real mistakes such
  as using 360° for a straight line, mixing up alternate and co-interior
  angles and giving the exterior angle for the interior one.
- **Breaking:** `Topic` gains the values `areaAndPerimeter` and `angles`,
  so an exhaustive `switch` over `Topic` needs new cases.
- **Breaking:** typed decimal answers must be exact (D85).
  `DecimalAnswer.matches` no longer rounds what the learner types, so
  `4.574` and `4.565` are no longer accepted for 4.57, and `2.45` is no
  longer accepted for 2.5. Extra zeros still match, however many
  (`4.500` for 4.50). Money answers are unchanged. For the same reason, a
  custom generator's decimal distractor that only rounds to the answer
  (0.45 for 0.5) is now kept as a wrong choice instead of being dropped.
  No built-in topic produces one, so the questions for every seed are the
  same.
- `MathsStrings` gains `describeAreaAndPerimeter`, six prompts
  (`promptRectangle`, `promptMissingSide`, `promptTriangleArea`,
  `promptLShape`, `promptParallelogramArea`, `promptTrapeziumArea`) and
  nineteen steps (`stepRectangleArea` to `stepLengthIs`), and
  `topicName('area_and_perimeter')` is "Area and perimeter". Subclasses
  of `EnglishMathsStrings` inherit the English text.
- For angles, `MathsStrings` gains `describeAngles`, `regularPolygon`,
  `polygon`, eight prompts (`promptMissingAngle` to
  `promptPolygonAngleSum`) and fourteen steps (`stepAngleFact` to
  `stepAnglesAddUpTo`); `topicName('angles')` is "Angles". `withUnit`
  writes degrees with no space (`35°`).

## 0.4.0

Two new topics, negative numbers and ratio, and a new answer type,
`RatioAnswer`. Breaking only for exhaustive `switch`es over `Topic` (two
new values) or `Answer` (a new subtype); the questions for every existing
topic and seed are the same as in 0.3.0.

- New topic: **negative numbers** (`Topic.negativeNumbers`,
  `NegativeNumbersGenerator`, D77). Easy: add or subtract across zero, by
  counting along the number line, and about half are temperature changes
  (`The temperature is 3°C. It falls by 7°C…`). Medium: add and subtract
  negative numbers, including subtracting a negative. Hard: multiply and
  divide with negative numbers. Wrong answers come from real mistakes such
  as counting the wrong way (−3 + 5 → −8), counting zero twice (→ 1) and
  the wrong sign rule (−6 × −4 → −24).
- `QuestionGenerator.alwaysUsesNegatives` (default `false`, D78): when
  `true`, negative distractors are offered whatever `allowNegatives` says.
  The negative numbers topic uses it, so its questions always have negative
  numbers.
- **Breaking:** `Topic` gains the value `negativeNumbers`, so an exhaustive
  `switch` over `Topic` needs a new case. The questions for every existing
  topic and seed are unchanged.
- `MathsStrings` gains `describeNegativeNumbers`, `promptTemperatureChange`,
  `stepCountAlong`, `stepAddingNegative`, `stepSubtractingNegative`,
  `stepSignRule` and `stepTemperatureIs`. `EnglishMathsStrings.withUnit`
  writes `°C` without a space (`−4°C`), and `topicName('negative_numbers')`
  is `Negative numbers`. `MathsStrings` also gains `stepIgnoreSigns`.
- An answer in `°C` also accepts the unit typed as `C`, `°` or `degrees`
  (`-4C`, `-4 degrees`).
- New topic: **ratio** (`Topic.ratio`, `RatioGenerator`, D79). Easy:
  simplify a ratio (12:18 = 2:3) and scale a "for every" ratio. Medium:
  share an amount in a ratio, and find a share or the total from one share.
  Hard: share in a three-part ratio, share from a difference, and write a
  ratio as a fraction (3:5 → 3/8). Wrong answers come from real mistakes
  such as dividing by one part instead of the total (£40 in 3:5 → £24), the
  ratio the wrong way round, only partly simplifying (12:18 → 6:9) and
  adding instead of scaling. `RatioOptions(currency:)` sets the currency of
  sharing questions.
- New answer type **`RatioAnswer`** (D80, JSON type `ratio`), displayed
  `2:3`. It accepts `2:3`, `2 : 3` and `2 to 3`, but not an equivalent
  ratio such as `4:6`.
- **Breaking:** `Answer` gains the subtype `RatioAnswer` and `Topic` the
  value `ratio`, so exhaustive `switch`es over either need a new case.
- `MathsStrings` gains `formatRatio`, `describeRatio`, the ratio prompts
  (`promptSimplifyRatio`, `promptForEvery`, `promptShareTotal`,
  `promptShareFromPart`, `promptShareDifference`, `promptRatioToFraction`)
  and steps (`stepDivideRatioByHcf`, `stepScaleFactor`,
  `stepScaleOtherPart`, `stepThereAre`, `stepAddRatioParts`, `stepOnePart`,
  `stepOnePartFrom`, `stepDifferenceInParts`, `stepOnePartFromDifference`,
  `stepPartsOf`, `stepTotalParts`, `stepGets`, `stepSharedAltogether`,
  `stepRatioFraction`). `topicName('ratio')` is `Ratio`.

## 0.3.0

Breaking only for exhaustive `switch`es over `Topic` (a new value); the
questions for every existing topic and seed are the same as in 0.2.0.

- `generateMany` and `generateQuiz` take an optional `seenKeys` set to avoid
  repeats across calls: questions in it are skipped, and the keys of the
  questions returned are added to it. `MathsGenerator.repeatKey(question)`
  gives a question's key (D75). Without `seenKeys`, every seed gives the same
  questions as before.
- New topic: **decimals** (`Topic.decimals`, `DecimalsGenerator`, D76).
  Easy: add and subtract with 1 decimal place. Medium: × and ÷ by 10, 100
  and 1,000, and add and subtract with 1 and 2 decimal places. Hard: a
  decimal × a whole number or a decimal, and a decimal ÷ a whole number.
  Worked steps use the column method lined up on the decimal point, and the
  wrong answers come from real mistakes such as digits lined up on the right
  (4.5 + 2.37 → 2.82) and the point in the wrong place (0.3 × 0.4 → 1.2).
- **Breaking:** `Topic` gains the value `decimals`, so an exhaustive
  `switch` over `Topic` needs a new case. The questions for every existing
  topic and seed are unchanged.
- `MathsStrings` gains `describeDecimals`, `stepLineUpPoints`,
  `stepPadWithZeros`, `stepMoveDigits`, `stepIgnorePoints`,
  `stepCountDecimalPlaces` and `stepDivisionPoint`, with English text in
  `EnglishMathsStrings`; `placeName` now also names the decimal columns
  (−1 is the tenths). `EnglishMathsStrings.topicName('decimals')` is
  `Decimals`.

## 0.2.0

Breaking only for custom `MathsStrings` implementations; the questions for
every seed are the same as in 0.1.0.

- **Breaking:** `MathsStrings` gains `worksheetNameLabel` and
  `worksheetDateLabel` (`Name`, `Date` in `EnglishMathsStrings`): the labels
  of the name and date lines on a printed worksheet (D61). A class that
  implements `MathsStrings` must add them.
- CI runs with a read-only `GITHUB_TOKEN` (`permissions: contents: read`).

## 0.1.0

First release: 10 topics at 3 difficulties with worked steps, mistake-based
multiple choice, the same questions for a seed on every platform, JSON,
question ids and the `mathgen` CLI.

- Release preparation (M8): README with install instructions, badges, a
  topics table generated from `describe()` and a quick start that CI runs;
  CONTRIBUTING (with a checklist for adding a topic), the Contributor
  Covenant 2.1 Code of Conduct, issue and pull request templates, and a
  Codecov coverage upload in CI.
- Project scaffold: package layout, analysis options, CI, coverage gate.
- Core model: `Difficulty`, `Topic` / `CustomTopic` / `TopicKey`, the sealed
  `Answer` hierarchy (integer, decimal, fraction, quotient-remainder, money,
  duration, clock time) with lenient `matches()` and JSON, `Fraction`,
  `SolutionStep`, `Question` (JSON, deep equality, deterministic `choices`),
  `QuestionId`, `GeneratorConfig` and `MathsStrings` / `EnglishMathsStrings`.
- `SeededRandom`: xoshiro128** seeded by splitmix32, identical on the VM and
  the web, checked against reference vectors.
- `QuotientRemainderAnswer.matches` accepts thousands separators, such as
  `30,342 r 28` (found by property-based tests).
- Engine: `MathsGenerator` with `generate`, `generateMany`, `generateQuiz`,
  `generateAt` and `fromId`; per-question seeding with one counter per topic
  and difficulty; repeat removal within a batch (`unique: true`) that never
  loops forever; a random seed exposed through `seed` when none is given.
- Extension points: `QuestionGenerator` (with `variant`, `distractorCandidates`,
  `dedupeKey`, `verify`, and `negativeAnswersPossible` and
  `zeroAnswersPossible` from D33), `QuestionContext` (with `fork`, `retry` and
  `question`) and `GeneratorRegistry` (`register`, `replace`, `unregister`).
- Distractor pipeline: mistake-based candidates are checked (type, sign,
  duplicates, accepted by `matches`) and topped up with nearby values.
- Fail-fast checks: wrong ids, exhausted retries, variant mismatches in
  `fromId` and failed `verify` (in debug builds) all throw.
- Built-in arithmetic generators: `AdditionGenerator`, `SubtractionGenerator`,
  `MultiplicationGenerator`, `DivisionGenerator` and `TimesTablesGenerator`,
  with child-friendly worked steps (column addition and subtraction with
  exchanging, partitioning, long multiplication, short and long division),
  LaTeX, `verify()` and negative numbers where the spec allows them.
- Options: `ArithmeticOptions` / `OperandRanges` / `OperandRange` for custom
  number ranges per difficulty, and `TimesTablesOptions` (`tables`,
  `maxFactor`, `missingFactorPercent`), encoded in question ids as variants.
- `MathsStrings` gains the prompt and step text for these topics.
- Mistake-based distractors (spec §9) for the arithmetic topics: forgot to
  carry or exchange, wrong operation, digit swap, place-value error,
  times-table neighbours, remainder errors, dropped zero, missing-factor
  errors, sign errors and off by one. Money and time strategies (pounds and
  pence, forgotten pence carry, 100-minute hour, forgotten hour change, am/pm)
  are ready for word problems.
- Distractors never place the answer exactly halfway between two of them, so
  the middle choice is not a giveaway.
- Fixed: a generator returning a typed list such as
  `List<QuotientRemainderAnswer>` from `distractorCandidates` made the
  pipeline throw.
- `QuestionGenerator.describeWith(difficulty, strings)`: descriptions in the
  language of a `MathsStrings`. Built-in descriptions now come from
  `MathsStrings`, with small wording changes: custom ranges read "from 10 to
  20", table lists read "1, 2, 5 and 10", a single table reads "times table",
  and the missing-factor example uses the configured tables.
- `MathsStrings` is now `sealed`: translations extend `EnglishMathsStrings`,
  so new members (`remainderWord`, `formatRange`, `formatList`, the
  `describe…` members) always have an English default. The remainder marker
  in LaTeX now comes from `remainderWord`.
- Golden file (`test/golden/seed_42.json`, regenerated with
  `dart run tool/generate_golden.dart`) and a localisation guard, so changes
  to generated output or hard-coded English are caught from now on.
- `FractionsGenerator` (spec §8, D26, D27): simplifying, "what fraction?"
  stories, adding and subtracting with the same or different denominators,
  multiplying, dividing and mixed numbers, with worked steps (highest common
  factor, lowest common denominator, equivalent fractions, improper and
  mixed numbers) and LaTeX `\frac`.
- `PercentagesGenerator` (spec §8, D30): percentages of amounts (by the
  fraction, by 1%, or × p ÷ 100), percentage increase and decrease, and
  reverse percentages for numbers and prices in pounds.
- Distractors for both: added (or subtracted) denominators, numerators not
  converted, denominators multiplied without scaling, whole parts dropped,
  wrong operation, numerators only, division without inverting, partially
  simplified, part over the rest, upside down, simplified on one side only
  and sign error (D32); the percentage as a number, change on the wrong
  base, dividing by p instead of 100 ± p, and pounds and pence confusion. Fraction and percentage
  distractors are never zero, and percentage distractors are never negative.
- `integerCandidates` takes an optional `unit`, and `Expr` gains fraction
  and decimal terms.
- The golden file gains the fractions and percentages questions; existing
  questions are unchanged (D31).
- `QuestionGenerator.negativeAnswersPossible(question)` and
  `zeroAnswersPossible(question)` (D33, both default `true`): negative
  distractors appear only for questions that involve a negative number, and
  never for division, times tables or percentages; zero is never offered
  where the answer cannot be zero (fractions, percentages). **Output
  change:** with `allowNegatives: true`, 5 of the 210 golden questions (easy
  addition, subtraction and division, and one hard fraction question) lose
  a negative distractor that gave the answer away; only their distractors
  change.
- `OrderOfOperationsGenerator` (spec §8, D35, D40, D41): expressions built
  forwards as trees with every division exact, brackets (nested in hard) and
  powers, and one worked step per operation showing the rewritten
  expression. Distractors: worked left to right, brackets ignored, a power
  worked out as multiplication (D38), sign error, digit swap, place-value
  error and off by one.
- `LinearEquationsGenerator` (spec §8, D37, D42–D44): `x ± a = b`,
  `ax ± b = c` and `ax + b = cx + d`, with steps that end in a check.
  Distractors: forgot to divide, wrong inverse operation (including
  multiplying instead of dividing, D45), x terms added (D38), sign error,
  digit swap and off by one.
- `IntegerAnswer` gains an optional `variable` (D36): shown as `x = 5`,
  stored in JSON as `"variable": "x"`; `x = 5` and `5` both match.
- `Expr` gains `VarTerm`, `PowerTerm` and brackets; `MathsStrings` gains the
  prompts, steps and descriptions for both topics.
- The golden file gains 60 order-of-operations and linear-equations
  questions; the existing 210 are unchanged.
- `WordProblemsGenerator` (spec §8, D46–D54): one-step stories (easy),
  two-step stories with × and ÷ (medium), and money, time and measures
  (hard), answered as whole numbers, `MoneyAnswer`, `ClockTimeAnswer`,
  `DurationAnswer` or whole numbers with a unit. Steps explain each
  calculation and end by restating the answer in the story. Distractors use
  the §9 mistakes plus "stopped after the first step" and the conversion
  slip (1 kg = 100 g).
- `WordProblemsOptions` (`currency`, `contexts`, `extraNames`, `extraItems`),
  `WordContext`, `WordItem` and `builtInWordNames`; extra names and items
  enter the variant as FNV-1a fingerprints (D25).
- `MathsStrings` gains `ItemNoun`, item names, word-problem templates, steps
  and conclusions, and `formatNote`.
- The golden file gains 30 word-problem questions; the existing 270 are
  unchanged.
- More word-problem mistakes (D56): the price of one item instead of the
  total, an hour or 5 minutes out for times and lengths of time, and off by
  one for measures (`clockSlip` and `durationSlip` strategies). Hard word
  problems now get 96% of their distractors from mistakes (was 39%).
  **Output change:** 8 of the 300 golden questions (all hard word problems)
  get different distractors; their prompts, answers and steps are the
  same.
- Word-problem time steps now carry an expression and LaTeX, like every other
  step (`4:00 pm − 3:45 pm = 15 minutes`), through a new `ClockTimeTerm` for
  `Expr`. **Output change:** 12 steps in 6 golden questions (all hard time
  word problems) gain `expression` and `latex`; their text is the same.
- `describeWordProblems` takes the enabled `money`, `time` and `measures`
  groups, so the description of hard questions matches the options.
- `WordProblemsOptions` rejects a name or item that differs from another, or
  from a built-in one, only by case; an item's plural is checked too.
- `WordProblemsGenerator.verify` checks the answer type, unit and currency for
  each kind, and returns false for broken metadata instead of throwing.
- The `mathgen` CLI (M7, D57–D63): text, JSON and markdown worksheets with
  an answer key; mixed quizzes from repeated `--topic`s; multiple choice
  labelled A to G; `--list-topics`; exit codes 0, 64 and 70. The parser is
  `run()` in `lib/src/cli/cli.dart` (no `dart:io`), which the library does
  not export.
- `MathsStrings` gains the worksheet words: `topicName`, `difficultyName`,
  `worksheetTitle`, `answerKeyHeading`, `answerLine` and `choiceLabel`.
