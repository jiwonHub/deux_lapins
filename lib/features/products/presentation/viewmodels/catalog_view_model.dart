import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:deux_lapins/features/products/domain/models/product_category.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CatalogState {
  const CatalogState({
    this.products = const [],
    this.loading = true,
    this.query = '',
    this.category = 'ALL',
    this.line = 'ALL',
    this.errorMessage,
  });

  final List<Product> products;
  final bool loading;
  final String query;
  final String category;
  final String line;
  final String? errorMessage;

  CatalogState copyWith({
    List<Product>? products,
    bool? loading,
    String? query,
    String? category,
    String? line,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CatalogState(
      products: products ?? this.products,
      loading: loading ?? this.loading,
      query: query ?? this.query,
      category: category ?? this.category,
      line: line ?? this.line,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }

  List<Product> recommendationsFor(
      Product current, {
        required bool sameCategoryOnly,
      }) {
    final category = current.category.trim().toUpperCase();
    final seen = <String>{};

    return products.where((product) {
      if (product.id == current.id ||
          !product.isVisible ||
          product.saleStatus != 'selling') {
        return false;
      }

      if (product.variants.isNotEmpty &&
          product.isSoldOut) {
        return false;
      }

      if (sameCategoryOnly &&
          (category.isEmpty ||
              product.category.trim().toUpperCase() != category)) {
        return false;
      }

      return seen.add(product.id);
    }).take(4).toList(growable: false);
  }

  bool _matchesSearch(Product product, String keyword) {
    final normalized = keyword.trim().toLowerCase();

    if (normalized.isEmpty) return true;

    final searchable = [
      product.name,
      product.brand,
      product.category,
    ].join(' ').toLowerCase();

    final tokens = normalized.split(RegExp(r'\s+'));

    return tokens.every(searchable.contains);
  }

  List<String> searchSuggestions(String keyword) {
    if (keyword.trim().isEmpty) {
      return const <String>[];
    }

    final seen = <String>{};

    final matched = products.where((product) {
      return product.isVisible &&
          _matchesSearch(product, keyword);
    }).toList();

    final normalized = keyword.trim().toLowerCase();

    matched.sort((a, b) {
      final aStarts = a.name.toLowerCase().startsWith(normalized);
      final bStarts = b.name.toLowerCase().startsWith(normalized);

      if (aStarts != bStarts) {
        return aStarts ? -1 : 1;
      }

      return a.name.compareTo(b.name);
    });

    return matched
        .map((product) => product.name.trim())
        .where(
          (name) =>
      name.isNotEmpty &&
          seen.add(name.toLowerCase()),
    )
        .take(6)
        .toList(growable: false);
  }

  List<Product> searchProducts({
    required String keyword,
    String category = 'ALL',
    int? minPrice,
    int? maxPrice,
    bool excludeSoldOut = false,
    String sort = 'newest',
  }) {
    final result = products.where((product) {
      if (!product.isVisible) return false;

      if (category != 'ALL' &&
          product.category.toUpperCase() !=
              category.toUpperCase()) {
        return false;
      }

      if (!_matchesSearch(product, keyword)) {
        return false;
      }

      if (minPrice != null && product.price < minPrice) {
        return false;
      }

      if (maxPrice != null && product.price > maxPrice) {
        return false;
      }

      if (excludeSoldOut) {
        final unavailable =
            product.saleStatus != 'selling' ||
                (product.variants.isNotEmpty &&
                    product.isSoldOut);

        if (unavailable) return false;
      }

      return true;
    }).toList();

    if (sort == 'price_asc' || sort == 'price_desc') {
      result.sort((a, b) {
        final comparison = sort == 'price_asc'
            ? a.price.compareTo(b.price)
            : b.price.compareTo(a.price);

        return comparison != 0
            ? comparison
            : a.id.compareTo(b.id);
      });
    }

    return result;
  }

  List<Product> get visibleProducts {
    return products.where((product) {
      final matchesCategory = category == 'ALL' ||
          product.category.toUpperCase() == category.toUpperCase();
      final normalized = query.trim().toLowerCase();
      final matchesQuery = normalized.isEmpty ||
          product.name.toLowerCase().contains(normalized) ||
          product.brand.toLowerCase().contains(normalized) ||
          product.category.toLowerCase().contains(normalized);
      final matchesLine = line == 'ALL' ||
          product.line.toUpperCase() == line.toUpperCase();
      return product.isVisible && matchesCategory && matchesLine && matchesQuery;
    }).toList(growable: false);
  }
}

class CatalogViewModel extends Notifier<CatalogState> {
  @override
  CatalogState build() {
    Future<void>.microtask(_load);
    return const CatalogState();
  }

  Future<void> _load() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final products = await ref.read(catalogRepositoryProvider).getProducts();
      state = state.copyWith(products: products, loading: false);
    } catch (error) {
      state = state.copyWith(
        loading: false,
        errorMessage: CustomerError.report(
          error,
          fallback: '상품을 불러오지 못했습니다. 다시 시도해주세요.',
        ),
      );
    }
  }

  Future<void> refresh() => _load();

  Future<Product?> fetchProduct(String productId) async {
    final product = await ref.read(catalogRepositoryProvider).getProduct(productId);
    if (product != null) {
      final products = [...state.products];
      final index = products.indexWhere((item) => item.id == product.id);
      if (index >= 0) {
        products[index] = product;
      } else {
        products.add(product);
      }
      state = state.copyWith(products: products);
    }
    return product;
  }

  void search(String value) {
    state = state.copyWith(query: value);
  }

  void selectCategory(String value) {
    state = state.copyWith(category: value);
  }

  void selectLine(String value) {
    state = state.copyWith(line: value);
  }

  Product? byId(String? id) {
    for (final product in state.products) {
      if (product.id == id) return product;
    }
    return null;
  }
}

final catalogViewModelProvider =
    NotifierProvider<CatalogViewModel, CatalogState>(CatalogViewModel.new);

final catalogCategoriesProvider = FutureProvider<List<ProductCategory>>(
      (ref) => ref.watch(catalogRepositoryProvider).getCategories(),
);