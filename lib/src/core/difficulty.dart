/// How hard a question is.
///
/// Each generator documents what each level means for its topic (number
/// ranges, number of steps). Difficulties are serialised by [name] (for
/// example `"easy"`), never by `index`.
enum Difficulty {
  /// The simplest questions for a topic.
  easy,

  /// Questions of moderate difficulty.
  medium,

  /// The most demanding questions for a topic.
  hard;

  /// Returns the difficulty whose [name] is [name].
  ///
  /// Throws a [FormatException] for unknown names.
  static Difficulty fromName(String name) {
    for (final d in values) {
      if (d.name == name) return d;
    }
    throw FormatException('Unknown difficulty "$name"');
  }
}
