import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../data/repositories/auth_repository.dart';
import '../explore/explore_screen.dart';
import '../booking/my_bookings_screen.dart';
import '../post/post_service_screen.dart';
import '../profile/profile_screen.dart';
import '../../admin/admin_panel_screen.dart';
import 'home_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthRepository>();

    final pages = [
      const HomeScreen(),
      const ExploreScreen(),
      if (auth.isVendor) const PostServiceScreen() else const MyBookingsScreen(),
      if (auth.isAdmin) const AdminPanelScreen() else const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, -5))
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _navItem(0, Icons.home_rounded, 'Home'),
                _navItem(1, Icons.explore_rounded, 'Explore'),
                _navItem(2, auth.isVendor ? Icons.add_box_rounded : Icons.bookmark_rounded,
                    auth.isVendor ? 'Post' : 'Bookings'),
                _navItem(3, auth.isAdmin ? Icons.admin_panel_settings : Icons.person_rounded,
                    auth.isAdmin ? 'Admin' : 'Profile'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int i, IconData icon, String label) {
    final selected = _index == i;
    return GestureDetector(
      onTap: () => setState(() => _index = i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: EdgeInsets.symmetric(horizontal: selected ? 20 : 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? Theme.of(context).primaryColor.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(children: [
          Icon(icon,
              color: selected ? Theme.of(context).primaryColor : Colors.grey),
          if (selected) ...[
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    color: Theme.of(context).primaryColor,
                    fontWeight: FontWeight.w600)),
          ],
        ]),
      ),
    );
  }
}
