import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/features/store_settings/domain/models/store_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class StoreSettingsViewModel extends AsyncNotifier<StoreSettings> {
  @override
  Future<StoreSettings> build() {
    return ref.watch(storeSettingsRepositoryProvider).getSettings();
  }
}

final storeSettingsViewModelProvider =
AsyncNotifierProvider<StoreSettingsViewModel, StoreSettings>(
  StoreSettingsViewModel.new,
);