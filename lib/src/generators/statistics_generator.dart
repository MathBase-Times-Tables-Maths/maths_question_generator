import '../core/answer.dart';
import '../core/difficulty.dart';
import '../core/question.dart';
import '../core/question_context.dart';
import '../core/question_generator.dart';
import '../core/topic.dart';
import '../l10n/maths_strings.dart';
import 'expression.dart';

/// Mean, median, mode and range questions (spec §8, D88).
///
/// | Difficulty | Questions |
/// |---|---|
/// | Easy | The mode of 6 or 7 numbers up to 20, the range of 5–7, or the median of 5 |
/// | Medium | The mean of 4–6 numbers (always whole), or the median of 4 or 6 |
/// | Hard | A missing number from the mean, the new mean after a number is added, or the mean from frequencies |
///
/// Numbers are always positive. The averages of a list that were
/// not asked for never equal the answer, so mixing them up is always wrong.
/// Answers are [IntegerAnswer]s, or
/// [DecimalAnswer]s with 1 decimal place when they end in .5 (medians of an
/// even count, and hard means); nothing is ever rounded. The metadata keeps
/// `kind` and the data: `numbers` in the order written (`mode`, `range`,
/// `median`, `mean`), `numbers`, `count` and `total` (`missing_number`),
/// `count`, `total` and `added` (`new_mean`), or `values` and `frequencies`
/// (`frequency_mean`).
final class StatisticsGenerator extends QuestionGenerator {
  /// Creates a statistics generator.
  StatisticsGenerator();

  @override
  TopicKey get topic => Topic.statistics;

  /// Answers are never negative.
  @override
  bool negativeAnswersPossible(Question question) => false;

  /// Answers are never zero.
  @override
  bool zeroAnswersPossible(Question question) => false;

  /// The candidates end with nearby values that also end in .5 when the
  /// answer does, so the engine's own (a tenth either side) are not needed.
  @override
  bool get suppliesNearbyValues => true;

  /// The same numbers in another order are a repeat.
  @override
  String dedupeKey(Question question) {
    final m = question.metadata;
    return [
      m['kind'],
      if (m['numbers'] != null) _sorted(_ints(m, 'numbers')),
      m['count'],
      m['total'],
      m['added'],
      m['values'],
      m['frequencies'],
    ].join('|');
  }

  @override
  String describe(Difficulty difficulty) =>
      describeWith(difficulty, const EnglishMathsStrings());

  @override
  String describeWith(Difficulty difficulty, MathsStrings strings) =>
      strings.describeStatistics(difficulty);

  @override
  Question generate(QuestionContext ctx) => switch (ctx.difficulty) {
        Difficulty.easy => switch (ctx.rng.nextInt(3)) {
            0 => _mode(ctx),
            1 => _range(ctx),
            _ => _median(ctx, count: 5, max: 20),
          },
        Difficulty.medium => ctx.rng.nextBool()
            ? _mean(ctx)
            : _median(ctx, count: ctx.rng.nextBool() ? 4 : 6, max: 30),
        Difficulty.hard => switch (ctx.rng.nextInt(3)) {
            0 => _missingNumber(ctx),
            1 => _newMean(ctx),
            _ => _frequencyMean(ctx),
          },
      };

  static List<int> _ints(Map<String, Object> metadata, String key) =>
      (metadata[key]! as List).cast<int>();

  static List<int> _sorted(List<int> numbers) => [...numbers]..sort();

  static int _sum(List<int> numbers) => numbers.fold(0, (a, b) => a + b);

  /// The one number that appears most often, or `null` if there is a tie.
  static int? _modeOf(List<int> numbers) {
    final modes = _modesOf(numbers);
    return modes.length == 1 ? modes.single : null;
  }

  /// Every number that appears most often.
  static List<int> _modesOf(List<int> numbers) {
    final counts = <int, int>{};
    for (final n in numbers) {
      counts[n] = (counts[n] ?? 0) + 1;
    }
    final most = counts.values.reduce((a, b) => a > b ? a : b);
    return [
      for (final MapEntry(:key, :value) in counts.entries)
        if (value == most) key,
    ];
  }

  static int _rangeOf(List<int> numbers) {
    final s = _sorted(numbers);
    return s.last - s.first;
  }

