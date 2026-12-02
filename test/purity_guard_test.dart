@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

/// Guards the determinism and platform rules of spec §4 and §7.4 by scanning
/// the source under `lib/`. A line can opt out of a rule with the comment
/// `// purity-guard: allow` (used once, to pick a seed when none is given).
void main() {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  test('finds the library sources', () {
    expect(files, isNotEmpty);
  });

  /// Rules that apply to every file under lib/.
  final rules = <String, RegExp>{
    'dart:io / dart:html / dart:ffi imports (platform support)':
        RegExp(r'''import\s+['"]dart:(io|html|ffi)['"]'''),
    'dart:math Random (use SeededRandom)': RegExp(r'\bRandom\s*\('),
    'importing Random from dart:math': RegExp(
      r'''import\s+['"]dart:math['"](?![^;]*\bshow\b(?![^;]*\bRandom\b))''',
    ),
    'List.shuffle() without arguments (use SeededRandom.shuffle)':
        RegExp(r'\.shuffle\(\s*\)'),
    'DateTime.now (non-deterministic)': RegExp(r'\bDateTime\.now\b'),
    'Stopwatch (non-deterministic)': RegExp(r'\bStopwatch\b'),
    'parsing doubles (use exact integer parsing)':
        RegExp(r'\b(double|num)\.(try)?[pP]arse\b'),
  };

  /// Directories that produce question content: hash codes must not leak into
  /// them, because String and Object hash codes differ between platforms.
  final generationDirs = ['generators', 'distractors', 'engine'];
  final hashRule = RegExp(r'\.hashCode\b|\bObject\.hash(All|AllUnordered)?\(');

  for (final file in files) {
    final path = file.path.replaceAll(r'\', '/');
    test('purity: $path', () {
      final lines = file.readAsLinesSync();
      final problems = <String>[];
      for (final (i, line) in lines.indexed) {
        if (line.contains('// purity-guard: allow')) continue;
        final code = line.split('//').first;
        for (final MapEntry(key: name, value: pattern) in rules.entries) {
          if (pattern.hasMatch(code)) problems.add('${i + 1}: $name\n  $line');
        }
        final inGeneration =
            generationDirs.any((d) => path.contains('/src/$d/'));
        final definesHashCode = code.contains('get hashCode');
        if (inGeneration && !definesHashCode && hashRule.hasMatch(code)) {
          // QuestionId only hashes for use in maps, never for seeding.
          if (!path.endsWith('engine/question_id.dart')) {
            problems.add('${i + 1}: hash codes in generation code\n  $line');
          }
        }
      }
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }

  test('the guard itself catches violations', () {
    expect(rules.values.elementAt(1).hasMatch('final r = Random(1);'), isTrue);
    expect(rules.values.elementAt(1).hasMatch('SeededRandom(1)'), isFalse);
    expect(rules.values.elementAt(2).hasMatch("import 'dart:math';"), isTrue);
    expect(
      rules.values.elementAt(2).hasMatch("import 'dart:math' show max;"),
      isFalse,
    );
    expect(
      rules.values.elementAt(2).hasMatch("import 'dart:math' show Random;"),
      isTrue,
    );
    expect(rules.values.elementAt(3).hasMatch('list.shuffle();'), isTrue);
    expect(rules.values.elementAt(3).hasMatch('rng.shuffle(list);'), isFalse);
    expect(rules.values.elementAt(6).hasMatch("double.parse('1')"), isTrue);
  });
}
