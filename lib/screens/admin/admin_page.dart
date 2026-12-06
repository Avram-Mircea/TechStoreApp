
import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../services/role_manager.dart';

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: RoleManager.role,
      builder: (context, role, child) {
        if (role != 'admin') {
          return const Scaffold(
            body: Center(
              child: Text('Nu ai acces la această pagină.'),
            ),
          );
        }

        return Scaffold(
          backgroundColor: kBgLight,
          appBar: AppBar(
            title: const Text('Panou administrator'),
          ),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bine ai venit în administrare!',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: kNavy,
                  ),
                ),
                const SizedBox(height: 20),
                _adminTile(
                  icon: Icons.inventory_2_outlined,
                  title: 'Gestionare produse',
                  subtitle: 'Adaugă, modifică și șterge produse',
                  onTap: () {},
                ),
                _adminTile(
                  icon: Icons.shopping_bag_outlined,
                  title: 'Comenzi',
                  subtitle: 'Vizualizează comenzile clienților',
                  onTap: () {},
                ),
                _adminTile(
                  icon: Icons.people_outline,
                  title: 'Utilizatori',
                  subtitle: 'Gestionează utilizatorii',
                  onTap: () {},
                ),
                _adminTile(
                  icon: Icons.analytics_outlined,
                  title: 'Statistici',
                  subtitle: 'Vezi activitatea magazinului',
                  onTap: () {},
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _adminTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: kOrange, size: 28),
        title: Text(
          title,
          style: const TextStyle(
            color: kNavy,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
