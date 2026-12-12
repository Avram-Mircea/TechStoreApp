
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../constants/app_colors.dart';

class AdminProductsPage extends StatelessWidget {
  const AdminProductsPage({super.key});

  final String collection = 'products';

  Future<void> _openProductForm(
      BuildContext context, {
        String? productId,
        Map<String, dynamic>? product,
      }) async {
    final name = TextEditingController(text: product?['name'] ?? '');
    final price = TextEditingController(
      text: product?['price']?.toString() ?? '',
    );
    final oldPrice = TextEditingController(
      text: product?['oldPrice']?.toString() ?? '',
    );
    final discount = TextEditingController(
      text: product?['discount']?.toString() ?? '0',
    );
    final category = TextEditingController(
      text: product?['category'] ?? '',
    );
    final stock = TextEditingController(
      text: product?['stock']?.toString() ?? '0',
    );
    final supplier = TextEditingController(
      text: product?['supplier'] ?? '',
    );
    final delivery = TextEditingController(
      text: product?['delivery'] ?? 'Curier',
    );
    final image = TextEditingController(
      text: product?['imageUrl'] ?? '',
    );
    final description = TextEditingController(
      text: product?['description'] ?? '',
    );
    final specifications = TextEditingController(
      text: product?['specifications']?.toString() ?? '',
    );
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            productId == null ? 'Adaugă produs' : 'Editează produs',
          ),
          content: SizedBox(
            width: 450,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _field(name, 'Nume produs'),
                  _field(price, 'Preț actual (lei)',
                      keyboard: const TextInputType.numberWithOptions(decimal: true)),
                  _field(oldPrice, 'Preț vechi (lei)',
                      keyboard: const TextInputType.numberWithOptions(decimal: true)),
                  _field(discount, 'Reducere (%)',
                      keyboard: TextInputType.number),
                  _field(category, 'Categorie'),
                  _field(stock, 'Stoc disponibil',
                      keyboard: TextInputType.number),
                  _field(supplier, 'Furnizor'),
                  _field(delivery, 'Metodă de livrare'),
                  _field(image, 'URL imagine (opțional)'),
                  _field(description, 'Descriere', maxLines: 3),
                  _field(specifications, 'Specificații (ex: RAM: 8 GB; Ecran: 6.1 in)',
                      maxLines: 3),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx, rootNavigator: true).pop();
              },
              child: const Text('Anulează'),
            ),
            ElevatedButton(
              onPressed: () async {
                final productName = name.text.trim();
                final productCategory = category.text.trim();
                final parsedPrice = double.tryParse(
                  price.text.trim().replaceAll(',', '.'),
                );

                final parsedOldPrice = oldPrice.text.trim().isEmpty
                    ? 0.0
                    : double.tryParse(
                  oldPrice.text.trim().replaceAll(',', '.'),
                );

                final parsedDiscount = discount.text.trim().isEmpty
                    ? 0
                    : int.tryParse(discount.text.trim());

                final parsedStock = stock.text.trim().isEmpty
                    ? 0
                    : int.tryParse(stock.text.trim());

                if (productName.isEmpty ||
                    productCategory.isEmpty ||
                    parsedPrice == null ||
                    parsedPrice < 0 ||
                    parsedOldPrice == null ||
                    parsedOldPrice < 0 ||
                    parsedDiscount == null ||
                    parsedDiscount < 0 ||
                    parsedDiscount > 100 ||
                    parsedStock == null ||
                    parsedStock < 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Verifică datele introduse!'),
                    ),
                  );
                  return;
                }

                final data = <String, dynamic>{
                  'name': productName,
                  'price': parsedPrice,
                  'oldPrice': parsedOldPrice,
                  'discount': parsedDiscount,
                  'category': productCategory,
                  'stock': parsedStock,
                  'supplier': supplier.text.trim(),
                  'delivery': delivery.text.trim(),
                  'imageUrl': image.text.trim(),
                  'description': description.text.trim(),
                  'specifications': specifications.text.trim(),
                  'updatedAt': FieldValue.serverTimestamp(),
                };

                try {
                  if (productId == null) {
                    data['createdAt'] = FieldValue.serverTimestamp();

                    await FirebaseFirestore.instance
                        .collection(collection)
                        .add(data);
                  } else {
                    await FirebaseFirestore.instance
                        .collection(collection)
                        .doc(productId)
                        .update(data);
                  }

                  if (ctx.mounted) {
                    Navigator.of(ctx, rootNavigator: true).pop();
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Eroare: $e')),
                    );
                  }
                }
              },
              child: const Text('Salvează'),
            ),
          ],
        ),
      );

    await WidgetsBinding.instance.endOfFrame;

    name.dispose();
    price.dispose();
    oldPrice.dispose();
    discount.dispose();
    category.dispose();
    stock.dispose();
    supplier.dispose();
    delivery.dispose();
    image.dispose();
    description.dispose();
    specifications.dispose();
  }

  Widget _field(
      TextEditingController controller,
      String label, {
        TextInputType keyboard = TextInputType.text,
        int maxLines = 1,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: kBgLight,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Future<void> _deleteProduct(
      BuildContext context,
      String productId,
      ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ștergere produs'),
        content: const Text(
          'Sigur vrei să ștergi acest produs?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Anulează'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Șterge'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseFirestore.instance
          .collection(collection)
          .doc(productId)
          .delete();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBgLight,
      appBar: AppBar(
        title: const Text('Administrare produse'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kOrange,
        foregroundColor: Colors.white,
        onPressed: () => _openProductForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Adaugă produs'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection(collection)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Eroare la încărcarea produselor'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final products = snapshot.data!.docs;

          if (products.isEmpty) {
            return const Center(
              child: Text('Nu există produse.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final doc = products[index];
              final data = doc.data() as Map<String, dynamic>;
              final imageUrl =
              (data['imageUrl'] ?? '').toString().trim();

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: imageUrl.isEmpty
                      ? const SizedBox(
                    width: 55,
                    child: Icon(Icons.devices, size: 35),
                  )
                      : Image.network(
                    imageUrl,
                    width: 55,
                    errorBuilder: (_, __, ___) =>
                    const Icon(Icons.devices, size: 35),
                  ),
                  title: Text(data['name'] ?? 'Produs'),
                  subtitle: Text(
                    '${data['price'] ?? 0} lei | Stoc: ${data['stock'] ?? 0}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _openProductForm(
                          context,
                          productId: doc.id,
                          product: data,
                        );
                      } else if (value == 'delete') {
                        _deleteProduct(context, doc.id);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text('Editează'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Șterge'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
