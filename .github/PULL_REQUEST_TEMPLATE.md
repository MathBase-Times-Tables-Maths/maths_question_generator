## Summary

<!-- What does this change, and why? Link the issue it closes. -->

## Output change

<!-- Does this change the questions generated for any seed? If so, explain
why, regenerate the golden file (dart run tool/generate_golden.dart) and add
a CHANGELOG entry. Otherwise write "None". -->

## Checklist

- [ ] Branched from `develop`, targeting `develop`
- [ ] `dart format .` and `dart analyze --fatal-infos` are clean
- [ ] `dart test` passes, plus `dart test -p chrome -t cross-platform` for generation changes
- [ ] New public API has dartdoc; new learner-facing text is in `MathsStrings` and the pseudo strings
- [ ] Any agreed change to the spec is recorded in its decision log
- [ ] README regenerated (`dart run tool/update_readme.dart`) if a description or the quick start changed
- [ ] CHANGELOG updated
