import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/features/cart/domain/models/cart_item.dart';
import 'package:deux_lapins/features/cart/domain/models/guest_cart_line.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:deux_lapins/features/products/domain/models/selected_product_option.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CartState {
  const CartState({
    this.items = const [],
    this.selectedVariantIds = const {},
    this.loading = false,
    this.saving = false,
    this.errorMessage,
    this.shippingFee = 3000,
    this.freeShippingThreshold = 200000,
  });

  final int shippingFee;
  final int freeShippingThreshold;
  final List<CartItem> items;
  final Set<String> selectedVariantIds;
  final bool loading;
  final bool saving;
  final String? errorMessage;

  CartState copyWith({
    List<CartItem>? items,
    Set<String>? selectedVariantIds,
    bool? loading,
    bool? saving,
    String? errorMessage,
    int? shippingFee,
    int? freeShippingThreshold,
    bool clearError = false,
  }) {
    final nextItems = items ?? this.items;

    final previousIds = this.items
        .map((item) => item.productVariantId)
        .toSet();

    final nextIds = nextItems
        .map((item) => item.productVariantId)
        .toSet();

    final nextSelectedIds = selectedVariantIds ?? {
      ...this.selectedVariantIds,
      for (final item in nextItems)
        if (!previousIds.contains(item.productVariantId) &&
            !item.isUnavailable)
          item.productVariantId,
    };

    return CartState(
      items: nextItems,
      selectedVariantIds: Set<String>.unmodifiable(
        nextSelectedIds.where(nextIds.contains),
      ),
      loading: loading ?? this.loading,
      saving: saving ?? this.saving,
      shippingFee: shippingFee ?? this.shippingFee,
      freeShippingThreshold:
      freeShippingThreshold ?? this.freeShippingThreshold,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }

  int get subtotal => items.fold(0, (sum, item) => sum + item.total);
  int get shipping =>
      subtotal == 0 || subtotal >= freeShippingThreshold
          ? 0
          : shippingFee;
  int get total => subtotal + shipping;
  int get count => items.fold(0, (sum, item) => sum + item.quantity);

  List<CartItem> get selectedItems => items
      .where((item) => selectedVariantIds.contains(item.productVariantId))
      .toList(growable: false);

  int get selectedCount => selectedItems.length;

  bool get allSelected =>
      items.isNotEmpty && selectedCount == items.length;

  bool get hasUnavailableSelected =>
      selectedItems.any((item) => item.isUnavailable);

  bool get canPurchaseSelected =>
      !loading &&
          !saving &&
          selectedItems.isNotEmpty &&
          !hasUnavailableSelected;

  int get selectedSubtotal => selectedItems
      .where((item) => !item.isUnavailable)
      .fold(0, (sum, item) => sum + item.total);

  int get selectedShipping =>
      selectedSubtotal == 0 ||
          selectedSubtotal >= freeShippingThreshold
          ? 0
          : shippingFee;

  int get selectedTotal => selectedSubtotal + selectedShipping;
}

class CartViewModel extends Notifier<CartState> {
  int _requestVersion = 0;
  Future<void>? _pendingMerge;

  @override
  CartState build() {
    _requestVersion++;

    ref.watch(authViewModelProvider.select(
          (auth) => (auth.user?.id, auth.initializing),
    ));

    if (!ref.read(authViewModelProvider).initializing) {
      Future<void>.microtask(refresh);
    }

    return const CartState(loading: true);
  }

  Future<void> refresh() async {
    if (state.saving || ref.read(authViewModelProvider).initializing) return;

    final userId = ref.read(authViewModelProvider).user?.id;
    final requestVersion = ++_requestVersion;

    bool isCurrent() {
      return _requestVersion == requestVersion &&
          ref.read(authViewModelProvider).user?.id == userId;
    }

    state = state.copyWith(
      loading: true,
      clearError: true,
    );

    try {
      late final List<CartItem> items;

      if (userId == null) {
        items = await _loadGuestItems();
      } else {
        await _mergeGuestCart();
        items = await ref.read(cartRepositoryProvider).getItems();
      }

      var shippingFee = state.shippingFee;
      var freeShippingThreshold = state.freeShippingThreshold;

      final shippingRates =
          await ref.read(cartRepositoryProvider).getShippingRates();
      if (shippingRates != null) {
        shippingFee = shippingRates.shippingFee;
        freeShippingThreshold = shippingRates.freeShippingThreshold;
      }

      if (!isCurrent()) {
        return;
      }

      state = state.copyWith(
        items: items,
        shippingFee: shippingFee,
        freeShippingThreshold: freeShippingThreshold,
        loading: false,
      );
    } catch (error) {
      if (!isCurrent()) {
        return;
      }

      state = state.copyWith(
        loading: false,
        errorMessage: CustomerError.report(
          error,
          fallback: '장바구니를 불러오지 못했습니다. 다시 시도해주세요.',
        ),
      );
    }
  }

