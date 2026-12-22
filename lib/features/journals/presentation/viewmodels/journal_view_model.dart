import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/features/journals/domain/models/journal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final journalCategoryProvider =
NotifierProvider<JournalCategoryViewModel, String>(
  JournalCategoryViewModel.new,
);

class JournalCategoryViewModel extends Notifier<String> {
  @override
  String build() => 'ALL';

  void selectCategory(String category) {
    state = category;
  }
}

final publicJournalsProvider = FutureProvider<List<PublicJournal>>(
  (ref) => ref.watch(journalRepositoryProvider).getJournals(),
);

final publicJournalProvider = FutureProvider.family<PublicJournal, String>(
  (ref, journalId) => ref.watch(journalRepositoryProvider).getJournal(journalId),
);