  /// Twice the median of [numbers] when they are in the order given: pass
  /// them sorted for the median, or as written for the mistake.
  static int _twiceMiddle(List<int> numbers) {
    final half = numbers.length ~/ 2;
    return numbers.length.isOdd
        ? 2 * numbers[half]
        : numbers[half - 1] + numbers[half];
  }

  /// Whether the averages other than [kind], and for a range the first and
  /// last of [numbers] subtracted, all differ from the answer, so that a
  /// learner who mixes them up is never marked right by luck.
  static bool _onlyRightMethod(String kind, List<int> numbers) {
    // Everything is multiplied by twice the count, to stay in integers.
    final scale = 2 * numbers.length;
    final modes = _modesOf(numbers);
    final values = {
      'mean': 2 * _sum(numbers),
      'median': _twiceMiddle(_sorted(numbers)) * numbers.length,
      'range': _rangeOf(numbers) * scale,
      // When no number repeats, there is no mode to mix up. When several
      // tie, any of them could be taken for it.
      if (modes.length < numbers.length)
        for (final (i, mode) in modes.indexed)
          i == 0 ? 'mode' : 'mode $i': mode * scale,
    };
    final answer = values[kind];
    return values.entries.every((e) => e.key == kind || e.value != answer) &&
        (kind != 'range' ||
            (numbers.last - numbers.first).abs() != _rangeOf(numbers));
  }

  /// Whether [total] ÷ [count] is whole or ends in .5.
  static bool _endsInHalfOrWhole(int total, int count) =>
      2 * total % count == 0;

  /// [twice] ÷ 2 as an [Expr] token.
  static Object _half(int twice) =>
      twice.isEven ? twice ~/ 2 : DecimalTerm(twice * 5, 1);

  static Answer _answer(int twice) =>
      twice.isEven ? IntegerAnswer(twice ~/ 2) : DecimalAnswer(twice * 5, 1);

  static String _shown(MathsStrings s, int twice) => twice.isEven
      ? s.formatInteger(twice ~/ 2)
      : s.formatDecimal(twice * 5, 1);

  static List<String> _texts(MathsStrings s, List<int> numbers) =>
      [for (final n in numbers) s.formatInteger(n)];

  static Expr _addition(List<int> numbers) => Expr([
        for (final (i, n) in numbers.indexed) ...[if (i > 0) Op.plus, n],
      ]);

  /// [count] numbers from 1 to [max].
  static List<int> _draw(QuestionContext ctx, int count, int max) =>
      [for (var i = 0; i < count; i++) ctx.rng.nextIntInRange(1, max)];

  static Question _listQuestion(
    QuestionContext ctx,
    StepWriter w,
    String kind,
    List<int> numbers,
    int twiceAnswer,
  ) {
    final s = ctx.strings;
    w.add(s.stepAverageIs(kind, _shown(s, twiceAnswer)));
    return ctx.question(
      prompt: s.promptAverage(kind, _texts(s, numbers)),
      answer: _answer(twiceAnswer),
      steps: w.steps,
      metadata: {'kind': kind, 'numbers': numbers},
    );
  }

  /// The mode of 6 or 7 numbers: it appears twice, the others once. It is
  /// never the smallest or largest number, so the choices can always
  /// include other numbers from the list on both sides. (A number that
  /// appears 3 times, or the mode of 5 numbers, would then always be the
  /// median too.)
  Question _mode(QuestionContext ctx) {
    final rng = ctx.rng;
    final count = rng.nextIntInRange(6, 7);
    final pool = [for (var i = 1; i <= 20; i++) i];
    final (mode, numbers) = ctx.retry(
      () {
        rng.shuffle(pool);
        final mode = pool.first;
        final numbers = [mode, ...pool.take(count - 1)];
        final sorted = _sorted(numbers);
        if (mode == sorted.first || mode == sorted.last || mode == 2) {
          return null;
        }
        rng.shuffle(numbers);
        return _onlyRightMethod('mode', numbers) ? (mode, numbers) : null;
      },
      what: 'a mode',
    );
    final s = ctx.strings;
    final w = StepWriter(ctx)
      ..add(s.stepModeMeaning())
      ..add(s.stepAppears(s.formatInteger(mode), 2));
    return _listQuestion(ctx, w, 'mode', numbers, 2 * mode);
  }

