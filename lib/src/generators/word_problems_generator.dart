import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/seeded_random.dart';
import '../core/topic.dart';
import '../distractors/distractor_strategies.dart';
import '../l10n/maths_strings.dart';
import 'expression.dart';
import 'options.dart';
import 'word_problem_data.dart';

/// Word problems (spec §8, D46–D54).
///
/// | Difficulty | Stories |
/// |---|---|
/// | Easy | one step, + or −, every value ≤ 20: gets more, gives some away, two people's together, how many more |
/// | Medium | two steps, every value ≤ 100, with × and ÷ facts up to 12 × 12 |
/// | Hard | money (change from a note; two items), time (end time; time between; total time) or measures (g/kg, ml/l, cm/m) |
///
/// Answers are never negative or zero, whatever `allowNegatives` says
/// (D52). Easy and medium answers are bare numbers (D50); hard answers are
/// a `MoneyAnswer`, `ClockTimeAnswer`, `DurationAnswer` or a whole number
/// with its unit.
///
/// The `kind` and `numbers` metadata describe each story; names and items
/// are words only, so two questions with the same numbers are repeats
/// (spec §7.6).
final class WordProblemsGenerator extends QuestionGenerator {
  /// Creates a word-problems generator with [options].
  WordProblemsGenerator({WordProblemsOptions? options})
      : options = options ?? WordProblemsOptions.defaults;

  /// The options in use.
  final WordProblemsOptions options;

  /// The notes paid with in change questions, in major units.
  static const List<int> notes = [5, 10, 20];

  @override
  TopicKey get topic => Topic.wordProblems;

  @override
  String get variant => options.variant;

  /// Answers are never negative (D52).
  @override
  bool negativeAnswersPossible(Question question) => false;

  /// Answers are never zero (D52).
  @override
  bool zeroAnswersPossible(Question question) => false;

