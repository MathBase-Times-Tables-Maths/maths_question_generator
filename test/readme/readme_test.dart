@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

import 'readme_sections.dart';

void main() {
  test('README.md is up to date (run dart run tool/update_readme.dart)', () {
    final readme = File('README.md').readAsStringSync();
    final quickStart =
        File('example/readme_quick_start.dart').readAsStringSync();
    expect(readme, withSections(readme, readmeSections(quickStart)));
  });

  test('withSections needs both markers', () {
    expect(() => withSections('no markers', {'topics': 'x'}),
        throwsFormatException);
    expect(
      withSections('a <!-- t:start -->old<!-- t:end --> b', {'t': 'new'}),
      'a <!-- t:start -->\nnew\n<!-- t:end --> b',
    );
  });
}
