import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:maths_question_generator_demo/settings.dart';
import 'package:test/test.dart';

DemoSettingsRead read(Map<String, String> query) =>
    DemoSettings.fromQuery(query, newSeed: () => 7);

void main() {
  group('fromQuery', () {
    test('reads every key', () {
      final r = read({
        't': 'fractions,addition',
        'd': 'hard',
        'n': '20',
        'c': '4',
        'neg': '1',
        'steps': '1',
        's': '42',
      });
      expect(r.corrected, isFalse);
      final s = r.settings;
      expect(s.topics, [Topic.fractions, Topic.addition]);
      expect(s.difficulty, Difficulty.hard);
      expect(s.count, 20);
      expect(s.choices, 4);
      expect(s.negatives, isTrue);
      expect(s.steps, isTrue);
      expect(s.seed, 42);
    });

    test('an empty query gives the defaults and a new seed', () {
      final r = read({});
      expect(r.corrected, isTrue);
      expect(r.settings, DemoSettings(topics: [Topic.addition], seed: 7));
      expect(r.settings.toQuery(), {'t': 'addition', 's': '7'});
    });

    test('accepts topic ids and enum names', () {
      final id = Topic.timesTables.id;
      expect(read({'t': id, 's': '1'}).settings.topics, [Topic.timesTables]);
      expect(read({'t': 'timesTables', 's': '1'}).settings.topics, [
        Topic.timesTables,
      ]);
    });

    test('drops unknown and repeated topics', () {
      final r = read({'t': 'addition,nope,addition, fractions', 's': '1'});
      expect(r.settings.topics, [Topic.addition, Topic.fractions]);
      expect(r.corrected, isTrue);
    });

    test('out-of-range and non-digit values fall back', () {
      for (final bad in [
        {'d': 'impossible'},
        {'n': '0'},
        {'n': '51'},
        {'n': '+5'},
        {'n': '1e1'},
        {'c': '1'},
        {'c': '8'},
        {'neg': 'yes'},
        {'s': '-1'},
        {'s': '4294967296'},
        {'s': '99999999999'},
      ]) {
        final r = read({'t': 'addition', 's': '3', ...bad});
        expect(r.corrected, isTrue, reason: '$bad');
        final s = r.settings;
        expect(s.difficulty, Difficulty.medium, reason: '$bad');
        expect(s.count, defaultCount, reason: '$bad');
        expect(s.choices, isNull, reason: '$bad');
        expect(s.negatives, isFalse, reason: '$bad');
      }
      expect(read({'t': 'addition', 's': '-1'}).settings.seed, 7);
      expect(read({'t': 'addition', 's': '4294967295'}).settings.seed, maxSeed);
    });

    test('raises the count to the number of topics', () {
      final r = read({
        't': 'addition,subtraction,fractions',
        'n': '2',
        's': '1',
      });
      expect(r.settings.count, 3);
      expect(r.corrected, isTrue);
    });

    test('flags extra keys as corrected', () {
      expect(read({'t': 'addition', 's': '1', 'x': 'y'}).corrected, isTrue);
    });
  });

  group('toQuery', () {
    test('leaves out defaults and round-trips', () {
      final settings = [
        DemoSettings(topics: [Topic.addition], seed: 0),
        DemoSettings(
          topics: [Topic.wordProblems, Topic.percentages],
          difficulty: Difficulty.easy,
          count: 50,
          choices: 7,
          negatives: true,
          steps: true,
          seed: maxSeed,
        ),
      ];
      for (final s in settings) {
        final r = read(s.toQuery());
        expect(r.corrected, isFalse);
        expect(r.settings, s);
        expect(r.settings.hashCode, s.hashCode);
      }
      expect(settings.first.toQuery(), {'t': 'addition', 's': '0'});
    });
  });

  group('DemoSettings', () {
    test('rejects invalid values', () {
      expect(() => DemoSettings(topics: [], seed: 1), throwsArgumentError);
      expect(
        () => DemoSettings(topics: [Topic.addition, Topic.addition], seed: 1),
        throwsArgumentError,
      );
      expect(
        () => DemoSettings(topics: [Topic.addition], count: 0, seed: 1),
        throwsRangeError,
      );
      expect(
        () => DemoSettings(topics: [Topic.addition], count: 51, seed: 1),
        throwsRangeError,
      );
      expect(
        () => DemoSettings(topics: [Topic.addition], choices: 1, seed: 1),
        throwsRangeError,
      );
      expect(
        () => DemoSettings(topics: [Topic.addition], seed: maxSeed + 1),
        throwsRangeError,
      );
    });

    test('copyWith changes only what is given', () {
      final s = DemoSettings(topics: [Topic.addition], choices: 4, seed: 1);
      expect(s.copyWith(seed: 2).choices, 4);
      expect(s.copyWith(seed: 2).seed, 2);
      expect(s.copyWith(choices: () => null).choices, isNull);
      expect(s.copyWith(), s);
    });

    test('topics cannot be changed', () {
      final s = DemoSettings(topics: [Topic.addition], seed: 1);
      expect(() => s.topics.add(Topic.fractions), throwsUnsupportedError);
    });
  });

  group('parseQuery', () {
    test('decodes pairs', () {
      expect(parseQuery('t=fractions,addition&n=20&s=42'), {
        't': 'fractions,addition',
        'n': '20',
        's': '42',
      });
      expect(parseQuery('t=addition%2Ctimes_tables&x'), {
        't': 'addition,times_tables',
        'x': '',
      });
      expect(parseQuery(''), isEmpty);
      expect(parseQuery('s=1&s=2'), {'s': '2'});
    });

    test('skips pairs that cannot be decoded', () {
      expect(parseQuery('t=%E0%A4&s=1'), {'s': '1'});
      expect(parseQuery('t=%zz&n=5'), {'n': '5'});
      final r = read(parseQuery('t=%E0%A4&s=1'));
      expect(r.settings.topics, [Topic.addition]);
      expect(r.settings.seed, 1);
    });
  });

  test('countFromInput brings whole numbers into range', () {
    expect(countFromInput(' 60 '), '50');
    expect(countFromInput('0'), '1');
    expect(countFromInput('12'), '12');
    expect(countFromInput('99999999999'), '99999999999');
    expect(countFromInput('abc'), 'abc');
    expect(countFromInput(''), '');
  });
}
