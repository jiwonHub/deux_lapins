import 'package:deux_lapins/core/network/rest_api_client.dart';
import 'package:deux_lapins/features/store_settings/data/models/store_settings_model.dart';
import 'package:deux_lapins/features/store_settings/domain/models/store_settings.dart';
import 'package:deux_lapins/features/store_settings/domain/repositories/store_settings_repository.dart';

class StoreSettingsRepositoryImpl implements StoreSettingsRepository {
  const StoreSettingsRepositoryImpl(this._client);

  final RestApiClient _client;

  @override
  Future<StoreSettings> getSettings() async {
    final response = await _client.get('/store-settings');
    final data = response['data'];
    if (data is! Map) {
      throw const FormatException('쇼핑몰 설정 응답의 data가 객체가 아닙니다.');
    }
    return StoreSettingsModel.fromJson(
      Map<String, dynamic>.from(data),
    ).toEntity();
  }
}