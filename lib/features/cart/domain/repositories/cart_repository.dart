import 'package:deux_lapins/features/cart/domain/models/cart_shipping_rates.dart';
import 'package:deux_lapins/features/cart/domain/models/cart_item.dart';
import 'package:deux_lapins/features/cart/domain/models/guest_cart_line.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:deux_lapins/features/products/domain/models/selected_product_option.dart';

abstract class CartRepository {
  Future<CartShippingRates?> getShippingRates();
  Future<List<CartItem>> getItems();
  Future<List<CartItem>> add(Product product, String size, String color);
  Future<List<CartItem>> addOptions(List<SelectedProductOption> options);
  Future<List<CartItem>> updateQuantity(String productVariantId, int quantity);
  Future<List<CartItem>> remove(String productVariantId);
  Future<List<CartItem>> clear();
  Future<void> mergeGuestItems(List<GuestCartLine> lines);
}
