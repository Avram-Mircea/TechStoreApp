import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../constants/app_colors.dart';
import '../../services/review_service.dart';
import '../../services/user_profile_manager.dart';

/// Dialogul de adăugare a unui review pentru un produs.
/// Review-ul se salvează în sub-colecția publică products/{id}/reviews,
/// deci îl pot vedea toți clienții de pe pagina produsului.
Future<void> showAddReviewDialog(
  BuildContext context, {
  required String productId,
  required String productName,
}) async {
  final messenger = ScaffoldMessenger.of(context);

  if (FirebaseAuth.instance.currentUser == null) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Trebuie să te autentifici pentru a lăsa un review.'),
      ),
    );
    return;
  }

  final commentCtrl = TextEditingController();
  int stars = 5;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: const Text('Adaugă un review'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                productName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: kNavy,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (i) => IconButton(
                    onPressed: () => setDialogState(() => stars = i + 1),
                    icon: Icon(
                      i < stars
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: kOrange,
                    ),
                  ),
                ),
              ),
              TextField(
                controller: commentCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Comentariul tău',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Anulează'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kNavy,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final navigator = Navigator.of(dialogContext);
              try {
                await ReviewService.submit(
                  productId: productId,
                  productName: productName,
                  stars: stars,
                  comment: commentCtrl.text.trim(),
                );
                navigator.pop();
                messenger.showSnackBar(
                  const SnackBar(
                    backgroundColor: kNavy,
                    content: Text('Review-ul tău a fost publicat!'),
                  ),
                );
              } catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text('Nu am putut salva review-ul: $e')),
                );
              }
            },
            child: const Text('Publică'),
          ),
        ],
      ),
    ),
  );
}

// 7. REVIEW-URILE MELE
class ReviewsPage extends StatefulWidget {
  final String? initialProductName;
  const ReviewsPage({super.key, this.initialProductName});

  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  // Review-urile sunt legate de un produs din catalog: utilizatorul alege
  // mai întâi produsul, apoi scrie review-ul.
  Future<void> _chooseProductAndReview() async {
    final messenger = ScaffoldMessenger.of(context);

    QuerySnapshot<Map<String, dynamic>> snapshot;
    try {
      snapshot = await FirebaseFirestore.instance.collection('products').get();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Nu am putut încărca produsele: $e')),
      );
      return;
    }

    if (!mounted) return;

    final docs = snapshot.docs;
    if (docs.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Nu există produse în catalog.')),
      );
      return;
    }

    final selected =
        await showDialog<QueryDocumentSnapshot<Map<String, dynamic>>>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Alege produsul'),
        children: docs
            .map(
              (doc) => SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, doc),
                child: Text(
                  (doc.data()['name'] ?? 'Produs TechStore').toString(),
                ),
              ),
            )
            .toList(),
      ),
    );

    if (selected == null || !mounted) return;

    await showAddReviewDialog(
      context,
      productId: selected.id,
      productName: (selected.data()['name'] ?? 'Produs TechStore').toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Review-urile mele')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kOrange,
        foregroundColor: Colors.white,
        onPressed: _chooseProductAndReview,
        icon: const Icon(Icons.rate_review_outlined),
        label: const Text('Adaugă review'),
      ),
      body: ValueListenableBuilder<Map<String, dynamic>>(
        valueListenable: UserProfileManager.profile,
        builder: (context, profile, child) {
          final List<dynamic> reviews = profile['reviews'] ?? [];
          if (reviews.isEmpty) {
            return const Center(
                child: Text('Nu ai adăugat niciun review încă.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: reviews.length,
            itemBuilder: (context, index) {
              final rev = reviews[index] as Map<String, dynamic>;
              final int stars = (rev['stars'] ?? 5) as int;
              return Card(
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(rev['product'] ?? '',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(rev['comment'] ?? ''),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      stars,
                      (i) => const Icon(Icons.star_rounded,
                          color: kOrange, size: 18),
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
