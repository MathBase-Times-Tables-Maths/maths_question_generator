import 'dart:io';

import 'package:maths_question_generator/src/cli/cli.dart';

/// The `mathgen` command (spec §11): the `dart:io` glue around [run].
///
/// It sets [exitCode] rather than calling `exit`, so stdout is flushed
/// before the process ends.
void main(List<String> arguments) {
  exitCode = run(arguments, stdout, stderr);
}
