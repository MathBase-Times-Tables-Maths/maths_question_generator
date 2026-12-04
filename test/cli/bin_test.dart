@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:test/test.dart';

/// Runs `bin/mathgen.dart` in a new process.
Future<ProcessResult> mathgen(List<String> args) => Process.run(
      Platform.resolvedExecutable,
      ['run', 'bin/mathgen.dart', ...args],
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );

void main() {
  test('bin/mathgen.dart passes on the output and the exit code', () async {
    final version = await mathgen(['--version']);
    expect(
        (version.exitCode, version.stdout), (0, 'mathgen $packageVersion\n'));

    final worksheet = await mathgen(
        ['-t', 'addition', '-n', '2', '-s', '1', '-f', 'markdown']);
    expect(worksheet.exitCode, 0);
    expect(worksheet.stdout, startsWith('# Addition (medium)\n'));
    expect(worksheet.stdout, contains('## Answer key'));

    final bad = await mathgen(['-t', 'algebra']);
    expect(bad.exitCode, 64);
    expect(bad.stderr, startsWith('mathgen: unknown topic "algebra"'));
  }, timeout: const Timeout(Duration(minutes: 2)));
}
