import 'dart:convert';

class ApiClientException implements Exception {
  ApiClientException(this.message);
  final String message;

  @override
  String toString() => message;
}

class ApiErrorParser {
  ApiErrorParser._();

  static const _priorityKeys = ['usererror', 'forbidden', 'servererror'];

  static String? messageFromBody(String body) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return null;

    dynamic decoded;
    try {
      decoded = jsonDecode(trimmed);
    } catch (_) {
      // Nije JSON (npr. BadRequest("tekst")), ali ne smije biti HTML stranica.
      if (trimmed.startsWith('<') || trimmed.length > 300) return null;
      return trimmed;
    }

    if (decoded is String) return _text(decoded);
    if (decoded is! Map) return null;

    final map = _lowerKeys(decoded);

    final root = _text(map['message']);
    if (root != null) return root;

    final errors = map['errors'];
    if (errors is Map) {
      final errMap = _lowerKeys(errors);
      final parts = <String>[];

      for (final key in _priorityKeys) {
        parts.addAll(_messagesFromValue(errMap[key]));
      }
      for (final entry in errMap.entries) {
        if (_priorityKeys.contains(entry.key)) continue;
        parts.addAll(_messagesFromValue(entry.value));
      }

      final unique = parts.toSet().toList();
      if (unique.isNotEmpty) return unique.join('\n');
    } else if (errors != null) {
      final list = _messagesFromValue(errors);
      if (list.isNotEmpty) return list.join('\n');
    }

    // ProblemDetails i slični oblici; title ide zadnji jer je često generičan.
    return _text(map['detail']) ?? _text(map['error']) ?? _text(map['title']);
  }

  static Map<String, dynamic> _lowerKeys(Map source) => {
    for (final e in source.entries) e.key.toString().toLowerCase(): e.value,
  };

  static String? _text(dynamic v) {
    if (v is! String) return null;
    final s = v.trim();
    return s.isEmpty ? null : s;
  }

  static List<String> _messagesFromValue(dynamic v) {
    if (v is List) {
      return v
          .map((e) => e.toString().trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    if (v is String) {
      final s = v.trim();
      return s.isEmpty ? [] : [s];
    }
    return [];
  }
}
