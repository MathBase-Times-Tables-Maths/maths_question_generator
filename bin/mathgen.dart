import 'dart:io';

import 'package:maths_question_generator/maths_question_generator.dart';

/// Placeholder entry point for the `mathgen` CLI.
///
/// The full CLI arrives in milestone M7 (see the spec, §11). Until then it only
/// supports `--version`, and exits with code 64 (usage error) for anything else.
void main(List<String> arguments) {
  if (arguments.length == 1 && arguments.single == '--version') {
    stdout.writeln('mathgen $packageVersion');
    return;
  }
  stderr.writeln('mathgen $packageVersion: the CLI is not implemented yet. '
      'Only --version is supported.');
  exitCode = 64;
}
