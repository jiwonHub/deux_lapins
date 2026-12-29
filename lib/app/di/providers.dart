
import 'package:deux_lapins/features/auth/data/config/kakao_config.dart';
import 'package:deux_lapins/features/account/data/repositories/account_repository_impl.dart';
import 'package:deux_lapins/features/cart/data/repositories/cart_repository_impl.dart';
import 'package:deux_lapins/features/cart/data/repositories/shared_preferences_guest_cart_repository.dart';
import 'package:deux_lapins/features/cart/domain/repositories/guest_cart_repository.dart';
import 'package:deux_lapins/features/products/data/repositories/catalog_repository_impl.dart';
import 'package:deux_lapins/features/products/data/repositories/shared_preferences_search_history_repository.dart';
import 'package:deux_lapins/features/products/domain/repositories/search_history_repository.dart';
import 'package:deux_lapins/features/products/data/repositories/shared_preferences_recently_viewed_repository.dart';
import 'package:deux_lapins/features/products/domain/repositories/recently_viewed_repository.dart';
import 'package:deux_lapins/features/home/data/repositories/home_repository_impl.dart';
import 'package:deux_lapins/features/journals/data/repositories/journal_repository_impl.dart';
import 'package:deux_lapins/features/auth/data/repositories/kakao_auth_repository_impl.dart';
import 'package:deux_lapins/features/auth/data/repositories/email_auth_repository.dart';
import 'package:deux_lapins/features/auth/data/repositories/shared_preferences_remembered_email_repository.dart';
import 'package:deux_lapins/features/auth/domain/repositories/remembered_email_repository.dart';
import 'package:deux_lapins/features/orders/data/repositories/order_repository_impl.dart';
import 'package:deux_lapins/features/payments/data/repositories/payment_repository_impl.dart';
import 'package:deux_lapins/features/payments/domain/repositories/payment_repository.dart';
import 'package:deux_lapins/features/payments/domain/services/payment_window.dart';
import 'package:deux_lapins/features/payments/data/services/payment_window_unsupported.dart'
if (dart.library.js_interop) 'package:deux_lapins/features/payments/data/services/payment_window_web.dart';
import 'package:deux_lapins/features/inquiries/data/repositories/inquiry_repository_impl.dart';
import 'package:deux_lapins/core/network/rest_api_client.dart';
import 'package:deux_lapins/features/store_settings/data/repositories/store_settings_repository_impl.dart';
import 'package:deux_lapins/features/store_settings/domain/repositories/store_settings_repository.dart';
import 'package:deux_lapins/features/wishlist/data/repositories/wishlist_repository_impl.dart';
import 'package:deux_lapins/features/account/domain/repositories/account_repository.dart';
import 'package:deux_lapins/features/auth/domain/repositories/auth_repository.dart';
import 'package:deux_lapins/features/cart/domain/repositories/cart_repository.dart';
import 'package:deux_lapins/features/products/domain/repositories/catalog_repository.dart';
import 'package:deux_lapins/features/home/domain/repositories/home_repository.dart';
import 'package:deux_lapins/features/journals/domain/repositories/journal_repository.dart';
import 'package:deux_lapins/features/orders/domain/repositories/order_repository.dart';
import 'package:deux_lapins/features/inquiries/domain/repositories/inquiry_repository.dart';
import 'package:deux_lapins/features/wishlist/domain/repositories/wishlist_repository.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:deux_lapins/features/auth/data/services/shared_preferences_session_token_store.dart';
import 'package:shared_preferences/shared_preferences.dart';


final restApiClientProvider = Provider<RestApiClient>(
      (ref) => RestApiClient(
    SharedPreferencesSessionTokenStore(SharedPreferencesAsync()),
  ),
);

final homeRepositoryProvider = Provider<HomeRepository>(
  (ref) => HomeRepositoryImpl(ref.watch(restApiClientProvider)),
);

final journalRepositoryProvider = Provider<JournalRepository>(
  (ref) => JournalRepositoryImpl(ref.watch(restApiClientProvider)),
);

final storeSettingsRepositoryProvider = Provider<StoreSettingsRepository>(
      (ref) => StoreSettingsRepositoryImpl(ref.watch(restApiClientProvider)),
);

final catalogRepositoryProvider = Provider<CatalogRepository>(
      (ref) => CatalogRepositoryImpl(ref.watch(restApiClientProvider)),
);

final searchHistoryRepositoryProvider =
Provider<SearchHistoryRepository>(
      (ref) => SharedPreferencesSearchHistoryRepository(
    SharedPreferencesAsync(),
  ),
);

final recentlyViewedRepositoryProvider =
Provider<RecentlyViewedRepository>(
      (ref) => SharedPreferencesRecentlyViewedRepository(
    SharedPreferencesAsync(),
  ),
);

final guestCartRepositoryProvider = Provider<GuestCartRepository>(
      (ref) => SharedPreferencesGuestCartRepository(
    SharedPreferencesAsync(),
  ),
);

final cartRepositoryProvider = Provider<CartRepository>(
  (ref) => CartRepositoryImpl(ref.watch(restApiClientProvider),
      ref.watch(catalogRepositoryProvider), ref.watch(storeSettingsRepositoryProvider)),
);

final accountRepositoryProvider = Provider<AccountRepository>(
      (ref) => AccountRepositoryImpl(
    ref.watch(restApiClientProvider),
    ref.read(orderRepositoryProvider),
  ),
);

final inquiryRepositoryProvider = Provider<InquiryRepository>(
      (ref) => InquiryRepositoryImpl(ref.watch(restApiClientProvider)),
);

final orderRepositoryProvider = Provider<OrderRepository>(
      (ref) => OrderRepositoryImpl(ref.watch(restApiClientProvider)),
);

final paymentRepositoryProvider = Provider<PaymentRepository>(
      (ref) => PaymentRepositoryImpl(ref.watch(restApiClientProvider)),
);

final paymentWindowProvider = Provider<PaymentWindow>(
      (ref) => PaymentWindowImpl(),
);

final wishlistRepositoryProvider = Provider<WishlistRepository>(
  (ref) => WishlistRepositoryImpl(ref.watch(restApiClientProvider)),
);

final emailAuthRepositoryProvider = Provider<EmailAuthRepository>(
      (ref) => EmailAuthRepository(ref.watch(restApiClientProvider)),
);

final rememberedEmailRepositoryProvider =
Provider<RememberedEmailRepository>(
      (ref) => SharedPreferencesRememberedEmailRepository(
    SharedPreferencesAsync(),
  ),
);

final kakaoConfigProvider = Provider<KakaoConfig>(
  (ref) => const KakaoConfig.empty(),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => KakaoAuthRepositoryImpl(ref.read(kakaoConfigProvider)),
);
