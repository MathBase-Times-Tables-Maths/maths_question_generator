import 'dart:io';

import 'package:maths_question_generator/src/cli/cli.dart';

/// The `mathgen` command (spec §11): the `dart:io` glue around [run].
///
/// It flushes stdout and stderr before calling `exit`, so no output is lost.
Future<void> main(List<String> arguments) async {
  final code = run(arguments, stdout, stderr);
  await Future.wait([stdout.flush(), stderr.flush()]);
  exit(code);
}
