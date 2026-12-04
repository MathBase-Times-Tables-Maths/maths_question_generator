/// The `mathgen` command-line tool (spec §11, D57–D63).
///
/// This file uses `package:args` and no `dart:io`, so it can be tested with
/// plain [StringSink]s. The public library never exports it.
library;

import 'dart:convert';

import 'package:args/args.dart';

import '../core/difficulty.dart';
import '../core/generator_config.dart';
import '../core/question.dart';
import '../core/topic.dart';
import '../engine/generator_registry.dart';
import '../engine/maths_generator.dart';
import '../l10n/maths_strings.dart';
import '../version.dart';

/// Exit code for success.
const int exitOk = 0;

/// Exit code for a usage error: an unknown flag or topic, a bad value or an
/// extra argument (`EX_USAGE`).
const int exitUsage = 64;

/// Exit code for any other failure (`EX_SOFTWARE`).
const int exitInternal = 70;

/// The most questions one run may print (D57).
const int maxCount = 1000;

/// The largest seed (D62).
const int maxSeed = 0xFFFFFFFF;

/// Runs `mathgen` with [args], writing the output to [out] and messages to
/// [err], and returns the exit code.
///
/// [registry] and [strings] default to the built-in generators and English;
/// tests pass others.
int run(
  List<String> args,
  StringSink out,
  StringSink err, {
  GeneratorRegistry? registry,
  MathsStrings strings = const EnglishMathsStrings(),
}) {
  final parser = _parser();
  final _Options options;
  try {
    options = _Options.parse(parser.parse(args), registry);
  } on _UsageException catch (e) {
    return _usageError(err, e.message);
  } on FormatException catch (e) {
    // From package:args: an unknown flag or a value it does not allow.
    return _usageError(err, e.message, options: parser.usage);
  }

  try {
    switch (options.command) {
      case _Command.help:
        out.writeln(_help(parser));
      case _Command.version:
        out.writeln('mathgen $packageVersion');
      case _Command.listTopics:
        _listTopics(out, options.registry, strings);
      case _Command.generate:
        _generate(options, out, err, strings);
    }
    return exitOk;
  } on Object catch (e) {
    err.writeln('mathgen: internal error: $e');
    return exitInternal;
  }
}

ArgParser _parser() => ArgParser(usageLineLength: 80)
  ..addMultiOption(
    'topic',
    abbr: 't',
    help: 'A topic id (times_tables) or name (timesTables). '
        'Repeat it for a mixed quiz.',
    valueHelp: 'id',
    splitCommas: false,
  )
  ..addOption(
    'difficulty',
    abbr: 'd',
    allowed: [for (final d in Difficulty.values) d.name],
    defaultsTo: Difficulty.medium.name,
  )
  ..addOption(
    'count',
    abbr: 'n',
    help: 'How many questions in all (1 to $maxCount).',
    defaultsTo: '10',
  )
  ..addOption(
    'seed',
    abbr: 's',
    help: 'Seed for reproducible output (0 to $maxSeed). '
        'Random if not given.',
  )
  ..addOption(
    'choices',
    abbr: 'c',
    help: 'Show multiple choices: the answer and N − 1 wrong answers '
        '(2 to 7).',
    valueHelp: 'N',
  )
  ..addOption(
    'format',
    abbr: 'f',
    allowed: ['text', 'json', 'markdown'],
    defaultsTo: 'text',
    allowedHelp: {
      'text': 'Plain text.',
      'json': '{"seed": ..., "questions": [...]}',
      'markdown': 'A worksheet with an answer key.',
    },
  )
  ..addFlag('show-answers', help: 'Show the answers (text format).')
  ..addFlag('show-steps', help: 'Show the worked steps.')
  ..addFlag('allow-negatives', help: 'Allow negative numbers.')
  ..addFlag(
    'latex',
    help: r'Add LaTeX: $…$ maths in markdown, latex fields in JSON.',
  )
  ..addFlag(
    'unique',
    defaultsTo: true,
    help: 'Avoid repeated questions (--no-unique allows them).',
  )
  ..addFlag(
    'list-topics',
    negatable: false,
    help: 'List the topics with a description of each difficulty.',
  )
  ..addFlag('version', negatable: false, help: 'Print the version.')
  ..addFlag('help', abbr: 'h', negatable: false, help: 'Show this help.');

String _help(ArgParser parser) => '''
mathgen $packageVersion: maths questions with worked steps.

Usage: mathgen --topic <id> [options]
       mathgen --list-topics

${parser.usage}

Examples:
  mathgen --topic fractions --count 5 --show-answers
  mathgen -t addition -t subtraction -d easy -n 20 -c 4 -f markdown''';

