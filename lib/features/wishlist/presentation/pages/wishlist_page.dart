import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/theme/app_motion.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/shared/widgets/web_reveal.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/features/products/presentation/widgets/product_card.dart';
import 'package:deux_lapins/features/wishlist/presentation/viewmodels/wishlist_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/widgets/storefront_scroll_view.dart';

class WishlistPage extends ConsumerWidget {
  const WishlistPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlist = ref.watch(wishlistViewModelProvider);
    final products = wishlist.products
        .where((product) => product.isVisible)
        .toList(growable: false);
    final mobile = MediaQuery.sizeOf(context).width < 720;

    return StorefrontScrollView(
      padding: EdgeInsets.fromLTRB(
        mobile ? 16 : 34,
        mobile ? 24 : 34,
        mobile ? 16 : 34,
        70,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SAVED  /  PERSONAL SELECTION',
            style: AppTypography.label(
              fontSize: 8.5,
              letterSpacing: 1.7,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  'Wishlist',
                  style: AppTypography.serif(
                    fontSize: mobile ? 42 : 58,
                    height: 0.95,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (!wishlist.loading)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: AnimatedSwitcher(
                    duration: AppMotion.resolve(
                      context,
                      AppMotion.standard,
                    ),
                    child: Text(
                      '${products.length.toString().padLeft(2, '0')} ITEMS',
                      key: ValueKey(products.length),
                      style: AppTypography.label(
                        fontSize: 10,
                        letterSpacing: 1.5,
                        color: AppTheme.muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 28),
          const Divider(height: 1),
          const SizedBox(height: 24),
          if (wishlist.loading)
            const LinearProgressIndicator(minHeight: 2),
          if (wishlist.errorMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                wishlist.errorMessage!,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          if (wishlist.loading)
            const SizedBox(height: 40)
          else if (wishlist.errorMessage != null && products.isEmpty)
            TextButton(
              onPressed: () => ref.read(wishlistViewModelProvider.notifier).refresh(),
              child: const Text('다시 시도'),
            )
          else if (products.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 88),
              child: Center(
                child: Column(
                  children: [
                    Text(
                      '아직 저장한 상품이 없습니다.',
                      style: AppTypography.serif(
                        fontSize: 28,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton(
                      onPressed: () => context.go(AppRoutePath.newItems),
                      child: const Text('상품 둘러보기  →'),
                    ),
                  ],
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: products.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: mobile ? 2 : 4,
                crossAxisSpacing: mobile ? 10 : 18,
                mainAxisSpacing: 34,
                childAspectRatio: mobile ? 0.59 : 0.60,
              ),
              findChildIndexCallback: (key) {
                if (key is! ValueKey<String>) {
                  return null;
                }

                final index = products.indexWhere(
                      (product) => product.id == key.value,
                );

                return index < 0 ? null : index;
              },
              itemBuilder: (_, index) => WebReveal(
                key: ValueKey(products[index].id),
                delay: Duration(
                  milliseconds: (index % 4) * 50,
                ),
                duration: const Duration(milliseconds: 760),
                offset: 30,
                scaleFrom: 0.995,
                child: ProductCard(
                  product: products[index],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