  Future<void> _mutate(
      Future<List<CartItem>> Function() request, {
        List<CartItem>? optimisticItems,
      }) async {
    if (state.saving || state.loading) {
      throw StateError('다른 장바구니 요청이 진행 중입니다.');
    }

    final previousItems = state.items;
    final previousSelectedIds = state.selectedVariantIds;
    final userId = ref.read(authViewModelProvider).user?.id;
    final requestVersion = ++_requestVersion;

    state = state.copyWith(
      items: optimisticItems,
      saving: true,
      clearError: true,
    );

    bool isCurrent() {
      return _requestVersion == requestVersion &&
          ref.read(authViewModelProvider).user?.id == userId;
    }

    try {
      final items = await request();

      if (!isCurrent()) return;

      state = state.copyWith(
        items: items,
        saving: false,
      );
    } catch (error) {
      if (!isCurrent()) return;

      state = state.copyWith(
        items: optimisticItems == null ? null : previousItems,
        selectedVariantIds:
        optimisticItems == null ? null : previousSelectedIds,
        saving: false,
        errorMessage: CustomerError.report(
          error,
          fallback: '장바구니를 변경하지 못했습니다. 다시 시도해주세요.',
        ),
      );
      rethrow;
    }
  }

  Future<void> _mergeGuestCart() async {
    final inProgress = _pendingMerge;
    if (inProgress != null) return inProgress;

    final operation = _performGuestMerge();
    _pendingMerge = operation;

    try {
      await operation;
    } finally {
      if (identical(_pendingMerge, operation)) {
        _pendingMerge = null;
      }
    }
  }

  Future<void> _performGuestMerge() async {
    final store = ref.read(guestCartRepositoryProvider);
    final lines = await store.load();

    if (lines.isEmpty) return;

    await ref.read(cartRepositoryProvider).mergeGuestItems(lines);
    await store.save(const []);
  }

  Future<List<CartItem>> _loadGuestItems() async {
    final lines = await ref.read(guestCartRepositoryProvider).load();
    final catalog = ref.read(catalogRepositoryProvider);
    final products = <String, Product>{};
    final items = <CartItem>[];

    for (final line in lines) {
      final product = products[line.productId] ??
          await catalog.getProduct(line.productId);

      if (product == null) {
        throw StateError('장바구니 상품 ${line.productId}를 찾을 수 없습니다.');
      }

      products[line.productId] = product;

      final variant = product.variants
          .where((v) => v.id == line.variantId)
          .firstOrNull;

      items.add(CartItem(
        product: product,
        productVariantId: line.variantId,
        color: variant?.color ?? '',
        size: variant?.size ?? '',
        quantity: line.quantity,
        serverUnitPrice: product.priceForVariant(variant),
        soldOut: variant?.isSoldOut ?? true,
        discontinued: variant == null || !product.isVisible,
      ));
    }

    return List<CartItem>.unmodifiable(items);
  }

  List<GuestCartLine> _guestLines(List<CartItem> items) => [
    for (final item in items)
      GuestCartLine(
        productId: item.product.id,
        variantId: item.productVariantId,
        quantity: item.quantity,
      ),
  ];

  Future<void> _saveGuest(List<CartItem> items) =>
      ref.read(guestCartRepositoryProvider).save(_guestLines(items));

  Future<void> add(Product product, String size, String color) {
    if (ref.read(authViewModelProvider).isLoggedIn) {
      return _mutate(
            () => ref.read(cartRepositoryProvider).add(product, size, color),
      );
    }

    final variant = product.variantFor(color, size);
    if (variant == null) {
      return Future<void>.error(StateError('선택한 상품 옵션이 없습니다.'));
    }

    return _addGuestOptions(product, [
      SelectedProductOption(variant: variant, quantity: 1),
    ]);
  }

  Future<void> addOptions(
      Product product,
      List<SelectedProductOption> options,
      ) {
    if (ref.read(authViewModelProvider).isLoggedIn) {
      return _mutate(
            () => ref.read(cartRepositoryProvider).addOptions(options),
      );
    }

    return _addGuestOptions(product, options);
  }