/// Prints [message] and a short usage, plus the list of [options] when
/// the flags themselves were wrong, and returns [exitUsage].
int _usageError(StringSink err, String message, {String? options}) {
  err
    ..writeln('mathgen: $message')
    ..writeln()
    ..writeln('Usage: mathgen --topic <id> [options]');
  if (options != null) {
    err
      ..writeln()
      ..writeln(options);
  }
  err.writeln('Run "mathgen --help" for the options.');
  return exitUsage;
}

/// The options that only make sense when generating questions.
const List<String> _generationOptions = [
  'topic',
  'difficulty',
  'count',
  'seed',
  'choices',
  'format',
  'show-answers',
  'show-steps',
  'allow-negatives',
  'latex',
  'unique',
];

/// A usage error found after parsing.
final class _UsageException implements Exception {
  _UsageException(this.message);

  final String message;
}

enum _Command { help, version, listTopics, generate }

enum _Format { text, json, markdown }

/// The checked command-line options.
final class _Options {
  _Options._({
    required this.command,
    required this.registry,
    this.topics = const [],
    this.difficulty = Difficulty.medium,
    this.count = 0,
    this.seed,
    this.choices,
    this.format = _Format.text,
    this.showAnswers = false,
    this.showSteps = false,
    this.allowNegatives = false,
    this.latex = false,
    this.unique = true,
  });

  factory _Options.parse(ArgResults r, GeneratorRegistry? custom) {
    final registry = custom ?? GeneratorRegistry(builtInGenerators());
    if (r['help'] as bool) {
      return _Options._(command: _Command.help, registry: registry);
    }
    if (r.rest.isNotEmpty) {
      throw _UsageException('unexpected argument "${r.rest.first}".');
    }
    for (final (flag, command) in [
      ('version', _Command.version),
      ('list-topics', _Command.listTopics),
    ]) {
      if (!(r[flag] as bool)) continue;
      final other = [
        if (flag == 'version' && r['list-topics'] as bool) 'list-topics',
        ..._generationOptions.where(r.wasParsed),
      ];
      if (other.isNotEmpty) {
        throw _UsageException(
            '--$flag cannot be combined with --${other.first}.');
      }
      return _Options._(command: command, registry: registry);
    }

    final names = r['topic'] as List<String>;
    if (names.isEmpty) {
      throw _UsageException('--topic is required. Topics: '
          '${_topicList(registry)}.');
    }
    final topics = <TopicKey>[];
    for (final name in names) {
      final topic = _topic(name, registry);
      if (!topics.any((t) => t.id == topic.id)) topics.add(topic);
    }
    final count = _int(r['count'] as String, 'count', 1, maxCount);
    if (count < topics.length) {
      throw _UsageException('--count must be at least the number of topics '
          '(${topics.length}), so that every topic gets a question.');
    }

    final choicesText = r['choices'] as String?;
    return _Options._(
      command: _Command.generate,
      registry: registry,
      topics: topics,
      difficulty: Difficulty.values.byName(r['difficulty'] as String),
      count: count,
      seed: switch (r['seed'] as String?) {
        null => null,
        final text => _int(text, 'seed', 0, maxSeed),
      },
      choices: choicesText == null ? null : _int(choicesText, 'choices', 2, 7),
      format: _Format.values.byName(r['format'] as String),
      showAnswers: r['show-answers'] as bool,
      showSteps: r['show-steps'] as bool,
      allowNegatives: r['allow-negatives'] as bool,
      latex: r['latex'] as bool,
      unique: r['unique'] as bool,
    );
  }

  final _Command command;
  final GeneratorRegistry registry;
  final List<TopicKey> topics;
  final Difficulty difficulty;
  final int count;
  final int? seed;
  final int? choices;
  final _Format format;
  final bool showAnswers;
  final bool showSteps;
  final bool allowNegatives;
  final bool latex;
  final bool unique;

  static String _topicList(GeneratorRegistry registry) =>
      [for (final g in registry.generators) g.topic.id].join(', ');

  /// The topic with the id or enum name [name].
  static TopicKey _topic(String name, GeneratorRegistry registry) {
    for (final generator in registry.generators) {
      final topic = generator.topic;
      if (topic.id == name || (topic is Topic && topic.name == name)) {
        return topic;
      }
    }
    throw _UsageException('unknown topic "$name". Topics: '
        '${_topicList(registry)}.');
  }

  static final RegExp _digits = RegExp(r'^[0-9]{1,10}$');

  /// [text] as a whole number from [min] to [max]: digits only, so `0x10`,
  /// `+5` and ` 5` are usage errors.
  static int _int(String text, String name, int min, int max) {
    final value = _digits.hasMatch(text) ? int.parse(text) : null;
    if (value == null || value < min || value > max) {
      throw _UsageException(
          '--$name must be a whole number from $min to $max, not "$text".');
    }
    return value;
  }
}

