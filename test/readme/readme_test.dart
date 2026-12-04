@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:test/test.dart';

import '../../example/readme_quick_start.dart' as quick_start;
import 'readme_sections.dart';

void main() {
  test('README.md is up to date (run dart run tool/update_readme.dart)', () {
    final readme = File('README.md').readAsStringSync();
    final quickStart =
        File('example/readme_quick_start.dart').readAsStringSync();
    expect(readme, withSections(readme, readmeSections(quickStart)));
  });

  test('the quick start prints what its comments say', () {
    final printed = <String>[];
    runZoned(
      quick_start.main,
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) => printed.add(line),
      ),
    );
    final comments = [
      for (final line
          in File('example/readme_quick_start.dart').readAsLinesSync())
        if (RegExp(r'print\(.*\); // (.*)$').firstMatch(line) case final m?)
          m.group(1)!,
    ];
    expect(comments, hasLength(printed.length));
    for (final (i, comment) in comments.indexed) {
      // A comment ending in "…" shows the start of the line.
      expect(
        printed[i],
        comment.endsWith(' …')
            ? startsWith(comment.substring(0, comment.length - 2))
            : comment,
      );
    }
  });

  test('withSections needs one pair of markers', () {
    expect(() => withSections('no markers', {'topics': 'x'}),
        throwsFormatException);
    expect(
      withSections('a <!-- t:start -->old<!-- t:end --> b', {'t': 'new'}),
      'a <!-- t:start -->\nnew\n<!-- t:end --> b',
    );
    expect(
      withSections(
        'ends with <!-- t:end -->. <!-- t:start -->old<!-- t:end -->',
        {'t': 'new'},
      ),
      'ends with <!-- t:end -->. <!-- t:start -->\nnew\n<!-- t:end -->',
      reason: 'an end marker before the start is ordinary text',
    );
    expect(
      () => withSections(
        '<!-- t:start -->a<!-- t:end --><!-- t:start -->b<!-- t:end -->',
        {'t': 'new'},
      ),
      throwsFormatException,
    );
  });
}