  Future<void> _addGuestOptions(
      Product product,
      List<SelectedProductOption> options,
      ) {
    if (options.isEmpty || !product.isVisible) {
      return Future<void>.error(StateError('옵션을 선택해주세요.'));
    }

    final items = List<CartItem>.of(state.items);

    for (final option in options) {
      final variant = option.variant;

      if (variant.isSoldOut || option.quantity < 1) {
        return Future<void>.error(
          StateError('품절되었거나 수량이 잘못된 옵션입니다.'),
        );
      }

      final index = items.indexWhere(
            (item) => item.productVariantId == option.variantId,
      );

      if (index >= 0) {
        final newQuantity = items[index].quantity + option.quantity;

        if (newQuantity > 999) {
          return Future<void>.error(
            StateError('옵션당 최대 999개까지 담을 수 있습니다.'),
          );
        }

        items[index] = CartItem(
          product: product,
          productVariantId: variant.id,
          color: variant.color,
          size: variant.size,
          quantity: newQuantity,
          serverUnitPrice: option.unitPrice(product),
        );
      } else {
        if (items.length >= 50 || option.quantity > 999) {
          return Future<void>.error(
            StateError('장바구니 수량 제한을 초과했습니다.'),
          );
        }

        items.add(CartItem(
          product: product,
          productVariantId: variant.id,
          color: variant.color,
          size: variant.size,
          quantity: option.quantity,
          serverUnitPrice: option.unitPrice(product),
        ));
      }
    }

    final result = List<CartItem>.unmodifiable(items);

    return _mutate(
          () async {
        await _saveGuest(result);
        return result;
      },
      optimisticItems: result,
    );
  }

  Future<void> updateQuantity(String productVariantId, int quantity) {
    if (quantity <= 0) return remove(productVariantId);

    if (quantity > 999) {
      return Future<void>.error(
        StateError('수량은 999개 이하여야 합니다.'),
      );
    }

    final index = state.items.indexWhere(
          (item) => item.productVariantId == productVariantId,
    );

    if (index < 0) {
      return Future<void>.error(
        StateError('장바구니 상품을 찾을 수 없습니다.'),
      );
    }

    final items = List<CartItem>.of(state.items);
    items[index] = items[index].copyWith(quantity: quantity);
    final result = List<CartItem>.unmodifiable(items);

    if (!ref.read(authViewModelProvider).isLoggedIn) {
      return _mutate(
            () async {
          await _saveGuest(result);
          return result;
        },
        optimisticItems: result,
      );
    }

    return _mutate(
          () => ref.read(cartRepositoryProvider)
          .updateQuantity(productVariantId, quantity),
      optimisticItems: result,
    );
  }

  Future<Product> getProductForOptionChange(String productId) async {
    final product = await ref
        .read(catalogRepositoryProvider)
        .getProduct(productId);

    if (product == null) {
      throw StateError('상품 정보를 찾을 수 없습니다.');
    }

    if (!product.isVisible || product.saleStatus != 'selling') {
      throw StateError('현재 판매 중인 상품이 아닙니다.');
    }

    return product;
  }

