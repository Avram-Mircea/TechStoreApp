import 'package:flutter/material.dart';
import '../models/cart_item.dart';
import 'product_utils.dart';

class CartManager {
  static final ValueNotifier<List<CartItem>> items =
      ValueNotifier<List<CartItem>>(<CartItem>[]);

  /// Câte bucăți din produsul [id] sunt deja în coș.
  static int quantityInCart(String id) {
    final index = items.value.indexWhere((item) => item.id == id);
    return index >= 0 ? items.value[index].quantity : 0;
  }

  /// Adaugă produsul în coș doar dacă stocul disponibil permite.
  /// Returnează false când cantitatea din coș a atins deja stocul.
  static bool addProduct(String id, Map<String, dynamic> product) {
    final int stock = parseInt(product['stock']);
    if (quantityInCart(id) >= stock) return false;

    final current = List<CartItem>.from(items.value);
    final index = current.indexWhere((item) => item.id == id);
    final rawPrice = product['price'];
    final double parsedPrice = rawPrice is num
        ? rawPrice.toDouble()
        : (double.tryParse(rawPrice.toString()) ?? 0.0);

    if (index >= 0) {
      current[index].quantity++;
    } else {
      current.add(
        CartItem(
          id: id,
          name: product['name'] ?? 'Produs TechStore',
          price: parsedPrice,
          imageUrl: product['imageUrl'] ?? '',
        ),
      );
    }
    items.value = current;
    return true;
  }

  static void updateQuantity(String id, int delta) {
    final current = List<CartItem>.from(items.value);
    final index = current.indexWhere((item) => item.id == id);
    if (index >= 0) {
      current[index].quantity += delta;
      if (current[index].quantity <= 0) {
        current.removeAt(index);
      }
      items.value = current;
    }
  }

  static void clear() {
    items.value = <CartItem>[];
  }

  static double get total =>
      items.value.fold(0.0, (acc, item) => acc + (item.price * item.quantity));

  static int get totalCount =>
      items.value.fold(0, (acc, item) => acc + item.quantity);
}
