// Regenerates the generated sections of README.md: the topics table (from
// each generator's describe()) and the quick start (from
// example/readme_quick_start.dart). test/readme checks they are current.
//
//   dart run tool/update_readme.dart
import 'dart:io';

import '../test/readme/readme_sections.dart';

void main() {
  final root = Platform.script.resolve('../');
  final readme = File.fromUri(root.resolve('README.md'));
  final quickStart =
      File.fromUri(root.resolve('example/readme_quick_start.dart'))
          .readAsStringSync();
  readme.writeAsStringSync(
      withSections(readme.readAsStringSync(), readmeSections(quickStart)));
  stdout.writeln('Updated README.md');
}
