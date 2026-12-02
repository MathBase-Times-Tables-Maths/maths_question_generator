import 'dart:io';

/// Fails (exit code 1) when line coverage in an lcov file is below a minimum.
///
/// Usage: `dart run tool/check_coverage.dart [--min 90] [--lcov coverage/lcov.info]`
///
/// Only files under `lib/` count; `bin/` is excluded (spec §12). A report with
/// no coverable lines passes, so early milestones do not fail spuriously.
void main(List<String> args) {
  var min = 90.0;
  var path = 'coverage/lcov.info';
  for (var i = 0; i < args.length; i++) {
    final value = i + 1 < args.length ? args[i + 1] : null;
    switch (args[i]) {
      case '--min' when value != null && double.tryParse(value) != null:
        min = double.parse(value);
        i++;
      case '--lcov' when value != null:
        path = value;
        i++;
      default:
        stderr.writeln('Usage: dart run tool/check_coverage.dart '
            '[--min <percent>] [--lcov <file>]');
        exit(64);
    }
  }

  final file = File(path);
  if (!file.existsSync()) {
    stderr.writeln('Coverage file not found: $path');
    exit(66);
  }

  var found = 0;
  var hit = 0;
  var include = false;
  final perFile = <String, (int, int)>{};
  String? current;
  for (final line in file.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      current = line.substring(3).replaceAll(r'\', '/');
      include = current.contains('/lib/') || current.startsWith('lib/');
    } else if (include && line.startsWith('DA:')) {
      final parts = line.substring(3).split(',');
      found++;
      final covered = int.parse(parts[1]) > 0;
      if (covered) hit++;
      final (f, h) = perFile[current!] ?? (0, 0);
      perFile[current] = (f + 1, h + (covered ? 1 : 0));
    }
  }

  for (final MapEntry(key: name, value: (f, h)) in perFile.entries) {
    stdout.writeln('${(100 * h / f).toStringAsFixed(1).padLeft(6)}%  $name');
  }

  if (found == 0) {
    stdout.writeln('No coverable lines under lib/ yet: passing.');
    return;
  }
  final percent = 100 * hit / found;
  stdout.writeln('Total line coverage: ${percent.toStringAsFixed(2)}% '
      '($hit/$found lines), minimum $min%.');
  if (percent < min) {
    stderr.writeln('Coverage is below the minimum.');
    exit(1);
  }
}
