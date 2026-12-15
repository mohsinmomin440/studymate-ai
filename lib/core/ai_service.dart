import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import 'supabase.dart';

/// Calls the Gemini-powered Supabase Edge Functions.
/// The Gemini API key lives only on the server, never in the app.
class AiService {
  const AiService._();

  static Future<Map<String, dynamic>> _call(String fn, Map<String, dynamic> body) async {
    final res = await db.functions
        .invoke(fn, body: body)
        .timeout(const Duration(seconds: 90));
    final raw = res.data;
    if (raw is Map && raw['ok'] == true && raw['data'] is Map) {
      return Map<String, dynamic>.from(raw['data'] as Map);
    }
    final message = raw is Map && raw['error'] is Map ? raw['error']['message'] : null;
    throw FunctionException(
      status: res.status,
      details: {'error': {'message': message ?? 'AI returned an unexpected response.'}},
    );
  }

  /// Summarises a note and indexes it for "Ask AI" (RAG).
  static Future<NoteSummary> summarize(String noteId) async {
    final data = await _call('summarize-document', {'documentId': noteId});
    return NoteSummary.fromMap(data);
  }

  /// Answers a question using only the note's content.
  static Future<({String answer, bool grounded})> ask(String noteId, String question) async {
    final data = await _call('document-question-answering', {
      'documentId': noteId,
      'question': question,
    });
    return (
      answer: data['answer'] as String,
      grounded: data['groundedInDocument'] as bool? ?? true,
    );
  }

  static Future<List<({String front, String back})>> flashcards({
    required String topic,
    required String sourceText,
    int count = 10,
  }) async {
    final data = await _call('generate-flashcards', {
      'topic': topic,
      'sourceText': sourceText.length > 12000 ? sourceText.substring(0, 12000) : sourceText,
      'count': count,
    });
    return (data['cards'] as List)
        .cast<Map>()
        .map((c) => (front: c['front'] as String, back: c['back'] as String))
        .toList();
  }

  static Future<({String title, List<PlanBlock> blocks})> studyPlan({
    required double dailyHours,
    required bool weekly,
    required String goal,
    required List<String> subjects,
    required List<String> weakSubjects,
    required List<String> pendingTasks,
    required List<String> upcomingExams,
  }) async {
    final data = await _call('generate-study-plan', {
      'dailyHours': dailyHours,
      'horizon': weekly ? 'weekly' : 'daily',
      'dailyGoal': goal,
      'subjects': subjects,
      'weakSubjects': weakSubjects,
      'pendingTasks': pendingTasks,
      'upcomingExams': upcomingExams,
    });
    return (
      title: data['title'] as String,
      blocks: (data['blocks'] as List)
          .map((b) => PlanBlock.fromAi(Map<String, dynamic>.from(b as Map)))
          .toList(),
    );
  }
}
