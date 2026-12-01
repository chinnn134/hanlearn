import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/firebase_bootstrap.dart';
import 'hsk_exam_models.dart';

abstract class HskResultRepository {
  Future<HskExamResult> saveResult(
    String expectedUid, {
    required String examId,
    required String examTitle,
    required int level,
    required HskSkill skill,
    required int score,
    required int totalQuestions,
    required DateTime completedAt,
    Map<String, String> answers = const {},
  });

  Future<List<HskExamResult>> listResults(String expectedUid, {int limit = 30});
}

class FirestoreHskResultRepository implements HskResultRepository {
  FirestoreHskResultRepository(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _results(String expectedUid) {
    final user = _auth.currentUser;
    if (user == null || user.uid != expectedUid) {
      throw StateError('Phiên đăng nhập đã thay đổi.');
    }
    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('hsk_exam_results');
  }

  @override
  Future<HskExamResult> saveResult(
    String expectedUid, {
    required String examId,
    required String examTitle,
    required int level,
    required HskSkill skill,
    required int score,
    required int totalQuestions,
    required DateTime completedAt,
    Map<String, String> answers = const {},
  }) async {
    final ref = await _results(expectedUid).add({
      'examId': examId,
      'examTitle': examTitle,
      'level': level,
      'skill': skill.id,
      'score': score,
      'totalQuestions': totalQuestions,
      'answers': answers,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return HskExamResult(
      id: ref.id,
      examId: examId,
      examTitle: examTitle,
      level: level,
      skill: skill,
      score: score,
      totalQuestions: totalQuestions,
      createdAt: completedAt.toUtc(),
      answers: Map<String, String>.unmodifiable(answers),
    );
  }

  @override
  Future<List<HskExamResult>> listResults(
    String expectedUid, {
    int limit = 30,
  }) async {
    final snapshot = await _results(expectedUid)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();
    return snapshot.docs
        .map((doc) {
          final data = doc.data();
          final createdAt = data['createdAt'] as Timestamp?;
          final rawAnswers = data['answers'] as Map<String, dynamic>?;
          return HskExamResult(
            id: doc.id,
            examId: data['examId'] as String,
            examTitle: data['examTitle'] as String,
            level: data['level'] as int,
            skill: HskSkill.fromId(data['skill'] as String),
            score: data['score'] as int,
            totalQuestions: data['totalQuestions'] as int,
            createdAt: (createdAt?.toDate() ?? DateTime.now()).toUtc(),
            answers: rawAnswers == null
                ? const {}
                : rawAnswers.map((k, v) => MapEntry(k, v.toString())),
          );
        })
        .toList(growable: false);
  }
}

final hskResultRepositoryProvider = Provider<HskResultRepository>(
  (ref) => FirestoreHskResultRepository(
    FirebaseBootstrap.auth,
    FirebaseBootstrap.firestore,
  ),
);
