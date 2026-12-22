import 'package:deux_lapins/features/journals/domain/models/journal.dart';

abstract class JournalRepository {
  Future<List<PublicJournal>> getJournals();
  Future<PublicJournal> getJournal(String id);
}