  /// Only the numbers count: the same story with other names or items is a
  /// repeat (spec §7.6).
  @override
  String dedupeKey(Question question) =>
      '${question.metadata['kind']}:${_numbers(question).join(',')}';

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) =>
      strings.describeWordProblems(
        difficulty,
        money: options.contexts.contains(WordContext.money),
        time: options.contexts.contains(WordContext.time),
        measures: options.contexts.contains(WordContext.measures),
      );

  static List<int> _numbers(Question question) =>
      (question.metadata['numbers']! as List<Object>).cast<int>();

  @override
  Question generate(QuestionContext ctx) {
    final rng = ctx.rng;
    final kinds = switch (ctx.difficulty) {
      Difficulty.easy => const ['more', 'away', 'together', 'compare'],
      Difficulty.medium => const ['packs', 'share', 'more_then_away', 'rows'],
      Difficulty.hard => switch (options
            .contexts[rng.nextIntInRange(0, options.contexts.length - 1)]) {
          WordContext.money => const ['change', 'two_items'],
          WordContext.time => const ['end_time', 'time_between', 'total_time'],
          WordContext.measures => const ['measure_left', 'measure_total'],
        },
    };
    final kind = kinds[rng.nextIntInRange(0, kinds.length - 1)];
    final story = _Story(ctx, options, kind);
    switch (kind) {
      case 'more' || 'together':
        final (a, b) = ctx.retry(
          () {
            final a = rng.nextIntInRange(1, 19);
            final b = rng.nextIntInRange(1, 20 - a);
            return (a, b);
          },
          what: 'an easy sum',
        );
        story.step(story.s.stepAddOn, [a, Op.plus, b], a + b);
        story.count(
          kind == 'more'
              ? story.s
                  .promptGetsMore(story.name, a, story.item, story.other, b)
              : story.s
                  .promptAltogether(story.name, a, story.item, story.other, b),
          kind == 'more'
              ? story.s.conclusionHas(story.name, a + b, story.item)
              : story.s.conclusionAltogether(a + b, story.item),
          a + b,
          [a, b],
        );
      case 'away' || 'compare':
        final a = rng.nextIntInRange(2, 20);
        final b = rng.nextIntInRange(1, a - 1);
        story.step(
          kind == 'away' ? story.s.stepTakeAway : story.s.stepFindDifference,
          [a, Op.minus, b],
          a - b,
        );
        story.count(
          kind == 'away'
              ? story.s
                  .promptGivesAway(story.name, a, story.item, story.other, b)
              : story.s
                  .promptHowManyMore(story.name, a, story.item, story.other, b),
          kind == 'away'
              ? story.s.conclusionHas(story.name, a - b, story.item)
              : story.s
                  .conclusionMore(story.name, a - b, story.item, story.other),
          a - b,
          [a, b],
        );
      case 'packs':
        final (p, e) = _factors(ctx, 100);
        final g = rng.nextIntInRange(1, p * e - 1);
        story.step(story.s.stepMultiplyGroups, [p, Op.times, e], p * e);
        story.step(story.s.stepTakeAway, [p * e, Op.minus, g], p * e - g);
        story.count(
          story.s.promptPacksGiveAway(
              story.name, p, e, story.item, g, story.other),
          story.s.conclusionHas(story.name, p * e - g, story.item),
          p * e - g,
          [p, e, g],
        );
      case 'share':
        final (n, q) = _factors(ctx, 100);
        final u = rng.nextIntInRange(1, q - 1);
        story.step(story.s.stepShareEqually, [n * q, Op.divide, n], q);
        story.step(story.s.stepTakeAway, [q, Op.minus, u], q - u);
        story.count(
          story.s.promptShareThenGiveAway(story.name, n * q, story.item, n, u),
          story.s.conclusionEach(q - u, story.item),
          q - u,
          [n * q, n, u],
        );
      case 'more_then_away':
        final a = rng.nextIntInRange(10, 60);
        final b = rng.nextIntInRange(5, 100 - a);
        final c = rng.nextIntInRange(1, a + b - 1);
        story.step(story.s.stepAddOn, [a, Op.plus, b], a + b);
        story.step(story.s.stepTakeAway, [a + b, Op.minus, c], a + b - c);
        story.count(
          story.s.promptMoreThenGiveAway(
              story.name, a, story.item, story.other, b, c, story.third),
          story.s.conclusionHas(story.name, a + b - c, story.item),
          a + b - c,
          [a, b, c],
        );
      case 'rows':
        final (r, e) = _factors(ctx, 90);
        final x = rng.nextIntInRange(1, e - 1);
        story.step(story.s.stepMultiplyGroups, [r, Op.times, e], r * e);
        story.step(story.s.stepAddOn, [r * e, Op.plus, x], r * e + x);
        story.count(
          story.s.promptRowsAndLeftOver(story.name, r, e, story.item, x),
          story.s.conclusionHas(story.name, r * e + x, story.item),
          r * e + x,
          [r, e, x],
        );
      case 'change':
        story.change();
      case 'two_items':
        story.twoItems();
      case 'end_time':
        story.endTime();
      case 'time_between':
        story.timeBetween();
      case 'total_time':
        story.totalTime();
      case 'measure_left' || 'measure_total':
        story.measure(left: kind == 'measure_left');
    }
    return story.question();
  }

  /// Two factors from 2 to 12 with a product of at most [max].
  static (int, int) _factors(QuestionContext ctx, int max) => ctx.retry(
        () {
          final a = ctx.rng.nextIntInRange(2, 12);
          final b = ctx.rng.nextIntInRange(2, 12);
          return a * b <= max ? (a, b) : null;
        },
        what: 'two factors with a product up to $max',
      );

  /// Mistake-based distractors (spec §9, D54): wrong operation, carrying and
  /// exchanging errors, digit swap and off by one for counting stories;
  /// stopped after the first step; pounds/pence confusion and forgot to
  /// carry pence for money; 100-minute hour, forgot to change the hour and
  /// am/pm error for time; and the conversion slip for measures. D56 adds
  /// the price of one item instead of the total, an hour out, 5 minutes out
  /// and off by one for measures.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final n = _numbers(question);
    final answer = question.answer;
    final rng = ctx.rng;
    switch (question.metadata['kind']) {
      case 'more' || 'together':
        final [a, b] = n;
        return _counts(a + b, rng, [a - b, forgotToCarry(a, b)]);
      case 'away' || 'compare':
        final [a, b] = n;
        return _counts(a - b, rng, [a + b, forgotToBorrow(a, b)]);
      case 'packs':
        final [p, e, g] = n;
        return _counts(p * e - g, rng,
            [p * e, p * e + g, p + e - g, forgotToBorrow(p * e, g)]);
      case 'share':
        final [t, k, u] = n;
        final q = t ~/ k;
        return _counts(
            q - u, rng, [q, q + u, if ((t - u) % k == 0) (t - u) ~/ k]);
      case 'more_then_away':
        final [a, b, c] = n;
        final carried = forgotToCarry(a, b);
        return _counts(a + b - c, rng, [
          a + b,
          a + b + c,
          a - b + c,
          forgotToBorrow(a + b, c),
          if (carried != null) carried - c,
        ]);
      case 'rows':
        final [r, e, x] = n;
        return _counts(r * e + x, rng,
            [r * e, r * e - x, r + e + x, forgotToCarry(r * e, x)]);
      case 'change':
        final [count, price, note] = n;
        final money = answer as MoneyAnswer;
        return [
          MoneyAnswer(count * price, currency: money.currency),
          // The price of one item instead of the total (D56).
          MoneyAnswer(note * 100 - price, currency: money.currency),
          ...poundsPenceConfusion(money),
        ];
      case 'two_items':
        final [n1, p1, n2, p2] = n;
        final money = answer as MoneyAnswer;
        final c1 = n1 * p1;
        final c2 = n2 * p2;
        return [
          MoneyAnswer(c1, currency: money.currency),
          if (forgotToCarryPence(c1, c2, currency: money.currency)
              case final wrong?)
            wrong,
          MoneyAnswer((c1 - c2).abs(), currency: money.currency),
          // One of each instead of the totals (D56).
          MoneyAnswer(p1 + p2, currency: money.currency),
          ...poundsPenceConfusion(money),
        ];
      case 'end_time':
        final [start, length] = n;
        final time = answer as ClockTimeAnswer;
        return [
          if (forgotToChangeHour(start, length) case final wrong?) wrong,
          amPmError(time),
          if (length >= 60 && length % 60 != 0)
            ClockTimeAnswer(start + length ~/ 60 * 60),
          clockSlip(time, 60, rng),
          clockSlip(time, 5, rng),
        ];
      case 'time_between':
        final [start, end] = n;
        final spans = _spans(start, end);
        return [
          if (hundredMinuteHour(start, end) case final wrong?) wrong,
          if (spans.length > 1) DurationAnswer(spans.first.$2 - spans.first.$1),
          if (durationSlip(answer as DurationAnswer, 60, rng) case final hour?)
            hour,
          if (durationSlip(answer, 5, rng) case final five?) five,
        ];
      case 'total_time':
        final [d1, d2] = n;
        final minutes = d1 % 60 + d2 % 60;
        return [
          DurationAnswer((d1 - d2).abs()),
          // The 100-minute hour: minutes carried into the hours at 100.
          if (minutes >= 100)
            DurationAnswer((d1 ~/ 60 + d2 ~/ 60 + 1) * 60 + minutes - 100),
          if (durationSlip(answer as DurationAnswer, 60, rng) case final hour?)
            hour,
          if (durationSlip(answer, 5, rng) case final five?) five,
        ];
      case 'measure_left' || 'measure_total':
        final [q, whole, count, each] = n;
        final unit = (answer as IntegerAnswer).unit;
        final f = _factor[q];
        final sign = question.metadata['kind'] == 'measure_left' ? -1 : 1;
        return integerCandidates([
          count * each,
          whole * f ~/ 10 + sign * count * each,
          whole + sign * count * each,
          whole * f - sign * count * each,
          offByOne(answer.value, rng),
        ], unit: unit);
    }
    return const [];
  }

  static List<Answer> _counts(
          int answer, SeededRandom rng, List<int?> mistakes) =>
      integerCandidates(
          [...mistakes, digitSwap(answer), offByOne(answer, rng)]);

  @override
  bool verify(Question question) {
    final kind = question.metadata['kind'];
    final raw = question.metadata['numbers'];
    if (raw is! List || raw.length != _lengths[kind]) return false;
    if (raw.any((v) => v is! int || v < 0)) return false;
    final n = raw.cast<int>();
    final measure = kind == 'measure_left' || kind == 'measure_total';
    if (measure && n[0] > 2) return false;
    final expected = switch (kind) {
      'more' || 'together' => n[0] + n[1],
      'away' || 'compare' => n[0] - n[1],
      'packs' => n[0] * n[1] - n[2],
      'share' => n[1] > 0 && n[0] % n[1] == 0 ? n[0] ~/ n[1] - n[2] : 0,
      'more_then_away' => n[0] + n[1] - n[2],
      'rows' => n[0] * n[1] + n[2],
      'change' => n[2] * 100 - n[0] * n[1],
      'two_items' => n[0] * n[1] + n[2] * n[3],
      'end_time' => n[0] + n[1],
      'time_between' => n[1] - n[0],
      'total_time' => n[0] + n[1],
      'measure_left' => n[1] * _factor[n[0]] - n[2] * n[3],
      _ => n[1] * _factor[n[0]] + n[2] * n[3],
    };
    if (expected < 1) return false;
    return switch ((kind, question.answer)) {
      (
        'change' || 'two_items',
        MoneyAnswer(:final minorUnits, :final currency)
      ) =>
        minorUnits == expected && currency == options.currency,
      ('end_time', ClockTimeAnswer(:final minutesSinceMidnight)) =>
        minutesSinceMidnight == expected,
      ('time_between' || 'total_time', DurationAnswer(:final minutes)) =>
        minutes == expected,
      (
        'change' || 'two_items' || 'end_time' || 'time_between' || 'total_time',
        _
      ) =>
        false,
      (_, IntegerAnswer(:final value, :final unit, variable: null)) =>
        value == expected && unit == (measure ? _smallUnits[n[0]] : null),
      _ => false,
    };
  }

  /// How many numbers each kind of story has.
  static const Map<Object?, int> _lengths = {
    'more': 2,
    'away': 2,
    'together': 2,
    'compare': 2,
    'packs': 3,
    'share': 3,
    'more_then_away': 3,
    'rows': 3,
    'change': 3,
    'two_items': 4,
    'end_time': 2,
    'time_between': 2,
    'total_time': 2,
    'measure_left': 4,
    'measure_total': 4,
  };

  static const List<int> _factor = [1000, 1000, 100];
  static const List<String> _smallUnits = ['g', 'ml', 'cm'];
  static const List<String> _bigUnits = ['kg', 'l', 'm'];

  /// The count-on spans from [start] to [end]: to the next hour, whole
  /// hours, then the minutes left.
  static List<(int, int)> _spans(int start, int end) {
    final spans = <(int, int)>[];
    var t = start;
    final nextHour = (start ~/ 60 + 1) * 60;
    if (t % 60 != 0 && nextHour <= end) {
      spans.add((t, nextHour));
      t = nextHour;
    }
    final hours = (end - t) ~/ 60;
    if (hours > 0) {
      spans.add((t, t + hours * 60));
      t += hours * 60;
    }
    if (t < end) spans.add((t, end));
    return spans;
  }
}