  /// The range of 5–7 numbers, at least 2.
  Question _range(QuestionContext ctx) {
    final count = ctx.rng.nextIntInRange(5, 7);
    final numbers = ctx.retry(
      () {
        final n = _draw(ctx, count, 20);
        return _rangeOf(n) >= 2 && _onlyRightMethod('range', n) ? n : null;
      },
      what: 'a range',
    );
    final sorted = _sorted(numbers);
    final range = sorted.last - sorted.first;
    final w = StepWriter(ctx)
      ..add(
        ctx.strings.stepRangeMeaning(),
        Expr([sorted.last, Op.minus, sorted.first]).equals(range),
      );
    return _listQuestion(ctx, w, 'range', numbers, 2 * range);
  }

  /// The median of [count] numbers, written so that forgetting to put them
  /// in order gives a wrong answer. With an even [count] the two middle
  /// numbers are different.
  Question _median(QuestionContext ctx, {required int count, int max = 20}) {
    final numbers = ctx.retry(
      () {
        final n = _draw(ctx, count, max);
        final sorted = _sorted(n);
        if (_twiceMiddle(n) == _twiceMiddle(sorted) ||
            !_onlyRightMethod('median', n)) {
          return null;
        }
        final half = count ~/ 2;
        return count.isEven && sorted[half - 1] == sorted[half] ? null : n;
      },
      what: 'a median',
    );
    final s = ctx.strings;
    final sorted = _sorted(numbers);
    final twice = _twiceMiddle(sorted);
    final w = StepWriter(ctx)..add(s.stepPutInOrder(_texts(s, sorted)));
    if (count.isOdd) {
      w.add(s.stepMiddleNumber(_shown(s, twice)));
    } else {
      final a = sorted[count ~/ 2 - 1];
      final b = sorted[count ~/ 2];
      w.add(
        s.stepTwoMiddleNumbers(s.formatInteger(a), s.formatInteger(b)),
        Expr([Op.open, a, Op.plus, b, Op.close, Op.divide, 2])
            .equals(_half(twice)),
      );
    }
    return _listQuestion(ctx, w, 'median', numbers, twice);
  }

  /// The mean of 4–6 numbers up to 30, always whole.
  Question _mean(QuestionContext ctx) {
    final count = ctx.rng.nextIntInRange(4, 6);
    final numbers = ctx.retry(
      () {
        final n = _draw(ctx, count, 30);
        return _sum(n) % count == 0 && _onlyRightMethod('mean', n) ? n : null;
      },
      what: 'a whole mean',
    );
    final total = _sum(numbers);
    final s = ctx.strings;
    final w = StepWriter(ctx)
      ..add(s.stepAddTheNumbers(), _addition(numbers).equals(total))
      ..add(
        s.stepDivideByHowMany(count),
        Expr([total, Op.divide, count]).equals(total ~/ count),
      );
    return _listQuestion(ctx, w, 'mean', numbers, 2 * total ~/ count);
  }

  /// One of 4–6 numbers, given the others and the mean. It is never the
  /// mean itself.
  Question _missingNumber(QuestionContext ctx) {
    final count = ctx.rng.nextIntInRange(4, 6);
    final numbers = ctx.retry(
      () {
        final n = _draw(ctx, count, 20);
        final total = _sum(n);
        return _endsInHalfOrWhole(total, count) && total != count * n.last
            ? n
            : null;
      },
      what: 'a missing number',
    );
    final total = _sum(numbers);
    final missing = numbers.last;
    final known = numbers.sublist(0, count - 1);
    final twiceMean = 2 * total ~/ count;
    final s = ctx.strings;
    final w = StepWriter(ctx)
      ..add(
        s.stepTotalFromMean(count),
        Expr([_half(twiceMean), Op.times, count]).equals(total),
      )
      ..add(s.stepAddKnownNumbers(), _addition(known).equals(total - missing))
      ..add(
        s.stepTakeFromTotal(s.formatInteger(total)),
        Expr([total, Op.minus, total - missing]).equals(missing),
      )
      ..add(s.stepMissingNumberIs(s.formatInteger(missing)));
    return ctx.question(
      prompt: s.promptMissingFromMean(
        count,
        _shown(s, twiceMean),
        _texts(s, known),
      ),
      answer: IntegerAnswer(missing),
      steps: w.steps,
      metadata: {
        'kind': 'missing_number',
        'numbers': known,
        'count': count,
        'total': total,
      },
    );
  }

