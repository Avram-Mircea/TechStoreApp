
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../constants/app_colors.dart';

// 5. RETURURILE MELE
class ReturnsPage extends StatelessWidget {
  const ReturnsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Retururile mele')),
        body: const Center(
          child: Text('Trebuie să te autentifici.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Retururile mele')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .where('userId', isEqualTo: user.uid)
            .where('returnRequested', isEqualTo: true)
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

          final returns = snapshot.data!.docs;

          if (returns.isEmpty) {
            return const Center(
              child: Text('Nu ai nicio cerere de retur activă.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: returns.length,
            itemBuilder: (context, index) {
              final order = returns[index].data()
              as Map<String, dynamic>;

              final returnStatus =
                  order['returnStatus'] ?? 'Solicitare de retur';

              return Card(
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const Icon(
                    Icons.assignment_return_rounded,
                    color: kOrange,
                    size: 30,
                  ),
                  title: Text(
                    'Retur comandă ${order['id']}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: kNavy,
                    ),
                  ),
                  subtitle: Text(
                    'Data comenzii: ${order['date']}\n'
                        'Status: $returnStatus',
                  ),
                  isThreeLine: true,
                  trailing: Text(
                    '${order['total']} lei',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: kOrange,
                    ),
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
