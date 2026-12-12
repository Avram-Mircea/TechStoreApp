import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants/app_colors.dart';
import '../models/cart_item.dart';
import '../services/cart_manager.dart';
import '../services/favorites_manager.dart';
import '../services/product_utils.dart';
import '../services/review_service.dart';
import 'account/reviews_page.dart';

// PAGINA DETALII PRODUS
class ProductDetailPage extends StatelessWidget {
  final String productId;
  final Map<String, dynamic> product;

  const ProductDetailPage({
    super.key,
    required this.productId,
    required this.product,
  });

  @override
  Widget build(BuildContext context) {
    // Ascultăm documentul în timp real, ca stocul și prețul să fie mereu la zi.
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('products')
          .doc(productId)
          .snapshots(),
      builder: (context, snapshot) {
        final Map<String, dynamic> data = snapshot.data?.data() ?? product;
        return _buildPage(context, data);
      },
    );
  }

  String _formatPrice(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
  }

  Widget _buildPage(BuildContext context, Map<String, dynamic> data) {
    final String productName = (data['name'] ?? 'Produs TechStore').toString();

    final int stock = parseInt(data['stock']);
    final bool inStock = stock > 0;
    final double price = parseDouble(data['price']);
    final double oldPrice = parseDouble(data['oldPrice']);
    final int discount = parseInt(data['discount']);
    final String supplier = (data['supplier'] ?? '').toString().trim();
    final String delivery = (data['delivery'] ?? '').toString().trim();
    final String category = (data['category'] ?? '').toString().trim();
    String description = (data['description'] ?? '').toString().trim();
    if (description.isEmpty) {
      // Unele produse au fost adăugate manual cu câmpul "descriptions".
      description = (data['descriptions'] ?? '').toString().trim();
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(productName),
        actions: [
          ValueListenableBuilder<Set<String>>(
            valueListenable: FavoritesManager.favorites,
            builder: (context, favs, child) {
              final isFav = favs.contains(productId);
              return IconButton(
                onPressed: () => FavoritesManager.toggle(productId),
                icon: Icon(
                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: kOrange,
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 240,
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: kBgLight,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: kBorderColor),
              ),
              child: Image.network(
                (data['imageUrl'] ?? '').toString(),
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.devices_other_rounded,
                  size: 90,
                  color: kNavy,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: inStock ? kOrangeSoft : const Color(0xFFFDECEC),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                inStock
                    ? 'În stoc ($stock buc.) • Livrare rapidă & Garanție 24 luni'
                    : 'Stoc epuizat',
                style: TextStyle(
                  color: inStock ? kOrange : Colors.red,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              productName,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: kNavy,
              ),
            ),
            const SizedBox(height: 8),

            // PREȚ ACTUAL + PREȚ VECHI TĂIAT + PROCENT REDUCERE
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                Text(
                  '${data['price']} lei',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: kOrange,
                  ),
                ),
                if (oldPrice > price)
                  Text(
                    '${_formatPrice(oldPrice)} lei',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                if (discount > 0)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: kOrangeSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '-$discount%',
                      style: const TextStyle(
                        color: kOrange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),

            // FURNIZOR, LIVRARE, CATEGORIE
            if (supplier.isNotEmpty || delivery.isNotEmpty || category.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 18),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: kBgLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: kBorderColor),
                ),
                child: Column(
                  children: [
                    if (category.isNotEmpty)
                      _infoRow(Icons.category_outlined, 'Categorie', category),
                    if (supplier.isNotEmpty)
                      _infoRow(Icons.storefront_outlined, 'Furnizor', supplier),
                    if (delivery.isNotEmpty)
                      _infoRow(
                          Icons.local_shipping_outlined, 'Livrare', delivery),
                    _infoRow(
                      Icons.inventory_2_outlined,
                      'Stoc disponibil',
                      inStock ? '$stock buc.' : 'Epuizat',
                    ),
                  ],
                ),
              ),

            // DESCRIERE
            const Text(
              'Descriere',
              style: TextStyle(
                  fontSize: 17, fontWeight: FontWeight.bold, color: kNavy),
            ),
            const SizedBox(height: 8),
            Text(
              description.isEmpty ? 'Fără descriere.' : description,
              style: const TextStyle(fontSize: 14, height: 1.4, color: kNavy),
            ),
            const SizedBox(height: 18),

            // SPECIFICAȚII
            ..._buildSpecifications(data['specifications'] ?? data['specs']),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: kBgLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: kBorderColor),
              ),
              child: const Column(
                children: [
                  Row(
                    children: [
                      Icon(Icons.verified_user_outlined,
                          color: kNavy, size: 22),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Garanție 24 luni emisă automat în cont la achiziție',
                          style: TextStyle(fontSize: 13, color: kNavy),
                        ),
                      ),
                    ],
                  ),
                  Divider(height: 18),
                  Row(
                    children: [
                      Icon(Icons.assignment_return_outlined,
                          color: kOrange, size: 22),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Drept de retur simplu în 30 de zile direct din aplicație',
                          style: TextStyle(fontSize: 13, color: kNavy),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // REVIEW-URI PUBLICE (sub-colecția products/{id}/reviews)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Review-uri produs',
                  style: TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold, color: kNavy),
                ),
                TextButton.icon(
                  onPressed: () => showAddReviewDialog(
                    context,
                    productId: productId,
                    productName: productName,
                  ),
                  icon: const Icon(Icons.rate_review_outlined, color: kOrange),
                  label: const Text(
                    'Scrie un review',
                    style: TextStyle(color: kOrange),
                  ),
                ),
              ],
            ),
            _buildReviews(),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: 52,
            child: ValueListenableBuilder<List<CartItem>>(
              valueListenable: CartManager.items,
              builder: (context, cartItems, child) {
                final int inCart = CartManager.quantityInCart(productId);
                final bool limitReached = inCart >= stock;

                return ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kNavy,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade300,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: inStock && !limitReached
                      ? () {
                          final bool added =
                              CartManager.addProduct(productId, data);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: added ? kNavy : kOrange,
                              content: Text(
                                added
                                    ? '$productName a fost adăugat în coș!'
                                    : 'Ai atins limita stocului disponibil!',
                              ),
                            ),
                          );
                        }
                      : null,
                  icon: const Icon(Icons.shopping_bag_outlined),
                  label: Text(
                    !inStock
                        ? 'Stoc epuizat'
                        : (limitReached
                            ? 'Stoc maxim în coș ($inCart buc.)'
                            : 'Adaugă în coș'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: kNavy, size: 20),
          const SizedBox(width: 10),
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: Colors.blueGrey),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: kNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Specificațiile pot fi text liber, listă sau hartă (cheie: valoare).
  List<Widget> _buildSpecifications(dynamic specs) {
    final List<Widget> lines = <Widget>[];

    if (specs is Map && specs.isNotEmpty) {
      specs.forEach((key, value) {
        lines.add(_infoRow(Icons.memory_outlined, key.toString(), '$value'));
      });
    } else if (specs is List && specs.isNotEmpty) {
      for (final item in specs) {
        lines.add(_infoRow(Icons.memory_outlined, '', item.toString()));
      }
    } else if (specs != null && specs.toString().trim().isNotEmpty) {
      lines.add(
        Text(
          specs.toString().trim(),
          style: const TextStyle(fontSize: 14, height: 1.4, color: kNavy),
        ),
      );
    }

    if (lines.isEmpty) return <Widget>[];

    return <Widget>[
      const Text(
        'Specificații',
        style:
            TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: kNavy),
      ),
      const SizedBox(height: 8),
      ...lines,
      const SizedBox(height: 18),
    ];
  }

  Widget _buildReviews() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: ReviewService.watch(productId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Review-urile nu au putut fi încărcate.'),
          );
        }

        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Încă nu există review-uri pentru acest produs.'),
          );
        }

        final double average = docs
                .map((d) => parseInt(d.data()['stars']))
                .fold<int>(0, (a, b) => a + b) /
            docs.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.star_rounded, color: kOrange, size: 22),
                const SizedBox(width: 4),
                Text(
                  '${average.toStringAsFixed(1)} / 5  (${docs.length} review-uri)',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: kNavy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...docs.map((doc) {
              final review = doc.data();
              final int stars = parseInt(review['stars']).clamp(0, 5).toInt();
              final String comment = (review['comment'] ?? '').toString();

              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: kBgLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kBorderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            (review['author'] ?? 'Client TechStore').toString(),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: kNavy,
                            ),
                          ),
                        ),
                        ...List.generate(
                          stars,
                          (i) => const Icon(Icons.star_rounded,
                              color: kOrange, size: 16),
                        ),
                      ],
                    ),
                    if (comment.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(comment, style: const TextStyle(color: kNavy)),
                    ],
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
