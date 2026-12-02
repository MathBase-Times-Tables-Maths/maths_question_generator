# CLAUDE.md

Guidance for Claude Code when working in this repository.

## Project

`maths_question_generator`: a pure-Dart, deterministic maths question generator
(worked steps, mistake-based distractors, JSON, CLI). The full design and every
agreed decision are in `MATHS_QUESTION_GENERATOR_SPEC.md`. Section 0 is the
decision log and Section 15 lists the milestones. Follow the spec; ask before
deviating from it.

## Commands

```sh
dart pub get
dart format .                              # CI checks: dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test                                  # VM
dart test -p chrome -t cross-platform      # determinism on the web
dart test -p chrome -c dart2wasm -t cross-platform   # and with Wasm
dart run coverage:test_with_coverage && dart run tool/check_coverage.dart --min 90
dart pub publish --dry-run
```

Run format, analyze and test after every change, and fix every issue.

## Hard rules

- No dependencies beyond `args` and `meta` (runtime) and `test`, `lints`,
  `coverage` (dev) without asking.
- Nothing under `lib/` imports `dart:io`, `dart:html` or `dart:ffi`. Only `bin/` may.
- Determinism: never use `dart:math` `Random`, `List.shuffle`, `hashCode` or
  `DateTime.now` in generation code, and never let a `double` influence output.
  Use `SeededRandom`, integers, `Fraction` and scaled integers.
- Any change to the questions generated for a given seed is breaking: it needs
  justification in the PR, a regenerated golden file and a CHANGELOG entry.
- Every public API member has dartdoc.
- The minimum SDK is 3.4.0: only use language features available in 3.4.

## Workflow

`feature/*` → `develop` → `main`. One PR per milestone into `develop`; the
maintainer merges. `main` is for releases only. Conventional Commits.
Enable the hook once per clone: `git config core.hooksPath .githooks`.
