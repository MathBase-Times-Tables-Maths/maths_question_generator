# Maths Question Generator — Implementation Spec (rev. 2)

> **For Claude Code:** This is the full brief for an open-source Dart package. Build it milestone by milestone (Section 15). After each milestone, run `dart format`, `dart analyze --fatal-infos` and `dart test`, and fix every issue before you move on. Ask before you add any dependency that is not listed in Section 4. Follow the branching workflow in Section 14.
>
> **Revision 2** folds in the design review held before M1. Section 0 records every decision, and all of them are confirmed. The guiding principle for anything not covered: **choose the option that supports the most use cases, fails loudly instead of silently, and can be extended later without a breaking change.**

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
| D7 | Topics are identified by a **string id**. `Topic` enum and custom topics share a `TopicKey` interface. `Question` stores `topicId`. | Confirmed | §6.2, §7.2 |
| D8 | `FractionAnswer.requireSimplest` for "simplify" questions. A distractor is invalid if `answer.matches(distractor.display)` would accept it. | Confirmed | §6.3, §9 |
| D9 | The sign-error distractor is used only when `allowNegatives` is true. With the default (false), equations use other mistake strategies. | Confirmed | §9 |
| D10 | Generators receive a `QuestionContext` object instead of positional parameters, so it can grow without breaking changes. Distractors are produced by a separate generator method that uses a forked RNG. | Confirmed | §7.2 |
| D11 | Concrete number ranges per topic and difficulty are fixed in this spec (§8), so tests can assert them exactly. | Confirmed | §8 |
| D12 | Branching: `feature/*` → `develop` → `main`. One PR per milestone. The maintainer merges. Conventional Commits. | Confirmed | §14 |
| D13 | **Configurable generators.** Each built-in generator takes an optional typed options object (e.g. `TimesTablesOptions(tables: {7, 8})`). §8 ranges are the defaults. A non-default configuration has a **variant** string that goes into the seed and the id, so `fromId` can never silently rebuild a different question. | Confirmed | §7.7 |
| D14 | **Fail fast, never silently.** Invariants are checked when objects are constructed. Every generator has bounded attempts. Every built-in generator has an independent self-check that runs in tests and `assert` mode. All errors carry the question id. | Confirmed | §7.8 |
| D15 | **Room to grow without breaking.** `QuestionGenerator` is an `abstract base class` with default implementations for new members. `MathsStrings` is `sealed`, so translations must extend `EnglishMathsStrings` and inherit an English default for every new member. JSON readers ignore unknown fields. `schemaVersion` is checked. The public surface is kept small and explicit. | Confirmed | §7.9 |
| D16 | Times-tables option `missingFactorPercent` (whole percentage 0–100) replaces `missingFactorRatio: 0.5`, which contradicted "never a double". | Adopted in M4 (PR #5); confirmed after review | §7.7 |
| D17 | A custom `OperandRange` **replaces** the difficulty's carrying/exchanging rule. The sensible-question rules still apply (b < a, no × 1 / ÷ 1 above easy, quotient ≥ 2, no answer equal to an operand). Ranges that cannot meet them throw `ArgumentError` in the constructor. | Adopted in M4 (PR #5); confirmed after review | §7.7 |
| D18 | Distractors never put the answer exactly halfway between two of them, compared by value (`4/8` = `1/2`). Off by one offers one direction only. | Adopted in M5 (PR #6); confirmed after review | §9 |
| D19 | §9 refinements: remainder + 1 only below the divisor; "12.5p" only as whole pounds → pence; sign error also for arithmetic with negatives (still only with `allowNegatives`); added dropped-zero and missing-factor mistakes; 100-minute hour only when the minutes need an exchange. | Adopted in M5 (PR #6); confirmed after review | §9 |
| D20 | `QuestionGenerator.describeWith(difficulty, strings)` (default: `describe`) gives translated descriptions without breaking custom generators. Built-ins take all description text from `MathsStrings`. | Confirmed (guards PR) | §7.2, §10 |
| D21 | The golden file and localisation guard are introduced after M5 instead of M8, so every later change to generated output is caught. Browsers check a generated digest (`seed_42_digest.dart`); the VM compares the file line by line. | Confirmed (guards PR) | §12, §15 |
| D22 | Process: spec deviations are agreed with the maintainer **before** they are built, and every PR gets a code review (`/code-review`) with findings fixed before merge is requested. | Confirmed (guards PR) | §14 |
| D23 | M6 is delivered as three PRs: **M6a** fractions and percentages, **M6b** order of operations and linear equations, **M6c** word problems. | Confirmed (before M6) | §15 |
| D24 | Word-problem templates and item names (singular and plural) are `MathsStrings` members, so they can be translated and the localisation guard applies. People's names are proper nouns: plain data, not translated, and allowed through by the guard. | Confirmed (before M6) | §8, §10 |
| D25 | Free-text word-problem options (`extraNames`, `extraItems`) enter the variant as a fixed-length FNV-1a fingerprint of their canonical form, so ids stay short and valid while `fromId` still rejects a generator with different lists. | Confirmed (before M6) | §7.7 |
| D26 | Fractions, easy "identify" questions show the answer simplified (`1/2`) but also accept equivalent forms (`4/8`). Only "simplify" questions set `requireSimplest`. | Confirmed (before M6) | §8 |
| D27 | Fraction answers greater than 1 (hard) are shown as mixed numbers (`preferMixed`); mixed and improper forms are both accepted. Distractors use the answer's display style. | Confirmed (before M6) | §8 |
| D28 | Order of operations: plain text uses round brackets at every level and `²`/`³` for powers; LaTeX uses `^2`/`^3`. Without `allowNegatives`, every intermediate result is also non-negative. | Confirmed (before M6) | §8 |
| D29 | Linear equations display the answer as `x = 5`; a bare `5` is also accepted. | Confirmed (before M6) | §6.3, §8 |
| D30 | Percentages: a percentage-change answer is a whole-number `%` with the direction stated in the prompt; a reverse-percentage answer is money (`MoneyAnswer`, whole-pound original) in the money context and a whole number otherwise. | Confirmed (before M6) | §8 |
| D31 | New topics add entries to the golden file without changing existing ones; that is recorded in the CHANGELOG as an addition, not a breaking change. | Confirmed (before M6) | §12 |
| D32 | More fraction mistakes (§9): numerators not converted over a common denominator (1/2 + 1/3 → 2/6), denominators multiplied without scaling the numerators, part over the rest (3 of 8 → 3/5), the answer upside down (3/4 → 4/3), simplified on the top only or the bottom only (6/8 → 3/8, 6/4), whole parts of mixed numbers dropped. The §9 wrong operation also applies to fraction + and −. | Confirmed (M6a review) | §9 |
| D33 | `QuestionGenerator.negativeAnswersPossible(question)` and `zeroAnswersPossible(question)` (both default `true`): the pipeline offers negative distractors only when `allowNegatives` is on **and** a negative answer is plausible for that question (built-ins: the question involves a negative number; never for division, times tables and percentages), and never offers zero when the answer cannot be zero (fractions, percentages). A negative or zero choice that the answer cannot be gives the answer away. Decided per question, not per difficulty, because only some questions at a difficulty can be negative (fraction subtraction, not addition). | Confirmed (M6a review; zero and per-question added in the D33 review) | §7.2, §9 |
| D34 | The §9 rule "at least 90% of medium and hard questions get all three distractors from strategies" applies to the arithmetic topics. Where real mistakes are scarce (a/d − b/d has about two), lower tested minimums apply: fractions 40% (medium) and 75% (hard), percentages 95% and 60%, just below the measured 48%, 82%, 99% and 70%. Reverse percentages add "divided by p instead of 100 ± p". | Confirmed (M6a review) | §9 |
| D35 | Order-of-operations questions are built forwards as expression trees. Every division is exact by construction (the dividend is the divisor's value times a chosen quotient); bounded retries only enforce the result ranges and structure rules. Replaces "from the answer backwards, not by trial and error". | Confirmed (before M6b) | §8 |
| D36 | `IntegerAnswer` gains an optional `variable` (a single lowercase letter): displayed through `MathsStrings` as `x = 5`, in JSON as `"variable": "x"`; `x = 5` and `5` both match. Implements D29. | Confirmed (before M6b) | §6.3 |
| D37 | Linear equations end with a check that states the answer: "Check: when x = 5, 3 × 5 + 5 = 20 ✓". | Confirmed (before M6b) | §8 |
| D38 | New mistakes (§9): a power worked out as multiplication (3² → 6, 2³ → 6); with x on both sides, the x terms added instead of subtracted (when whole). The existing "wrong inverse operation" covers moving a number without changing its sign. | Confirmed (before M6b) | §9 |
| D39 | Order of operations and linear equations get tested minimum shares of strategy-made distractors where 90% is not reachable, measured as in D34. | Confirmed (before M6b) | §9 |
| D40 | Order-of-operations numbers: easy 1–12 with × and ÷ facts up to 12 × 12 and answers 0–100; medium 1–20 and answers 0–200; hard results within ±1,000. | Confirmed (before M6b) | §8 |
| D41 | Order-of-operations steps: one step per operation in the usual order (brackets, powers, × and ÷, + and −; left to right within a level), each showing the rewritten expression. | Confirmed (before M6b) | §8 |
| D42 | Linear equations with `allowNegatives`: x from −12 to 12 (never 0); coefficients and constants may be negative (about a quarter of the time each); a ≠ 0 and a ≠ c. | Confirmed (before M6b) | §8 |
| D43 | Linear equations without negatives: easy `x − a = b` keeps b ≥ 1; hard keeps the derived d from 1 to 100; the larger x coefficient may be on either side. | Confirmed (before M6b) | §8 |
| D44 | The variable is always `x`; `matches` already accepts any single letter. | Confirmed (before M6b) | §8 |
| D45 | "Wrong inverse operation" for linear equations also covers multiplying instead of dividing (3x = 15 → x = 45). Without it, medium linear equations reach only about 28% strategy-made distractors (x is small, so digit swaps rarely apply); with it, 97%. Tested minimums (D39), a little below 2,000-question measurements: order of operations medium 68% (measured 74%) and hard 58% (64%); linear equations medium 90% (97%) and hard 66% (73%). | Confirmed (in the M6b PR) | §9 |
| D46 | Easy word problems: one step, + or −, every value ≤ 20. Stories: gets more, gives some away, two people's together, and "how many more does A have than B?". | Confirmed (before M6c) | §8 |
| D47 | Medium word problems: two steps, every value ≤ 100, including × and ÷ facts up to 12 × 12 (for example "4 packs of 6 stickers, gives away 5"); every result is a whole number. | Confirmed (before M6c) | §8 |
| D48 | Hard word problems. **Money:** n items and change from a £5, £10 or £20 note, or two different items; `MoneyAnswer` in the `currency` option, whole-pence prices realistic for each item. **Time:** an end time from a start and a length, the time between two times, or the total of two lengths; times 7:00 am to 9:00 pm in 5-minute steps; `ClockTimeAnswer` or `DurationAnswer`; only times after a given start are asked, so a bare 12-hour time is accepted. **Measures:** g/kg, ml/l and cm/m with a conversion and the answer unit stated in the prompt; a whole-number `IntegerAnswer` with its unit. | Confirmed (before M6c) | §8 |
| D49 | The `contexts` option affects hard questions only; easy and medium are always counting stories. | Confirmed (before M6c) | §7.7 |
| D50 | Easy and medium answers are a bare number (`15`, not `15 apples`), since answer units are not translated. | Confirmed (before M6c) | §8 |
| D51 | About 20 names from varied backgrounds and about 15 everyday items with singular and plural forms; money items have a price range. Templates use "they". `extraNames` are added to the built-in names and checked (letters, spaces, hyphens and apostrophes; 1–30 characters; no repeats). `extraItems` are `WordItem(singular, plural)` with an optional price range for money questions. | Confirmed (before M6c) | §7.7, §8 |
| D52 | Word problems are never negative and never zero: `allowNegatives` has no effect and answers are at least 1. | Confirmed (before M6c) | §8 |
| D53 | Word-problem steps: one per calculation, explained in words with the calculation; the last step restates the answer in the story ("Sam gets £5.65 change."). The prompt is words with no LaTeX; steps have LaTeX. | Confirmed (before M6c) | §8 |
| D54 | Word-problem mistakes use the §9 strategies (wrong operation, carrying and borrowing, digit swap, off by one; pounds/pence and forgot to carry pence; 100-minute hour, forgot to change the hour, am/pm) plus two new ones: **stopped after the first step** (the cost instead of the change) and **conversion slip** (1 kg = 100 g, 1 l = 100 ml, 1 m = 10 cm, or not converting). | Confirmed (before M6c) | §9 |
| D55 | Word problems get tested minimum shares of strategy-made distractors where 90% is not reachable, measured as in D39: medium 84% (measured 88.5%). Hard was 34% (measured 39%) until D56. | Confirmed (before M6c) | §9 |
| D56 | More word-problem mistakes: the price of one item instead of the total (change from the note minus one price; one of each of two items), an hour out and 5 minutes out for clock times and lengths of time, and off by one for measures. Hard word problems then reach 96% strategy-made distractors and use the usual 90% minimum. | Confirmed (after M6c) | §9 |
| D57 | CLI defaults: `--topic` is required; `--difficulty` defaults to `medium`, `--count` to 10 (1 to 1,000) and `--format` to `text`. Without `--choices` there are no choices (`distractorCount` 0). `--version` prints the version. | Confirmed (before M7) | §11 |
| D58 | With several `--topic`s, `--count` is the total, split as evenly as possible in the order given (earlier topics take any extra), and the quiz is shuffled (`generateQuiz`). Naming a topic twice counts once, and `--count` must be at least the number of topics (a usage error otherwise), so every topic named gets a question. One topic keeps the order of `generateMany`. | Confirmed (before M7) | §11 |
| D59 | Choices are labelled A to G (up to `--choices 7`), in text and markdown. | Confirmed (before M7) | §11 |
| D60 | Text: numbered questions, then the choices, an answer line with `--show-answers` and indented steps with `--show-steps`. Markdown: a title, a numbered list and always an Answer key at the end, with steps in the key under `--show-steps`. `--latex` adds `$…$` maths to markdown and the LaTeX fields to JSON; it does nothing in text. | Confirmed (before M7) | §11 |
| D61 | Worksheet words a child sees (title, topic names, "Answer key", "Answer", choice labels) go through `MathsStrings`. Help, usage and error messages are for developers and stay English in the CLI. | Confirmed (before M7) | §10, §11 |
| D62 | `--seed` must be 0 to 4294967295. Without it, text and markdown print `Seed: N` to stderr and JSON always has `"seed"`. A usage error (unknown flag or topic, bad value, extra argument, or `--version` or `--list-topics` combined with other options) exits 64 and names the valid values (the option list for a wrong flag). Numbers are digits only. Any other failure exits 70 with a short message; the seed is printed before generating, so a failure can be reproduced. | Confirmed (before M7) | §11 |
| D63 | No per-topic option flags (times tables, currency, word contexts) in v1; they are a §17 future idea. `--list-topics` prints each id, then its easy, medium and hard descriptions. | Confirmed (before M7) | §11, §17 |
| D64 | The Code of Conduct (Contributor Covenant 2.1) names the maintainers of the MathBase-Times-Tables-Maths GitHub organization as its contact: reports go through GitHub's "Report content", sent to the repository maintainers (this needs "Reported content" turned on in the repository's moderation settings), and no email address is published. | Confirmed (before M8) | §12 |
| D65 | The coverage badge is Codecov's. CI uploads `coverage/lcov.info` when a `CODECOV_TOKEN` secret is set and skips the upload otherwise; the 90% minimum stays enforced by `tool/check_coverage.dart`. The README's topics table and quick start are generated (`tool/update_readme.dart`); tests fail if they are out of date or if the quick start no longer prints what its comments say. Line endings are LF everywhere (`.gitattributes`). | Confirmed (before M8) | §12 |
| D74 | The worksheets website (`worksheets.mathslikeanengineer.com`, which replaces the earlier D66–D73) is a separate project in a private repository, because it will carry ads and its code should not be freely reusable. It depends on this package like any other user. This repository keeps only the library and the CLI; the website's own decisions live in its repository. | Confirmed (before M9) | §15 |
| D75 | Repeat avoidance across calls: an optional `seenKeys` set on `generateMany` and `generateQuiz`, filled in with the keys of the questions returned (agreed with the maintainer over a read-only set), and `MathsGenerator.repeatKey(question)` = `topicId|dedupeKey`, without the difficulty. The set is only read during the call and updated when it succeeds. When everything left has been seen, a seen question is let in after 50 skips in a row, rather than failing. Not breaking: without `seenKeys` every seed gives the same questions. The CLI gets no option for it. | Confirmed | §7.6 |
| D76 | New topic **decimals** (`Topic.decimals`, id `decimals`, added after `wordProblems` so existing values keep their order). Easy: + or − of numbers 1.1–9.9 with 1 decimal place; addition carries from the tenths, subtraction exchanges. Medium: × or ÷ by 10, 100 or 1,000 (multiplying leaves 1 or 2 decimal places; a number divided has 0 to 2), or + and − of a number with 1 decimal place and one with 2 (below 100). Hard: a decimal × 2–9, a decimal ÷ 2–9 with an exact answer below 100, or a 1-place decimal × 0.2–0.9. Answers are `DecimalAnswer`s that never end in 0 and are never whole numbers. With `allowNegatives`, about 25% of medium subtractions have a negative answer (hard has no subtraction). Steps use the column method lined up on the point (the column helpers take `decimalPlaces`, and `placeName` names the tenths, hundredths…), "moves every digit" for powers of ten, and "leave out the points, then count the decimal places" for × and ÷. Distractors in §9. Existing questions for a seed do not change; the golden file only gains decimals entries. Adding an enum value breaks exhaustive `switch`es over `Topic` in user code, so it ships in a minor version before 1.0. | Confirmed (0.3.0) | §8, §9 |
| D77 | New topic **negative numbers** (`Topic.negativeNumbers`, id `negative_numbers`, after `decimals`), whole-number answers, never 0. Easy: + or − of 1–10 from a number in −10…10 that crosses zero, answer in −10…10, worked by counting along the number line with every stop listed; about 50% are temperature changes ("The temperature is 3°C. It falls by 7°C…", `IntegerAnswer` with unit `°C`, written `−4°C` with no space, prompt in words so no LaTeX; a typed answer may write the unit as `°C`, `C`, `°` or `degrees`). Medium: + or − with sizes 1–20 and at least one negative number, six forms equally likely (−x + y, x + (−y), −x + (−y), −x − y, x − (−y), −x − (−y)); a negative second number is first rewritten ("subtracting −6 is the same as adding 6"), then counted on or back. Hard: × or ÷ with sizes 2–12 and at least one negative number (three sign patterns equally likely), worked as "without the minus sign(s) first", then the sign rule. The topic always uses negative numbers, whatever `allowNegatives` says (D78). Distractors in §9. Existing questions for a seed do not change. | Confirmed (0.4.0) | §8, §9 |
| D78 | `QuestionGenerator.alwaysUsesNegatives` (default `false`): a generator whose topic is about negative numbers returns `true`, and the engine then offers negative distractors whatever `allowNegatives` says, still subject to `negativeAnswersPossible` (D33). Without it, a negative answer to a negatives question would be the only negative choice when `allowNegatives` is off. A new member with a default, so no existing generator changes (§7.9). | Confirmed (0.4.0) | §7, §9 |
| D79 | New topic **ratio** (`Topic.ratio`, id `ratio`, after `negative_numbers`); answers always positive and never 0 (`allowNegatives` has no effect). Easy: simplify a:b with a highest common factor of 2–10, parts up to 60 and simplest parts 1–12 (`RatioAnswer`, D80), worked as "the HCF is h; divide both parts by h"; or a "for every" story with simplest parts 2–9 scaled by 2–10 (`IntegerAnswer`), five stories (red and blue counters, boys and girls, apples and pears, cars and vans, adults and children). Medium: share whole pounds in a two-part ratio (parts 1–9, one part £1–£20), asking for one share; or from one share find the other share or the total. Hard: share in a three-part ratio (three different parts 1–9), share from the difference between two shares, or a two-part ratio as a fraction of the whole (`FractionAnswer`, already simplest). Steps: add the parts, find one part, multiply. Money is a `MoneyAnswer` in `RatioOptions.currency` (GBP default; variant `c<code>`, as for word problems). Names come from the word-problem names; the same question with other names is a repeat (§7.6), so the dedupe key leaves them out. Prompts are in words, so there is no LaTeX. Distractors in §9. Existing questions for a seed do not change. | Confirmed (0.4.0) | §7.7, §8, §9 |
| D80 | New answer type **`RatioAnswer`** (JSON type `ratio`, field `parts`): 2 or 3 positive whole-number parts in order, displayed `2:3`. `matches` accepts exactly those parts in that order, separated by `:` or `to` with any spacing (`2:3`, `2 : 3`, `2 to 3`); an equivalent ratio such as `4:6` does not match, because ratio questions ask for the simplest form. The halfway rule compares ratios that differ from the answer in exactly one part (2:3 is halfway between 2:2 and 2:4), with parts as written (`4:6` is not `2:3`); nearby values change the last part. Adding a subtype to the sealed `Answer` breaks exhaustive `switch`es over it, which fits the 0.4.0 minor release. | Confirmed (0.4.0) | §6.3, §9 |
| D81 | New topic **area and perimeter** (`Topic.areaAndPerimeter`, id `area_and_perimeter`, after `ratio`); answers always positive and never 0. Shapes are described in words (no pictures, no LaTeX); lengths are whole centimetres, or whole metres in about a quarter of questions. Easy: the area or perimeter of a rectangle (length 3–12, a shorter width 2–11) or, a quarter of the time, a square (side 2–12). Medium: a rectangle's length from its area or perimeter and its width (width 2–12, a longer length 3–15), or the area of a triangle (base 2–20, height 2–12, base × height even). Hard: an L-shape (a rectangle with width 5–12 and a longer length up to 15, with a rectangle cut from one corner leaving at least 2 on each side), asking its area or its perimeter (the whole rectangle's), or the area of a parallelogram (base 3–15, height 2–12, slanted side 1–4 longer than the height) or a trapezium (parallel sides 2–15, different, height 2–12, (a + b) × h even). Answers are `IntegerAnswer`s with the unit `cm`, `m`, `cm²` or `m²` (D82). Metadata `kind`, `asks` (`area`, `perimeter` or `length`), `unit` and `sides` keep the shape so that apps can draw it (for an L-shape, `[length, width, cut along the length, cut along the width]`, and the prompt says which cut runs along which side); the same shape and question in the other unit is a repeat. Circles are left for later, since they need rounding. Distractors in §9. Existing questions for a seed do not change. | Confirmed (0.5.0) | §8, §9 |
| D82 | Typed units for lengths and areas: `cm` also accepts `centimetres`/`centimeters`, `m` accepts `metres`/`meters`; singular forms (`metre`, `centimetre`) and `cms` are accepted too; `cm²` accepts `cm2`, `cm^2`, `cm ^2`, `sq cm`, `sq. cm`, `sq.cm`, `sqcm`, `cm sq`, `square cm` and `square`/`sq` `centimetre(s)`/`centimeter(s)` (and the same for `m²`). The number alone is accepted, as for every unit; another unit is rejected. | Confirmed (0.5.0) | §6.3 |
| D83 | New topic **angles** (`Topic.angles`, id `angles`, after `area_and_perimeter`); in words, no diagrams; answers are whole degrees, always positive and never 0. Easy (multiples of 5°): the missing angle on a straight line (one or two known, each 10°–170°), around a point (two or three known, each 10°–200°) or in a right angle split in two (5°–85°). Medium: the third angle of a triangle (each at least 10°); the fourth angle of a quadrilateral (known 40°–170°, answer 20°–170°); an isosceles triangle with the angle between the equal sides given (even, 20°–160°; asks each other angle) or the two equal angles given (20°–85°; asks the third); two crossing lines with one angle (20°–160°, not 90°), asking the vertically opposite angle or the one next to it on the same line. Hard: a line across two parallel lines with one angle (20°–160°, not 90°), asking its alternate, corresponding or co-interior angle; each exterior or interior angle of a regular polygon with 3, 4, 5, 6, 8, 9, 10 or 12 sides; the sum of the interior angles of a polygon with 3–10 or 12 sides. Metadata `kind`, `detail`, `angles` (the known angles) and `sides`. Distractors in §9, arranged so that the answer's place among the sorted choices does not give it away: with 4 choices it is in any one place at most about 40% of the time (tested at 50% or less), with 2 choices the smaller about 55% of the time (tested at 35–65%), and about 65% of the wrong answers at 3 choices are mistakes (tested at more than 60%), the rest nearby angles. Very small easy answers (5° or 10°) have no nearby angles below them, so they are the smallest choice. Existing questions for a seed do not change. | Confirmed (0.5.0) | §8, §9 |
| D84 | Degrees: `IntegerAnswer` with the unit `°`, shown with no space (`35°`). Typed answers accept the number alone, `35°`, `35 °`, `35 degrees`, `35 degree`, `35 deg` and `35 degs`, and `35º` (the ordinal sign, Option+0 on a Mac) and `35˚` for the degree sign; `35°C` and other units are rejected. | Confirmed (0.5.0) | §6.3 |
| D85 | Typed decimals must be **exact**: `DecimalAnswer.matches` no longer rounds the input half away from zero to `decimalPlaces`. Extra zeros are still the same value (`4.500` for 4.50), but any other extra digit is rejected (`4.574` for 4.57, `2.45` for 2.5). Every built-in decimal answer is exact, so rounding only ever accepted wrong answers, including slips that round to the right one. Money already allowed at most 2 decimal places, so it is unchanged. The distractor pipeline drops candidates that `answer.matches` accepts, so a decimal distractor that only rounds to the answer (0.45 for 0.5) is now kept; no built-in strategy produces one (checked over 400 seeds per topic and difficulty, with negatives on and off). Changes which typed answers are accepted, not the questions generated for any seed. There is no way to ask for rounded input (`DecimalAnswer` is `final`); an opt-in flag is a future idea, added only if a user needs it. | Confirmed (0.5.0) | §6.3 |
| D86 | **The answer's place among the sorted choices is spread evenly.** Each topic listed its mistakes in a fixed order, so the answer often sat in the same place: with 4 choices the third-smallest in 96–100% of multiplication questions, 80–95% of percentages and up to 95% of times tables. For answers with an order (integers, decimals, fractions, money, durations), the pipeline first draws, from the forked RNG, how many wrong answers go below the answer, evenly from none to all; each side then takes its earliest acceptable candidates and, when it has none left, nearby values. A side that cannot be filled (nothing positive below 1) gives up the place: the skipped candidates come first, then the skipped nearby values, nearest first. Clock times, ratios and quotients with remainders keep the candidates' order. New `QuestionGenerator.suppliesNearbyValues` (default `false`): decimals, ratio and angles end their candidates with their own nearby values (which follow rules the engine's do not, such as never ending in 0), so for them a side the candidates cannot fill gives up the place at once. New mistakes on the side that ran short: subtraction, a ten taken away twice when exchanging (52 − 17 → 25); division, the remainder not carried (96 ÷ 4 → 21); order of operations, multiplication before division and addition before subtraction (12 ÷ 2 × 3 → 2, 10 − 2 + 3 → 5) and stopped one step early (6 + 33 ÷ 3 → 11); percentages of an amount, stopped at 10% or 1%. Angles no longer arranges its own places (D83). Measured with 4 choices, no place holds the answer more than 26–44% of the time in any topic and level (it was up to 100%). The cost: the side of the answer short of mistakes takes nearby values, so fewer wrong answers are real mistakes in some topics (at 3 choices: subtraction 89% → 71%, order of operations 82% → 73%, linear equations 89% → 61%, word problems 92% → 66%, fractions 89% → 71%), and the tested minimums of §9 are lowered to match. Questions, answers and steps are unchanged for every seed; only the wrong choices change, so this is breaking (0.6.0). | Confirmed (0.6.0) | §7, §9 |
| D87 | New topic **circles** (`Topic.circles`, id `circles`, after `angles`); in words, no diagrams; answers always positive and never 0; lengths are whole centimetres, or whole metres in about a quarter of questions. Easy: the diameter from a radius of 2–20, or the radius from an even diameter of 4–40 (`IntegerAnswer`). Medium: the circumference from a radius of 2–20 or a diameter of 2–40. Hard: the area from a radius of 2–15 or an even diameter of 4–30; the diameter or radius from a whole-number circumference of 10–100; the area or perimeter of a semicircle with an even diameter of 4–20; the three kinds of hard question are equally likely. Medium and hard use the calculator's π and are `DecimalAnswer`s rounded to 1 decimal place (half up), with the unit `cm`, `m`, `cm²` or `m²`, so an answer can end in .0 (`66.0 cm`); the prompt says "Give your answer to 1 decimal place", and typed answers must be exact at 1 decimal place (D85), so `78.54` is wrong for 78.5. π is the integer 3141592653589793 × 10⁻¹⁵ and every product, quotient and rounding uses `BigInt`, so no `double` touches an answer and JavaScript's 53-bit integers are never exceeded. Worked steps show values cut to 3 decimal places with "…" and a rounding step; each calculation, including those with π (`π × 25 = 78.539…`, `78.539… ≈ 78.5`), is the step's expression, with LaTeX (`\pi`, `\ldots`, `\approx`). Metadata `kind`, `asks`, `given` (`radius`, `diameter` or `circumference`), `value` and `unit`; the same circle and question in the other unit is a repeat. Distractors in §9. Existing questions for a seed do not change. | Confirmed (0.7.0) | §8, §9 |
| D88 | New topic **statistics** (`Topic.statistics`, id `statistics`, after `circles`): the mean, median, mode and range of a short list, in words; numbers and answers always positive and never 0. Easy: the mode of 6 or 7 numbers from 1 to 20 (it appears twice, every other number once, so there is always exactly one; it is never the smallest or largest, so that the choices can include listed numbers on both sides), the range (at least 2) of 5–7, or the median of 5. The averages not asked for never equal the answer, nor does the last number minus the first for a range, so a mix-up is never marked right by luck (5 numbers, or a mode that appears 3 times, would always make the mode the median too). Medium: the mean of 4–6 numbers from 1 to 30, always whole, or the median of 4 or 6 numbers from 1 to 30 whose two middle numbers differ. Every list for a median is written so that not putting it in order gives a wrong answer. Hard: a missing number from the mean of 4–6 numbers (never equal to the mean); the new mean when a number from 1 to 30 is added to 3–6 numbers with a whole mean (it always changes by more than 1); the mean score in a quiz from three different scores from 1 to 10 and how many pupils (1–6) got each (never equal to the mean of the three scores alone). The kinds at each level are equally likely. Hard means and even medians are whole or end in .5, so nothing is ever rounded: whole answers are `IntegerAnswer`s, the others `DecimalAnswer`s with 1 decimal place. Calculations are step expressions with LaTeX. Metadata `kind` with `numbers`, or `numbers`, `count` and `total`, or `count`, `total` and `added`, or `values` and `frequencies`; the same numbers in another order are a repeat. `allowNegatives` has no effect. Distractors in §9. Existing questions for a seed do not change. | Confirmed (0.8.0) | §8, §9 |
| D89 | Typed whole numbers may have decimal places that are all zeros: `IntegerAnswer.matches` accepts `16.0` and `16.00` for 16, as `DecimalAnswer` already accepted extra zeros (D85); `16.5` is still wrong. Whole-number and decimal answers also accept the name of what was asked for before `=`: mean, median, mode, range, area, perimeter, length, radius, diameter, circumference and angle (`mean = 16`); any other word (`xy = 42`) is still rejected, and the name is not checked against the question. Ratios, fractions, and quotients with remainders keep their own rules. Changes which typed answers are accepted, not the questions generated for any seed. | Confirmed (0.8.0) | §6.3 |
| D90 | New topic **powers and roots** (`Topic.powersAndRoots`, id `powers_and_roots`, after `statistics`), instead of adding roots to order of operations, which would change its seeds. Every answer is a positive `IntegerAnswer`; `allowNegatives` has no effect. Easy: the squares of 2–12, the cubes of 2–5 and the square roots of 4–144, all equally likely. Medium: higher powers up to 10,000 with an exponent up to 10 (2⁴ is left out because 4² is also 16), cube roots of 8–1,000, and two different powers or roots, at least one a power, added or subtracted. Hard: the index laws for × (exponents 2–9), ÷ and a power of a power, asking for the exponent; a missing power up to 1,000,000; order of operations with one power and one square root (`k × bᵉ ± √s`, `k + √s × bᵉ`, `√s × k + bᵉ`, answers up to 1,000); and, in about 1 in 10, a power of 0 or 1. For sums, index laws, missing powers and order of operations, no mistake in §9 gives the right answer. `PowerTerm` allows exponents 0 and 1, and `RootTerm` writes `√81` and `∛64` (LaTeX `\sqrt{81}`, `\sqrt[3]{64}`). Steps say why an index law works and end with the whole power (2³ × 2⁴ = 2⁷); powers of 0 and 1 show the pattern of dividing by the base. A power of 0 always offers 0 (`alwaysOffersFirstCandidate`), although the answer is then always second among the sorted choices: it is 1 every time anyway. Metadata `kind` and the numbers. Distractors in §9. Existing questions for a seed do not change. | Confirmed (0.9.0) | §8, §9 |
| D91 | When a question asks for a power (`2³ × 2⁴ = 2 to the power of what?`), the whole power is accepted as well as the exponent: `7`, `2^7`, `2**7`, `2⁷`, `2 to the power (of) 7`. The base must be the question's, so `3^7` is wrong. `IntegerAnswer.powerBase` holds the base; it is in the JSON only when set and does not change `display`. | Confirmed (0.9.0) | §6.3 |
| D92 | New topic **factors and primes** (`Topic.factorsAndPrimes`, id `factors_and_primes`, after `powersAndRoots`). Every answer is a positive `IntegerAnswer`; `allowNegatives` has no effect. In a pair, neither number divides the other. Easy: the highest common factor (HCF) of two numbers from 4 to 30 that share one; the lowest common multiple (LCM) of two numbers from 2 to 10, with pairs that share a factor coming up more often; the smallest prime greater than a number from 4 to 50. Medium: an HCF of 4–24 of two numbers up to 100; the LCM (up to 200) of two numbers from 4 to 20, three in four sharing a factor; how many factors a number from 12 to 100 with at least 5 of them has. Hard: the HCF (numbers up to 100) or LCM (up to 360) of three numbers, never what the smallest two alone give; the HCF or LCM of two numbers given as prime factors, each with the higher power of one prime; a missing power of a number's prime factors, up to 1,000, with the known factor first (`72 = 3² × 2 to the power of what?`) so that the power cannot be read as belonging to the product after it, accepting the whole power (D91); and four stories: buses and flashing lights (LCM), bags and ribbons (HCF). All prompts are in words, with no LaTeX. Metadata `kind` and the numbers. Distractors in §9. Existing questions for a seed do not change. | Confirmed (0.10.0) | §8, §9 |
| D93 | Story answers in factors and primes have the units `min`, `s` and `cm`, so `60`, `60 min`, `60 mins` and `60 minutes` all match, and seconds likewise (`s`, `sec`, `secs`, `second`, `seconds`). `HCF`, `LCM` and their full names are accepted before `=`, as for the names in D89. | Confirmed (0.10.0) | §6.3 |
| D94 | New topic **sequences** (`Topic.sequences`, id `sequences`, after `factorsAndPrimes`). Every sequence shows four numbers (as well as a missing one), all below 1,000. Easy: the next number, or one of the three middle numbers of five, when 2–10 is added or subtracted. Medium: the same with 11–25; the next number when each is multiplied or divided by 2–5; a term (5th to 30th) from its rule (`3n + 2`, coefficient 2–9, constant never 0). Hard: the nth term rule (coefficient 2–9, going down one time in four); the 20th or 50th term; which term a number is (8th to 40th). Terms are positive by default; with `allowNegatives` about half of the questions show or give a negative number, except in sequences that multiply or divide. The rule of a sequence that goes down is worked out from the number before the first (19 + 5 = 24, so 24 − 5n), without negative numbers. No choice is a number the sequence shows, so going the wrong way is not offered, and the topic supplies its own nearby values. No quadratic sequences. | Confirmed (0.11.0) | §8, §9 |
| D95 | New answer type **`LinearExpressionAnswer`** (JSON type `linear_expression`; fields `coefficient`, never 0, `constant`, and `variable`, left out when `n`), displayed `3n + 2`, `4n − 1`, or `23 − 3n` when only the coefficient is negative. `matches` accepts the parts in either order, any multiplication sign, and `nth term =`, `rule =`, `Tn =`, `T(n) =` or `u_n =` first; `n = 3n + 2` is wrong. Brackets round the whole rule or a negative part (`53 + (−7n)`) and a full stop at the end are allowed. Rules that are not simplified are rejected. Its choices have no order, so D86 does not place them. | Confirmed (0.11.0) | §6.3 |
| D96 | Whole-number answers without a unit accept a position with its right ending, since `Which term is 79?` invites `20th`: `20th`, `the 20th`, `20th term`, `term 20`, `position 20`, but not `22th`. | Confirmed (0.11.0) | §6.3 |
| D97 | New topic **expanding brackets** (`Topic.expandingBrackets`, id `expanding_brackets`, after `sequences`). Easy: `a(bx + c)`. Medium: `ax(bx + c)`, or `a(bx + c) ± d(ex + f)` to expand and simplify. Hard: `(x + b)(x + d)`, a square (a number of 1–3 in front of x), `(x + k)(x − k)`, and `(ax + b)(cx + d)` with a from 2 to 5. Answers are `LinearExpressionAnswer`s in x or `QuadraticExpressionAnswer`s that never start with a minus sign. Numbers in brackets are taken away half the time and `allowNegatives` has no effect, here and in factorising. Steps multiply one pair at a time, then collect. Metadata `kind` and `numbers`. Distractors in §9. Existing questions for a seed do not change. | Built, for review (0.12.0) | §8, §9 |
| D98 | New answer type **`QuadraticExpressionAnswer`** (JSON type `quadratic_expression`; `a`, never 0, `b`, `c`, and `variable`, left out when `x`), displayed `x² + 5x + 6`. `matches` accepts the parts in any order, any multiplication sign, and `x^2` or `x2` for `x²`; an expression that is not simplified is wrong. | Built, for review (0.12.0) | §6.3 |
| D99 | New topic **factorising** (`Topic.factorising`, id `factorising`) and answer type **`FactorisedAnswer`** (JSON type `factorised`; 1 or 2 `brackets`, `factor`, `timesVariable`, `variable`). Easy: a number taken out. Medium: x taken out too, or `x² + bx + c` with only plus signs. Hard: minus signs, `(rx)² − k²`, and 2, 3 or 5 in front of x², worked by splitting the middle. Brackets are kept in a fixed order, so the order never gives an answer away. `matches` accepts the factors in any order and a square written out, but only the full factorisation, which the prompt asks for (`Factorise fully`) when there is a common factor. | Built, for review (0.12.0) | §6.3, §8, §9 |
| D100 | New answer type **`SolutionsAnswer`** (JSON type `solutions`; `values` as fractions, `decimalPlaces` when rounded, `variable`), displayed `x = −3 or x = 2`. `matches` needs every solution, in any order, separated by `or`, `and`, a comma or a semicolon, with or without `x =`; `±7` is −7 and 7; a fraction may be typed as an equal decimal; rounded ones must be exact to their places (D85). | Built, for review (0.12.0) | §6.3 |
| D101 | New topic **quadratic equations** (`Topic.quadraticEquations`, id `quadratic_equations`). Easy: `x² = k²` (k from 2 to 12), three in four with a number added or taken away, and `(x + q)(x + s) = 0`. Medium: `x² + bx + c = 0` that factorises (sometimes a repeated solution), and one in four `kx² + bx = 0`. Hard: a quadratic to rearrange, 2, 3 or 5 in front of x², and the formula (a from 1 to 4, b and c up to 9), rounded to 2 decimal places with whole numbers only, never a `double`; an equation too close to a rounding boundary to be sure of is not used. Solutions are often negative, so `alwaysUsesNegatives` is true. | Built, for review (0.12.0) | §8, §9 |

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
  wordProblems('word_problems'),
  decimals('decimals'),
  negativeNumbers('negative_numbers'),
  ratio('ratio'),
  areaAndPerimeter('area_and_perimeter'),
  angles('angles');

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
| `MoneyAnswer` | `int minorUnits` (pence for GBP), `String currency` (`GBP` default; `EUR`, `USD`) | `money` | `£12.50`, `45p` |
| `DurationAnswer` | `int minutes` | `duration` | `1 hour 20 minutes` |
| `ClockTimeAnswer` | `int minutesSinceMidnight` (0–1439) | `clock_time` | `3:45 pm` |
| `RatioAnswer` (D80) | `List<int> parts` (2 or 3, all positive) | `ratio` | `2:3`, `1:8:4` |
| `LinearExpressionAnswer` (D95) | `int coefficient` (not 0), `int constant`, `String variable` (`n` default) | `linear_expression` | `3n + 2`, `23 − 3n` |
| `QuadraticExpressionAnswer` (D98) | `int a` (not 0), `int b`, `int c`, `String variable` (`x` default) | `quadratic_expression` | `x² + 5x + 6` |
| `FactorisedAnswer` (D99) | `List<(int, int)> brackets`, `int factor`, `bool timesVariable`, `String variable` | `factorised` | `3(2x + 5)` |
| `SolutionsAnswer` (D100) | `List<Fraction> values`, `int? decimalPlaces`, `String variable` | `solutions` | `x = −3 or x = 2` |

Notes:
- `DecimalAnswer` exposes `double get value` for convenience only. Equality, JSON and matching all use `scaledValue`. This keeps floats out of determinism.
- A correct `FractionAnswer` is always built in simplest form. **Distractors** may hold unsimplified fractions (for example a partially simplified `6/8`), which is why numerator and denominator are stored as given and not normalised. `Fraction value` returns the normalised value.
- Negative values appear only when `allowNegatives` is true. They display with a Unicode minus `−`.

#### `matches()` rules

All types first trim the input, collapse internal whitespace, ignore case, and treat the Unicode minus `−` as `-`. Then:

| Type | Accepts | Rejects |
|---|---|---|
| Integer | `42`, `+42`, `1,250`, `1 250`; decimal places that are all zeros (`42.0`, D89); an equation form `x = 5` / `x=5` (any single letter, or the name of what was asked for, `mean = 5`, D89); the unit if present (`250g`, `250 g`, `15 %`; for lengths and areas also `28 cm2`, `28 sq cm`, `6 metres`, D82; for angles `35°`, `35 degrees`, `35 deg`, D84) | a wrong unit, any other decimal (`42.5`), other words (`xy = 42`) |
| Decimal | any decimal string parsed **exactly** (no `double`) and compared as scaled integers, with no rounding (D85): extra zeros are fine (`4.5`, `4.50`, `4.500` for 4.50); optional unit and equation form, as for integers | a non-zero digit beyond `decimalPlaces` (`4.574` or `4.565` for 4.57, `2.45` for 2.5) |
| Fraction | `3/4`, ` 3 / 4 `, mixed `1 1/2`, whole numbers for whole values (`2`). If `requireSimplest == false`, equivalent forms (`6/8`). If `requireSimplest == true`, **only** the simplest form, in mixed or improper notation (`3/2` or `1 1/2`) | zero denominators; unsimplified forms when `requireSimplest` |
| QuotientRemainder | `7 r 2`, `7r2`, `7 R 2`, `7 remainder 2`, `7 rem 2` | `7.2`, `7 2` |
| Money | `£12.50`, `12.50`, `12.5`, `£12.5`, `1250p`, `£0.45`, `45p`, `.45`; a bare whole number means pounds (`12` = £12), and also pence when the answer is under £1 (`45` = 45p) | `12.505`, `£1250` (that is a different value) |
| Duration | `1 hour 20 minutes`, `1 hr 20 min`, `1h 20m`, `1h20m`, `80 minutes`, `80 mins`, `80m`; a bare `80` | `1.20`, `1:20` (ambiguous) |
| ClockTime | `3:45 pm`, `3:45pm`, `3.45pm`, `3:45 p.m.`, `15:45`, `15.45`. A bare 12-hour `3:45` is accepted only when the answer has no counterpart 12 hours away on the same day that the question could mean. Generators set `ambiguousBareTimeOk` in metadata (default: accept) | `3:45 am` for `15:45` |
| Ratio (D80) | the parts in order, separated by `:`, the ratio sign `∶`, a full-width colon `：` or `to`, with any spacing: `2:3`, `2 : 3`, `2∶3`, `2 to 3`, `2to3`; parts may use thousands separators (`1,250:3`) | an equivalent ratio (`4:6` for `2:3`), the parts in another order (`3:2`), another number of parts, `2/3` |
| LinearExpression (D95) | `3n + 2`, `3n+2`, `2 + 3n`, `3×n+2`, `3*n + 2`, `1n + 6` for `n + 6`, `(3n + 2)`, `9n + (−3)`; after `nth term =`, `rule =`, `Tn =` | rules that are not simplified (`3(n+1) − 1`, `2n + n + 2`), another letter, `n = 3n + 2` |
| QuadraticExpression (D98) | `x² + 5x + 6`, `x^2+5x+6`, `x2 + 5x + 6`, `6 + 5x + x²` | parts not collected (`x² + 2x + 3x + 6`), brackets, another letter |
| Factorised (D99) | `(x + 2)(x − 3)`, `(x-3)(x+2)`, `(x + 3)(x + 3)` for `(x + 3)²`, `6 × x(2x + 3)` | not fully factorised (`2(6x + 9)` for `6(2x + 3)`), expanded again |
| Solutions (D100) | `x = −3 or x = 2`, `2, -3`, `2 and -3`, `±7`, `-1.5, 1` for `x = −3/2 or x = 1` | a solution missing or extra, no separator (`2 -3`) |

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
  final Map<String, Object> metadata; // int, String, bool, List, Map only: no doubles, no nulls

  Topic? get topic;                   // built-in topic, or null for custom ones

  /// Correct answer plus distractors, shuffled deterministically from the id.
  List<Answer> get choices;
  int get correctChoiceIndex;

  Map<String, dynamic> toJson();      // includes "schemaVersion": 1
  factory Question.fromJson(Map<String, dynamic> json);
}
```

- Equality is deep, including `metadata`, `steps` and `distractors`. It is written by hand, with no `collection` dependency.
- `metadata` values are checked when the question is constructed, in every build mode. Doubles are not allowed, because `1.0` encodes as `1.0` on the VM but `1` on the web. Store decimals as scaled integers.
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
abstract base class QuestionGenerator {
  const QuestionGenerator();

  TopicKey get topic;

  /// '' for default options; otherwise a canonical encoding of them (§7.7).
  String get variant => '';

  /// One line per difficulty, used by `mathgen --list-topics` and the README.
  String describe(Difficulty difficulty);

  /// describe() in the language of [strings] (D20). Default: describe().
  String describeWith(Difficulty difficulty, MathsStrings strings) => describe(difficulty);

  /// Builds the question (without distractors) from ctx.rng only, using
  /// ctx.question(...) so the id, topic and difficulty are filled in.
  Question generate(QuestionContext ctx);

  /// Mistake-based candidates, best first. The engine validates,
  /// de-duplicates and tops up. Default: none, so the engine falls back to
  /// nearby values.
  List<Answer> distractorCandidates(Question q, QuestionContext ctx) => const [];

  /// Two questions with the same key count as repeats within a batch (§7.6).
  String dedupeKey(Question q) => q.prompt;

  /// Whether a negative (with allowNegatives) or zero answer is plausible
  /// for this question; distractors follow (D33). Defaults: true.
  bool negativeAnswersPossible(Question question) => true;
  bool zeroAnswersPossible(Question question) => true;

  /// Whether the topic is about negative numbers, so negative distractors
  /// are offered whatever allowNegatives says (D78). Default: false.
  bool get alwaysUsesNegatives => false;

  /// Whether distractorCandidates already ends with the generator's own
  /// nearby values, to be used instead of the engine's (D86). Default: false.
  bool get suppliesNearbyValues => false;

  /// Recomputes the answer independently (§7.8). Default: true.
  bool verify(Question q) => true;
}

final class QuestionContext {
  QuestionContext({required QuestionId questionId, required GeneratorConfig config,
                   MathsStrings strings = const EnglishMathsStrings()});
  final QuestionId questionId;
  final SeededRandom rng;              // this question's own stream
  final GeneratorConfig config;
  final MathsStrings strings;
  String get id;
  Difficulty get difficulty;
  int get index;
  bool get allowNegatives;
  bool get includeLatex;
  SeededRandom fork(String label);     // SeededRandom.fromKey('<seedKey>|<label>'); never moves rng
  QuestionContext withForkedRng(String label);
  T retry<T extends Object>(T? Function() attempt, {String? what}); // ≤ 1,000 attempts (§7.8)
  Question question({required String prompt, required Answer answer,
                     required List<SolutionStep> steps, Map<String, Object> metadata, String? latex});
}

final class GeneratorRegistry {
  void register(QuestionGenerator g);  // throws if the topic id is already registered
  void replace(QuestionGenerator g);   // swaps (or adds) deliberately
  bool unregister(TopicKey topic);
  bool contains(TopicKey topic);
  QuestionGenerator operator [](TopicKey topic); // ArgumentError listing registered ids
  QuestionGenerator byId(String topicId);
  List<String> get topicIds;
  List<QuestionGenerator> get generators;
}

gen.registry.register(MyCustomGenerator());
```

The engine calls `distractorCandidates` with `ctx.withForkedRng('distractors')`, and only when `distractorCount > 0`. The engine, not the generator, enforces the §9 rules. The engine also checks that the returned question has the context's id (`StateError` otherwise), runs `verify` inside `assert`, and strips LaTeX when `includeLatex` is false.

`MathsGenerator` also exposes `seed` (the configured seed, or the random one chosen when none was given), `nextIndexFor(topic, difficulty)` and `maxConsecutiveRepeats` (50). `builtInGenerators()` returns a fresh list of the default generators (the five arithmetic topics from M4; the rest arrive in M6).

### 7.3 Determinism contract

> A question is a pure function of `(seed, topicId, generator variant, difficulty, index, allowNegatives)` and the package version. It does **not** depend on call order, other topics, registered custom generators, `distractorCount` (apart from the distractors themselves) or `includeLatex` (apart from the LaTeX fields).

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
  SeededRandom fork(String label);        // from the current state and the label; does NOT advance this stream
}

int fnv1a32(String s);                    // over UTF-16 code units, using _mul32
int mix32(int x);                         // splitmix32 finaliser
```

There is deliberately no `nextDouble()`.

**Banned in generation code under `lib/src/`** (enforced by `purity_guard_test.dart`): `Random(`, `.shuffle(` other than `SeededRandom.shuffle`, `hashCode` used as a seed, `DateTime.now`, `double` parsing in `matches()`. The single allowed use of `Random()` is annotated `// purity-guard: allow` in `maths_generator.dart`.

**Known-answer test:** the first 20 outputs for seeds `0`, `1` and `42`, generated from the reference C implementation, are hard-coded in `prng_known_answer_test.dart`. Like the golden test, it runs on the VM and in Chrome.

### 7.5 Per-question seeding and ids (D3)

```
topicPart    = variant.isEmpty ? topicId : '<topicId>~<variant>'      (§7.7)
questionSeed = mix32(fnv1a32('v1|<seed>|<topicPart>|<difficulty.name>|<index>'))
rng          = SeededRandom(questionSeed)
id           = 'v1:<seed>:<topicPart>:<difficulty.name>:<index>'   (+ ':neg' when allowNegatives)
```

- `v1` versions the scheme. Changing it is breaking (§7.3).
- **Counters:** the facade keeps a separate counter for each `(topicId, difficulty)` pair, starting at 0. `generate` uses one index; `generateMany` uses as many as it needs (including skipped ones, §7.6). `generateAt` uses none.
- `fromId(id)` parses the id. It uses the **id's** seed and negatives flag, and this generator's registry, `distractorCount` and `includeLatex`. A malformed id or unknown topic throws `FormatException` / `ArgumentError`.
- Within a question, extras use forked streams so they never move the main stream. `QuestionContext.fork(label)` is `SeededRandom.fromKey('<seed key>|<label>')`, derived from the question's identity, not from the stream's state. Distractors use `fork('distractors')`. Choice order uses `hash(id|choices)`. Quiz order uses `SeededRandom(fnv1a32(all question ids joined by ','))`.

### 7.6 Repeats within a batch (D5)

`generateMany(..., unique: true)` and `generateQuiz(..., unique: true)` default to `true`.

1. Take the next index, generate the question, and compute `generator.dedupeKey(q)`.
2. If the key was already seen in this call, skip the question. The counter still advances.
3. After **50 skips in a row**, treat the pool as exhausted. Clear the seen-set and continue. Each distinct question then appears once before any appears twice, so the call never throws and never loops forever.
4. `generateQuiz` removes repeats per topic within the call. A single `generate()` does not check for repeats.
5. **Across calls (D75):** `generateMany` and `generateQuiz` take an optional, modifiable `Set<String> seenKeys`. During the call it is only read: a question whose `repeatKey` is in it is skipped like a repeat, and the keys of the questions returned are added to it only when the whole call succeeds. After 50 skips in a row the pool counts as exhausted: if the current question was only seen in an earlier call, it is let in; if it is already in this batch and some skips were of history-only questions, the next history-only question is let in; otherwise step 3 applies. Avoidance resumes for the following question, so a mostly seen pool still prefers unseen questions. `seenKeys` works with `unique: false` too (the history is avoided, the batch is not). Without it, or with an empty set, the questions and counters are exactly as before.
6. `unique: false` uses consecutive indices.

Default key: `prompt`. Built-in word problems override it to use only their numbers, ignoring names and items. `3 × 4` and `4 × 3` are **not** repeats. `MathsGenerator.repeatKey(question)` is `topicId|dedupeKey`: the difficulty and seed are not part of it, and it depends on the wording, so another `MathsStrings` gives other keys.

### 7.7 Generator options and variants (D13)

Every built-in generator has a constructor that takes an optional, immutable options object. The defaults reproduce §8 exactly.

```dart
gen.registry.replace(TimesTablesGenerator(
  options: TimesTablesOptions(tables: {7, 8}, maxFactor: 12, missingFactorPercent: 50),
));
```

Options in v1 (more can be added later without breaking anything, because each one has a default):

| Generator | Options |
|---|---|
| Times tables | `tables`, `maxFactor` (2–100), `missingFactorPercent` (0–100, a whole percentage, never a double). Each applies to every difficulty; `null` keeps the difficulty's default. |
| Addition / subtraction / multiplication / division | `ArithmeticOptions(easy:, medium:, hard:)`, each an optional `OperandRanges(first, second)` of `OperandRange(min, max)` (1–999,999). First/second are a and b for +, −, ×, and the divisor and quotient for ÷ (hard adds a remainder 1…d − 1). A custom range **replaces** that difficulty's default numbers, including its carrying, borrowing or exchanging rule. The sensible-question rules still apply: b < a for subtraction and, above easy, no `× 1`, no `÷ 1`, quotient ≥ 2 and no answer equal to an operand. Ranges that cannot meet them throw `ArgumentError` in the constructor. Variant: `e1-20.1-20_h100-999.2-9`. |
| Word problems | `currency` (GBP default), `contexts` (money, time, measures), `extraNames`, `extraItems` |
| Ratio (D79) | `RatioOptions(currency:)` (GBP default). Variant: `ceur`. |
| All | none required |

**Variants:** each generator exposes `String get variant`. It is `''` for default options. Otherwise it is a canonical, stable encoding of the options (for example `t7.8-m12-r50`).
- The variant is part of the seed string: `'v1|<seed>|<topicId>~<variant>|<difficulty>|<index>'`.
- It is part of the id: `v1:42:times_tables~t7.8-m12-r50:easy:3`.
- `fromId` checks that the registered generator's variant equals the id's variant. If it doesn't, it throws `StateError` explaining which options are needed. It never silently returns a different question.
- Options are validated in the constructor (for example, an empty `tables` set or `min > max` throws `ArgumentError`).

`registry.register` throws if the topic id is taken. `registry.replace` swaps a generator deliberately.

### 7.8 Fail-fast rules (D14)

- **Constructor invariants**, checked in every build mode (not just `assert`): `Question.steps` is not empty; every distractor has the answer's runtime type; `FractionAnswer.denominator != 0`; `ClockTimeAnswer` is in 0–1439; `MoneyAnswer.pence` and `DurationAnswer.minutes` are non-negative unless negatives are allowed; ids match the §7.5 grammar.
- **Bounded generation:** any rejection loop inside a generator (use `ctx.retry`) stops after 1,000 draws and throws `StateError('… could not generate <id> …')`. Because generation is deterministic, the failure always reproduces from the id.
- **Self-check:** each built-in generator implements `bool verify(Question q)`, which recomputes the answer independently of the generation code. It runs inside `assert` during generation (so debug builds of apps catch bugs) and over every sample in the test suite.
- **Bad input** throws `ArgumentError` with the parameter name: unknown topic, `count < 0`, `distractorCount` outside 0–6, seed out of range, malformed ids (`FormatException`).
- **No silent fallbacks** that change content. The only intended fallbacks are the documented ones: nearby-value distractors (§9) and pool-exhaustion repeats (§7.6).

### 7.9 Evolving the API without breaking it (D15)

- `QuestionGenerator` is an `abstract base class`. Custom generators must `extend` it, so a new member with a default implementation is never a breaking change for them.
- `MathsStrings` is `sealed`. Translations extend `EnglishMathsStrings` (the compiler enforces it), so a string added later falls back to English instead of breaking every translation.
- `QuestionContext` and `GeneratorConfig` can gain new fields with defaults. `GeneratorConfig` has `copyWith`.
- `Answer` stays `sealed` for exhaustive `switch`es. A new answer type is a deliberate, documented minor-version change before 1.0.
- `fromJson` ignores unknown fields (forward-compatible). It rejects unknown `schemaVersion` values and unknown answer `type`s with `FormatException`.
- Only `lib/maths_question_generator.dart` is public API. Everything under `lib/src/` that it doesn't export may change at any time.
- New topics, options and strategies are always additive. They never change the output of existing topics with default options.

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
| **Division** | (d × q) ÷ d, d ∈ 2–10, q ∈ 2–10 | dividend 10–999 ÷ d ∈ 2–9, exact, q ≥ 2 | dividend 100–9999 ÷ d ∈ 2–12, remainder 1…d−1 → `QuotientRemainderAnswer`; short-division steps (long-division steps when d ≥ 10) | — |
| **Times tables** | tables {1, 2, 5, 10} × 1–10 (`1 × 1` excluded) | tables 2–10 × 2–10 | tables 2–12 × 2–12; 40% missing-factor (`7 × ? = 56`, either position) | — |

Times tables and other topics can be narrowed or widened per app through options (§7.7), for example practising only the 7 times table, or setting the missing-factor ratio.
| **Fractions** | simplify a/b, b ≤ 10, not already simplest (`requireSimplest`); "identify" as text ("3 of 8 sweets are red. What fraction are red?") | add/subtract, same denominator 2–12; result simplified; subtraction result ≥ 0 | add/subtract with different denominators 2–12; multiply; divide; mixed-number operands (`preferMixed`) | subtraction may go negative (medium/hard) |
| **Percentages** | 10%, 25%, 50% of multiples of 20 (20–400) | p ∈ 1–99% of n, with n chosen so the answer is a whole number | percentage change (old/new whole numbers, answer a whole-number `%` with direction stated in the prompt); reverse percentage (original a whole number or money) | — |
| **Order of operations** | 2 operations, no brackets; at least one × or ÷ that must come first | 3 operations, one pair of brackets | 4–6 operations, nested brackets, powers (squares base ≤ 12, cubes base ≤ 5) | intermediate and final results may be negative |
| **Linear equations** | `x + a = b` or `x − a = b`; x, a ∈ 1–20 | `ax ± b = c`; a ∈ 2–10, x ∈ 1–12, b ∈ 1–30 | `ax + b = cx + d`, a ≠ c, a, c ∈ 2–10, integer x ∈ 1–12 | x ∈ −12…12 (≠ 0); negative coefficients allowed |
| **Word problems** | single-step + or −; values ≤ 20 | two steps; values ≤ 100 | multi-step money (`MoneyAnswer`), time (`DurationAnswer` / `ClockTimeAnswer`) or measures (g/kg, ml/l, cm/m with the answer unit stated in the prompt) | never negative |
| **Decimals** (D76) | + or − with 1 decimal place, 1.1–9.9; + carries from the tenths, − exchanges | × or ÷ by 10, 100 or 1,000; + or − of a 1-place and a 2-place decimal below 100 | decimal (1–2 places) × 2–9; decimal ÷ 2–9, exact, below 100; 1-place decimal × 0.2–0.9. Answers never end in 0 | medium subtraction may go negative (about 25%) |
| **Negative numbers** (D77) | + or − of 1–10 crossing zero, −10…10; about half are temperature changes in °C | + and − with sizes 1–20 and at least one negative number, including subtracting a negative | × and ÷ with sizes 2–12 and at least one negative number | always negative, whatever the setting (D78) |
| **Ratio** (D79) | simplify a:b (HCF 2–10, parts ≤ 60) → `RatioAnswer`; "for every" scaling (parts 2–9, × 2–10) | share whole pounds in a two-part ratio; a share or the total from one share | share in a three-part ratio; share from a difference; a ratio as a fraction | never negative |
| **Area and perimeter** (D81) | the area or perimeter of a rectangle or square, sides 2–12 | a rectangle's missing side from its area or perimeter; the area of a triangle | the area or perimeter of an L-shape; the area of a parallelogram or trapezium | never negative |
| **Angles** (D83) | the missing angle on a straight line, around a point or in a right angle (multiples of 5°) | the third angle of a triangle; the fourth of a quadrilateral; isosceles triangles; crossing lines | alternate, corresponding and co-interior angles; regular polygon exterior and interior angles; interior angle sums | never negative |
| **Circles** (D87) | the diameter from a radius of 2–20, or the radius from an even diameter of 4–40 | the circumference from a radius of 2–20 or a diameter of 2–40, to 1 decimal place | the area from a radius of 2–15 or an even diameter of 4–30; the diameter or radius from a circumference of 10–100; the area or perimeter of a semicircle with an even diameter of 4–20; all to 1 decimal place | never negative |
| **Statistics** (D88) | the mode of 6 or 7 numbers from 1 to 20, the range of 5–7, or the median of 5 | the mean of 4–6 numbers from 1 to 30 (always whole), or the median of 4 or 6 | a missing number from the mean of 4–6 numbers; the new mean when a number is added to 3–6; the mean from three scores and how many pupils got each; means whole or ending in .5 | never negative |
| **Powers and roots** (D90) | squares of 2–12, cubes of 2–5, square roots up to √144 | powers up to 10,000, cube roots up to ∛1,000, two powers or roots added or subtracted | index laws, a missing power, order of operations with a power and a square root, powers of 0 and 1 | never negative |
| **Factors and primes** (D92) | the HCF of two numbers up to 30, the LCM of two up to 10, the next prime after 4–50 | the HCF of two numbers up to 100, the LCM of two up to 20, how many factors a number up to 100 has | the HCF or LCM of three numbers or from prime factors, a missing power in prime factors, stories | never negative |
| **Sequences** (D94) | the next or a missing number, adding or subtracting 2–10 | steps of 11–25; multiplying or dividing by 2–5; a term from its rule | the nth term rule, the 20th or 50th term, which term a number is | terms below zero in about half of the questions |
| **Expanding brackets** (D97) | `3(2x + 5)` | `2x(3x − 4)`; `4(2x + 3) − 2(x − 4)` | `(x + 2)(x − 3)`; `(x + 5)²`; `(2x + 1)(x − 3)` | no effect |
| **Factorising** (D99) | `6x + 15` | `12x² + 18x`; `x² + 5x + 6` | `x² − x − 12`; `9x² − 25`; `2x² + 7x + 3` | no effect |
| **Quadratic equations** (D101) | `x² + 5 = 41`; `(x − 2)(x + 5) = 0` | `x² + 5x + 6 = 0`; `x² − 4x = 0` | `x² = 21 − 4x`; `2x² + 7x + 3 = 0`; the formula | no effect; solutions are often negative |

All divisions inside order-of-operations questions are exact. Final results satisfy |r| ≤ 1000. Questions are built forwards as expression trees with every division exact by construction (D35); bounded, deterministic retries enforce the ranges. Rejection sampling is allowed elsewhere too, but each generator should normally succeed within a few draws.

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
| Off by one | 85 → 84 **or** 86 (one direction, chosen by the forked RNG) | integer answers |
| Forgot to carry / borrow | 47 + 38 → 75 | addition, subtraction |
| Wrong operation | 12 × 3 → 15; 47 + 38 → 9; 52 − 17 → 69; 50 ÷ 5 → 45 | arithmetic, word problems |
| Digit swap | 85 → 58 | integers ≥ 10 |
| Place-value error | 85 → 805, 8.5 (8.5 only for decimal answers) | integers, decimals |
| Times-table neighbour | 7 × 8 → 48, 63 (adjacent table facts) | times tables, multiplication |
| Remainder errors | 7 r 2 → 7 r 3 (only while still below the divisor), 8 r 2, 2 r 7, 7 r 0, then quotient and remainder slips | division (hard) |
| Dropped zero | 816 ÷ 8 = 102 → 12 | division |
| Missing-factor errors | 7 × ? = 56 → 56 (wrote the product), 49 (subtracted), 7 (repeated the known factor) | times tables |
| Fraction: added denominators | 1/2 + 1/3 → 2/5 | fractions |
| Fraction: numerators only | 2/3 × 3/4 → 6/4 shown as-is; 1/2 ÷ 1/4 not inverted → 1/8 | fractions |
| Fraction: partially simplified | 12/16 → 6/8, **only** when `requireSimplest` (D8) | fractions (easy) |
| Percentage as number | 20% of 50 → 20, 70 | percentages |
| Change on the wrong base | 40 → 50 is +25%, distractor +20% | percentages (hard) |
| Order-of-operations error | evaluated left to right (brackets and powers still first); brackets ignored. Skipped when a division would not be exact | order of operations |
| Power as multiplication (D38) | 3² → 6, 2³ → 6 | order of operations (hard) |
| Forgot to divide | 3x + 5 = 20 → x = 15 | linear equations |
| Wrong inverse operation | 3x + 5 = 20 → x = 25/3 (used only when it is a whole number); multiplied instead of dividing, 3x = 15 → x = 45 (D45) | linear equations |
| Stopped after the first step (D54) | change from £10 for 3 × £1.45 → £4.35 (the cost); 4 packs of 6, gives 5 away → 24; 3:15 pm + 1 hour 50 minutes → 4:15 pm (only the whole hours added); 1:30 pm to 3:10 pm → 30 minutes (only counted on to the next hour) | word problems |
| Price of one item (D56) | change from £10 for 3 × £1.45 → £10 − £1.45 = £8.55; 3 at 50p and 3 at 40p → 90p | word problems (money) |
| Hour or 5 minutes out (D56) | 5:05 pm → 6:05 pm or 4:05 pm; 5:00 pm or 5:10 pm; 1 hour 40 minutes → 40 minutes or 2 hours 40 minutes | word problems (time) |
| Conversion slip (D54) | 2 l − 3 × 350 ml → 2 × 100 − 1,050 (1 l = 100 ml); 1 m + 4 × 20 cm → 1 + 80 (not converted) | word problems (measures) |
| x terms added (D38) | 5x + 3 = 2x + 15 → 7x = 12 (used only when it is a whole number) | linear equations (hard) |
| Sign error | x = 5 → x = −5, **only** when `allowNegatives` (D9) | linear equations; arithmetic with a negative number or answer |
| Pounds/pence confusion | £12.50 → £1,250; £12 → 12p ("12.5p" has no exact value in minor units, so the pence reading is used only for whole pounds) | money |
| Forgot to carry pence | £3.75 + £1.50 → £4.25 | money |
| 100-minute hour | 1:45 to 2:10 subtracted as decimals (2.10 − 1.45 = 0.65) → 65 minutes (correct: 25 minutes); 1:45 to 3:10 → 1.65 → 1 hour 65 minutes = 125 minutes. Only when the minutes need an exchange. | duration |
| Forgot to change the hour | 10:50 am + 30 minutes → 10:20 am (correct: 11:20 am); whole hours are still added, so + 90 minutes → 11:20 am | clock time |
| am/pm error | 3:45 pm → 3:45 am | clock time |
| Digits lined up on the right (D76) | 4.5 + 2.37 → 2.82 | decimals (+ and − with different numbers of places) |
| Forgot to carry or exchange across the point (D76) | 3.4 + 2.7 → 5.1; 4.2 − 2.7 → 2.5 | decimals |
| Digits moved the wrong number of places (D76) | 0.457 × 10 = 4.57 → 0.0457 (wrong way), 0.457 (one place too few, here not at all), 45.7 (one too far); 47.25 ÷ 10 = 4.725 → 472.5 (wrong way); whole-number results are skipped | decimals (× and ÷ by 10, 100, 1,000) |
| Point in the wrong place (D76) | 0.3 × 0.4 → 1.2 or 0.012; 7.2 ÷ 4 → 0.18 | decimals (× and ÷) |
| Parts multiplied separately (D76) | 3.4 × 6 → 18.24 (3 × 6 = 18 and 4 × 6 = 24 written side by side) | decimals (1-place decimal × whole number) |
| Counted the wrong way (D77) | −3 + 5 → −8; 4 − (−6) → −2 (subtracting a negative treated as subtracting) | negative numbers (+ and −) |
| Zero counted twice or skipped (D77) | −3 + 5 → 1 or 3 (one of them, chosen at random: the answer is halfway between), only when the count crosses zero | negative numbers (+ and −) |
| Wrong sign rule (D77) | −6 × −4 → −24; −24 ÷ (−3) → −8 | negative numbers (× and ÷) |
| Added instead (D77) | −6 × 4 → −2 | negative numbers (×) |
| Ratio the wrong way round (D79) | simplify 12:18 → 3:2; 3 red for every 2 blue, 12 red → 18 blue | ratio |
| Only partly simplified (D79) | 12:18 → 6:9 or 4:6 (each proper factor of the HCF), then not simplified at all | ratio (simplify) |
| Added instead of scaling (D79) | 3 red for every 2 blue, 12 red → 2 + (12 − 3) = 11 blue | ratio (for every) |
| Divided by one part instead of the total (D79) | £40 in 3:5, the smaller share → £40 ÷ 5 × 3 = £24 (only when whole pence) | ratio (sharing) |
| Another person's share (D79) | £40 in 3:5, the larger share → £15 | ratio (sharing) |
| Shared equally (D79) | £40 in 3:5 → £20 (only when whole pence) | ratio (sharing) |
| Part over part (D79) | 3:5 as a fraction → 3/5 (left out when it would be 1 or more) | ratio (to a fraction) |
| Area and perimeter swapped (D81) | 7 cm by 4 cm, the area → 22; the perimeter → 28 | area and perimeter |
| Perimeter as two sides (D81) | 7 cm by 4 cm → 7 + 4 = 11 | area and perimeter |
| Not halved (D81) | a triangle with base 6 and height 4 → 24; a trapezium → (a + b) × h; a missing side from a perimeter of 20 and width 4 → 20 − 4 = 16 | area and perimeter |
| Cut-out added, or its sides taken away (D81) | 10 by 8 with a 4 by 3 corner cut out: area → 80 + 12 = 92; perimeter → 36 − 4 − 3 = 29 | area and perimeter (L-shapes) |
| Slanted side for the height (D81) | a parallelogram with base 8, slanted side 6 and height 5 → 48 | area and perimeter |
| Wrong angle total (D83) | on a straight line with 70° → 290° (used 360°); around a point → 180° − the known angles; a right angle split → 180° or 360° − the known angle | angles |
| Only some known angles taken away (D83) | a triangle with 50° and 70° → 130° or 110° | angles |
| Isosceles mix-up (D83) | the angle between the equal sides 40°: not halved → 140°; taken as one of the equal pair → 40° or 100° | angles |
| Equal and supplementary swapped (D83) | alternate angle of 65° → 115°; co-interior → 65°; vertically opposite and next-to swapped | angles |
| Exterior for interior (D83) | each interior angle of a regular hexagon → 60°; the sum for a pentagon → 5 × 180° = 900°, 4 × 180° = 720° or one angle, 108° | angles |
| Radius and diameter mixed up (D87) | the diameter of a circle with radius 6 → 3; circumference with radius 3 → π × 3 = 9.4; area with diameter 10 → π × 10² = 314.2; given the circumference 50, the radius for the diameter → 8.0 | circles |
| Wrong circle formula (D87) | the circumference with diameter 10 → π × 5² = 78.5; the area with radius 5 → 2 × π × 5 = 31.4, or (π × 5)² = 246.7; the diameter from the circumference 50 → 50 × π = 157.1 | circles |
| Rounding and π (D87) | 31.415… cut off → 31.4 when it should round up, 18.849… → 18.8; rounded to a whole number → 31.0; π taken as 3 → 30.0 | circles |
| Semicircle (D87) | the area not halved → 78.5 for 39.3; the perimeter without the straight edge → 15.7, or with the whole circumference → 41.4 | circles |
| Averages mixed up (D88) | the mean, median, mode or range given for another one | statistics |
| Not in order (D88) | the median of 7, 3, 9, 4, 8 → 9, the middle number as written | statistics |
| One of the two middle numbers (D88) | the median of 3, 5, 8, 10 → 5.0 or 8.0 | statistics |
| Largest number for the range (D88) | the range of 7, 3, 11, 4, 8 → 11, or 1 (first and last as written) | statistics |
| How many times for the mode (D88) | the mode of 3, 9, 4, 3, 6 → 2 | statistics |
| Mean not divided correctly (D88) | 2, 10, 6, 5, 7 → 30 (not divided), 30 ÷ 4 or 30 ÷ 6 | statistics |
| Missing number (D88) | mean 8 of 5 numbers, four add up to 32 → 8 (the mean), 40 (the total) or 32 | statistics |
| Frequencies ignored (D88) | 3 pupils scored 5, 4 scored 6 and 1 scored 9 → (5 + 6 + 9) ÷ 3 | statistics |
| Multiplied by the power (D90) | 7² → 14; 2⁵ → 10 | powers and roots |
| One multiplication too many or too few (D90) | 2⁵ → 64 or 16 | powers and roots |
| Base and power swapped (D90) | 2⁵ → 5² = 25 | powers and roots |
| Halved for a square root, ÷ 3 for a cube root (D90) | √64 → 32; ∛27 → 9 | powers and roots |
| Square and cube roots mixed up (D90) | ∛64 → 8; √64 → 4 | powers and roots |
| Wrong index law (D90) | 2³ × 2⁴ → power 12; 2⁸ ÷ 2² → power 4; (2³)⁴ → power 7 | powers and roots |
| Power of 0 (D90) | 5⁰ → 0 or 5 | powers and roots |
| Multiplied before the power (D90) | 3 × 2³ → 6³ = 216; or worked left to right, 3 + √16 × 2² → 7 × 4 = 28 | powers and roots |
| HCF and LCM mixed up (D92) | 12 and 18: 6 ↔ 36 | factors and primes |
| Common factor not the highest, or common multiple not the lowest (D92) | HCF of 12 and 18 → 3; LCM of 4 and 6 → 24 | factors and primes |
| Factor or multiple of only one number (D92) | HCF of 12 and 18 → 9; LCM of 4 and 6 → 8 | factors and primes |
| Numbers multiplied for the LCM (D92) | 4 and 6 → 24 | factors and primes |
| Odd number taken as prime, or a prime skipped (D92) | after 13 → 15 or 19 | factors and primes |
| 1 and the number left out, or only pairs counted (D92) | factors of 24 → 6 or 4 | factors and primes |
| Wrong powers for HCF or LCM (D92) | 2³ × 3 and 2² × 3²: HCF → 72; or the powers added or ignored | factors and primes |
| Only two of three numbers used (D92) | LCM of 3, 5 and 12 → 15 | factors and primes |
| Divisor subtracted instead of divided by (D94) | 96, 48, 24, 12 → 10 | sequences |
| Added when the sequence multiplies (D94) | 3, 6, 12, 24 → 36 | sequences |
| First number as the constant, or the parts swapped (D94) | 5, 8, 11, 14 → 3n + 5, 2n + 3 or n + 3 | sequences |
| One step too many, or the first number left out (D94) | 20th term of 5, 8, 11, 14 → 65 or 60 | sequences |
| 3n read as 3 + n, or as digits (D94) | 3n + 2, 10th term → 15 or 312 | sequences |
| Constant added instead of subtracted, or not divided (D94) | 8n + 7 = 231 → 29 or 224 | sequences |
| Only the first part of a bracket multiplied (D97) | 3(2x + 5) → 6x + 5 | expanding brackets |
| Sign mistake with a minus outside (D97) | −2(x − 4) → −2x − 8 | expanding brackets |
| Middle part missing (D97) | (x + 3)² → x² + 9 | expanding brackets |
| Second part not divided, or not factorised fully (D99) | 12x + 18 → 6(2x + 18) or 2(6x + 9) | factorising |
| Signs wrong, or numbers that multiply but do not add (D99) | x² + 5x + 6 → (x − 2)(x − 3) or (x + 1)(x + 6) | factorising |
| Negative root or x = 0 forgotten (D101) | x² = 49 → x = 7; x² − 4x = 0 → x = 4 | quadratic equations |
| Numbers in the brackets taken as the solutions (D101) | (x − 2)(x + 5) = 0 → x = −2 or x = 5 | quadratic equations |
| b instead of −b in the formula, or not all divided by 2a (D101) | x² + 3x − 5 = 0 → x = −1.19 or x = 4.19 | quadratic equations |

**Rules (enforced by the engine, not the strategies):**
- A candidate is dropped if it has a different runtime type from the answer.
- A candidate is dropped if `answer.matches(candidate.display)` is true. This one rule covers equal values, equivalent fractions and the `requireSimplest` exception.
- A candidate is dropped if it duplicates an earlier candidate's `display`.
- A candidate is dropped if it is negative and `allowNegatives` is false (unless the generator's `alwaysUsesNegatives` is true, D78), or the generator's `negativeAnswersPossible(question)` is false (D33).
- A candidate is dropped if it is zero and the generator's `zeroAnswersPossible(question)` is false (D33).
- For answers with an order (integers, decimals, fractions, money, durations), the number of wrong answers below the answer is drawn first, evenly from 0 to `distractorCount`, so the answer's place among the sorted choices gives nothing away (D86). Each side takes its earliest acceptable candidates, then nearby values; a side that cannot be filled gives up the place (at once when the generator's `suppliesNearbyValues` is true).
- Candidates are tried in strategy order, then in order of the forked RNG. If fewer than `distractorCount` remain, the rest are filled with **plausible nearby values** of the same type: integers ±1…±10, nearby fractions with the same denominator, ±1p/±10p/±£1, ±5/±10/±60 minutes.
- A candidate is dropped if the answer would be exactly halfway between it and an earlier distractor (for numeric answers: integers, decimals, money, durations, clock times, fractions; and ratios that differ from the answer in one part, D80). Values are compared, not displays, so `4/8` and `1/2` (or `8.5` and `8.50`) count as the same. Otherwise choices such as 84, 85, 86 would give the answer away as the middle value.
- The result has exactly `distractorCount` items.

**Strategy order per topic (M5).** On each side of the answer the earliest valid candidates are used (D86), so the most instructive mistakes come first:

| Topic | Order |
|---|---|
| Addition | forgot to carry, wrong operation, digit swap, place-value error, off by one; with a negative number: sign error, added the sizes, then digit swap… |
| Subtraction | (negative answer: sign error), forgot to exchange, wrong operation, a ten taken away twice when exchanging (D86), digit swap, place-value error, off by one |
| Multiplication | (negative: sign error), times-table neighbours (one row fewer, one more), wrong operation, digit swap, place-value error, the other neighbours, off by one |
| Division, exact | dropped zero, remainder not carried in short division (D86), wrong operation, digit swap, place-value error, off by one |
| Division, remainder | remainder errors |
| Times tables | neighbours, wrong operation, digit swap, the other neighbours, off by one; missing factor: product, subtracted, off by one, known factor, product + known factor |
| Fractions (M6a, D32) | simplify: partially simplified; "what fraction?": part over the rest; + and −: added (or subtracted) denominators, whole parts kept separate for mixed numbers; numerators not converted; denominators multiplied without scaling; whole parts dropped; wrong operation; ×: numerators only (as-is, with each denominator); ÷: not inverted; then for all: upside down, simplified on the top only or the bottom only, sign error for a negative answer. Wrong values are simplified except the forms that are the mistake itself |
| Percentages (M6a) | of an amount: the percentage as a number, amount + percentage, stopped at 10% or 1% of the amount (D86), place-value error, digit swap, off by one; change: wrong base (÷ new amount), the change as a percentage, digit swap, off by one; reverse: wrong base (the change taken from the new amount), divided by p instead of 100 ± p (D34), then digit swap, place-value error, off by one, or pounds and pence confusion for prices |
| Order of operations (M6b) | left to right, brackets ignored, power as multiplication, multiplication before division and addition before subtraction (the letters of PEMDAS taken in order, D86), stopped one step early (the value just before the last operation, D86), sign error, digit swap, place-value error, off by one |
| Decimals (D76) | (negative answer: sign error); + and −: digits lined up on the right, no carry or exchange, the other operation, the point one place out; × and ÷ by 10, 100, 1,000: wrong way, one place too few or too far, two places out, not at all, three places out; × whole number or decimal: parts multiplied separately, the point one place out either way, added instead, the point two places out; ÷ whole number: the point one place out either way, subtracted instead, the point two places out; then off by one in the last place; last, nearby values in the last place, so the engine never fills in a value such as 7.0. Candidates that end in 0 or are whole are dropped by the generator |
| Negative numbers (D77) | + and −: sign error, counted the wrong way, zero counted twice or skipped (one, at random; only when crossing zero, otherwise off by one), both the wrong way and the wrong sign; ×: sign error, added instead, the two times-table neighbours, off by one; ÷: sign error, the next table fact with the right and the wrong sign, subtracted instead |
| Ratio (D79) | simplify: the wrong way round, partly simplified (largest proper factor of the HCF first), not simplified; for every: added instead of scaling, the wrong way round, stopped at the scale factor; share: divided by one part instead of the total, the other shares, shared equally, stopped at one part; from one share, the total: the other share, multiplied instead of divided, added the number of parts as pounds, one part; from one share, the other share: the known share, added the difference in parts as pounds, the wrong way round, one part; from a difference: the other share, the difference, the difference taken as one part, one part; then nearby whole-pound amounts (±£1, ±£2, ±£5). To a fraction: part over part (only when less than 1), the other fraction, then other numbers of parts out of the total, nearest first, then the part out of a total 1–6 too big; every choice is between 0 and 1 |
| Area and perimeter (D81) | first the most instructive mistake, then the others in a seeded order so that the answer's place among the sorted choices does not give it away. Rectangle or square: the perimeter for the area or the area for the perimeter; then two sides added, double the area, the length or width squared (areas), three sides, four lengths or four widths (perimeters). Missing side from a perimeter: not halved; then stopped at half, both widths taken away without halving, divided by 4, the width taken away twice after halving, divided by the width. From an area: the width taken away; then the area halved, multiplied by the width, worked as a perimeter, halved as if a triangle, the width taken away again. Triangle: not halved; then base + height, doubled, halved twice. Trapezium: not halved; then the longer side × the height, the parallel sides multiplied (½ × a × b × h, when whole), all three added, the parallel sides taken away (the shorter side × the height is left out: the answer is always halfway between it and the longer side × the height). Parallelogram: the slanted side for the height; then halved, the perimeter, two sides added, slant × height. L-shape area: the cut-out added; then the whole rectangle, only one of the two rectangles the L splits into, the perimeter. L-shape perimeter: the cut-out's sides taken away; then the area, the cut-out's perimeter added or taken away. Every choice has the unit asked for |
| Angles (D83) | angle mistakes mostly land above the answer, so the pipeline's even place (D86) usually takes nearby angles below it: after the mistakes (the most instructive first, the rest in a seeded order) come nearby angles a multiple of 10° away (180° for interior angle sums), so they keep the answer's last digit, odd multiples on one side and even on the other so that none mirror each other, alternating below and above, positive and below the largest the answer could be (90° for a part of a right angle or a base angle of an isosceles triangle, 180° at a line, in a triangle or of a polygon, 360° around a point or in a quadrilateral); then every step and half step either side as a last resort. `suppliesNearbyValues` is true, so the engine's ±1° values are never used. This never reads `distractorCount`. Missing angle on a line: 360° for the total; then 90° for the total, only one of two known angles taken away. Around a point: 180° for the total; then only one known angle taken away. Right angle: 180°; then 360°. Triangle: 360°; then only one known angle taken away, 90°. Quadrilateral: only two of the three known angles taken away (180° for the total is left out: it is almost always negative). Isosceles, the angle between the equal sides given: not halved; then the given angle, 180° − 2 × it, half of 360° − it. The equal angles given: only one taken away; then the given angle, half of 180° − it, 360° − 2 × it. Crossing and parallel lines: a ↔ 180° − a; then 360° − a, and 360° − 2a for an equal angle. Regular polygons: the exterior for the interior angle and the other way round; then the interior angle sum, 360° − the exterior angle. Sums: n × 180°; then (n − 1) × 180°, one interior angle of the regular polygon (when whole), 360°, (n − 2) × 360° |
| Circles (D87) | the most instructive mistake first, then the rest in a fixed order (the pipeline spreads the answer's place, D86). Radius and diameter: halved for doubled or doubled for halved; then the given length. Circumference: the radius used as the diameter or the diameter as the radius; then the area formula, cut off, rounded to a whole number, π as 3. Area: the diameter used as the radius, or the radius halved as if a diameter; then 2πr, (πr)², cut off, whole number, π as 3. From the circumference: the radius for the diameter or the other way round; then × π instead of ÷, cut off, whole number, π as 3. Semicircle area: not halved; then the diameter used as the radius (halved), cut off, whole number, π as 3. Semicircle perimeter: the straight edge left out; then the whole circumference + the diameter, the whole circumference, cut off, whole number, π as 3 |
| Statistics (D88) | the most instructive mistake first, then the rest in a seeded order (all of them for the mean). Mode: the nearest listed number above, how many times it appears, the nearest listed number below (so the answer is not the only choice in the list when there are three or more wrong choices); then the median, mean, range, largest number. Range: the largest number; then the first and last as written subtracted, median, mean, mode. Median: (even count) the two middle numbers, the middle as written; then the mean, mode, range. Mean: ÷ one too many, ÷ one too few, not divided, median, mode, range. Missing number: the mean; then the total, the known numbers' total, their mean. New mean: the old mean, halfway between it and the new number, one closer to the old mean than the answer (so that, with three or more wrong choices, one is always between the two, where the new mean must be); then ÷ the old count, not divided. Frequencies: the mean of the scores alone; then ÷ one too many or too few, ÷ 3, not divided, the score most pupils got. For a whole answer, mistakes are rounded to whole numbers, and the mode and the median of 5 then offer the other numbers in the list. For an answer ending in .5, mistakes have 1 decimal place and only the first whole one is kept (none when there is a single wrong choice), so that the answer is never the only choice that is not whole. `suppliesNearbyValues` is true: nearby values are a whole number away, so they end in .5 when the answer does |
| Powers and roots (D90) | the most instructive mistake first, then the rest in a seeded order; values above 12 × the answer + 40 are left out as unbelievable. Powers: base × exponent; then one multiplication too many or too few, swapped, one base more or fewer added, the next base up or down. Powers of 0: 0 (always offered; no other question offers it), then the base; of 1: 1, then the base + 1. Roots: halved or ÷ 3 (when whole), the other root (when whole); then doubled or tripled, 1 or 2 out, and for a cube root the number ÷ the answer. Sums: both numbers wrong (power as multiplication, root halved); then one wrong, two squares or cubes combined first, the other operation. Index laws: the wrong operation on the powers; then the other wrong ones, 1 out. Missing power: the number ÷ the base; then 1 out, the base, the square root. Order of operations: multiplied before the power or left to right; then power as multiplication, root halved, both |
| Factors and primes (D92) | the most instructive mistakes first, whatever their size, then the rest in a seeded order; of the rest, values above 12 × the answer + 40 are left out as unbelievable. HCF: the LCM, the next highest common factor; then the smaller common factors, factors of only one number up to 4 × the answer, the HCF of two of three numbers. LCM: the numbers multiplied, the HCF; then twice the answer, multiples of only one number (the answer ± each number), the LCM of two of three. Next prime: the odd numbers passed over, the prime after the answer; then the prime before it, later odd numbers that are not prime. Number of factors: 2 fewer, only the pairs; then 1 fewer, 1 or 2 more. Prime factors: the higher powers for the lower or the other way round; then the powers added, one of the numbers, the powers ignored, a prime in only one number used or missed. Missing power: what is left after dividing; then that ÷ the base, the other power, the two added, 1 out |
| Sequences (D94) | the first mistake, then the rest in a seeded order. Numbers the sequence shows are left out. Next: one step too many; then the step, 1 out. Missing: 1 more; then the step, 1 less. Multiplying: the last difference added again; then the multiplier, or it added, once too often, multiplied by 1 more or less. Dividing: the divisor subtracted; then the divisor, once too often, divided by 1 more or less, 1 out. Term from a rule: 3 + n; then the digits side by side, the constant left out, subtracted or bracketed, one term out. nth term: the first number as the constant; then the parts swapped, `n` + the step, no constant, its sign or the direction wrong, one term out. 20th term: one step too many, step × position; then one too few, the first number not added, first × position. Which term: the constant added, not divided; then the constant ignored, one term out. Last, values 1 to 20 out |

Easy questions have fewer applicable mistakes (4 − 1 has no exchange and no digits to swap), so they rely more on nearby values. Since D86 spreads the answer's place, a side with no applicable mistake takes nearby values, so the share of wrong answers that come from strategies is lower than before 0.6.0. The tested minimums (`strategy_integration_test.dart`) are set just below the measured share per topic and level: multiplication keeps 90%, other topics range from about 20% (easy fractions) to 75%. Money and time strategies are implemented and tested in M5 and wired into the word-problem generator in M6.

---

## 10. Localisation readiness

All user-facing text goes through `MathsStrings`: prompts, step explanations, word-problem templates and their plurals, answer display words (hour/minutes, am/pm), the currency symbol and number formatting (thousands separators). `EnglishMathsStrings` (UK) is the default.

```dart
MathsGenerator(config: ..., strings: const EnglishMathsStrings());
```

Generators must not contain literal user-facing English. The test suite checks this by running every generator with a `PseudoMathsStrings` that wraps every string in `⟦…⟧` and asserting that no unwrapped letters appear in prompts, steps or `describeWith` descriptions (`test/l10n/localisation_guard_test.dart`). It also checks that switching strings never changes ids, answers, metadata or distractors.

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
- `--format markdown` prints a worksheet: a title, numbered questions, choices labelled A–G when requested (D59), and an **Answer key** section at the end (plus steps with `--show-steps`).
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
- **Determinism (`cross-platform` tag):** the same seed gives identical JSON. **Golden file** `test/golden/seed_42.json`, generated by `dart run tool/generate_golden.dart` (D21). The VM compares it line by line; every platform compares the generated digest `test/golden/seed_42_digest.dart`. It covers every topic × difficulty × {negatives off, on} × 5 questions, with `distractorCount: 3` and `includeLatex: true`.
- **PRNG known-answer test (`cross-platform`).**
- **Property-based tests (`cross-platform`):** thousands of reproducible random cases per rule, drawn from `SeededRandom`. Every answer accepts its own display; equivalent forms are accepted; JSON round trips are exact; `Fraction` obeys the laws of arithmetic; PRNG ranges hold; `matches()` never throws on arbitrary input (fuzzing).
- **Isolation:**
  - Order independence: generating fractions then addition gives the same addition questions as generating addition alone.
  - Config independence: `distractorCount` 0 vs 3 and `includeLatex` on vs off give the same prompts, answers and steps.
  - Random access: `fromId(q.id) == q` for every question from `generateMany`.
- **Repeats:** with 1,000 batches of 20 per topic and difficulty, no repeats within a batch. Exhaustion: easy addition with `count: 200` completes, and no key appears more than ⌈200 / pool size⌉ times.
- **Serialisation:** `Question.fromJson(q.toJson()) == q` for every topic and every answer type.
- **`matches()`:** a table-driven test of every accept and reject form in §6.3.
- **Purity guard:** described in §7.4.
- **Options and variants:** custom options produce in-range questions; the default options have an empty variant; `fromId` with a mismatched variant throws `StateError`; invalid options throw `ArgumentError`.
- **Fail-fast:** every invariant in §7.8 has a test that triggers it.
- **Localisation guard:** described in §10.
- **CLI:** through `run()` with sinks: exit code 64 cases, valid markdown with an answer key, JSON that parses back into questions.

### CI (`.github/workflows/ci.yml`)
- Runs on push and on PRs to `develop` and `main`.
- Matrix: Dart `3.4.0` (minimum supported), `stable` and `beta`.
- Steps: `dart pub get`; `dart format --output=none --set-exit-if-changed .` and `dart analyze --fatal-infos` (both on `stable` only, because formatter output varies by SDK); `dart test`; then the `cross-platform` tests on Chrome (dart2js), Chrome (dart2wasm) and Firefox (stable only).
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
- **PRs:** every feature branch is opened as a PR into `develop`. Before merge is requested, the PR gets a code review (`/code-review`) and its findings are fixed or answered in the PR. Any deviation from this spec is agreed with the maintainer before it is built and recorded in §0 (D22). The maintainer merges. The next milestone starts from the updated `develop`.
- **Releases:** a PR from `develop` → `main`, then tag `vX.Y.Z` on `main`, then `dart pub publish`. Before the first publish, the repo is made public.
- **Commits:** Conventional Commits (`feat:`, `fix:`, `docs:`, `test:`, `chore:`, `refactor:`, `ci:`). Output-changing commits are marked `feat!:` / `fix!:` with a `BREAKING CHANGE:` footer.
- **Local guard:** `.githooks/pre-push` blocks direct pushes to `main` and `develop`. Enable it once per clone with `git config core.hooksPath .githooks`. GitHub branch protection should also be turned on once the repo is public (or on a paid plan).

---

## 15. Milestones

Complete each milestone fully, with CI green, on its own feature branch and PR before starting the next one.

0. **M0: Spec revision.** This document, plus `.githooks/pre-push`.
1. **M1: Scaffold.** `pubspec.yaml` (deps per §4, `executables`, topics), folder structure, `analysis_options.yaml` (recommended + `public_member_api_docs`), `dart_test.yaml`, CI workflow, `tool/check_coverage.dart`, README skeleton, `.gitignore` additions (`pubspec.lock` is not committed for packages).
2. **M2: Core model and PRNG.** `Difficulty`, `TopicKey`/`Topic`/`CustomTopic`, all 7 `Answer` types with `matches()` and JSON, `Fraction`, `SolutionStep`, `Question` (JSON, deep equality, `choices`), `GeneratorConfig`, `SeededRandom` with the known-answer test, `MathsStrings` skeleton, purity guard test.
3. **M3: Engine.** `QuestionGenerator` (with `variant` and `verify`), `QuestionContext`, `GeneratorRegistry` (`register`/`replace`), `MathsGenerator` (`generate`, `generateMany`, `generateQuiz`, `generateAt`, `fromId`), seeding and id scheme with variants, repeat removal, bounded generation, the distractor validation and top-up pipeline (strategies come in M5), isolation tests using a fake generator.
4. **M4: Arithmetic generators.** Addition, subtraction, multiplication, division, times tables, each with steps, `describe()`, options, `verify()` and tests.
5. **M5: Distractors.** All §9 strategies for the M4 topics, plus the money and time strategies (ready for M6), wired in and tested.
   **M5.1: Guards** (added after a process review, D21). Golden file and digest, localisation guard and `describeWith`, isolation and repeat tests on the built-in generators, decision log D16–D22.
6. **M6: Advanced generators** (three PRs, D23), each with its distractor strategies:
   - **M6a:** fractions and percentages.
   - **M6b:** order of operations and linear equations.
   - **M6c:** word problems (including money, time and measures).
7. **M7: CLI.** `lib/src/cli/cli.dart` and `bin/mathgen.dart` with text, JSON and markdown output, plus tests.
8. **M8: Polish and release prep.** Full dartdoc, README, CONTRIBUTING, CODE_OF_CONDUCT (Contributor Covenant 2.1), issue and PR templates, CHANGELOG `0.1.0`, `dart pub publish --dry-run` clean. Then a release PR `develop` → `main`.
9. **M9: Worksheets website.** Built outside this repository (D74). Library changes it needs, such as worksheet words in `MathsStrings` (D61), come here as normal PRs.

---

## 16. Acceptance criteria (v0.1.0)

- [ ] All 10 topics work at all 3 difficulties, with and without `allowNegatives`.
- [ ] Every generated answer is verified correct by the tests (1,000+ samples per topic, difficulty and negatives setting).
- [ ] Same seed gives identical output on the VM and in Chrome (golden and known-answer tests pass on both).
- [ ] Isolation tests pass (order, config, `fromId`).
- [ ] Generator options work, and variant mismatches are rejected by `fromId`.
- [ ] Every fail-fast invariant is covered by a test; `verify()` passes for every sampled question.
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
- More topics (decimals arrived in 0.3.0, D76; negative numbers and ratio in 0.4.0, D77 and D79; area and perimeter and angles in 0.5.0, D81 and D83; circles in 0.7.0, D87; statistics in 0.8.0, D88; powers and roots in 0.9.0, D90; factors and primes in 0.10.0, D92; sequences in 0.11.0, D94; expanding brackets, factorising and quadratic equations in 0.12.0, D97–D101).
- Localisation (Hindi, Telugu, Spanish and more) through `MathsStrings`, including locale-aware `matches()` parsing.
- `QuantityAnswer` with unit conversion.
- Curriculum tagging (for example UK National Curriculum year groups) in question metadata.
- CLI flags for generator options (times tables, currency, word-problem contexts) (D63).
- A Java/Kotlin port for JVM back ends, sharing the PRNG known-answer vectors and golden files.
