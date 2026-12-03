/// Helpers for JSON-safe metadata: validation, deep copies and deep
/// equality, written by hand so the package needs no `collection` dependency.
library;

/// Throws an [ArgumentError] unless [value] is JSON-safe: an `int`, a
/// `String`, a `bool`, or a `List` / `Map<String, …>` of those.
///
/// `null` is not allowed anywhere, so metadata never has ambiguous missing
/// values. Doubles are not allowed either: `1.0` encodes as `1.0` on the VM
/// but `1` on the web, which would break byte-for-byte determinism. Store
/// decimals as scaled integers instead. [path] names the location in error
/// messages.
void checkJsonSafe(Object? value, String path) {
  switch (value) {
    case int() || String() || bool():
      return;
    case final List<Object?> list:
      for (var i = 0; i < list.length; i++) {
        checkJsonSafe(list[i], '$path[$i]');
      }
    case final Map<Object?, Object?> map:
      for (final MapEntry(:key, value: v) in map.entries) {
        if (key is! String) {
          throw ArgumentError.value(key, '$path key', 'must be a String');
        }
        checkJsonSafe(v, '$path.$key');
      }
    default:
      throw ArgumentError.value(
        value,
        path,
        'is not JSON-safe (allowed: int, String, bool, '
        'List, Map with String keys; no null)',
      );
  }
}

/// Returns an unmodifiable deep copy of a JSON-safe [value].
Object deepFreeze(Object value) => switch (value) {
      final List<Object?> list =>
        List<Object>.unmodifiable(list.map((e) => deepFreeze(e!))),
      final Map<Object?, Object?> map => Map<String, Object>.unmodifiable({
          for (final MapEntry(:key, value: v) in map.entries)
            key! as String: deepFreeze(v!),
        }),
      _ => value,
    };

/// Whether two JSON-safe values are deeply equal. Map key order is ignored.
bool deepEquals(Object? a, Object? b) {
  if (identical(a, b)) return true;
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!deepEquals(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (!b.containsKey(key) || !deepEquals(a[key], b[key])) return false;
    }
    return true;
  }
  return a == b;
}

/// A hash code consistent with [deepEquals].
int deepHash(Object? value) => switch (value) {
      final List<Object?> list => Object.hashAll(list.map(deepHash)),
      final Map<Object?, Object?> map => Object.hashAllUnordered(
          map.entries.map((e) => Object.hash(e.key, deepHash(e.value))),
        ),
      _ => value.hashCode,
    };
