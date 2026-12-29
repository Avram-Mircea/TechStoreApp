import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../constants/app_colors.dart';
import '../../services/review_service.dart';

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

    final dynamic snapshot;
    try {
      snapshot = await FirebaseFirestore.instance.collection('products').get();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Nu am putut încărca produsele: $e')),
      );
      return;
    }

    if (!mounted) return;

    final List<dynamic> docs = snapshot.docs as List<dynamic>;
    if (docs.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Nu există produse în catalog.')),
      );
      return;
    }

    final selected = await showDialog<dynamic>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Alege produsul'),
        children: docs.map((doc) {
          final Map<String, dynamic> data =
              (doc.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, doc),
            child: Text((data['name'] ?? 'Produs TechStore').toString()),
          );
        }).toList(),
      ),
    );

    if (selected == null || !mounted) return;

    final Map<String, dynamic> selectedData =
        (selected.data() as Map<String, dynamic>?) ?? <String, dynamic>{};

    await showAddReviewDialog(
      context,
      productId: selected.id.toString(),
      productName: (selectedData['name'] ?? 'Produs TechStore').toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Review-uri'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Toate'),
              Tab(text: 'Ale mele'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: kOrange,
          foregroundColor: Colors.white,
          onPressed: _chooseProductAndReview,
          icon: const Icon(Icons.rate_review_outlined),
          label: const Text('Adaugă review'),
        ),
        body: TabBarView(
          children: [
            const _ReviewsList(onlyMine: false, currentUid: null),
            _ReviewsList(onlyMine: true, currentUid: currentUid),
          ],
        ),
      ),
    );
  }
}
class _ReviewsList extends StatelessWidget {
  final bool onlyMine;
  final String? currentUid;

  const _ReviewsList({
    required this.onlyMine,
    required this.currentUid,
  });

  @override
  Widget build(BuildContext context) {
    if (onlyMine && currentUid == null) {
      return const Center(
        child: Text('Autentifică-te pentru a vedea review-urile tale.'),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: ReviewService.watchAllPublic(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Eroare: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs.where((doc) {
          if (!onlyMine) return true;
          final data =
              (doc.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
          return data['userId'] == currentUid;
        }).toList()
          ..sort((a, b) {
            final dataA =
                (a.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
            final dataB =
                (b.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
            final tsA = dataA['createdAt'];
            final tsB = dataB['createdAt'];
            final millisA = tsA is Timestamp ? tsA.millisecondsSinceEpoch : 0;
            final millisB = tsB is Timestamp ? tsB.millisecondsSinceEpoch : 0;
            return millisB.compareTo(millisA);
          });

        if (docs.isEmpty) {
          return Center(
            child: Text(
              onlyMine
                  ? 'Nu ai adăugat niciun review încă.'
                  : 'Nu există review-uri încă.',
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = (docs[index].data() as Map<String, dynamic>?) ??
                <String, dynamic>{};
            final int stars = ((data['stars'] ?? 5) as num).toInt().clamp(1, 5);
            return Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                title: Text(
                  (data['productName'] ?? 'Produs TechStore').toString(),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${data['author'] ?? 'Client'}: ${data['comment'] ?? ''}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    stars,
                        (_) => const Icon(
                      Icons.star_rounded,
                      color: kOrange,
                      size: 18,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}