import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../models/cart_item.dart';
import '../services/cart_manager.dart';
import '../services/user_profile_manager.dart';
import '../services/product_utils.dart';
import '../services/pricing_service.dart';
import 'account/cards_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';


// PAGINA COS DE CUMPARATURI & PLATA COMANDA
class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

// Sumarul comenzii: produse + cost livrare - reducere (cod bonus).
class _OrderTotals {
  final double subtotal;
  final double deliveryCost;
  final double discount;
  final double total;
  final String promoCode;

  const _OrderTotals({
    required this.subtotal,
    required this.deliveryCost,
    required this.discount,
    required this.total,
    required this.promoCode,
  });
}

class _CartPageState extends State<CartPage> {
  String _deliveryMethod = 'Locker';

  final TextEditingController _promoController = TextEditingController();
  String _appliedPromo = '';
  String? _promoError;

  @override
  void dispose() {
    _promoController.dispose();
    super.dispose();
  }

  String _lei(double value) => '${value.toStringAsFixed(2)} lei';

  // În profil locker-ul și adresa sunt inițial șiruri goale (nu null),
  // deci folosim valorile implicite când câmpul este gol.
  String _lockerOf(Map<String, dynamic> profile) {
    final text = (profile['favoriteLocker'] ?? '').toString().trim();
    return text.isNotEmpty ? text : 'Locker Electroputere Mall Craiova';
  }

  String _addressOf(Map<String, dynamic> profile) {
    final text = (profile['address'] ?? '').toString().trim();
    return text.isNotEmpty ? text : 'Bulevardul Decebal nr. 107';
  }

  _OrderTotals _computeTotals() {
    final double subtotal = CartManager.total;
    final PromoResult? checked = _appliedPromo.isEmpty
        ? null
        : PricingService.applyPromo(_appliedPromo, subtotal);
    // Codul se aplică doar dacă este valid pentru valoarea curentă a coșului.
    final PromoResult? promo =
        (checked != null && checked.isValid) ? checked : null;

    final double baseDelivery =
        PricingService.deliveryFee(_deliveryMethod, subtotal);
    final double deliveryCost =
        (promo != null && promo.freeDelivery) ? 0 : baseDelivery;
    final double discount = promo != null ? promo.discount : 0;

    double total = subtotal - discount + deliveryCost;
    if (total < 0) total = 0;

    return _OrderTotals(
      subtotal: subtotal,
      deliveryCost: deliveryCost,
      discount: discount,
      total: total,
      promoCode: promo != null ? promo.code : '',
    );
  }

  void _applyPromo() {
    final code = _promoController.text.trim();
    if (code.isEmpty) return;

    final result = PricingService.applyPromo(code, CartManager.total);
    setState(() {
      if (result.isValid) {
        _appliedPromo = result.code;
        _promoError = null;
        _promoController.clear();
      } else {
        _promoError = result.error;
      }
    });
  }

  void _removePromo() {
    setState(() {
      _appliedPromo = '';
      _promoError = null;
    });
  }

