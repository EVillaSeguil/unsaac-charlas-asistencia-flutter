import '../../../../core/network/api_client.dart';
import '../models/attendance_model.dart';

class RemoteAttendanceRecord {
  const RemoteAttendanceRecord({
    required this.model,
    this.proofBase64,
  });

  final AttendanceModel model;
  final String? proofBase64;
}

class AttendanceRemoteDataSource {
  const AttendanceRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<RemoteAttendanceRecord>> fetchAttendances({
    String? studentId,
    String? talkId,
  }) async {
    final params = <String>[];
    if (studentId != null && studentId.isNotEmpty) {
      params.add('student_id=${Uri.encodeQueryComponent(studentId)}');
    }
    if (talkId != null && talkId.isNotEmpty) {
      params.add('talk_id=${Uri.encodeQueryComponent(talkId)}');
    }
    final query = params.isEmpty ? '' : '?${params.join('&')}';
    final response = await _apiClient.getJson('/attendances$query');
    final data = (response['data'] as List<dynamic>? ?? []);
    return data.map((raw) {
      final map = raw as Map<String, dynamic>;
      return RemoteAttendanceRecord(
        model: AttendanceModel.fromJson(map),
        proofBase64: map['proof_base64'] as String?,
      );
    }).toList();
  }

  Future<void> syncAttendance(Map<String, dynamic> payload) async {
    await _apiClient.postJson('/attendances/sync', payload);
  }

  Future<void> pushValidation({
    required String attendanceId,
    required Map<String, dynamic> payload,
  }) async {
    await _apiClient.patchJson(
      '/attendances/$attendanceId/validate',
      payload,
    );
  }
}
