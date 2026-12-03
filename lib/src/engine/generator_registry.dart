import '../core/question_generator.dart';
import '../core/topic.dart';
import 'question_id.dart';

/// The generators a `MathsGenerator` can use, one per topic id.
final class GeneratorRegistry {
  /// Creates a registry containing [generators].
  ///
  /// Throws an [ArgumentError] if two of them share a topic id or if one is
  /// invalid (see [register]).
  GeneratorRegistry([Iterable<QuestionGenerator> generators = const []]) {
    generators.forEach(register);
  }

  final Map<String, QuestionGenerator> _generators = {};

  /// Adds [generator].
  ///
  /// Throws an [ArgumentError] if its topic id is already registered (use
  /// [replace] to swap a generator deliberately), or if its topic id or
  /// variant is malformed.
  void register(QuestionGenerator generator) {
    final id = _validate(generator);
    if (_generators.containsKey(id)) {
      throw ArgumentError.value(
        id,
        'generator',
        'a generator for this topic is already registered; '
            'use replace() to swap it',
      );
    }
    _generators[id] = generator;
  }

  /// Replaces the generator for [generator]'s topic, or adds it if there is
  /// none. Use this to change a built-in generator's options.
  ///
  /// Throws an [ArgumentError] if its topic id or variant is malformed.
  void replace(QuestionGenerator generator) {
    _generators[_validate(generator)] = generator;
  }

  /// Removes the generator for [topic]. Returns whether one was registered.
  bool unregister(TopicKey topic) => _generators.remove(topic.id) != null;

  /// Whether a generator is registered for [topic].
  bool contains(TopicKey topic) => _generators.containsKey(topic.id);

  /// The generator for [topic].
  ///
  /// Throws an [ArgumentError] if none is registered.
  QuestionGenerator operator [](TopicKey topic) => byId(topic.id);

  /// The generator registered for the topic id [topicId].
  ///
  /// Throws an [ArgumentError] if none is registered.
  QuestionGenerator byId(String topicId) {
    final generator = _generators[topicId];
    if (generator == null) {
      throw ArgumentError.value(
        topicId,
        'topic',
        'no generator is registered for this topic '
            '(registered: ${_generators.keys.join(', ')})',
      );
    }
    return generator;
  }

  /// The registered topic ids, in registration order.
  List<String> get topicIds => List.unmodifiable(_generators.keys);

  /// The registered generators, in registration order.
  List<QuestionGenerator> get generators =>
      List.unmodifiable(_generators.values);

  static String _validate(QuestionGenerator generator) {
    final id = generator.topic.id;
    checkTopicId(id, 'generator.topic.id');
    final variant = generator.variant;
    if (!isValidVariant(variant)) {
      throw ArgumentError.value(
        variant,
        'generator.variant',
        'must be empty or match ^[a-z0-9][a-z0-9._-]*\$',
      );
    }
    return id;
  }
}
