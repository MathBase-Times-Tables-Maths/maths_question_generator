import 'dart:convert';

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:maths_question_generator/src/utils/json_utils.dart';
import 'package:test/test.dart';

Question sampleQuestion({
  String id = 'v1:42:addition:medium:0',
  String topicId = 'addition',
  Difficulty difficulty = Difficulty.medium,
  String prompt = 'What is 47 + 38?',
  Answer? answer,
  List<SolutionStep>? steps,
  List<Answer>? distractors,
  Map<String, Object> metadata = const {
    'operands': [47, 38],
  },
  String? latex,
}) =>
    Question(
      id: id,
      topicId: topicId,
      difficulty: difficulty,
      prompt: prompt,
      latex: latex,
      answer: answer ?? IntegerAnswer(85),
      steps: steps ??
          [
            SolutionStep(
              'Add the ones: 7 + 8 = 15. Write 5 and carry 1.',
              expression: '7 + 8 = 15',
            ),
            SolutionStep('So 47 + 38 = 85.', expression: '47 + 38 = 85'),
          ],
      distractors: distractors ??
          [IntegerAnswer(75), IntegerAnswer(84), IntegerAnswer(58)],
      metadata: metadata,
    );

void main() {
  group('QuestionId', () {
    test('formats and parses every form', () {
      for (final text in [
        'v1:42:addition:easy:7',
        'v1:0:times_tables~t7.8-m12-r50:hard:3:neg',
        'v1:4294967295:acme_decimals:medium:123456',
      ]) {
        expect(QuestionId.parse(text).toString(), text);
      }
    });

    test('exposes its parts and seed key', () {
      final id = QuestionId.parse('v1:42:times_tables~t7:hard:3:neg');
      expect(id.seed, 42);
      expect(id.topicId, 'times_tables');
      expect(id.variant, 't7');
      expect(id.topicPart, 'times_tables~t7');
      expect(id.difficulty, Difficulty.hard);
      expect(id.index, 3);
      expect(id.allowNegatives, isTrue);
      expect(id.seedKey, 'v1|42|times_tables~t7|hard|3');
      expect(
        id,
        QuestionId(
          seed: 42,
          topicId: 'times_tables',
          variant: 't7',
          difficulty: Difficulty.hard,
          index: 3,
          allowNegatives: true,
        ),
      );
      expect(id.hashCode, QuestionId.parse(id.toString()).hashCode);
    });

    test('rejects malformed ids', () {
      for (final bad in [
        '',
        'v2:42:addition:easy:7',
        'v1:42:addition:easy',
        'v1:42:addition:easy:7:pos',
        'v1:42:addition:easy:7:neg:x',
        'v1:-1:addition:easy:7',
        'v1:042:addition:easy:7',
        'v1:4294967296:addition:easy:7',
        'v1:42:Addition:easy:7',
        'v1:42:addition~:easy:7',
        'v1:42:addition~A:easy:7',
        'v1:42:a~b~c:easy:7',
        'v1:42:addition:extreme:7',
        'v1:42:addition:easy:-7',
        'v1:42:addition:easy:07',
      ]) {
        expect(() => QuestionId.parse(bad), throwsFormatException, reason: bad);
      }
    });

    test('constructor validates its parts', () {
      QuestionId make({
        int seed = 1,
        String topicId = 'addition',
        String variant = '',
        int index = 0,
      }) =>
          QuestionId(
            seed: seed,
            topicId: topicId,
            variant: variant,
            difficulty: Difficulty.easy,
            index: index,
          );
      expect(make, returnsNormally);
      expect(() => make(seed: -1), throwsArgumentError);
      expect(() => make(seed: 0x100000000), throwsArgumentError);
      expect(() => make(topicId: 'Bad'), throwsArgumentError);
      expect(() => make(variant: 'Bad'), throwsArgumentError);
      expect(() => make(index: -1), throwsArgumentError);
    });
  });

  group('SolutionStep', () {
    test('JSON round trip omits nulls', () {
      final step =
          SolutionStep('Add.', expression: '1 + 1 = 2', latex: '1+1=2');
      expect(SolutionStep.fromJson(step.toJson()), step);
      expect(SolutionStep('Done.').toJson(), {'explanation': 'Done.'});
      expect(SolutionStep('Done.').toString(), 'SolutionStep(Done.)');
      expect(step.toString(), 'SolutionStep(Add. | 1 + 1 = 2)');
    });

    test('validation', () {
      expect(() => SolutionStep('  '), throwsArgumentError);
      expect(() => SolutionStep.fromJson({}), throwsFormatException);
      expect(() => SolutionStep.fromJson({'explanation': ''}),
          throwsFormatException);
      expect(
        () => SolutionStep.fromJson({'explanation': 'x', 'expression': 1}),
        throwsFormatException,
      );
    });
  });

  group('GeneratorConfig', () {
    test('defaults', () {
      final c = GeneratorConfig();
      expect(c.seed, isNull);
      expect(c.distractorCount, 0);
      expect(c.allowNegatives, isFalse);
      expect(c.includeLatex, isFalse);
    });

    test('validation', () {
      expect(() => GeneratorConfig(seed: -1), throwsArgumentError);
      expect(() => GeneratorConfig(seed: 0x100000000), throwsArgumentError);
      expect(() => GeneratorConfig(distractorCount: -1), throwsArgumentError);
      expect(() => GeneratorConfig(distractorCount: 7), throwsArgumentError);
      expect(() => GeneratorConfig(seed: 0xFFFFFFFF, distractorCount: 6),
          returnsNormally);
    });

    test('copyWith, equality and toString', () {
      final c = GeneratorConfig(seed: 42, distractorCount: 3);
      expect(c.copyWith(includeLatex: true),
          GeneratorConfig(seed: 42, distractorCount: 3, includeLatex: true));
      expect(c.copyWith(allowNegatives: true).allowNegatives, isTrue);
      expect(c.copyWith(seed: 7, distractorCount: 1).seed, 7);
      expect(c.copyWith(clearSeed: true).seed, isNull);
      expect(c.copyWith(), c);
      expect(c.hashCode, c.copyWith().hashCode);
      expect(c.toString(), contains('seed: 42'));
      expect(() => c.copyWith(distractorCount: 9), throwsArgumentError);
    });
  });

  group('Question', () {
    test('exposes its fields', () {
      final q = sampleQuestion();
      expect(q.topic, Topic.addition);
      expect(q.parsedId.index, 0);
      expect(q.steps, hasLength(2));
      expect(
          q.toString(),
          'Question(v1:42:addition:medium:0: '
          'What is 47 + 38? = 85)');
      final custom = sampleQuestion(
        id: 'v1:1:acme_decimals:easy:0',
        topicId: 'acme_decimals',
        difficulty: Difficulty.easy,
      );
      expect(custom.topic, isNull);
    });

    test('lists and metadata are unmodifiable deep copies', () {
      final steps = [SolutionStep('One.')];
      final nested = <String, Object>{
        'operands': [1, 2],
      };
      final q = sampleQuestion(steps: steps, metadata: nested);
      steps.add(SolutionStep('Two.'));
      (nested['operands']! as List).add(3);
      expect(q.steps, hasLength(1));
      expect(q.metadata['operands'], [1, 2]);
      expect(() => q.steps.add(SolutionStep('x')), throwsUnsupportedError);
      expect(() => q.distractors.clear(), throwsUnsupportedError);
      expect(() => q.metadata['x'] = 1, throwsUnsupportedError);
      expect(
        () => (q.metadata['operands']! as List).add(1),
        throwsUnsupportedError,
      );
    });

    test('choices are deterministic, complete and depend on the id', () {
      final q = sampleQuestion();
      expect(q.choices.toSet(), {...q.distractors, q.answer});
      expect(q.choices[q.correctChoiceIndex], q.answer);
      expect(sampleQuestion().choices, q.choices);
      final orders = {
        for (var i = 0; i < 20; i++)
          sampleQuestion(id: 'v1:42:addition:medium:$i')
              .choices
              .map((c) => c.display)
              .join(','),
      };
      expect(orders.length, greaterThan(1), reason: 'shuffle should vary');
      final single = sampleQuestion(distractors: []);
      expect(single.choices, [single.answer]);
      expect(single.correctChoiceIndex, 0);
    });

    test('invariants fail fast', () {
      expect(() => sampleQuestion(id: 'nonsense'), throwsArgumentError);
      expect(() => sampleQuestion(topicId: 'subtraction'), throwsArgumentError);
      expect(() => sampleQuestion(difficulty: Difficulty.easy),
          throwsArgumentError);
      expect(() => sampleQuestion(prompt: ' '), throwsArgumentError);
      expect(() => sampleQuestion(steps: []), throwsArgumentError);
      expect(() => sampleQuestion(distractors: [DecimalAnswer(85, 1)]),
          throwsArgumentError);
      expect(() => sampleQuestion(distractors: [IntegerAnswer(85)]),
          throwsArgumentError);
      expect(
        () => sampleQuestion(distractors: [IntegerAnswer(1), IntegerAnswer(1)]),
        throwsArgumentError,
      );
      expect(() => sampleQuestion(metadata: {'when': DateTime(2026)}),
          throwsArgumentError);
      expect(
        () => sampleQuestion(metadata: {
          'n': [double.nan],
        }),
        throwsArgumentError,
      );
    });

    test('JSON follows the spec format and round-trips', () {
      final q = sampleQuestion(latex: '47 + 38');
      final json = q.toJson();
      expect(json.keys, [
        'schemaVersion',
        'id',
        'topicId',
        'difficulty',
        'prompt',
        'latex',
        'answer',
        'steps',
        'distractors',
        'metadata',
      ]);
      expect(json['schemaVersion'], 1);
      expect(json['answer'], {'type': 'integer', 'value': 85});
      expect(sampleQuestion().toJson().containsKey('latex'), isFalse);

      final decoded = jsonDecode(jsonEncode(json)) as Map<String, dynamic>;
      final back = Question.fromJson(decoded);
      expect(back, q);
      expect(back.hashCode, q.hashCode);
      expect(back.choices, q.choices);
    });

    test('fromJson ignores unknown fields and missing optional ones', () {
      final json = sampleQuestion().toJson()
        ..['futureField'] = {'x': 1}
        ..remove('distractors')
        ..remove('metadata');
      final q = Question.fromJson(json);
      expect(q.distractors, isEmpty);
      expect(q.metadata, isEmpty);
    });

    test('fromJson rejects bad input with FormatException', () {
      Map<String, dynamic> base() =>
          jsonDecode(jsonEncode(sampleQuestion().toJson()))
              as Map<String, dynamic>;
      final cases = <Map<String, dynamic>>[
        base()..remove('schemaVersion'),
        base()..['schemaVersion'] = 2,
        base()..remove('id'),
        base()..['id'] = 'bad',
        base()..['difficulty'] = 'extreme',
        base()..['prompt'] = 5,
        base()..['answer'] = 'eighty-five',
        base()..['answer'] = {'type': 'nope'},
        base()..['steps'] = <Object>[],
        base()..['steps'] = ['text'],
        base()..['distractors'] = [5],
        base()..['metadata'] = {'x': null},
        base()..['latex'] = 3,
      ];
      for (final json in cases) {
        expect(() => Question.fromJson(json), throwsFormatException,
            reason: '$json');
      }
    });

    test('equality is deep', () {
      expect(sampleQuestion(), sampleQuestion());
      expect(sampleQuestion(), isNot(sampleQuestion(prompt: 'Other?')));
      expect(
        sampleQuestion(),
        isNot(sampleQuestion(metadata: {
          'operands': [47, 39],
        })),
      );
      expect(
        sampleQuestion(),
        isNot(sampleQuestion(distractors: [IntegerAnswer(75)])),
      );
      expect(
        sampleQuestion(),
        isNot(sampleQuestion(steps: [SolutionStep('Different.')])),
      );
    });
  });

  group('json utils', () {
    test('deepEquals and deepHash ignore map order', () {
      final a = {
        'x': [
          1,
          {'y': true},
        ],
        'z': 'w',
      };
      final b = {
        'z': 'w',
        'x': [
          1,
          {'y': true},
        ],
      };
      expect(deepEquals(a, b), isTrue);
      expect(deepHash(a), deepHash(b));
      expect(deepEquals([1, 2], [1, 2, 3]), isFalse);
      expect(deepEquals({'a': 1}, {'b': 1}), isFalse);
      expect(deepEquals({'a': 1}, {'a': 1, 'b': 2}), isFalse);
      expect(deepEquals([1], [2]), isFalse);
    });

    test('checkJsonSafe reports the path', () {
      expect(
        () => checkJsonSafe({
          'a': [1, null],
        }, 'metadata'),
        throwsA(isA<ArgumentError>()
            .having((e) => e.name, 'name', 'metadata.a[1]')),
      );
      expect(
        () => checkJsonSafe({1: 'x'}, 'metadata'),
        throwsArgumentError,
      );
      expect(() => checkJsonSafe({'d': 1.5}, 'metadata'), throwsArgumentError);
      expect(() => checkJsonSafe({'i': 15}, 'metadata'), returnsNormally);
    });
  });
}
