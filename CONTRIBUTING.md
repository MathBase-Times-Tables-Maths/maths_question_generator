# Contributing

Thank you for helping. This guide covers the setup, the workflow and the
checks every change must pass. The full design, and every decision made so
far, is in [`MATHS_QUESTION_GENERATOR_SPEC.md`](MATHS_QUESTION_GENERATOR_SPEC.md)
(section 0 is the decision log). Please read the parts your change touches
first. If you want to do something the spec does not allow, open an issue to
agree it **before** building it; agreed changes are recorded in section 0.

Everyone taking part follows the [Code of Conduct](CODE_OF_CONDUCT.md).

## Setup

You need the Dart SDK 3.4.0 or later (a Flutter SDK includes one).

```sh
git clone https://github.com/MathBase-Times-Tables-Maths/maths_question_generator.git
cd maths_question_generator
git config core.hooksPath .githooks   # blocks direct pushes to main and develop
dart pub get
```

## Checks

Run these after every change. CI runs them all on the stable SDK (and
Firefox too), and runs the VM tests and the examples on Dart 3.4.0 and beta.
It fails on any problem.

```sh
dart pub get --directory demo   # once, so `dart format .` formats demo/ in its own style
dart format .
dart analyze --fatal-infos
dart test                                            # VM
dart test -p chrome -t cross-platform                # same output in JavaScript
dart test -p chrome -c dart2wasm -t cross-platform   # and in Wasm
dart run coverage:test_with_coverage && dart run tool/check_coverage.dart --min 90
dart pub publish --dry-run
```

## Workflow

- `main` holds releases only. `develop` is where work comes together.
- Branch from `develop` as `feature/<short-name>` and
  open a pull request into `develop`. A maintainer reviews and merges it.
- Releases are a pull request from `develop` into `main`, then a `vX.Y.Z` tag
  and `dart pub publish`.
- Use [Conventional Commits](https://www.conventionalcommits.org/):
  `feat:`, `fix:`, `docs:`, `test:`, `chore:`, `refactor:`, `ci:`. A change to
  the questions generated for a seed is breaking: mark it `feat!:` or `fix!:`
  with a `BREAKING CHANGE:` footer.

## Rules that keep the package dependable

- **Determinism.** The same seed must give the same questions on every
  platform. In generation code, never use `dart:math` `Random`,
  `List.shuffle`, `hashCode` or `DateTime.now`, and never let a `double`
  decide the output. Use `SeededRandom`, integers, `Fraction` and scaled
  integers.
- **The golden file** (`test/golden/seed_42.json`) records the output for
  seed 42. If its test fails, either you found a bug, or the output change is
  intended: then run `dart run tool/generate_golden.dart`, explain the change
  in the pull request and add a CHANGELOG entry. If the quick start's output
  changed too, its test says so: update the comments in
  `example/readme_quick_start.dart` and run `dart run tool/update_readme.dart`.
- **Platforms.** Nothing under `lib/` may import `dart:io`, `dart:html` or
  `dart:ffi`; only `bin/` may. A test checks this.
- **Translation.** Every word a learner sees comes from `MathsStrings`. Add
  new members to `EnglishMathsStrings` and to
  `test/l10n/pseudo_maths_strings.dart`; the localisation guard test fails
  otherwise.
- **Dependencies.** Only `args` and `meta` at run time. Ask before adding any.
- **Docs.** Every public API member has dartdoc (the lint enforces it). Use
  plain, short sentences.
- **README.** The topics table and the quick start are generated. After
  changing a `describe()` text or `example/readme_quick_start.dart`, run
  `dart run tool/update_readme.dart`.

## How to add a new topic

1. Agree the topic in an issue: what each difficulty covers, the answer type,
   the worked steps and the mistakes the wrong answers come from.
2. Add a value to `Topic` in `lib/src/core/topic.dart`. Its id is permanent.
3. Write the generator in `lib/src/generators/`, extending
   `QuestionGenerator`:
   - `generate()`, using only `ctx.rng` for randomness and `ctx.strings` for
     text, with one `SolutionStep` per step a child would write;
   - `describe()` and `describeWith()`;
   - `verify()`, which recomputes the answer independently;
   - `distractorCandidates()` built from the mistakes in spec §9, plus
     `dedupeKey()` and, where needed, `negativeAnswersPossible` and
     `zeroAnswersPossible`;
   - options, if any, with a `variant` that encodes them.
4. Register it in `builtInGenerators()` and export it from
   `lib/maths_question_generator.dart`.
5. Add the prompt, step and description text to `MathsStrings`,
   `EnglishMathsStrings`, `PseudoMathsStrings` and `topicName()`.
6. Write tests: answers and `verify()` over many seeds at every difficulty,
   with and without `allowNegatives`; the worked steps; options; the share of
   wrong answers that come from mistakes (`strategy_integration_test`).
7. Regenerate the golden file and the README (`dart run
   tool/generate_golden.dart`, `dart run tool/update_readme.dart`), update
   the CHANGELOG, and open the pull request.

## Reporting bugs and asking for features

Use the issue templates. For a wrong or confusing question, the question's
`id` (for example `v1:42:fractions:hard:3`) is enough for us to rebuild it
exactly.
