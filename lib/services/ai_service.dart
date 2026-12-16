import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../models/change_suggestion.dart';
import '../models/polish_profile.dart';

class AiUnavailableException implements Exception {
  const AiUnavailableException(this.message);
  final String message;
  @override
  String toString() => message;
}

class AiService {
  static const _enabled = bool.fromEnvironment('CRAFTMYCV_ENABLE_AI');
  static const _offline = bool.fromEnvironment('CRAFTMYCV_OFFLINE_PREVIEW');
  static const _polishUrl = String.fromEnvironment('CRAFTMYCV_POLISH_URL');
  static const _coverUrl = String.fromEnvironment('CRAFTMYCV_COVER_LETTER_URL');

  static Uri? _endpoint(String value) {
    final uri = Uri.tryParse(value);
    if (!_enabled ||
        _offline ||
        uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    return uri;
  }

  static bool get polishAvailable => _endpoint(_polishUrl) != null;
  static bool get coverLetterAvailable => _endpoint(_coverUrl) != null;

  static Future<Map<String, dynamic>> _send(
    String address,
    Map<String, Object?> payload,
  ) async {
    final uri = _endpoint(address);
    if (uri == null) {
      throw const AiUnavailableException('AI isn’t available in this build.');
    }
    final user = FirebaseAuth.instance.currentUser;
    final token = await user?.getIdToken();
    if (token == null || token.isEmpty) {
      throw const AiUnavailableException('Sign in to get AI suggestions.');
    }
    http.Response response;
    try {
      response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 45));
    } on TimeoutException {
      throw const AiUnavailableException(
        'The request timed out. Please try again.',
      );
    } on http.ClientException {
      throw const AiUnavailableException('Couldn’t reach the AI service.');
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const AiUnavailableException(
        'Sign in again to get AI suggestions.',
      );
    }
    if (response.statusCode == 429) {
      throw const AiUnavailableException('You’ve reached today’s AI limit.');
    }
    if (response.statusCode != 200) {
      throw const AiUnavailableException(
        'AI is unavailable right now. Please try again later.',
      );
    }
    final data = jsonDecode(response.body);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid response');
    }
    return data;
  }

  static Future<List<ChangeSuggestion>> draftChanges({
    required String rawText,
    required PolishProfile profile,
    required List<String> areas,
    required String userInstruction,
  }) async {
    final response = await _send(_polishUrl, {
      'rawText': rawText,
      'profile': profile.toJson(),
      'areas': areas,
      'instruction': userInstruction,
    });
    final changes = response['changes'];
    if (changes is! List) throw const FormatException('Invalid suggestions');
    return changes
        .whereType<Map<String, dynamic>>()
        .where(
          (change) => [
            'id',
            'scope',
            'before',
            'after',
            'rationale',
          ].every((key) => change[key] is String),
        )
        .map(ChangeSuggestion.fromJson)
        .toList();
  }

  static Future<String> generateCoverLetter({
    required String jobTitle,
    required String company,
    required String description,
  }) async {
    final response = await _send(_coverUrl, {
      'jobTitle': jobTitle,
      'company': company,
      'description': description,
    });
    final letter = response['letter'];
    if (letter is! String || letter.trim().isEmpty) {
      throw const FormatException('Invalid letter');
    }
    return letter;
  }
}