/// The parts of one story being built: people, an item and the steps.
final class _Story {
  _Story(this.ctx, this.options, this.kind)
      : s = ctx.strings,
        w = StepWriter(ctx) {
    final names = [...builtInWordNames, ...options.extraNames];
    final picked = <String>[];
    while (picked.length < 3) {
      final name = names[ctx.rng.nextIntInRange(0, names.length - 1)];
      if (!picked.contains(name)) picked.add(name);
    }
    name = picked[0];
    other = picked[1];
    third = picked[2];
  }

  final QuestionContext ctx;
  final WordProblemsOptions options;
  final String kind;
  final MathsStrings s;
  final StepWriter w;
  late final String name;
  late final String other;
  late final String third;
  late final ItemNoun item = _items(sold: false).$1;

  late String _prompt;
  late Answer _answer;
  late List<int> _numbers;

  SeededRandom get rng => ctx.rng;

  /// A random item, with its price range when [sold].
  (ItemNoun, int, int) _items({required bool sold, ItemNoun? not}) {
    final all = <(ItemNoun, int, int)>[
      for (final key in builtInItemKeys)
        if (!sold || builtInItemPrices.containsKey(key))
          (
            s.itemNoun(key),
            builtInItemPrices[key]?.$1 ?? 0,
            builtInItemPrices[key]?.$2 ?? 0,
          ),
      for (final extra in options.extraItems)
        if (!sold || extra.minPrice != null)
          (
            ItemNoun(extra.singular, extra.plural),
            extra.minPrice ?? 0,
            extra.maxPrice ?? 0,
          ),
    ].where((i) => i.$1 != not).toList();
    return all[rng.nextIntInRange(0, all.length - 1)];
  }

