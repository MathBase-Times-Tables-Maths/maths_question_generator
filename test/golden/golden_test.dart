@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

import 'golden_builder.dart';
import 'seed_42_digest.dart';

/// Checks on every platform (VM, dart2js, dart2wasm) that seed 42 still
/// produces exactly the golden file. Browsers cannot read files, so this
/// compares a digest; golden_file_test.dart shows the difference on the VM.
///
/// If this fails after an intended change to generated questions, run
/// `dart run tool/generate_golden.dart`, justify the change in the PR and
/// add a CHANGELOG entry. Otherwise the change is a bug.
void main() {
  test('seed 42 matches the golden digest', () {
    final json = buildGoldenJson();
    expect(json.length, goldenLength, reason: 'golden length changed');
    expect(fnv1a32(json), goldenHash, reason: 'golden content changed');
  });
}
