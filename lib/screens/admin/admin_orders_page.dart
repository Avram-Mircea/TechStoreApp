import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../constants/app_colors.dart';

class AdminOrdersPage extends StatelessWidget {
  const AdminOrdersPage({super.key});

  final List<String> statuses = const [
    'Nouă',
    'În procesare',
    'Expediată',
    'Livrată',
    'Anulată',
  ];

  Future<void> _updateStatus(
      BuildContext context,
      String orderId,
      String status,
      ) async {
    try {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .update({'status': status});

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Status actualizat!')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Eroare: $e')),
        );
      }
    }
  }




  Future<void> _updateReturnStatus(
      BuildContext context,
      String orderId,
      String userId,
      String status,
      ) async {
    try {
      final firestore = FirebaseFirestore.instance;

      final batch = firestore.batch();

      final orderRef = firestore.collection('orders').doc(orderId);

      batch.update(orderRef, {
        'returnStatus': status,
      });

      // Dacă returul este aprobat, actualizăm garanțiile.
      if (status == 'Aprobat') {
        final profileRef =
        firestore.collection('user_profiles').doc(userId);

        final profileDoc = await profileRef.get();

        if (profileDoc.exists) {
          final data = profileDoc.data()!;
          final warranties =
          List<dynamic>.from(data['warranties'] ?? []);

          for (int i = 0; i < warranties.length; i++) {
            final warranty =
            Map<String, dynamic>.from(warranties[i]);

            if (warranty['orderId'] == orderId) {
              warranty['status'] = 'Anulată prin retur';
              warranties[i] = warranty;
            }
          }

          batch.update(profileRef, {
            'warranties': warranties,
          });
        }
      }

      await batch.commit();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Statusul returului a fost actualizat!'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Eroare: $e')),
      );
    }
  }



  void _showOrderDetails(
      BuildContext context,
      Map<String, dynamic> order,
      ) {
    final items = List<dynamic>.from(order['items'] ?? []);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Detalii comandă'),
        content: SizedBox(
          width: 450,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Comandă: ${order['id'] ?? ''}'),
                Text('Client: ${order['userEmail'] ?? 'Necunoscut'}'),
                Text('Data: ${order['date'] ?? ''}'),
                Text('Livrare: ${order['deliveryPoint'] ?? ''}'),
                Text('Plată: ${order['paymentMethod'] ?? ''}'),
                const Divider(),
                const Text(
                  'Produse comandate',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...items.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${item['name']} x${item['quantity']} '
                        '- ${item['price']} lei',
                  ),
                )),
                const Divider(),
                Text(
                  'Total: ${order['total'] ?? 0} lei',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: kOrange,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Închide'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBgLight,
      appBar: AppBar(
        title: const Text('Administrare comenzi'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Eroare la încărcarea comenzilor'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final orders = snapshot.data!.docs;

          if (orders.isEmpty) {
            return const Center(
              child: Text('Nu există comenzi înregistrate.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final doc = orders[index];
              final order = doc.data() as Map<String, dynamic>;
              final status = order['status'] ?? 'Nouă';
              final returnRequested = order['returnRequested'] == true;
              final returnStatus =
                  order['returnStatus'] ?? 'Solicitare de retur';

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.shopping_bag_outlined,
                            color: kOrange,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              order['id'] ?? doc.id,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: kNavy,
                              ),
                            ),
                          ),
                          Text(
                            '${order['total'] ?? 0} lei',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: kOrange,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('Client: ${order['userEmail'] ?? 'Necunoscut'}'),
                      Text('Data: ${order['date'] ?? ''}'),
                      const SizedBox(height: 12),
                      const Text(
                        'Status comandă',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: kNavy,
                        ),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        // ignore: deprecated_member_use
                        value: statuses.contains(status)
                            ? status
                            : 'Nouă',
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: kBgLight,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: statuses.map((s) {
                          return DropdownMenuItem(
                            value: s,
                            child: Text(s),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            _updateStatus(context, doc.id, value);
                          }
                        },
                      ),

                      if (returnRequested) ...[
                        const Divider(height: 24),
                        const Text(
                          'CERERE DE RETUR',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: kOrange,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Status retur: $returnStatus',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          // ignore: deprecated_member_use
                          value: [
                            'Solicitare de retur',
                            'Aprobat',
                            'Respins',
                            'Retur finalizat',
                          ].contains(returnStatus)
                              ? returnStatus
                              : 'Solicitare de retur',
                          decoration: InputDecoration(
                            labelText: 'Gestionează returul',
                            filled: true,
                            fillColor: kBgLight,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          items: [
                            'Solicitare de retur',
                            'Aprobat',
                            'Respins',
                            'Retur finalizat',
                          ].map((s) {
                            return DropdownMenuItem(
                              value: s,
                              child: Text(s),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              _updateReturnStatus(
                                context,
                                doc.id,
                                order['userId'] ?? '',
                                value,
                              );
                            }
                          },
                        ),
                      ],

                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () =>
                              _showOrderDetails(context, order),
                          icon: const Icon(Icons.visibility_outlined),
                          label: const Text('Vezi detalii'),
                        ),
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