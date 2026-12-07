import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../constants/app_colors.dart';

// 4. COMENZILE MELE
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Comenzile mele')),
      body: Builder(
        builder: (context) {
          final user = FirebaseAuth.instance.currentUser;

          if (user == null) {
            return const Center(
              child: Text('Trebuie să te autentifici.'),
            );
          }

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('orders')
                .where('userId', isEqualTo: user.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text('Eroare: ${snapshot.error}'),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final orders = snapshot.data!.docs.toList();

              orders.sort((a, b) {
                final dateA = (a.data() as Map<String, dynamic>)['createdAt'];
                final dateB = (b.data() as Map<String, dynamic>)['createdAt'];

                final timeA = dateA is Timestamp ? dateA : Timestamp(0, 0);
                final timeB = dateB is Timestamp ? dateB : Timestamp(0, 0);

                return timeB.compareTo(timeA);
              });

              if (orders.isEmpty) {
                return const Center(
                  child: Text('Nu ai plasat nicio comandă încă.'),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: orders.length,
                itemBuilder: (context, index) {
                  final order = orders[index].data()
                  as Map<String, dynamic>;

                  final orderStatus = order['status'] ?? 'Nouă';
                  final returnRequested = order['returnRequested'] == true;
                  final returnStatus =
                      order['returnStatus'] ?? 'Solicitare de retur';

                  final canRequestReturn =
                      orderStatus == 'Livrată' && !returnRequested;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: kBorderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Comanda ${order['id']}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: kNavy),
                            ),
                            Text(
                              '${order['total']} lei',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: kOrange),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text('Data: ${order['date']} • ${order['deliveryPoint']}'),
                        const SizedBox(height: 4),
                        Text(
                          order['status'] ?? 'Înregistrată',
                          style: const TextStyle(
                              color: Colors.green, fontWeight: FontWeight.w600),
                        ),
                        const Divider(height: 20),
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            onPressed: canRequestReturn
                                ? () async {
                              try {
                                await FirebaseFirestore.instance
                                    .collection('orders')
                                    .doc(orders[index].id)
                                    .update({
                                  'returnRequested': true,
                                  'returnStatus': 'Solicitare de retur',
                                });

                                if (!context.mounted) return;

                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Solicitarea de retur a fost creată!',
                                    ),
                                  ),
                                );
                              } catch (e) {
                                if (!context.mounted) return;

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Eroare: $e')),
                                );
                              }
                            }
                                : null,
                            icon: const Icon(
                              Icons.assignment_return_outlined,
                              size: 18,
                            ),
                            label: Text(
                              returnRequested
                                  ? returnStatus
                                  : orderStatus == 'Anulată'
                                  ? 'Comandă anulată'
                                  : orderStatus != 'Livrată'
                                  ? 'Disponibil după livrare'
                                  : 'Returnează comanda',
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