  /// A price from [min] to [max], a multiple of 5 where the range allows.
  int _price(int min, int max) {
    final low = (min + 4) ~/ 5;
    final high = max ~/ 5;
    return low <= high
        ? rng.nextIntInRange(low, high) * 5
        : rng.nextIntInRange(min, max);
  }

  /// Adds a step explained by [explain] with the calculation [tokens] =
  /// [result].
  void step(
      String Function(String) explain, List<Object> tokens, Object result) {
    final e = Expr(tokens).equals(result);
    w.add(explain(e.plain(s)), e);
  }

  void count(String prompt, String conclusion, int answer, List<int> numbers) {
    w.add(conclusion);
    _prompt = prompt;
    _answer = IntegerAnswer(answer);
    _numbers = numbers;
  }

  void _finish(
      String prompt, String conclusion, Answer answer, List<int> numbers) {
    w.add(conclusion);
    _prompt = prompt;
    _answer = answer;
    _numbers = numbers;
  }

  String _money(int minor) => s.formatMoney(minor, options.currency);

  MoneyTerm _m(int minor) => MoneyTerm(minor, options.currency);

  /// [tokens] as plain text, formatted by the strings in use.
  String _calc(List<Object> tokens) => Expr(tokens).plain(s);

  void change() {
    final (count, price, note) = ctx.retry(
      () {
        final (_, min, max) = _soldItem;
        final count = rng.nextIntInRange(2, 6);
        final price = _price(min, max);
        final valid = [
          for (final n in WordProblemsGenerator.notes)
            if (n * 100 > count * price) n,
        ];
        if (valid.isEmpty) return null;
        return (count, price, valid[rng.nextIntInRange(0, valid.length - 1)]);
      },
      what: 'items that cost less than a note',
    );
    final cost = count * price;
    final change = note * 100 - cost;
    final noteText = s.formatNote(note, options.currency);
    w.add(
      s.stepFindCost(
        _soldItem.$1,
        _calc([count, Op.times, _m(price), Op.equals, _m(cost)]),
      ),
      Expr([
        count,
        Op.times,
        DecimalTerm(price, 2),
        Op.equals,
        DecimalTerm(cost, 2)
      ]),
    );
    w.add(
      s.stepTakeFromNote(
        noteText,
        _calc([_m(note * 100), Op.minus, _m(cost), Op.equals, _m(change)]),
      ),
      Expr([
        DecimalTerm(note * 100, 2),
        Op.minus,
        DecimalTerm(cost, 2),
        Op.equals,
        DecimalTerm(change, 2),
      ]),
    );
    _finish(
      s.promptChange(name, count, _soldItem.$1, _money(price), noteText),
      s.conclusionChange(name, _money(change)),
      MoneyAnswer(change, currency: options.currency),
      [count, price, note],
    );
  }

