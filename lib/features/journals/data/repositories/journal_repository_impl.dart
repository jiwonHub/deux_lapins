import 'package:deux_lapins/core/network/rest_api_client.dart';
import 'package:deux_lapins/features/journals/data/models/journal_api_mapper.dart';
import 'package:deux_lapins/features/journals/domain/models/journal.dart';
import 'package:deux_lapins/features/journals/domain/repositories/journal_repository.dart';

class JournalRepositoryImpl implements JournalRepository {
  const JournalRepositoryImpl(this._client);

  final RestApiClient _client;

  @override
  Future<List<PublicJournal>> getJournals() async {
    final journals = <PublicJournal>[];
    var page = 0;

    while (true) {
      final response = await _client.get(
        '/journals',
        queryParameters: {
          'page': '$page',
          'size': '100',
        },
      );

      final data = response['data'];

      if (data is! List) {
        throw const FormatException(
          '저널 목록의 data가 배열이 아닙니다.',
        );
      }

      journals.addAll(
        data.map((row) => JournalApiMapper.journalFromSummary(
          Map<String, dynamic>.from(row as Map),
        )),
      );

      final meta = response['meta'];
      final totalPages =
      meta is Map ? meta['totalPages'] as num? : null;

      if (data.isEmpty ||
          (totalPages != null &&
              page + 1 >= totalPages.toInt()) ||
          (totalPages == null && data.length < 100)) {
        break;
      }

      page++;
    }

    return journals;
  }
  @override
  Future<PublicJournal> getJournal(String id) async {
    final response = await _client.get(
      '/journals/${Uri.encodeComponent(id)}',
    );

    final data = response['data'];

    if (data is! Map) {
      throw const FormatException(
        '저널 상세의 data가 객체가 아닙니다.',
      );
    }

    return JournalApiMapper.journalFromDetail(
      Map<String, dynamic>.from(data),
    );
  }
}
