import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:maths_question_generator_demo/settings.dart';
import 'package:maths_question_generator_demo/worksheet.dart';
import 'package:test/test.dart';

void main() {
  const strings = EnglishMathsStrings();

  test('one topic matches the library for the seed', () {
    final settings = DemoSettings(
      topics: [Topic.addition],
      difficulty: Difficulty.easy,
      count: 5,
      seed: 42,
    );
    final expected = MathsGenerator(
      config: GeneratorConfig(seed: 42, distractorCount: 0),
    ).generateMany(Topic.addition, Difficulty.easy, count: 5);

    final sheet = buildWorksheet(settings);
    expect([for (final i in sheet.items) i.question], expected);
    expect(
      sheet.title,
      strings.worksheetTitle([
        strings.topicName(Topic.addition.id),
      ], strings.difficultyName(Difficulty.easy)),
    );
    expect(sheet.answerKeyHeading, strings.answerKeyHeading);
    expect(sheet.nameLabel, strings.worksheetNameLabel);
    expect(sheet.dateLabel, strings.worksheetDateLabel);
    for (final (i, item) in sheet.items.indexed) {
      expect(item.prompt, expected[i].prompt);
      expect(item.choices, isEmpty);
      expect(item.answer, expected[i].answer.displayWith(strings));
      expect(item.steps, [for (final s in expected[i].steps) s.explanation]);
    }
  });

  test('the same settings give the same worksheet', () {
    final settings = DemoSettings(
      topics: [Topic.fractions, Topic.wordProblems],
      choices: 4,
      seed: 9,
    );
    final a = buildWorksheet(settings).items.map((i) => i.question).toList();
    final b = buildWorksheet(settings).items.map((i) => i.question).toList();
    expect(a, b);
  });

  test('multiple choice labels the choices and the answer', () {
    final sheet = buildWorksheet(
      DemoSettings(topics: [Topic.multiplication], choices: 5, seed: 3),
    );
    for (final item in sheet.items) {
      final q = item.question;
      expect(item.choices, hasLength(5));
      expect(
        [for (final c in item.choices) c.label],
        ['A', 'B', 'C', 'D', 'E'],
      );
      expect(
        [for (final c in item.choices) c.text],
        [for (final c in q.choices) c.displayWith(strings)],
      );
      final label = strings.choiceLabel(q.correctChoiceIndex);
      expect(item.answer, '$label) ${q.answer.displayWith(strings)}');
      expect(
        item.choices[q.correctChoiceIndex].text,
        q.answer.displayWith(strings),
      );
    }
  });

  test('several topics split the count, earlier topics taking the extra', () {
    final settings = DemoSettings(
      topics: [Topic.addition, Topic.subtraction, Topic.fractions],
      count: 8,
      seed: 5,
    );
    final questions = questionsFor(settings);
    expect(questions, hasLength(8));
    int countOf(Topic t) => questions.where((q) => q.topic == t).length;
    expect(countOf(Topic.addition), 3);
    expect(countOf(Topic.subtraction), 3);
    expect(countOf(Topic.fractions), 2);
  });

  test('negative numbers are passed to the generator', () {
    final settings = DemoSettings(
      topics: [Topic.subtraction],
      negatives: true,
      count: 50,
      seed: 11,
    );
    final expected = MathsGenerator(
      config: GeneratorConfig(
        seed: 11,
        distractorCount: 0,
        allowNegatives: true,
      ),
    ).generateMany(Topic.subtraction, Difficulty.medium, count: 50);
    expect(questionsFor(settings), expected);
  });
}
