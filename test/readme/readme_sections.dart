import 'package:maths_question_generator/maths_question_generator.dart';

/// The generated sections of README.md: a name, then its contents.
///
/// Each section sits between `<!-- name:start -->` and `<!-- name:end -->`.
/// Regenerate them with `dart run tool/update_readme.dart`.
Map<String, String> readmeSections(String quickStartSource) => {
      'topics': topicsTable(),
      'quick-start': '```dart\n${quickStartSource.trimRight()}\n```',
    };

/// The topics table, built from each built-in generator's `describe()`.
String topicsTable() {
  final rows = [
    '| Topic | Easy | Medium | Hard |',
    '|---|---|---|---|',
    for (final generator in builtInGenerators())
      '| `${generator.topic.id}` | '
          '${[
        for (final d in Difficulty.values)
          generator.describe(d).replaceAll('|', r'\|'),
      ].join(' | ')} |',
  ];
  return rows.join('\n');
}

/// [readme] with every section replaced by its contents from [sections].
///
/// Throws a [FormatException] if a section's markers are missing.
String withSections(String readme, Map<String, String> sections) {
  var result = readme;
  for (final MapEntry(key: name, value: contents) in sections.entries) {
    final start = '<!-- $name:start -->';
    final end = '<!-- $name:end -->';
    final from = result.indexOf(start);
    final to = from < 0 ? -1 : result.indexOf(end, from + start.length);
    if (to < 0) {
      throw FormatException('README.md has no $start … $end section');
    }
    if (result.contains(start, to)) {
      throw FormatException('README.md has $start more than once');
    }
    result = '${result.substring(0, from + start.length)}\n$contents\n'
        '${result.substring(to)}';
  }
  return result;
}