  /// The mean of 3–6 numbers after one more is added, which changes it by
  /// more than 1, so that a wrong choice fits between the old mean and it.
  Question _newMean(QuestionContext ctx) {
    final rng = ctx.rng;
    final (count, total, added) = ctx.retry(
      () {
        final count = rng.nextIntInRange(3, 6);
        final total = count * rng.nextIntInRange(3, 20);
        final added = rng.nextIntInRange(1, 30);
        return _endsInHalfOrWhole(total + added, count + 1) &&
                (added * count - total).abs() > count * (count + 1)
            ? (count, total, added)
            : null;
      },
      what: 'a new mean',
    );
    final mean = total ~/ count;
    final newTotal = total + added;
    final twice = 2 * newTotal ~/ (count + 1);
    final s = ctx.strings;
    final w = StepWriter(ctx)
      ..add(
        s.stepTotalFromMean(count),
        Expr([mean, Op.times, count]).equals(total),
      )
      ..add(
          s.stepAddNewNumber(), Expr([total, Op.plus, added]).equals(newTotal))
      ..add(
        s.stepDivideByNewCount(count + 1),
        Expr([newTotal, Op.divide, count + 1]).equals(_half(twice)),
      )
      ..add(s.stepNewMeanIs(_shown(s, twice)));
    return ctx.question(
      prompt: s.promptNewMean(
        count,
        s.formatInteger(mean),
        s.formatInteger(added),
      ),
      answer: _answer(twice),
      steps: w.steps,
      metadata: {
        'kind': 'new_mean',
        'count': count,
        'total': total,
        'added': added,
      },
    );
  }