  late final (ItemNoun, int, int) _soldItem = _items(sold: true);

  void twoItems() {
    final first = _soldItem;
    final second = _items(sold: true, not: first.$1);
    final n1 = rng.nextIntInRange(2, 5);
    final p1 = _price(first.$2, first.$3);
    final n2 = rng.nextIntInRange(2, 5);
    final p2 = _price(second.$2, second.$3);
    final c1 = n1 * p1;
    final c2 = n2 * p2;
    for (final (item, n, p, c) in [
      (first.$1, n1, p1, c1),
      (second.$1, n2, p2, c2),
    ]) {
      w.add(
        s.stepFindCost(
          item,
          _calc([n, Op.times, _m(p), Op.equals, _m(c)]),
        ),
        Expr([n, Op.times, DecimalTerm(p, 2), Op.equals, DecimalTerm(c, 2)]),
      );
    }
    w.add(
      s.stepAddCosts(_calc([_m(c1), Op.plus, _m(c2), Op.equals, _m(c1 + c2)])),
      Expr([
        DecimalTerm(c1, 2),
        Op.plus,
        DecimalTerm(c2, 2),
        Op.equals,
        DecimalTerm(c1 + c2, 2),
      ]),
    );
    _finish(
      s.promptTwoItems(
          name, n1, first.$1, _money(p1), n2, second.$1, _money(p2)),
      s.conclusionSpend(name, _money(c1 + c2)),
      MoneyAnswer(c1 + c2, currency: options.currency),
      [n1, p1, n2, p2],
    );
  }

  static const int _earliest = 7 * 60;
  static const int _latest = 21 * 60;

  /// A time from [from] to [to] (minutes since midnight) in 5-minute steps.
  int _time(int from, int to) => rng.nextIntInRange(from ~/ 5, to ~/ 5) * 5;

