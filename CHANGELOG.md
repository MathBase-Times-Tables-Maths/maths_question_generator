# Changelog

All notable changes to this package are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the package uses
[Semantic Versioning](https://semver.org/). Before 1.0.0, any change to the
questions generated for a given seed is breaking and bumps the minor version.

## 0.1.0-dev.1 (unreleased)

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
