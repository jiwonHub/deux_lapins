import 'package:deux_lapins/core/network/rest_api_client.dart';
import 'package:deux_lapins/features/home/data/models/home_api_mapper.dart';
import 'package:deux_lapins/features/home/domain/models/home_content.dart';
import 'package:deux_lapins/features/home/domain/repositories/home_repository.dart';

class HomeRepositoryImpl implements HomeRepository {
  const HomeRepositoryImpl(this._client);

  final RestApiClient _client;

  @override
  Future<PublicHomeContent?> getHomeContent() async {
    final response = await _client.get('/home');
    final data = response['data'];

    if (data == null) return null;
    if (data is! List) {
      throw const ApiRequestException(
        '홈 화면 정보를 불러오지 못했습니다. 다시 시도해주세요.',
      );
    }

    return HomeApiMapper.homeFromSections(data);
  }
}
