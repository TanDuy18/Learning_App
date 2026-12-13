import 'package:dio/dio.dart';
import 'package:eduquiz/core/network/dio_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:eduquiz/features/class/presentation/lecture_class_page.dart';

class StudentModel {
  final String id;
  final String name;
  final String email;
  final bool isPending;

  const StudentModel({
    required this.id,
    required this.name,
    required this.email,
    this.isPending = false,
  });

  factory StudentModel.fromJson(Map<String, dynamic> json) {
    return StudentModel(
      id: json['id'].toString(),
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      isPending: json['isPending'] ?? false,
    );
  }
}

class StudentSubmissionModel {
  final String studentId;
  final String studentName;
  final String studentEmail;
  final bool isSubmitted;
  final String? submittedAt;
  final double? score;

  const StudentSubmissionModel({
    required this.studentId,
    required this.studentName,
    required this.studentEmail,
    required this.isSubmitted,
    this.submittedAt,
    this.score,
  });

  factory StudentSubmissionModel.fromJson(Map<String, dynamic> json) =>
      StudentSubmissionModel(
        studentId: json['studentId'].toString(),
        studentName: json['studentName'] ?? '',
        studentEmail: json['studentEmail'] ?? '',
        isSubmitted: json['isSubmitted'] ?? false,
        submittedAt: json['submittedAt'],
        score: (json['score'] as num?)?.toDouble(),
      );
}

class ClassAssignmentModel {
  final String id;
  final String title;
  final String statusText;
  final bool isActive;
  final int submitted;
  final int total;

  const ClassAssignmentModel({
    required this.id,
    required this.title,
    required this.statusText,
    required this.isActive,
    required this.submitted,
    required this.total,
  });

  factory ClassAssignmentModel.fromJson(Map<String, dynamic> json) {
    return ClassAssignmentModel(
      id: json['id'].toString(),
      title: json['title'] ?? '',
      statusText: json['statusText'] ?? '',
      isActive: json['isActive'] ?? false,
      submitted: json['submitted'] ?? 0,
      total: json['total'] ?? 0,
    );
  }
}

// ==========================================
// 2. REPOSITORY (Chứa các hàm gọi API)
// ==========================================

class ClassRepository {
  ClassRepository(this._dio);
  final Dio _dio;

  Future<void> createClass({
    required String name,
    required String subjectName,
    required String semester,
  }) async {
    await _dio.post(
      '/classes',
      data: {'name': name, 'subjectName': subjectName, 'semester': semester},
    );
  }

  Future<List<LecturerClassModel>> getClasses() async {
    final res = await _dio.get('/classes');
    final list = res.data as List;
    return list.map((e) => LecturerClassModel.fromJson(e)).toList();
  }

  Future<void> addStudents({
    required String classId,
    required List<String> emails,
  }) async {
    await _dio.post('/classes/$classId/students', data: {'emails': emails});
  }

  Future<List<StudentModel>> getStudents(String classId) async {
    final res = await _dio.get('/classes/$classId/students');
    final list = res.data as List;
    return list.map((e) => StudentModel.fromJson(e)).toList();
  }

  Future<void> removeStudent({
    required String classId,
    required String studentId,
  }) async {
    await _dio.delete('/classes/$classId/students/$studentId');
  }

  Future<List<ClassAssignmentModel>> getAssignments(String classId) async {
    final res = await _dio.get('/classes/$classId/assignments');
    final list = res.data as List;
    return list.map((e) => ClassAssignmentModel.fromJson(e)).toList();
  }

  Future<void> createAssignment({
    required String classId,
    String? quizId,
    required String title,
    required String type,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    await _dio.post(
      '/classes/$classId/assignments',
      data: {
        if (quizId != null) 'quizId': quizId,
        'title': title,
        'type': type,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
      },
    );
  }

  Future<List<StudentSubmissionModel>> getSubmissions(
    String classId,
    String assignmentId,
  ) async {
    final res = await _dio.get(
      '/classes/$classId/assignments/$assignmentId/submissions',
    );
    return (res.data as List)
        .map((e) => StudentSubmissionModel.fromJson(e))
        .toList();
  }

  Future<void> deleteAssignment(String classId, String assignmentId) async {
    await _dio.delete('/classes/$classId/assignments/$assignmentId');
  }

  Future<void> deleteClass(String classId) async {
    await _dio.delete('/classes/$classId');
  }
}

// ==========================================
// 3. PROVIDERS (Khai báo ở dưới cùng)
// ==========================================

final classRepositoryProvider = Provider(
  (ref) => ClassRepository(ref.watch(dioProvider)),
);

final lecturerClassesProvider =
    FutureProvider.autoDispose<List<LecturerClassModel>>((ref) async {
      return ref.watch(classRepositoryProvider).getClasses();
    });

final classStudentsProvider = FutureProvider.autoDispose
    .family<List<StudentModel>, String>((ref, classId) async {
      return ref.watch(classRepositoryProvider).getStudents(classId);
    });

final classAssignmentsProvider = FutureProvider.autoDispose
    .family<List<ClassAssignmentModel>, String>((ref, classId) async {
      return ref.watch(classRepositoryProvider).getAssignments(classId);
    });

final assignmentSubmissionsProvider = FutureProvider.autoDispose
    .family<
      List<StudentSubmissionModel>,
      ({String classId, String assignmentId})
    >((ref, params) async {
      return ref
          .watch(classRepositoryProvider)
          .getSubmissions(params.classId, params.assignmentId);
    });
