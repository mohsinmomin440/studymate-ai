import 'package:flutter/material.dart';

/// Plain data classes that mirror Supabase rows.
/// Each has `fromMap` (database → app) and, where the app writes it,
/// `toMap` (app → database).

DateTime? _date(Object? value) =>
    value == null ? null : DateTime.parse(value as String).toLocal();

class Profile {
  const Profile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.dailyTargetMinutes,
    this.weeklyGoalHours = 14,
    this.avatarUrl,
    this.bio = '',
    this.college = '',
    this.course = '',
    this.semester,
  });

  final String id;
  final String email;
  final String fullName;
  final int dailyTargetMinutes;
  final int weeklyGoalHours;

  /// Signed URL of the photo in the private `avatars` bucket (null = no photo).
  final String? avatarUrl;
  final String bio;
  final String college;
  final String course;
  final int? semester;

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  String get initial => fullName.trim().isEmpty ? '?' : fullName.trim()[0].toUpperCase();

  /// e.g. "BCA · Sem 6 · ABC College" (only the parts that are filled in).
  String get academicLine => [
        if (course.isNotEmpty) course,
        if (semester != null) 'Sem $semester',
        if (college.isNotEmpty) college,
      ].join(' · ');

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
        id: m['id'] as String,
        email: m['email'] as String? ?? '',
        fullName: m['full_name'] as String? ?? 'Student',
        dailyTargetMinutes: m['daily_study_target_minutes'] as int? ?? 120,
        weeklyGoalHours: m['weekly_study_goal_hours'] as int? ?? 14,
        avatarUrl: m['avatar_url'] as String?,
        bio: m['bio'] as String? ?? '',
        college: m['college'] as String? ?? '',
        course: m['course'] as String? ?? '',
        semester: m['semester'] as int?,
      );
}

class Subject {
  const Subject({
    required this.id,
    required this.name,
    this.description = '',
    required this.color,
    this.iconName = 'book',
  });

  final String id;
  final String name;
  final String description;
  final Color color;
  final String iconName;

  factory Subject.fromMap(Map<String, dynamic> m) => Subject(
        id: m['id'] as String,
        name: m['name'] as String,
        description: m['description'] as String? ?? '',
        color: Color((m['color_hex'] as num).toInt()),
        iconName: m['icon_name'] as String? ?? 'book',
      );

  Map<String, dynamic> toMap() => {
        'name': name.trim(),
        'description': description.trim(),
        'color_hex': color.toARGB32(),
        'icon_name': iconName,
      };
}

enum Priority {
  low('Low', Color(0xFF6FBF4E)),
  medium('Medium', Color(0xFF34A0A2)),
  high('High', Color(0xFF5A4EFC));

  const Priority(this.label, this.color);
  final String label;
  final Color color;

  static Priority parse(Object? value) =>
      Priority.values.firstWhere((p) => p.name == value, orElse: () => Priority.medium);
}

class Task {
  const Task({
    required this.id,
    required this.title,
    this.description = '',
    this.subjectId,
    this.priority = Priority.medium,
    this.dueAt,
    this.isCompleted = false,
    this.completedAt,
    this.reminder = false,
  });

  final String id;
  final String title;
  final String description;
  final String? subjectId;
  final Priority priority;
  final DateTime? dueAt;
  final bool isCompleted;
  final DateTime? completedAt;
  final bool reminder;

  bool get isOverdue =>
      !isCompleted && dueAt != null && dueAt!.isBefore(DateTime.now());

  factory Task.fromMap(Map<String, dynamic> m) => Task(
        id: m['id'] as String,
        title: m['title'] as String,
        description: m['description'] as String? ?? '',
        subjectId: m['subject_id'] as String?,
        priority: Priority.parse(m['priority']),
        dueAt: _date(m['due_at']),
        isCompleted: m['is_completed'] as bool? ?? false,
        completedAt: _date(m['completed_at']),
        reminder: m['reminder_enabled'] as bool? ?? false,
      );

  Map<String, dynamic> toMap() => {
        'title': title.trim(),
        'description': description.trim(),
        'subject_id': subjectId,
        'priority': priority.name,
        'due_at': dueAt?.toUtc().toIso8601String(),
        'reminder_enabled': reminder,
      };
}

class Exam {
  const Exam({
    required this.id,
    required this.title,
    this.subjectId,
    required this.subjectName,
    required this.examAt,
    this.location,
  });

  final String id;
  final String title;
  final String? subjectId;
  final String subjectName;
  final DateTime examAt;
  final String? location;

  /// Whole days from today until the exam day (0 = today).
  int get daysLeft {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(examAt.year, examAt.month, examAt.day);
    return day.difference(today).inDays;
  }