  void endTime() {
    final event = rng.nextIntInRange(0, 4);
    final length = rng.nextIntInRange(3, 47) * 5;
    final start = _time(_earliest, _latest - length);
    final end = start + length;
    final hours = length ~/ 60 * 60;
    // Add the whole hours, then the minutes.
    var time = start;
    for (final part in [hours, length % 60]) {
      if (part == 0) continue;
      w.add(
        s.stepAddTime(s.formatDuration(part), s.formatClockTime(time + part)),
        Expr([
          ClockTimeTerm(time),
          Op.plus,
          DurationTerm(part),
          Op.equals,
          ClockTimeTerm(time + part),
        ]),
      );
      time += part;
    }
    _finish(
      s.promptEndTime(
          event, s.formatClockTime(start), s.formatDuration(length)),
      s.conclusionEndTime(event, s.formatClockTime(end)),
      ClockTimeAnswer(end),
      [start, length],
    );
  }

  void timeBetween() {
    final journey = rng.nextIntInRange(0, 3);
    final length = rng.nextIntInRange(4, 60) * 5;
    final start = _time(_earliest, _latest - length);
    final end = start + length;
    final spans = WordProblemsGenerator._spans(start, end);
    for (final (from, to) in spans) {
      w.add(
        s.stepTimeSpan(
          s.formatClockTime(from),
          s.formatClockTime(to),
          s.formatDuration(to - from),
        ),
        Expr([
          ClockTimeTerm(to),
          Op.minus,
          ClockTimeTerm(from),
          Op.equals,
          DurationTerm(to - from),
        ]),
      );
    }
    if (spans.length > 1) {
      step(
          s.stepAddTimes,
          [
            for (final (i, (f, t)) in spans.indexed) ...[
              if (i > 0) Op.plus,
              DurationTerm(t - f),
            ],
          ],
          DurationTerm(length));
    }
    _finish(
      s.promptTimeBetween(
          name, journey, s.formatClockTime(start), s.formatClockTime(end)),
      s.conclusionTimeBetween(journey, s.formatDuration(length)),
      DurationAnswer(length),
      [start, end],
    );
  }

  void totalTime() {
    final first = rng.nextIntInRange(0, 4);
    final second = (first + rng.nextIntInRange(1, 4)) % 5;
    final d1 = rng.nextIntInRange(4, 35) * 5;
    final d2 = rng.nextIntInRange(3, 23) * 5;
    step(
      s.stepAddTimes,
      [DurationTerm(d1), Op.plus, DurationTerm(d2)],
      DurationTerm(d1 + d2),
    );
    _finish(
      s.promptTotalTime(
          name, first, s.formatDuration(d1), second, s.formatDuration(d2)),
      s.conclusionTotalTime(name, s.formatDuration(d1 + d2)),
      DurationAnswer(d1 + d2),
      [d1, d2],
    );
  }

  void measure({required bool left}) {
    final q = rng.nextIntInRange(0, 2);
    final f = WordProblemsGenerator._factor[q];
    final small = WordProblemsGenerator._smallUnits[q];
    final big = WordProblemsGenerator._bigUnits[q];
    final (whole, count, each) = ctx.retry(
      () {
        final whole = rng.nextIntInRange(1, left ? 5 : 3);
        final count = rng.nextIntInRange(2, 5);
        final each = q < 2
            ? rng.nextIntInRange(2, 30) * 25
            : rng.nextIntInRange(2, 19) * 5;
        return !left || count * each < whole * f ? (whole, count, each) : null;
      },
      what: 'amounts that fit',
    );
    String amount(int n, String unit) => s.withUnit(s.formatInteger(n), unit);
    final total = whole * f;
    final taken = count * each;
    final answer = left ? total - taken : total + taken;
    w.add(
      s.stepConvert(q, amount(whole, big), amount(total, small)),
      Expr([whole, Op.times, f, Op.equals, total]),
    );
    step(s.stepMultiply, [count, Op.times, each], taken);
    step(
      left ? s.stepTakeAway : s.stepAddOn,
      [total, if (left) Op.minus else Op.plus, taken],
      answer,
    );
    final result = IntegerAnswer(answer, unit: small);
    _finish(
      left
          ? s.promptMeasureLeft(
              q, name, amount(whole, big), count, amount(each, small))
          : s.promptMeasureTotal(
              q, name, amount(whole, big), count, amount(each, small)),
      left
          ? s.conclusionMeasureLeft(q, result.displayWith(s))
          : s.conclusionMeasureTotal(q, result.displayWith(s)),
      result,
      [q, whole, count, each],
    );
  }

  Question question() => ctx.question(
        prompt: _prompt,
        answer: _answer,
        steps: w.steps,
        metadata: {'kind': kind, 'numbers': _numbers},
      );
}
