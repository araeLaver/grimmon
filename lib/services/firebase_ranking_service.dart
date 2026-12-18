import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/school_ranking.dart';

/// Zero-crash hybrid Cloud Firestore REST client for real-time national school rankings.
/// Works seamlessly when a Firebase Project ID is configured in Settings,
/// and stays gracefully offline/local when unconfigured.
class FirebaseRankingService {
  static Uri _collectionUri(String projectId) => Uri.parse(
        'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents/schools?pageSize=100',
      );

  static Uri _documentUri(String projectId, String docId) => Uri.parse(
        'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents/schools/$docId',
      );

  static Future<List<SchoolEntry>?> fetchLeaderboard(String projectId) async {
    final trimmed = projectId.trim();
    if (trimmed.isEmpty) return null;
    try {
      final response = await http
          .get(_collectionUri(trimmed))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final docs = decoded['documents'] as List<dynamic>?;
      if (docs == null) return [];

      final results = <SchoolEntry>[];
      for (final rawDoc in docs) {
        final doc = rawDoc as Map<String, dynamic>;
        final fullName = doc['name'] as String? ?? '';
        final id = fullName.split('/').last;
        final fields = doc['fields'] as Map<String, dynamic>? ?? {};

        final name = _strField(fields, 'name');
        if (name == null || name.isEmpty) continue;

        results.add(
          SchoolEntry(
            id: id,
            name: name,
            region: _strField(fields, 'region') ?? '전국',
            level: SchoolLevel.fromName(_strField(fields, 'level')),
            score: _intField(fields, 'score') ?? 0,
            memberCount: _intField(fields, 'memberCount') ?? 1,
          ),
        );
      }
      return results;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> upsertSchool(
    String projectId,
    SchoolEntry school,
  ) async {
    final trimmed = projectId.trim();
    if (trimmed.isEmpty) return false;
    try {
      final body = jsonEncode({
        'fields': {
          'name': {'stringValue': school.name},
          'region': {'stringValue': school.region},
          'level': {'stringValue': school.level.name},
          'score': {'integerValue': school.score.toString()},
          'memberCount': {'integerValue': school.memberCount.toString()},
        },
      });
      final response = await http
          .patch(
            _documentUri(trimmed, school.id),
            headers: {'Content-Type': 'application/json'},
            body: body,
          )
          .timeout(const Duration(seconds: 8));
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  static String? _strField(Map<String, dynamic> fields, String key) {
    final map = fields[key] as Map<String, dynamic>?;
    return map?['stringValue'] as String?;
  }

  static int? _intField(Map<String, dynamic> fields, String key) {
    final map = fields[key] as Map<String, dynamic>?;
    final raw = map?['integerValue'];
    if (raw is int) return raw;
    if (raw is String) return int.tryParse(raw);
    return null;
  }
}