  Future<void> _checkout() async {
    final items = CartManager.items.value;
    if (items.isEmpty) return;

    final profileData =
        Map<String, dynamic>.from(UserProfileManager.profile.value);
    final List<dynamic> cards = profileData['cards'] ?? [];
    final String selectedCard =
        cards.isNotEmpty ? cards.first['number'] : 'Plata cu cardul';

    final _OrderTotals totals = _computeTotals();
    final double finalTotal = totals.total;
    final String orderId =
        'TS-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final String today =
        '${DateTime.now().day}.${DateTime.now().month}.${DateTime.now().year}';

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Trebuie să te autentifici pentru a plasa o comandă!'),
          backgroundColor: kOrange,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    // VERIFICARE ȘI SCĂDERE STOC
    try {
      final firestore = FirebaseFirestore.instance;

      await firestore.runTransaction((transaction) async {
        final refs = items.map(
              (item) => firestore.collection('products').doc(item.id),
        ).toList();

        // Citim toate produsele înainte de orice modificare.
        final snapshots = <DocumentSnapshot<Map<String, dynamic>>>[];

        for (final ref in refs) {
          snapshots.add(await transaction.get(ref));
        }

        // Verificăm stocul tuturor produselor.
        for (int i = 0; i < items.length; i++) {
          final data = snapshots[i].data();

          if (data == null) {
            throw Exception('Produsul ${items[i].name} nu există.');
          }

          final stock = parseInt(data['stock']);

          if (stock < items[i].quantity) {
            throw Exception(
              'Stoc insuficient pentru ${items[i].name}. Disponibil: $stock.',
            );
          }
        }

        // Scădem stocul.
        for (int i = 0; i < items.length; i++) {
          final stock = parseInt(snapshots[i].data()!['stock']);

          transaction.update(refs[i], {
            'stock': stock - items[i].quantity,
          });
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    final newOrder = <String, dynamic>{
      'id': orderId,
      'userId': user.uid,
      'userEmail': user.email,
      'date': today,
      'createdAt': FieldValue.serverTimestamp(),
      'subtotal': totals.subtotal,
      'deliveryCost': totals.deliveryCost,
      'discount': totals.discount,
      'promoCode': totals.promoCode,
      'total': finalTotal,
      'status': 'Nouă',
      'paymentMethod': selectedCard,
      'deliveryPoint': _deliveryMethod == 'Locker'
          ? _lockerOf(profileData)
          : _addressOf(profileData),
      'items': items.map((e) => <String, dynamic>{
        'name': e.name,
        'price': e.price,
        'quantity': e.quantity,
      }).toList(),
    };

    await FirebaseFirestore.instance
        .collection('orders')
        .doc(orderId)
        .set(newOrder);

    final List<dynamic> warranties =
        List<dynamic>.from(profileData['warranties'] ?? []);
    for (final item in items) {
      warranties.insert(0, <String, dynamic>{
        'productName': item.name,
        'orderId': orderId,
        'validUntil':
            '${DateTime.now().day}.${DateTime.now().month}.${DateTime.now().year + 2}',
        'serial': 'SN-${DateTime.now().millisecondsSinceEpoch % 999999}',
        'status': 'Activă (24 luni)',
      });
    }
    profileData['warranties'] = warranties;

    await UserProfileManager.saveProfile(profileData);
    await UserProfileManager.addNotification(
      'Comanda $orderId a fost plasată!',
      'Valoare: ${finalTotal.toStringAsFixed(2)} lei. Certificatele de garanție au fost salvate în cont.',
    );

    CartManager.clear();

    if (mounted) {
      setState(() {
        _appliedPromo = '';
        _promoError = null;
      });
    }

    if (mounted) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.green, size: 28),
              SizedBox(width: 8),
              Expanded(child: Text('Comandă confirmată!')),
            ],
          ),
          content: Text(
            'Comanda $orderId în valoare de ${finalTotal.toStringAsFixed(2)} lei a fost înregistrată.\n\n'
            'Poți vedea comanda și garanția produselor în secțiunea Cont.',
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: kNavy,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Coș de cumpărături')),
      body: ValueListenableBuilder<List<CartItem>>(
        valueListenable: CartManager.items,
        builder: (context, items, child) {
          if (items.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_bag_outlined,
                      size: 72, color: Colors.blueGrey),
                  SizedBox(height: 12),
                  Text(
                    'Coșul tău este gol',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: kNavy),
                  ),
                  SizedBox(height: 4),
                  Text('Adaugă produse din catalog pentru a plasa o comandă.'),
                ],
              ),
            );
          }

