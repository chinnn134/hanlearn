import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'hsk_exam_models.dart';

abstract class HskExamRepository {
  Future<List<HskExamSet>> listExams({
    required int level,
    required HskSkill skill,
  });

  Future<HskExamSet?> findById(String examId);
}

class AssetHskExamRepository implements HskExamRepository {
  AssetHskExamRepository({this.assetPath = 'assets/hsk/hsk_exams.json'});

  final String assetPath;
  List<HskExamSet>? _cache;

  Future<List<HskExamSet>> _loadAll() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final list = decoded['exams'] as List<dynamic>? ?? const [];
    return _cache = list
        .map((e) => HskExamSet.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<List<HskExamSet>> listExams({
    required int level,
    required HskSkill skill,
  }) async {
    final all = await _loadAll();
    return all
        .where((exam) => exam.level == level && exam.skill == skill)
        .toList(growable: false);
  }

  @override
  Future<HskExamSet?> findById(String examId) async {
    final all = await _loadAll();
    for (final exam in all) {
      if (exam.id == examId) return exam;
    }
    return null;
  }
}

final hskExamRepositoryProvider = Provider<HskExamRepository>(
  (ref) => AssetHskExamRepository(),
);
