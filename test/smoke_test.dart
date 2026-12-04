@Tags(['cross-platform'])
library;

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

void main() {
  test('library loads and exposes a semantic version', () {
    expect(
      packageVersion,
      matches(RegExp(r'^\d+\.\d+\.\d+(-[0-9A-Za-z.]+)?$')),
    );
  });
}