          final totals = _computeTotals();
          final total = totals.total;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ...items.map(
                      (item) => Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: kBorderColor),
                        ),
                        child: ListTile(
                          leading: Image.network(
                            item.imageUrl,
                            width: 50,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(Icons.devices_rounded, color: kNavy),
                          ),
                          title: Text(
                            item.name,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, color: kNavy),
                          ),
                          subtitle: Text(
                            '${item.price} lei',
                            style: const TextStyle(
                                color: kOrange, fontWeight: FontWeight.w600),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline,
                                    color: kNavy),
                                onPressed: () =>
                                    CartManager.updateQuantity(item.id, -1),
                              ),
                              Text(
                                '${item.quantity}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                  color: kOrange,
                                ),
                                onPressed: () async {
                                  final messenger = ScaffoldMessenger.of(context);

                                  try {
                                    final doc = await FirebaseFirestore.instance
                                        .collection('products')
                                        .doc(item.id)
                                        .get();

                                    if (!mounted) return;

                                    if (!doc.exists) return;

                                    final stock = parseInt(doc.data()?['stock']);

                                    if (item.quantity >= stock) {
                                      messenger.showSnackBar(
                                        const SnackBar(
                                          content: Text('Ai atins limita stocului disponibil!'),
                                        ),
                                      );
                                      return;
                                    }

                                    CartManager.updateQuantity(item.id, 1);
                                  } catch (e) {
                                    if (!mounted) return;

                                    messenger.showSnackBar(
                                      const SnackBar(
                                        content: Text('Nu am putut verifica stocul. Încearcă din nou.'),
                                      ),
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ValueListenableBuilder<Map<String, dynamic>>(
                      valueListenable: UserProfileManager.profile,
                      builder: (context, profile, innerChild) {
                        final locker = _lockerOf(profile);
                        final address = _addressOf(profile);
                        final List<dynamic> cards = profile['cards'] ?? [];
                        final cardText = cards.isNotEmpty
                            ? '${cards.first['type']} (${cards.first['number']})'
                            : 'Card bancar salvat';

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Metodă de livrare',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: kNavy),
                            ),
                            const SizedBox(height: 8),
                            _buildSelectOption(
                              selected: _deliveryMethod == 'Locker',
                              title: 'Ridicare din Punct de Livrare Favorit',
                              subtitle: locker,
                              priceLabel: PricingService.feeLabel(
                                  'Locker', totals.subtotal),
                              icon: Icons.inventory_2_outlined,
                              onTap: () =>
                                  setState(() => _deliveryMethod = 'Locker'),
                            ),
                            const SizedBox(height: 8),
                            _buildSelectOption(
                              selected: _deliveryMethod == 'Curier',
                              title: 'Livrare prin Curier la Adresă',
                              subtitle: address,
                              priceLabel: PricingService.feeLabel(
                                  'Curier', totals.subtotal),
                              icon: Icons.local_shipping_outlined,
                              onTap: () =>
                                  setState(() => _deliveryMethod = 'Curier'),
                            ),
                            const SizedBox(height: 16),
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: kBorderColor),
                              ),
                              child: ListTile(
                                leading: const Icon(Icons.credit_card_rounded,
                                    color: kNavy),
                                title: const Text(
                                  'Plata cu cardul salvat',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(cardText),
                                trailing: TextButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (context) =>
                                              const CardsPage()),
                                    );
                                  },
                                  child: const Text('Modifică'),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildPromoBox(totals),
                    const SizedBox(height: 16),
                    _buildSummary(totals),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: kBorderColor)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total comandă:',
                            style: TextStyle(color: Colors.blueGrey)),
                        Text(
                          '${total.toStringAsFixed(2)} lei',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: kNavy,
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kOrange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 22, vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _checkout,
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: const Text(
                        'Plătește comanda',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // CODUL BONUS
  Widget _buildPromoBox(_OrderTotals totals) {
    final bool applied = totals.promoCode.isNotEmpty;
    // Codul aplicat anterior nu mai este valabil (ex.: s-a scăzut valoarea coșului).
    final PromoResult? stale = _appliedPromo.isNotEmpty && !applied
        ? PricingService.applyPromo(_appliedPromo, totals.subtotal)
        : null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cod bonus',
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 16, color: kNavy),
          ),
          const SizedBox(height: 8),
          if (applied)
            Row(
              children: [
                const Icon(Icons.local_offer_rounded,
                    color: Colors.green, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Cod ${totals.promoCode} aplicat',
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _removePromo,
                  child: const Text('Elimină'),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _promoController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      hintText: 'Introdu codul bonus',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _applyPromo(),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kNavy,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _applyPromo,
                  child: const Text('Aplică'),
                ),
              ],
            ),
          if (_promoError != null && !applied) ...[
            const SizedBox(height: 6),
            Text(
              _promoError!,
              style: const TextStyle(color: Colors.red, fontSize: 12.5),
            ),
          ],
          if (stale != null && !stale.isValid) ...[
            const SizedBox(height: 6),
            Text(
              stale.error ?? '',
              style: const TextStyle(color: Colors.red, fontSize: 12.5),
            ),
          ],
        ],
      ),
    );
  }

  // SUMARUL COMENZII
  Widget _buildSummary(_OrderTotals totals) {
    Widget line(String label, String value, {Color? color, bool bold = false}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                color: color ?? Colors.blueGrey,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                color: color ?? kNavy,
                fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sumar comandă',
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 16, color: kNavy),
          ),
          const SizedBox(height: 8),
          ...CartManager.items.value.map(
            (item) => line(
              '${item.quantity} x ${item.name}',
              _lei(item.price * item.quantity),
            ),
          ),
          const Divider(height: 18),
          line('Valoare produse', _lei(totals.subtotal)),
          line(
            'Cost livrare',
            totals.deliveryCost == 0 ? 'Gratuit' : _lei(totals.deliveryCost),
          ),
          if (totals.discount > 0)
            line(
              'Reducere (${totals.promoCode})',
              '- ${_lei(totals.discount)}',
              color: Colors.green,
            ),
          const Divider(height: 18),
          line('Total de plată', _lei(totals.total), bold: true),
          const SizedBox(height: 4),
          Text(
            'Livrare gratuită pentru comenzi de minim '
            '${PricingService.freeDeliveryThreshold.toStringAsFixed(0)} lei.',
            style: const TextStyle(fontSize: 12, color: Colors.blueGrey),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectOption({
    required bool selected,
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
    String? priceLabel,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? kOrangeSoft : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? kOrange : kBorderColor,
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? kOrange : kNavy),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: kNavy,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    subtitle,
                    style:
                        const TextStyle(fontSize: 12.5, color: Colors.black54),
                  ),
                ],
              ),
            ),
            if (priceLabel != null) ...[
              Text(
                priceLabel,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: priceLabel == 'Gratuit' ? Colors.green : kNavy,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? kOrange : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}
