import 'package:flutter/foundation.dart';

enum HskSkill {
  reading('reading', 'Phần Đọc'),
  writing('writing', 'Phần Viết');

  const HskSkill(this.id, this.label);

  final String id;
  final String label;

  static HskSkill fromId(String id) =>
      values.firstWhere((e) => e.id == id, orElse: () => HskSkill.reading);
}

@immutable
class HskReadingQuestion {
  const HskReadingQuestion({
    required this.id,
    required this.prompt,
    this.passage,
    required this.options,
    required this.correctOption,
    this.explanation,
  });

  final String id;
  final String prompt;
  final String? passage;
  final Map<String, String> options;
  final String correctOption;
  final String? explanation;

  factory HskReadingQuestion.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'] as Map<String, dynamic>;
    return HskReadingQuestion(
      id: json['id'] as String,
      prompt: json['prompt'] as String,
      passage: json['passage'] as String?,
      options: rawOptions.map((key, value) => MapEntry(key, value.toString())),
      correctOption: json['correctOption'] as String,
      explanation: json['explanation'] as String?,
    );
  }
}

@immutable
class HskWritingQuestion {
  const HskWritingQuestion({
    required this.id,
    required this.prompt,
    required this.tokens,
    required this.correctOrder,
    this.explanation,
  });

  final String id;
  final String prompt;
  final List<String> tokens;
  final List<String> correctOrder;
  final String? explanation;

  String get correctSentence => correctOrder.join('');

  factory HskWritingQuestion.fromJson(Map<String, dynamic> json) {
    return HskWritingQuestion(
      id: json['id'] as String,
      prompt: json['prompt'] as String,
      tokens: (json['tokens'] as List<dynamic>).cast<String>(),
      correctOrder: (json['correctOrder'] as List<dynamic>).cast<String>(),
      explanation: json['explanation'] as String?,
    );
  }
}

@immutable
class HskExamSet {
  const HskExamSet({
    required this.id,
    required this.level,
    required this.skill,
    required this.title,
    required this.durationMinutes,
    this.readingQuestions = const [],
    this.writingQuestions = const [],
  });

  final String id;
  final int level;
  final HskSkill skill;
  final String title;
  final int durationMinutes;
  final List<HskReadingQuestion> readingQuestions;
  final List<HskWritingQuestion> writingQuestions;

  int get totalQuestions => skill == HskSkill.reading
      ? readingQuestions.length
      : writingQuestions.length;

  factory HskExamSet.fromJson(Map<String, dynamic> json) {
    final skill = HskSkill.fromId(json['skill'] as String);
    final rawQuestions = json['questions'] as List<dynamic>? ?? const [];
    return HskExamSet(
      id: json['id'] as String,
      level: json['level'] as int,
      skill: skill,
      title: json['title'] as String,
      durationMinutes: json['durationMinutes'] as int? ?? 20,
      readingQuestions: skill == HskSkill.reading
          ? rawQuestions
                .map(
                  (e) => HskReadingQuestion.fromJson(e as Map<String, dynamic>),
                )
                .toList(growable: false)
          : const [],
      writingQuestions: skill == HskSkill.writing
          ? rawQuestions
                .map(
                  (e) => HskWritingQuestion.fromJson(e as Map<String, dynamic>),
                )
                .toList(growable: false)
          : const [],
    );
  }
}

@immutable
class HskExamResult {
  const HskExamResult({
    required this.id,
    required this.examId,
    required this.examTitle,
    required this.level,
    required this.skill,
    required this.score,
    required this.totalQuestions,
    required this.createdAt,
    this.answers = const {},
  });

  final String id;
  final String examId;
  final String examTitle;
  final int level;
  final HskSkill skill;
  final int score;
  final int totalQuestions;
  final DateTime createdAt;
  final Map<String, String> answers;
}