  Future<void> changeOption(
      String productVariantId,
      String newVariantId, {
        required String? expectedUserId,
      }) async {
    if (state.loading || state.saving) {
      throw StateError('다른 장바구니 요청이 진행 중입니다.');
    }

    final userId = ref.read(authViewModelProvider).user?.id;

    if (userId != expectedUserId ||
        ref.read(authViewModelProvider).initializing) {
      throw StateError('로그인 상태가 변경되었습니다.');
    }

    if (productVariantId == newVariantId) return;

    final oldItem = state.items
        .where((item) => item.productVariantId == productVariantId)
        .firstOrNull;

    if (oldItem == null) {
      throw StateError('장바구니 상품을 찾을 수 없습니다.');
    }

    final previousTarget = state.items
        .where((item) => item.productVariantId == newVariantId)
        .firstOrNull;

    final previousQuantity = previousTarget?.quantity ?? 0;
    final newQuantity = previousQuantity + oldItem.quantity;

    if (newQuantity < 1 || newQuantity > 999) {
      throw StateError('옵션당 최대 999개까지 담을 수 있습니다.');
    }

    final previousSelectedIds =
    Set<String>.of(state.selectedVariantIds);

    final repository = ref.read(cartRepositoryProvider);
    final expectedVersion = _requestVersion + 1;

    bool isCurrent() {
      return _requestVersion == expectedVersion &&
          ref.read(authViewModelProvider).user?.id == userId;
    }

    void ensureCurrent() {
      if (!isCurrent()) {
        throw StateError('장바구니 상태가 변경되었습니다.');
      }
    }

    int quantityOf(List<CartItem> items, String variantId) {
      return items
          .where((item) => item.productVariantId == variantId)
          .firstOrNull
          ?.quantity ?? 0;
    }

    Object? failure;
    bool serverMutationStarted = false;

    try {
      await _mutate(() async {
        final product = await getProductForOptionChange(
          oldItem.product.id,
        );

        ensureCurrent();

        final variant = product.variants
            .where((variant) => variant.id == newVariantId)
            .firstOrNull;

        if (variant == null || variant.isSoldOut) {
          throw StateError('선택한 옵션은 구매할 수 없습니다.');
        }

        if (variant.stockQuantity >= 0 &&
            newQuantity > variant.stockQuantity) {
          throw StateError('구매 가능한 재고 수량을 초과했습니다.');
        }

        // 비회원: 변경된 장바구니를 로컬 저장소에 한 번 저장한다.
        if (userId == null) {
          final changedItem = CartItem(
            product: product,
            productVariantId: variant.id,
            color: variant.color,
            size: variant.size,
            quantity: newQuantity,
            serverUnitPrice:
            variant.sellingPrice ?? product.price,
          );

          final items = <CartItem>[
            for (final item in state.items)
              if (item.productVariantId == productVariantId)
                if (previousTarget == null) changedItem
                else if (item.productVariantId == newVariantId)
                  changedItem
                else
                  item,
          ];

          final result = List<CartItem>.unmodifiable(items);

          ensureCurrent();
          await _saveGuest(result);

          return result;
        }

        // 회원: 새 옵션 추가 성공 후 기존 옵션을 삭제한다.
        bool additionConfirmed = false;
        bool removalAttempted = false;

        try {
          ensureCurrent();
          serverMutationStarted = true;

          final addedItems = await repository.addOptions([
            SelectedProductOption(
              variant: variant,
              quantity: oldItem.quantity,
            ),
          ]);

          ensureCurrent();

          additionConfirmed =
              quantityOf(addedItems, newVariantId) == newQuantity &&
                  quantityOf(addedItems, productVariantId) ==
                      oldItem.quantity;

          if (!additionConfirmed) {
            throw StateError('변경된 옵션의 수량이 일치하지 않습니다.');
          }

          removalAttempted = true;

          final result = await repository.remove(
            productVariantId,
          );

          ensureCurrent();

          if (quantityOf(result, productVariantId) != 0 ||
              quantityOf(result, newVariantId) != newQuantity) {
            throw StateError('옵션 변경 결과가 일치하지 않습니다.');
          }

          return result;
        } catch (error) {
          ensureCurrent();

          // 요청 실패 시 실제 서버 상태를 확인한다.
          var actualItems = await repository.getItems();

          ensureCurrent();

          // 응답만 실패하고 실제 서버에서는 변경이 완료된 경우.
          if (removalAttempted &&
              quantityOf(actualItems, productVariantId) == 0 &&
              quantityOf(actualItems, newVariantId) ==
                  newQuantity) {
            return actualItems;
          }

          failure = error;

          // 기존 상품이 남아 있고 새 옵션의 추가 수량이 정확할 때만
          // 새 옵션을 변경 전 수량으로 복구한다.
          if (additionConfirmed &&
              quantityOf(actualItems, productVariantId) ==
                  oldItem.quantity &&
              quantityOf(actualItems, newVariantId) ==
                  newQuantity) {
            try {
              ensureCurrent();

              actualItems = previousQuantity == 0
                  ? await repository.remove(newVariantId)
                  : await repository.updateQuantity(
                newVariantId,
                previousQuantity,
              );

              ensureCurrent();
            } catch (rollbackError) {
              ensureCurrent();

              failure = StateError(
                '옵션 변경 및 자동 복구 실패: $rollbackError',
              );

              actualItems = await repository.getItems();

              ensureCurrent();
            }
          }

          return actualItems;
        }
      });
    } catch (_) {
      // 서버 변경 요청 이후 상태 확인까지 실패했다면 재조회한다.
      if (serverMutationStarted && isCurrent()) {
        await refresh();
      }

      rethrow;
    }

    ensureCurrent();

    // 기존 체크박스 선택 상태를 변경된 옵션으로 이전한다.
    final selectedIds = Set<String>.of(
      state.selectedVariantIds,
    )
      ..remove(productVariantId)
      ..remove(newVariantId);

    final oldExists =
        quantityOf(state.items, productVariantId) > 0;

    final newExists =
        quantityOf(state.items, newVariantId) > 0;

    final oldWasSelected =
    previousSelectedIds.contains(productVariantId);

    final newWasSelected =
    previousSelectedIds.contains(newVariantId);

    if (oldExists && oldWasSelected) {
      selectedIds.add(productVariantId);
    }

    if (newExists &&
        (newWasSelected || (!oldExists && oldWasSelected))) {
      selectedIds.add(newVariantId);
    }

    state = state.copyWith(
      selectedVariantIds: selectedIds,
      errorMessage: failure == null
          ? null
          : CustomerError.report(
        failure,
        fallback: '상품 옵션을 변경하지 못했습니다. 장바구니를 확인해주세요.',
      ),
      clearError: failure == null,
    );

    if (failure != null) {
      throw StateError(
        '옵션 변경에 실패했습니다. 장바구니를 확인해주세요. '
            '$failure',
      );
    }
  }

