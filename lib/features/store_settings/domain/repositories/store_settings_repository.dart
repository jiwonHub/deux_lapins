import 'package:deux_lapins/features/store_settings/domain/models/store_settings.dart';

abstract class StoreSettingsRepository {
  Future<StoreSettings> getSettings();
}