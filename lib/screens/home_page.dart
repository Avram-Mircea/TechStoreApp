import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/app_colors.dart';
import '../models/cart_item.dart';
import '../services/cart_manager.dart';
import '../services/product_utils.dart';
import '../services/favorites_manager.dart';
import '../services/user_profile_manager.dart';
import 'product_detail_page.dart';
import 'account/notifications_page.dart';

// PAGINA ACASA (CAUTARE, BANNER, FILTRU CATEGORII, GRID PRODUSE)
class HomePage extends StatefulWidget {
  final String? initialCategory;
  final VoidCallback? onClearCategory;

  const HomePage({super.key, this.initialCategory, this.onClearCategory});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _minPriceController = TextEditingController();
  final TextEditingController _maxPriceController = TextEditingController();
  final TextEditingController _modelController = TextEditingController();

  bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  // FILTRE PRODUSE
  String _minPrice = '';
  String _maxPrice = '';
  String _modelFilter = '';

  String? _selectedSupplier;
  String? _selectedDelivery;

  String _stockFilter = 'Toate';
  String _filterOperator = 'ȘI';

  List<String> _suppliers = [];
  List<String> _deliveries = [];

  @override
  void dispose() {
    _searchController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  // Căutare după nume, furnizor sau categorie (fără diferență de
  // majuscule / diacritice).
  bool _matchesSearch(Map<String, dynamic> data) {
    final query = normalizeText(_searchQuery);
    if (query.isEmpty) return true;

    return <dynamic>[data['name'], data['supplier'], data['category']].any(
      (field) => normalizeText((field ?? '').toString()).contains(query),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: kNavy,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.bolt_rounded, color: kOrange, size: 20),
            ),
            const SizedBox(width: 10),
            const Text(
              'TechStore',
              style: TextStyle(
                color: kNavy,
                fontWeight: FontWeight.w800,
                fontSize: 22,
                letterSpacing: -0.5,
              ),
            ),
            const Text(
              '.',
              style: TextStyle(
                color: kOrange,
                fontWeight: FontWeight.w900,
                fontSize: 24,
              ),
            ),
          ],
        ),
        actions: [
          ValueListenableBuilder<Map<String, dynamic>>(
            valueListenable: UserProfileManager.profile,
            builder: (context, profileData, child) {
              final List<dynamic> notifs = profileData['notifications'] ?? [];
              final unread = notifs.where((n) => n['read'] == false).length;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: IconButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const NotificationsPage(),
                      ),
                    );
                  },
                  icon: Badge(
                    isLabelVisible: unread > 0,
                    backgroundColor: kOrange,
                    label: Text('$unread'),
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      color: kNavy,
                      size: 26,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // BARA DE CAUTARE CU UMBRA FINA SI CONTUR
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: kBorderColor),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A142B4A),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
                decoration: InputDecoration(
                  hintText: 'Caută telefoane, laptopuri, accesorii...',
                  hintStyle: TextStyle(color: Colors.blueGrey.shade300),
                  prefixIcon: const Icon(Icons.search_rounded, color: kNavy),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, color: kNavy),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // BANNER PROMOTIONAL PERSONALIZAT TECHSTORE
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kNavy, kNavyLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33142B4A),
                    blurRadius: 16,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: kOrange,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'NOUA GENERAȚIE TECH',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Performanță în fiecare detaliu.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Garanție digitală 24 luni și livrare rapidă în locker.',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: const Color(0x26FFFFFF),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0x33FFFFFF)),
                    ),
                    child: const Icon(
                      Icons.devices_other_rounded,
                      color: kOrange,
                      size: 34,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // CHIP FILTRU CATEGORIE DACA ESTE SELECTAT
            if (widget.initialCategory != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: kOrangeSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: kOrange),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Filtru: ${widget.initialCategory}',
                            style: const TextStyle(
                              color: kOrange,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: widget.onClearCategory,
                            child: const Icon(
                              Icons.close,
                              size: 16,
                              color: kOrange,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Produse recomandate',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: kNavy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            Container(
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
                    'Filtrare produse',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: kNavy,
                    ),
                  ),
                  const SizedBox(height: 14),

                  const Text('Interval de preț (lei)'),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _minPriceController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            hintText: 'Preț minim',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (value) {
                            _minPrice = value;
                            setState(() {});
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _maxPriceController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            hintText: 'Preț maxim',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (value) {
                            _maxPrice = value;
                            setState(() {});
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  const Text('Model produs'),
                  TextField(
                    controller: _modelController,
                    decoration: const InputDecoration(
                      hintText: 'Ex: Samsung, ASUS, Apple...',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      _modelFilter = value.trim();
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 12),

                  const Text('Furnizor'),
                  DropdownButtonFormField<String?>(
                    // ignore: deprecated_member_use
                    value: _selectedSupplier,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Toți furnizorii'),
                      ),
                      ..._suppliers.map(
                            (s) => DropdownMenuItem<String?>(
                          value: s,
                          child: Text(s),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedSupplier = value);
                    },
                  ),
                  const SizedBox(height: 12),

                  const Text('Modalitate de livrare'),
                  DropdownButtonFormField<String?>(
                    // ignore: deprecated_member_use
                    value: _selectedDelivery,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Toate modalitățile'),
                      ),
                      ..._deliveries.map(
                            (s) => DropdownMenuItem<String?>(
                          value: s,
                          child: Text(s),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedDelivery = value);
                    },
                  ),
                  const SizedBox(height: 12),

                  const Text('Disponibilitate stoc'),
                  DropdownButtonFormField<String>(
                    // ignore: deprecated_member_use
                    value: _stockFilter,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Toate',
                        child: Text('Toate produsele'),
                      ),
                      DropdownMenuItem(
                        value: 'În stoc',
                        child: Text('Doar în stoc'),
                      ),
                      DropdownMenuItem(
                        value: 'Epuizat',
                        child: Text('Stoc epuizat'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _stockFilter = value);
                      }
                    },
                  ),
                  const SizedBox(height: 14),

                  const Text('Operator între criteriile de filtrare'),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'ȘI',
                        label: Text('ȘI (AND)'),
                      ),
                      ButtonSegment(
                        value: 'SAU',
                        label: Text('SAU (OR)'),
                      ),
                    ],
                    selected: {_filterOperator},
                    onSelectionChanged: (value) {
                      setState(() {
                        _filterOperator = value.first;
                      });
                    },
                  ),
                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _minPrice = '';
                          _maxPrice = '';
                          _modelFilter = '';

                          _minPriceController.clear();
                          _maxPriceController.clear();
                          _modelController.clear();

                          _selectedSupplier = null;
                          _selectedDelivery = null;
                          _stockFilter = 'Toate';
                          _filterOperator = 'ȘI';
                        });
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Resetează filtrele'),
                    ),
                  ),
                ],
              ),
            ),

            // FILTRARE PRODUSE
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('products')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text('Eroare: ${snapshot.error}');
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allDocs = snapshot.data!.docs;

                final newSuppliers = allDocs
                    .map((doc) => (doc.data() as Map<String, dynamic>)['supplier']?.toString() ?? '')
                    .where((s) => s.isNotEmpty)
                    .toSet()
                    .toList()
                  ..sort();

                final newDeliveries = allDocs
                    .map((doc) => (doc.data() as Map<String, dynamic>)['delivery']?.toString() ?? '')
                    .where((s) => s.isNotEmpty)
                    .toSet()
                    .toList()
                  ..sort();

                if (!_listEquals(_suppliers, newSuppliers) || !_listEquals(_deliveries, newDeliveries)) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    setState(() {
                      _suppliers = newSuppliers;
                      _deliveries = newDeliveries;
                    });
                  });
                }

                final filteredDocs = allDocs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;

                  final name = (data['name'] ?? '').toString().toLowerCase();
                  final supplier = (data['supplier'] ?? '').toString();
                  final delivery = (data['delivery'] ?? '').toString();

                  final price = parseDouble(data['price']);
                  final stock = parseInt(data['stock']);

                  // Căutarea și categoria aleasă din pagina Categorii
                  // restrâng mereu lista (ȘI), indiferent de operatorul ales
                  // pentru filtrele din formular.
                  if (!_matchesSearch(data)) return false;

                  if (widget.initialCategory != null &&
                      !categoryMatches(
                        data['category'],
                        widget.initialCategory!,
                      )) {
                    return false;
                  }

                  final conditions = <bool>[];

                  if (_minPrice.isNotEmpty) {
                    conditions.add(price >= (double.tryParse(_minPrice) ?? 0));
                  }

                  if (_maxPrice.isNotEmpty) {
                    conditions.add(
                      price <= (double.tryParse(_maxPrice) ?? double.infinity),
                    );
                  }

                  if (_modelFilter.isNotEmpty) {
                    conditions.add(name.contains(_modelFilter.toLowerCase()));
                  }

                  if (_selectedSupplier != null) {
                    conditions.add(supplier == _selectedSupplier);
                  }

                  if (_selectedDelivery != null) {
                    conditions.add(delivery == _selectedDelivery);
                  }

                  if (_stockFilter == 'În stoc') {
                    conditions.add(stock > 0);
                  } else if (_stockFilter == 'Epuizat') {
                    conditions.add(stock <= 0);
                  }

                  if (conditions.isEmpty) return true;

                  return _filterOperator == 'ȘI'
                      ? conditions.every((condition) => condition)
                      : conditions.any((condition) => condition);
                }).toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),

                    if (filteredDocs.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Nu există produse care corespund filtrelor.',
                            style: TextStyle(color: kNavy, fontSize: 15),
                          ),
                        ),
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredDocs.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.68,
                            ),
                        itemBuilder: (context, index) {
                          final doc = filteredDocs[index];
                          final data = doc.data() as Map<String, dynamic>;


                          final int stock = parseInt(data['stock']);

                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: kBorderColor),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Stack(
                                    children: [
                                      Positioned.fill(
                                        child: GestureDetector(
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) => ProductDetailPage(
                                                  productId: doc.id,
                                                  product: data,
                                                ),
                                              ),
                                            );
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.all(10),
                                            child: Image.network(
                                              data['imageUrl'] ?? '',
                                              width: double.infinity,
                                              fit: BoxFit.contain,
                                              errorBuilder: (context, error, stackTrace) {
                                                return const Icon(
                                                  Icons.devices_other_rounded,
                                                  size: 55,
                                                  color: kNavy,
                                                );
                                              },
                                            ),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        right: 6,
                                        top: 6,
                                        child: ValueListenableBuilder<Set<String>>(
                                          valueListenable: FavoritesManager.favorites,
                                          builder: (context, favorites, child) {
                                            final isFavorite = favorites.contains(doc.id);
                                            return InkWell(
                                              onTap: () => FavoritesManager.toggle(doc.id),
                                              borderRadius: BorderRadius.circular(20),
                                              child: Container(
                                                padding: const EdgeInsets.all(6),
                                                decoration: BoxDecoration(
                                                  color: isFavorite ? kOrangeSoft : kBgLight,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(
                                                  isFavorite
                                                      ? Icons.favorite_rounded
                                                      : Icons.favorite_border_rounded,
                                                  color: kOrange,
                                                  size: 19,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        data['name'] ?? 'Produs TechStore',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: kNavy,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${data['price']} lei',
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w900,
                                          color: kOrange,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Icon(
                                            stock > 0
                                                ? Icons.check_circle
                                                : Icons.cancel,
                                            size: 15,
                                            color: stock > 0 ? Colors.green : Colors.red,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            stock > 0 ? 'În stoc ($stock)' : 'Stoc epuizat',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: stock > 0 ? Colors.green : Colors.red,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      ValueListenableBuilder<List<CartItem>>(
                                        valueListenable: CartManager.items,
                                        builder: (context, cartItems, child) {
                                          // Cât din stoc a fost deja pus în coș.
                                          final int inCart =
                                              CartManager.quantityInCart(doc.id);
                                          final bool limitReached =
                                              inCart >= stock;

                                          return SizedBox(
                                            width: double.infinity,
                                            child: ElevatedButton.icon(
                                              onPressed:
                                                  stock > 0 && !limitReached
                                                      ? () {
                                                          final bool added =
                                                              CartManager
                                                                  .addProduct(
                                                            doc.id,
                                                            data,
                                                          );
                                                          ScaffoldMessenger.of(
                                                                  context)
                                                              .showSnackBar(
                                                            SnackBar(
                                                              content: Text(
                                                                added
                                                                    ? '${data['name']} a fost adăugat în coș!'
                                                                    : 'Ai atins limita stocului disponibil!',
                                                              ),
                                                              backgroundColor:
                                                                  added
                                                                      ? kNavy
                                                                      : kOrange,
                                                            ),
                                                          );
                                                        }
                                                      : null,
                                              icon: const Icon(
                                                Icons.shopping_cart_outlined,
                                                size: 16,
                                              ),
                                              label: Text(
                                                limitReached && stock > 0
                                                    ? 'Stoc maxim în coș'
                                                    : 'Adaugă în coș',
                                                style: const TextStyle(
                                                    fontSize: 12),
                                              ),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: kNavy,
                                                foregroundColor: Colors.white,
                                                disabledBackgroundColor:
                                                    Colors.grey.shade300,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 9),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                      const SizedBox(height: 10),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );

                        },
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
