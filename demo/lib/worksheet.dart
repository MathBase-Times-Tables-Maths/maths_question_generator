/// A worksheet built from [DemoSettings] (spec §18, D69).
library;

import 'package:maths_question_generator/maths_question_generator.dart';

import 'settings.dart';

/// One question on a worksheet, ready to show.
final class WorksheetItem {
  /// Creates an item.
  const WorksheetItem({
    required this.question,
    required this.prompt,
    required this.choices,
    required this.answer,
    required this.steps,
  });

  /// The question itself.
  final Question question;

  /// The question text.
  final String prompt;

  /// The labelled choices (`A`, `85`), empty without multiple choice.
  final List<({String label, String text})> choices;

  /// The answer as written in the key: `B) 85` with choices, else `85`.
  final String answer;

  /// The worked steps.
  final List<String> steps;
}

/// A worksheet: a title, the questions and the settings that made them.
final class Worksheet {
  /// Creates a worksheet.
  const Worksheet({
    required this.settings,
    required this.title,
    required this.answerKeyHeading,
    required this.nameLabel,
    required this.dateLabel,
    required this.items,
  });

  /// The settings that made this worksheet.
  final DemoSettings settings;

  /// The title, such as `Fractions and Addition (medium)`.
  final String title;

  /// The heading of the answer key.
  final String answerKeyHeading;

  /// The label of the name line.
  final String nameLabel;

  /// The label of the date line.
  final String dateLabel;

  /// The questions, in order.
  final List<WorksheetItem> items;
}

/// Builds the questions for [settings]: one topic in generated order, or
/// several mixed as in the CLI (D58), [DemoSettings.count] split evenly with
/// earlier topics taking any extra.
List<Question> questionsFor(DemoSettings settings) {
  final generator = MathsGenerator(
    config: GeneratorConfig(
      seed: settings.seed,
      distractorCount: (settings.choices ?? 1) - 1,
      allowNegatives: settings.negatives,
    ),
  );
  final topics = settings.topics;
  if (topics.length == 1) {
    return generator.generateMany(
      topics.single,
      settings.difficulty,
      count: settings.count,
    );
  }
  final each = settings.count ~/ topics.length;
  final extra = settings.count % topics.length;
  return generator.generateQuiz({
    for (final (i, topic) in topics.indexed) topic: each + (i < extra ? 1 : 0),
  }, difficulty: settings.difficulty);
}

/// Builds the worksheet for [settings], with words from [strings].
Worksheet buildWorksheet(
  DemoSettings settings, {
  MathsStrings strings = const EnglishMathsStrings(),
}) {
  final withChoices = settings.choices != null;
  return Worksheet(
    settings: settings,
    title: strings.worksheetTitle([
      for (final t in settings.topics) strings.topicName(t.id),
    ], strings.difficultyName(settings.difficulty)),
    answerKeyHeading: strings.answerKeyHeading,
    nameLabel: strings.worksheetNameLabel,
    dateLabel: strings.worksheetDateLabel,
    items: [
      for (final q in questionsFor(settings))
        WorksheetItem(
          question: q,
          prompt: q.prompt,
          choices: [
            if (withChoices)
              for (final (i, c) in q.choices.indexed)
                (label: strings.choiceLabel(i), text: c.displayWith(strings)),
          ],
          answer: withChoices
              ? '${strings.choiceLabel(q.correctChoiceIndex)}) '
                    '${q.answer.displayWith(strings)}'
              : q.answer.displayWith(strings),
          steps: [for (final s in q.steps) s.explanation],
        ),
    ],
  );
}
