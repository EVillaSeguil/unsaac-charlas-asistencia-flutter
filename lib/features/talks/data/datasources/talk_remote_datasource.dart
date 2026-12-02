import '../../../../core/network/api_client.dart';
import '../models/talk_model.dart';

class TalkRemoteDataSource {
  const TalkRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<TalkModel>> fetchTalks() async {
    final response = await _apiClient.getJson('/talks');
    final data = (response['data'] as List<dynamic>? ?? []);
    return data
        .map((item) => TalkModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<TalkModel> pushTalk(TalkModel talk, {required bool isUpdate}) async {
    final response = isUpdate
        ? await _apiClient.putJson('/talks/${talk.id}', talk.toJson())
        : await _apiClient.postJson('/talks', talk.toJson());
    final data = response['data'] as Map<String, dynamic>?;
    if (data == null) return talk;
    return TalkModel.fromJson(data);
  }
}