void _listTopics(
  StringSink out,
  GeneratorRegistry registry,
  MathsStrings strings,
) {
  for (final (i, generator) in registry.generators.indexed) {
    if (i > 0) out.writeln();
    out.writeln(generator.topic.id);
    for (final difficulty in Difficulty.values) {
      out.writeln('  ${difficulty.name}: '
          '${generator.describeWith(difficulty, strings)}');
    }
  }
}

void _generate(
  _Options options,
  StringSink out,
  StringSink err,
  MathsStrings strings,
) {
  final generator = MathsGenerator(
    config: GeneratorConfig(
      seed: options.seed,
      distractorCount: (options.choices ?? 1) - 1,
      allowNegatives: options.allowNegatives,
      includeLatex: options.latex,
    ),
    strings: strings,
    registry: options.registry,
  );
  // Printed first, so that a failure can be reproduced too.
  if (options.seed == null && options.format != _Format.json) {
    err.writeln('Seed: ${generator.seed}');
  }
  final questions = _questions(generator, options);
  switch (options.format) {
    case _Format.json:
      out.writeln(const JsonEncoder.withIndent('  ').convert({
        'seed': generator.seed,
        'questions': [for (final q in questions) q.toJson()],
      }));
    case _Format.text:
      _writeText(out, questions, options, strings);
    case _Format.markdown:
      _writeMarkdown(out, questions, options, strings);
  }
}

/// The questions for [options] (D58).
List<Question> _questions(MathsGenerator generator, _Options options) {
  final topics = options.topics;
  if (topics.length == 1) {
    return generator.generateMany(
      topics.single,
      options.difficulty,
      count: options.count,
      unique: options.unique,
    );
  }
  final each = options.count ~/ topics.length;
  final extra = options.count % topics.length;
  return generator.generateQuiz(
    {
      for (final (i, topic) in topics.indexed)
        topic: each + (i < extra ? 1 : 0),
    },
    difficulty: options.difficulty,
    unique: options.unique,
  );
}

/// The answer with its choice label when there are choices, such as
/// `B) 85`.
String _labelledAnswer(Question q, _Options options, MathsStrings strings) {
  final answer = q.answer.displayWith(strings);
  if (options.choices == null) return answer;
  return '${strings.choiceLabel(q.correctChoiceIndex)}) $answer';
}

void _writeText(
  StringSink out,
  List<Question> questions,
  _Options options,
  MathsStrings strings,
) {
  for (final (i, q) in questions.indexed) {
    if (i > 0) out.writeln();
    out.writeln('${i + 1}. ${q.prompt}');
    if (options.choices != null) {
      for (final (j, choice) in q.choices.indexed) {
        out.writeln('   ${strings.choiceLabel(j)}) '
            '${choice.displayWith(strings)}');
      }
    }
    if (options.showAnswers) {
      out.writeln(
          '   ${strings.answerLine(_labelledAnswer(q, options, strings))}');
    }
    if (options.showSteps) {
      for (final step in q.steps) {
        out.writeln('   - ${step.explanation}');
      }
    }
  }
}

void _writeMarkdown(
  StringSink out,
  List<Question> questions,
  _Options options,
  MathsStrings strings,
) {
  final title = strings.worksheetTitle(
    [for (final t in options.topics) strings.topicName(t.id)],
    strings.difficultyName(options.difficulty),
  );
  out
    ..writeln('# ${_escape(title)}')
    ..writeln();
  for (final (i, q) in questions.indexed) {
    final marker = '${i + 1}. ';
    // Lines inside a list item are indented by the marker's width, or
    // markdown ends the list (from question 10 on with 3 spaces).
    final indent = ' ' * marker.length;
    out.writeln('$marker${_escape(q.prompt)}');
    if (options.latex && q.latex != null) {
      out
        ..writeln()
        ..writeln('$indent\$${q.latex}\$');
    }
    if (options.choices != null) {
      out.writeln();
      for (final (j, choice) in q.choices.indexed) {
        out.writeln('$indent- **${strings.choiceLabel(j)}** '
            '${_escape(choice.displayWith(strings))}');
      }
    }
    out.writeln();
  }
  out
    ..writeln('## ${_escape(strings.answerKeyHeading)}')
    ..writeln();
  for (final (i, q) in questions.indexed) {
    final marker = '${i + 1}. ';
    final indent = ' ' * marker.length;
    out.writeln('$marker${_escape(_labelledAnswer(q, options, strings))}');
    if (options.showSteps) {
      out.writeln();
      for (final step in q.steps) {
        final latex = step.latex;
        out.writeln('$indent- ${_escape(step.explanation)}'
            '${options.latex && latex != null ? ' \$$latex\$' : ''}');
      }
      out.writeln();
    }
  }
}

final RegExp _markdownSpecial = RegExp(r'[\\`*_\[\]<>#|$~]');

/// [text] with the characters markdown would treat as formatting escaped.
String _escape(String text) =>
    text.replaceAllMapped(_markdownSpecial, (m) => '\\${m[0]}');
