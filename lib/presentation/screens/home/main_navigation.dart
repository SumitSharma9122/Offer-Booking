import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../booking/my_bookings_screen.dart';
import '../explore/explore_screen.dart';
import '../favorites/favorites_screen.dart';
import '../post/post_service_screen.dart';
import '../profile/profile_screen.dart';
import 'home_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _index = 0;

  late final List<Widget> _pages = const [
    HomeScreen(),
    ExploreScreen(),
    MyBookingsScreen(),
    PostServiceScreen(),
    ProfileScreen(),
  ];

  static const _items = [
    _NavItemData(Icons.home_rounded, 'Home'),
    _NavItemData(Icons.explore_rounded, 'Explore'),
    _NavItemData(Icons.calendar_month_rounded, 'Bookings'),
    _NavItemData(Icons.add_circle_rounded, 'Post'),
    _NavItemData(Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withOpacity(0.12),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Row(
            children: List.generate(
              _items.length,
              (index) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: _NavTile(
                    data: _items[index],
                    selected: _index == index,
                    prominent: index == 3,
                    onTap: () => setState(() => _index = index),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  final _NavItemData data;
  final bool selected;
  final bool prominent;
  final VoidCallback onTap;

  const _NavTile({
    required this.data,
    required this.selected,
    required this.prominent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: EdgeInsets.symmetric(
          horizontal: prominent ? 8 : 6,
          vertical: prominent ? 6 : 10,
        ),
        decoration: BoxDecoration(
          gradient: prominent
              ? AppTheme.heroGradient
              : selected
                  ? LinearGradient(
                      colors: [
                        AppTheme.accent.withOpacity(0.12),
                        AppTheme.accent.withOpacity(0.07),
                      ],
                    )
                  : null,
          color: !prominent && !selected ? Colors.transparent : null,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: prominent ? 42 : 34,
              height: prominent ? 42 : 34,
              decoration: BoxDecoration(
                color: prominent
                    ? Colors.white.withOpacity(0.16)
                    : selected
                        ? AppTheme.primary.withOpacity(0.1)
                        : AppTheme.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                data.icon,
                size: prominent ? 24 : 20,
                color: prominent
                    ? Colors.white
                    : selected
                        ? AppTheme.primary
                        : AppTheme.textMuted,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              data.label,
              style: TextStyle(
                fontSize: prominent ? 11 : 10.5,
                fontWeight: FontWeight.w700,
                color: prominent
                    ? Colors.white
                    : selected
                        ? AppTheme.primary
                        : AppTheme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItemData {
  final IconData icon;
  final String label;

  const _NavItemData(this.icon, this.label);
}