  /// The mean of three different scores from 1 to 10, got by 1–6 pupils
  /// each. Ignoring how many pupils got each score gives a wrong answer.
  Question _frequencyMean(QuestionContext ctx) {
    final rng = ctx.rng;
    final (values, frequencies) = ctx.retry(
      () {
        final values = _sorted(_draw(ctx, 3, 10));
        final frequencies = [
          for (var i = 0; i < 3; i++) rng.nextIntInRange(1, 6),
        ];
        final total = _scoreTotal(values, frequencies);
        final pupils = _sum(frequencies);
        return values.toSet().length == 3 &&
                _endsInHalfOrWhole(total, pupils) &&
                3 * total != pupils * _sum(values)
            ? (values, frequencies)
            : null;
      },
      what: 'a frequency table',
    );
    final total = _scoreTotal(values, frequencies);
    final pupils = _sum(frequencies);
    final twice = 2 * total ~/ pupils;
    final s = ctx.strings;
    final w = StepWriter(ctx)
      ..add(
        s.stepMultiplyScores(),
        Expr([
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) Op.plus,
            frequencies[i],
            Op.times,
            values[i],
          ],
        ]).equals(total),
      )
      ..add(s.stepAddPupils(), _addition(frequencies).equals(pupils))
      ..add(
        s.stepDivideByPupils(),
        Expr([total, Op.divide, pupils]).equals(_half(twice)),
      )
      ..add(s.stepMeanScoreIs(_shown(s, twice)));
    return ctx.question(
      prompt: s.promptFrequencyMean([
        for (var i = 0; i < 3; i++) (frequencies[i], values[i]),
      ]),
      answer: _answer(twice),
      steps: w.steps,
      metadata: {
        'kind': 'frequency_mean',
        'values': values,
        'frequencies': frequencies,
      },
    );
  }

  static int _scoreTotal(List<int> values, List<int> frequencies) {
    var total = 0;
    for (final (i, v) in values.indexed) {
      total += v * frequencies[i];
    }
    return total;
  }

  /// Mistake-based distractors (spec §9, D88), then nearby values.
  ///
  /// - Mode: how many times it appears, after or before the nearest listed
  ///   number above and below; then the median, mean, range and largest
  ///   number.
  /// - Range: the largest number; then the first and last numbers written
  ///   subtracted, the median, mean and mode.
  /// - Median: the middle of the numbers as written, not in order (for an
  ///   even count, one of the two middle numbers comes first); then the
  ///   mean, mode and range.
  /// - Mean: divided by one too many or one too few, the total not divided,
  ///   the median, mode and range.
  /// - Missing number: the mean; then the total of all the numbers, the
  ///   total of the known ones, and the mean of the known ones.
  /// - New mean: the old mean, halfway between it and the new number, and
  ///   a value one closer to the old mean than the answer; then divided by
  ///   the old count, and the total not divided.
  /// - Frequencies: the mean of the scores alone; then divided by one too
  ///   many, one too few or by 3, the total not divided, and the score most
  ///   pupils got.
  ///
  /// The ones after the first (all of them for the mean) are in a seeded
  /// order.
  @override
  List<Answer> distractorCandidates(Question question, QuestionContext ctx) {
    final m = question.metadata;
    // Each mistake as a fraction.
    final first = <(int, int)>[];
    final rest = <(int, int)>[];
    var listed = const <int>[];
    switch (m['kind']) {
      case 'missing_number':
        final known = _ints(m, 'numbers');
        final count = m['count']! as int;
        final total = m['total']! as int;
        first.add((total, count));
        rest.addAll([
          (total, 1),
          (_sum(known), 1),
          (_sum(known), known.length),
        ]);
      case 'new_mean':
        final count = m['count']! as int;
        final total = m['total']! as int;
        final added = m['added']! as int;
        // Then values between the old mean and the new number, where the
        // new mean must be: halfway, and one closer to the old mean.
        final old = total ~/ count;
        final towardsNew = added > old ? 1 : -1;
        final twice = 2 * (total + added) ~/ (count + 1);
        first.addAll([
          (old, 1),
          (old + added, 2),
          (twice - 2 * towardsNew, 2),
          // In case halfway is dropped: as a second whole value, or because
          // the answer is in the middle of it and the old mean.
          if (twice.isOdd && (old + added).isEven ||
              3 * old + added == 2 * twice)
            (twice + 2 * towardsNew, 2),
        ]);
        rest.addAll([(total + added, count), (total + added, 1)]);
      case 'frequency_mean':
        final values = _ints(m, 'values');
        final frequencies = _ints(m, 'frequencies');
        final total = _scoreTotal(values, frequencies);
        final pupils = _sum(frequencies);
        first.add((_sum(values), 3));
        rest.addAll([
          (total, pupils + 1),
          (total, pupils - 1),
          (total, 3),
          (total, 1),
          if (_modeOf([
            for (final (i, v) in values.indexed)
              for (var j = 0; j < frequencies[i]; j++) v,
          ])
              case final mode?)
            (mode, 1),
        ]);
      default:
        final numbers = _ints(m, 'numbers');
        final count = numbers.length;
        final sorted = _sorted(numbers);
        final mean = (_sum(numbers), count);
        final median = (_twiceMiddle(sorted), 2);
        final range = (_rangeOf(numbers), 1);
        final mode = _modeOf(numbers);
        switch (m['kind']) {
          case 'mode':
            // The nearest listed number either side comes early, so the
            // answer is not the only choice that is in the list.
            final above = sorted.where((n) => n > mode!);
            final below = sorted.where((n) => n < mode!);
            first.addAll([
              if (above.isNotEmpty) (above.first, 1),
              (numbers.where((n) => n == mode).length, 1),
              if (below.isNotEmpty) (below.last, 1),
            ]);
            rest.addAll([median, mean, range, (sorted.last, 1)]);
            listed = numbers;
          case 'range':
            first.add((sorted.last, 1));
            rest.addAll([
              ((numbers.last - numbers.first).abs(), 1),
              median,
              mean,
              if (mode != null) (mode, 1),
            ]);
          case 'median':
            if (count.isEven) {
              final pair = [
                (sorted[count ~/ 2 - 1], 1),
                (sorted[count ~/ 2], 1),
              ];
              ctx.rng.shuffle(pair);
              first.addAll(pair);
            } else {
              listed = numbers;
            }
            first.add((_twiceMiddle(numbers), 2));
            rest.addAll([mean, range, if (mode != null) (mode, 1)]);
          default: // mean
            rest.addAll([
              (_sum(numbers), count - 1),
              (_sum(numbers), count + 1),
              (_sum(numbers), 1),
              median,
              range,
              if (mode != null) (mode, 1),
            ]);
        }
    }
    ctx.rng.shuffle(rest);
    final mistakes = [...first, ...rest];
    return switch (question.answer) {
      DecimalAnswer(:final scaledValue) =>
        _decimalCandidates(scaledValue, mistakes, ctx),
      IntegerAnswer(:final value) =>
        _wholeCandidates(value, mistakes, listed, ctx),
      _ => const [],
    };
  }

  /// The [mistakes] rounded to whole numbers, then the [listed] numbers and
  /// other whole numbers, nearest [answer] first.
  static List<Answer> _wholeCandidates(
    int answer,
    List<(int, int)> mistakes,
    List<int> listed,
    QuestionContext ctx,
  ) {
    final near = {...listed}.toList()
      ..sort((a, b) {
        final byDistance = (a - answer).abs().compareTo((b - answer).abs());
        return byDistance != 0 ? byDistance : a.compareTo(b);
      });
    return [
      for (final v in [
        for (final (num, den) in mistakes) (2 * num + den) ~/ (2 * den),
        ...near,
        for (final d in _offsets(ctx)) answer + d,
      ])
        if (v > 0) IntegerAnswer(v),
    ];
  }

  /// The [mistakes] to 1 decimal place, then values ending in .5, for an
  /// answer of [tenths] that ends in .5. Only the first whole mistake is
  /// kept (as `8.0`), and none when there is a single wrong choice:
  /// otherwise the answer could be the only choice that is not whole.
  static List<Answer> _decimalCandidates(
    int tenths,
    List<(int, int)> mistakes,
    QuestionContext ctx,
  ) {
    var whole = ctx.config.distractorCount == 1;
    final result = <Answer>[];
    for (final (num, den) in mistakes) {
      final v = (20 * num + den) ~/ (2 * den);
      if (v <= 0) continue;
      if (v % 10 == 0) {
        if (whole) continue;
        whole = true;
      }
      result.add(DecimalAnswer(v, 1));
    }
    for (final d in _offsets(ctx)) {
      if (tenths + 10 * d > 0) result.add(DecimalAnswer(tenths + 10 * d, 1));
    }
    return result;
  }

  /// 1–3 either side in a seeded order, then steadily further away.
  static List<int> _offsets(QuestionContext ctx) {
    final near = [1, -1, 2, -2, 3, -3];
    ctx.rng.shuffle(near);
    return [
      ...near,
      for (var d = 4; d <= 30; d++) ...[d, -d],
    ];
  }

  @override
  bool verify(Question question) {
    final m = question.metadata;
    final int num;
    final int den;
    switch (m['kind']) {
      case 'mode':
        final mode = _modeOf(_ints(m, 'numbers'));
        if (mode == null) return false;
        (num, den) = (mode, 1);
      case 'range':
        (num, den) = (_rangeOf(_ints(m, 'numbers')), 1);
      case 'median':
        (num, den) = (_twiceMiddle(_sorted(_ints(m, 'numbers'))), 2);
      case 'mean':
        final numbers = _ints(m, 'numbers');
        (num, den) = (_sum(numbers), numbers.length);
      case 'missing_number':
        final known = _ints(m, 'numbers');
        if (known.length + 1 != m['count']) return false;
        (num, den) = ((m['total']! as int) - _sum(known), 1);
      case 'new_mean':
        (num, den) = (
          (m['total']! as int) + (m['added']! as int),
          (m['count']! as int) + 1,
        );
      case 'frequency_mean':
        final frequencies = _ints(m, 'frequencies');
        (num, den) = (
          _scoreTotal(_ints(m, 'values'), frequencies),
          _sum(frequencies),
        );
      default:
        return false;
    }
    return num > 0 &&
        _endsInHalfOrWhole(num, den) &&
        question.answer == _answer(2 * num ~/ den);
  }
}
