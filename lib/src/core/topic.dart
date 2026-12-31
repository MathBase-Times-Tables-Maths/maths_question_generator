import 'package:meta/meta.dart';

final RegExp _topicIdPattern = RegExp(r'^[a-z][a-z0-9_]*$');

/// Whether [id] is a valid topic id: lowercase letters, digits and
/// underscores, starting with a letter (`^[a-z][a-z0-9_]*$`).
///
/// The restriction keeps ids safe inside question ids, which use `:` and `~`
/// as separators.
bool isValidTopicId(String id) => _topicIdPattern.hasMatch(id);

/// Throws an [ArgumentError] unless [id] is a valid topic id.
void checkTopicId(String id, [String name = 'id']) {
  if (!isValidTopicId(id)) {
    throw ArgumentError.value(
      id,
      name,
      'must match ^[a-z][a-z0-9_]*\$ (lowercase letters, digits, underscores)',
    );
  }
}

/// Anything that identifies a topic: the built-in [Topic] values and
/// [CustomTopic]s from other packages.
///
/// Every API that takes a topic accepts a [TopicKey].
abstract interface class TopicKey {
  /// The stable string id of the topic, for example `"times_tables"`.
  String get id;
}

/// The built-in topics.
///
/// Each value has a stable string [id] used in question ids and JSON. Ids
/// never change; renaming one would be a breaking change.
enum Topic implements TopicKey {
  /// Adding whole numbers.
  addition('addition'),

  /// Subtracting whole numbers.
  subtraction('subtraction'),

  /// Multiplying whole numbers.
  multiplication('multiplication'),

  /// Dividing whole numbers, with or without remainders.
  division('division'),

  /// Times-table facts, including missing factors.
  timesTables('times_tables'),

  /// Simplifying and calculating with fractions.
  fractions('fractions'),

  /// Percentages of amounts, percentage change and reverse percentages.
  percentages('percentages'),

  /// Order of operations (BIDMAS).
  orderOfOperations('order_of_operations'),

  /// Solving linear equations with whole-number solutions.
  linearEquations('linear_equations'),

  /// Word problems involving counts, money, time and measures.
  wordProblems('word_problems'),

  /// Adding, subtracting, multiplying and dividing decimals.
  decimals('decimals'),

  /// Adding, subtracting, multiplying and dividing with negative numbers.
  negativeNumbers('negative_numbers'),

  /// Ratio: simplifying, scaling, sharing and ratios as fractions.
  ratio('ratio'),

  /// The area and perimeter of rectangles, triangles, L-shapes,
  /// parallelograms and trapeziums.
  areaAndPerimeter('area_and_perimeter'),

  /// Missing angles on lines, around points, in triangles, quadrilaterals
  /// and polygons, and with parallel lines.
  angles('angles'),

  /// The radius, diameter, circumference and area of circles and
  /// semicircles.
  circles('circles'),

  /// The mean, median, mode and range of a list of numbers.
  statistics('statistics'),

  /// Powers, square and cube roots, and the index laws.
  powersAndRoots('powers_and_roots'),

  /// Factors, multiples and prime numbers.
  factorsAndPrimes('factors_and_primes'),

  /// Number sequences and their nth term.
  sequences('sequences'),

  /// Expanding brackets, single and double.
  expandingBrackets('expanding_brackets'),

  /// Factorising expressions, up to quadratics.
  factorising('factorising'),

  /// Solving quadratic equations.
  quadraticEquations('quadratic_equations');

  const Topic(this.id);

  @override
  final String id;

  /// Returns the built-in topic with this [id], or `null` if there is none.
  static Topic? fromId(String id) {
    for (final t in values) {
      if (t.id == id) return t;
    }
    return null;
  }
}

/// A topic defined outside this package.
///
/// Prefix the id with your package or organisation to avoid clashing with
/// topics added to this package later, for example `'acme_decimals'`. The id
/// must satisfy [isValidTopicId]; it is checked again when the generator is
/// registered.
@immutable
final class CustomTopic implements TopicKey {
  /// Creates a custom topic with the given [id].
  const CustomTopic(this.id);

  @override
  final String id;

  @override
  bool operator ==(Object other) => other is CustomTopic && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'CustomTopic($id)';
}
