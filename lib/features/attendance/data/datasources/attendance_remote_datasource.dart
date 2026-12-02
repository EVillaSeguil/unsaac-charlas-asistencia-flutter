import '../../../../core/network/api_client.dart';

class AttendanceRemoteDataSource {
  const AttendanceRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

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
