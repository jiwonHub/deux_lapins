import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class WishlistState {
  const WishlistState({
    this.products = const [],
    this.loading = false,
    this.saving = false,
    this.errorMessage,
  });

  final List<Product> products;
  final bool loading;
  final bool saving;
  final String? errorMessage;

  Set<String> get ids => products.map((product) => product.id).toSet();
  bool contains(String productId) =>
      products.any((product) => product.id == productId);

  WishlistState copyWith({
    List<Product>? products,
    bool? loading,
    bool? saving,
    String? errorMessage,
    bool clearError = false,
  }) => WishlistState(
    products: products ?? this.products,
    loading: loading ?? this.loading,
    saving: saving ?? this.saving,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
  );
}

class WishlistViewModel extends Notifier<WishlistState> {
  int _requestVersion = 0;

  @override
  WishlistState build() {
    _requestVersion++;
    final userId = ref.watch(
      authViewModelProvider.select((auth) => auth.user?.id),
    );
    if (userId == null) return const WishlistState();

    Future<void>.microtask(refresh);
    return const WishlistState(loading: true);
  }

  Future<void> refresh() async {
    if (state.saving) return;

    final userId = ref.read(authViewModelProvider).user?.id;
    final version = ++_requestVersion;
    if (userId == null) {
      state = const WishlistState();
      return;
    }

    state = state.copyWith(loading: true, clearError: true);

    try {
      final products = await ref.read(wishlistRepositoryProvider).getProducts();
      if (version != _requestVersion ||
          ref.read(authViewModelProvider).user?.id != userId) return;

      state = state.copyWith(products: products, loading: false);
    } catch (error) {
      if (version != _requestVersion ||
          ref.read(authViewModelProvider).user?.id != userId) return;

      state = state.copyWith(
        loading: false,
        errorMessage: CustomerError.report(
          error,
          fallback: '위시리스트를 불러오지 못했습니다. 다시 시도해주세요.',
        ),
      );
    }
  }

  Future<void> toggle(Product product) async {
    if (state.loading || state.saving) {
      throw StateError('위시리스트 요청이 진행 중입니다.');
    }

    final userId = ref.read(authViewModelProvider).user?.id;
    if (userId == null) throw StateError('로그인이 필요합니다.');

    final version = ++_requestVersion;
    final previous = state.products;
    final shouldSave = !state.contains(product.id);
    final updated = shouldSave
        ? <Product>[...previous, product]
        : previous.where((item) => item.id != product.id).toList();

    state = state.copyWith(
      products: List<Product>.unmodifiable(updated),
      saving: true,
      clearError: true,
    );

    try {
      await ref.read(wishlistRepositoryProvider)
          .setSaved(product.id, shouldSave);
      if (version != _requestVersion ||
          ref.read(authViewModelProvider).user?.id != userId) return;
      state = state.copyWith(saving: false);
    } catch (error) {
      if (version == _requestVersion &&
          ref.read(authViewModelProvider).user?.id == userId) {
        state = state.copyWith(
          products: previous,
          saving: false,
          errorMessage: CustomerError.report(
            error,
            fallback: '위시리스트를 변경하지 못했습니다. 다시 시도해주세요.',
          ),
        );
      }
      rethrow;
    }
  }

  bool contains(String productId) => state.contains(productId);
}

final wishlistViewModelProvider =
NotifierProvider<WishlistViewModel, WishlistState>(WishlistViewModel.new);