  Future<void> remove(String productVariantId) {
    final result = List<CartItem>.unmodifiable(
      state.items.where(
            (item) => item.productVariantId != productVariantId,
      ),
    );

    if (!ref.read(authViewModelProvider).isLoggedIn) {
      return _mutate(
            () async {
          await _saveGuest(result);
          return result;
        },
        optimisticItems: result,
      );
    }

    return _mutate(
          () => ref.read(cartRepositoryProvider).remove(productVariantId),
      optimisticItems: result,
    );
  }

  void toggleSelection(String productVariantId, bool selected) {
    if (state.loading || state.saving) return;

    if (!state.items.any(
          (item) => item.productVariantId == productVariantId,
    )) {
      return;
    }

    final ids = Set<String>.of(state.selectedVariantIds);

    if (selected) {
      ids.add(productVariantId);
    } else {
      ids.remove(productVariantId);
    }

    state = state.copyWith(
      selectedVariantIds: ids,
    );
  }

  void selectAll(bool selected) {
    if (state.loading || state.saving) return;

    state = state.copyWith(
      selectedVariantIds: selected
          ? state.items
          .map((item) => item.productVariantId)
          .toSet()
          : <String>{},
    );
  }

  Future<void> removeSelected() async {
    if (state.loading || state.saving) {
      throw StateError('다른 장바구니 요청이 진행 중입니다.');
    }

    final selectedIds = Set<String>.of(
      state.selectedVariantIds,
    );

    if (selectedIds.isEmpty) return;

    final result = List<CartItem>.unmodifiable(
      state.items.where(
            (item) => !selectedIds.contains(item.productVariantId),
      ),
    );

    if (!ref.read(authViewModelProvider).isLoggedIn) {
      await _mutate(
            () async {
          await _saveGuest(result);
          return result;
        },
        optimisticItems: result,
      );
      return;
    }

    final userId = ref.read(authViewModelProvider).user?.id;
    final repository = ref.read(cartRepositoryProvider);

    Object? failure;
    int? operationVersion;

    await _mutate(() async {
      operationVersion = _requestVersion;

      var remainingItems = state.items;

      for (final variantId in selectedIds) {
        if (_requestVersion != operationVersion ||
            ref.read(authViewModelProvider).user?.id != userId) {
          return remainingItems;
        }

        try {
          remainingItems = await repository.remove(variantId);
        } catch (error) {
          failure = error;
          break;
        }
      }

      return remainingItems;
    });

    if (failure != null &&
        _requestVersion == operationVersion &&
        ref.read(authViewModelProvider).user?.id == userId) {
      await refresh();

      throw StateError(
        '선택 상품 삭제 중 오류가 발생했습니다. $failure',
      );
    }
  }

  Future<void> clear() {
    if (!ref.read(authViewModelProvider).isLoggedIn) {
      return _mutate(
            () async {
          await _saveGuest(const []);
          return const <CartItem>[];
        },
        optimisticItems: const [],
      );
    }

    return _mutate(() => ref.read(cartRepositoryProvider).clear());
  }
}

final cartViewModelProvider =
    NotifierProvider<CartViewModel, CartState>(CartViewModel.new);
