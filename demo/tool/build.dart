// Builds the website into build/web (spec §18):
//
//   dart run tool/build.dart
//
// Compiles web/main.dart to JavaScript (optimised, CSP-safe, no source
// maps) and copies the static files next to it.
import 'dart:io';

/// The files in web/ that are served as they are.
const List<String> staticFiles = ['index.html', 'styles.css', 'favicon.svg'];

Future<void> main() async {
  final root = Directory.fromUri(Platform.script.resolve('../'));
  final out = Directory('${root.path}build/web');
  if (out.existsSync()) out.deleteSync(recursive: true);
  out.createSync(recursive: true);

  final result = await Process.run(Platform.resolvedExecutable, [
    'compile',
    'js',
    '-O2',
    '--csp',
    '--no-source-maps',
    '-o',
    '${out.path}/main.dart.js',
    'web/main.dart',
  ], workingDirectory: root.path);
  stdout.write(result.stdout);
  stderr.write(result.stderr);
  if (result.exitCode != 0) exit(result.exitCode);

  // dart compile js also writes main.dart.js.deps, which is not served.
  for (final extra in out.listSync()) {
    if (extra.path.endsWith('.deps')) extra.deleteSync();
  }
  for (final name in staticFiles) {
    File('${root.path}web/$name').copySync('${out.path}/$name');
  }
  final size = File('${out.path}/main.dart.js').lengthSync();
  stdout.writeln('Built ${out.path}: main.dart.js is ${size ~/ 1024} KB');
}