  factory Exam.fromMap(Map<String, dynamic> m) => Exam(
        id: m['id'] as String,
        title: m['title'] as String,
        subjectId: m['subject_id'] as String?,
        subjectName: m['subject_name'] as String? ?? '',
        examAt: _date(m['exam_at'])!,
        location: m['location'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'title': title.trim(),
        'subject_id': subjectId,
        'subject_name': subjectName,
        'exam_at': examAt.toUtc().toIso8601String(),
        'location': (location?.trim().isEmpty ?? true) ? null : location!.trim(),
      };
}

enum NoteType { note, pdf }

class Note {
  const Note({
    required this.id,
    required this.title,
    this.subjectId,
    required this.type,
    this.body = '',
    this.extractedText = '',
    this.storagePath,
    this.sizeBytes = 0,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String? subjectId;
  final NoteType type;
  final String body;
  final String extractedText;
  final String? storagePath;
  final int sizeBytes;
  final DateTime updatedAt;

  /// The text the AI works with.
  String get content => type == NoteType.pdf ? extractedText : body;

  factory Note.fromMap(Map<String, dynamic> m) => Note(
        id: m['id'] as String,
        title: m['title'] as String,
        subjectId: m['subject_id'] as String?,
        type: m['doc_type'] == 'pdf' ? NoteType.pdf : NoteType.note,
        body: m['body_text'] as String? ?? '',
        extractedText: m['extracted_text'] as String? ?? '',
        storagePath: m['storage_path'] as String?,
        sizeBytes: (m['size_bytes'] as num?)?.toInt() ?? 0,
        updatedAt: _date(m['updated_at']) ?? DateTime.now(),
      );
}

class NoteSummary {
  const NoteSummary({required this.summary, required this.keyPoints});

  final String summary;
  final List<String> keyPoints;

  factory NoteSummary.fromMap(Map<String, dynamic> m) => NoteSummary(
        summary: (m['summary_text'] ?? m['summary']) as String? ?? '',
        keyPoints: ((m['key_points'] ?? m['keyPoints']) as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}

class Deck {
  const Deck({
    required this.id,
    required this.title,
    this.subjectId,
    this.cardCount = 0,
    this.dueCount = 0,
  });

  final String id;
  final String title;
  final String? subjectId;
  final int cardCount;
  final int dueCount;

  Deck withCounts(int cards, int due) => Deck(
        id: id,
        title: title,
        subjectId: subjectId,
        cardCount: cards,
        dueCount: due,
      );

  factory Deck.fromMap(Map<String, dynamic> m) => Deck(
        id: m['id'] as String,
        title: m['title'] as String,
        subjectId: m['subject_id'] as String?,
      );
}

class Flashcard {
  const Flashcard({
    required this.id,
    required this.deckId,
    required this.front,
    required this.back,
    this.repetitions = 0,
    this.intervalDays = 1,
    this.easeFactor = 2.5,
    this.nextReviewAt,
  });

  final String id;
  final String deckId;
  final String front;
  final String back;
  final int repetitions;
  final int intervalDays;
  final double easeFactor;
  final DateTime? nextReviewAt;

  bool get isDue => nextReviewAt == null || !nextReviewAt!.isAfter(DateTime.now());

  factory Flashcard.fromMap(Map<String, dynamic> m) => Flashcard(
        id: m['id'] as String,
        deckId: m['deck_id'] as String,
        front: m['front_text'] as String,
        back: m['back_text'] as String,
        repetitions: m['repetitions'] as int? ?? 0,
        intervalDays: m['interval_days'] as int? ?? 1,
        easeFactor: (m['ease_factor'] as num?)?.toDouble() ?? 2.5,
        nextReviewAt: _date(m['next_review_at']),
      );
}

class StudySession {
  const StudySession({
    required this.id,
    this.subjectId,
    required this.minutes,
    required this.endedAt,
  });

  final String id;
  final String? subjectId;
  final int minutes;
  final DateTime endedAt;

  factory StudySession.fromMap(Map<String, dynamic> m) => StudySession(
        id: m['id'] as String,
        subjectId: m['subject_id'] as String?,
        minutes: m['duration_minutes'] as int,
        endedAt: _date(m['ended_at'])!,
      );
}

class PlanBlock {
  const PlanBlock({
    this.id,
    required this.dayLabel,
    required this.timeRange,
    required this.title,
    required this.subjectName,
    required this.minutes,
    required this.type,
    this.subjectId,
    this.isCompleted = false,
  });

  final String? id;
  final String? subjectId;
  final String dayLabel;
  final String timeRange;
  final String title;
  final String subjectName;
  final int minutes;
  final String type; // study | revision | break | recovery
  final bool isCompleted;

  /// From the AI response (camelCase keys).
  factory PlanBlock.fromAi(Map<String, dynamic> m) => PlanBlock(
        dayLabel: m['dayLabel'] as String,
        timeRange: m['timeRange'] as String,
        title: m['title'] as String,
        subjectName: m['subjectName'] as String? ?? '',
        minutes: (m['durationMinutes'] as num).toInt(),
        type: m['sessionType'] as String? ?? 'study',
      );

  /// From the study_plan_items table.
  factory PlanBlock.fromMap(Map<String, dynamic> m) => PlanBlock(
        id: m['id'] as String,
        subjectId: m['subject_id'] as String?,
        dayLabel: m['day_label'] as String,
        timeRange: m['time_range'] as String,
        title: m['title'] as String,
        subjectName: '',
        minutes: m['duration_minutes'] as int,
        type: m['session_type'] as String? ?? 'study',
        isCompleted: m['is_completed'] as bool? ?? false,
      );
}

class StudyPlan {
  const StudyPlan({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.blocks,
  });

  final String id;
  final String title;
  final DateTime createdAt;
  final List<PlanBlock> blocks;
}
