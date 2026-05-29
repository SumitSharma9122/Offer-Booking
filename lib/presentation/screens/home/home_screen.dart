import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/service_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/notification_repository.dart';
import '../../../data/repositories/service_repository.dart';
import '../../widgets/service_card_shimmer.dart';
import '../detail/service_detail_screen.dart';
import '../explore/explore_screen.dart';
import '../profile/notification_center_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _currentCity = 'Detecting...';

  @override
  void initState() {
    super.initState();
    _detectLocation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ServiceRepository>().fetchAll();
      context.read<NotificationRepository>().fetchNotifications();
    });
  }

  Future<void> _detectLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) setState(() => _currentCity = 'India');
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
      );

      // Reverse geocode using lat/lng to approximate city name
      final lat = position.latitude;
      final lng = position.longitude;
      final city = _approximateCity(lat, lng);
      if (mounted) setState(() => _currentCity = city);
    } catch (e) {
      if (mounted) setState(() => _currentCity = 'India');
    }
  }

  String _approximateCity(double lat, double lng) {
    // Known Indian city coordinates for offline reverse geocoding
    final cities = <String, List<double>>{
      'Delhi': [28.6139, 77.2090],
      'Mumbai': [19.0760, 72.8777],
      'Bangalore': [12.9716, 77.5946],
      'Chennai': [13.0827, 80.2707],
      'Kolkata': [22.5726, 88.3639],
      'Hyderabad': [17.3850, 78.4867],
      'Pune': [18.5204, 73.8567],
      'Ahmedabad': [23.0225, 72.5714],
      'Jaipur': [26.9124, 75.7873],
      'Lucknow': [26.8467, 80.9462],
      'Noida': [28.5355, 77.3910],
      'Gurugram': [28.4595, 77.0266],
      'Chandigarh': [30.7333, 76.7794],
      'Patna': [25.6093, 85.1376],
      'Bhopal': [23.2599, 77.4126],
      'Indore': [22.7196, 75.8577],
      'Nagpur': [21.1458, 79.0882],
      'Surat': [21.1702, 72.8311],
      'Kanpur': [26.4499, 80.3319],
      'Varanasi': [25.3176, 82.9739],
    };

    String closest = 'India';
    double minDist = double.infinity;
    for (final entry in cities.entries) {
      final d = _haversine(lat, lng, entry.value[0], entry.value[1]);
      if (d < minDist) {
        minDist = d;
        closest = entry.key;
      }
    }
    return minDist < 100 ? closest : 'India'; // within 100km
  }

  double _haversine(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0; // km
    final dLat = (lat2 - lat1) * 3.14159 / 180;
    final dLon = (lon2 - lon1) * 3.14159 / 180;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * 3.14159 / 180) * math.cos(lat2 * 3.14159 / 180) * math.sin(dLon / 2) * math.sin(dLon / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthRepository>();
    final repo = context.watch<ServiceRepository>();
    final notifications = context.watch<NotificationRepository>();
    final services = repo.approvedActiveServices;
    final city = _currentCity;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          await repo.fetchAll();
          await notifications.fetchNotifications();
        },
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: _TopHeader(
                    city: city,
                    unreadCount: notifications.unreadCount,
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: _HeroCard(
                  name: auth.user?.name ?? 'Guest',
                  serviceCount: services.length,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                child: _QuickCategoryRow(
                  onCategoryTap: (category) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ExploreScreen(initialCategory: category),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (repo.isLoading && services.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Container(
                          width: 140,
                          height: 20,
                          color: AppTheme.stroke,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 240,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          scrollDirection: Axis.horizontal,
                          itemCount: 3,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 16),
                          itemBuilder: (_, __) =>
                              const ServiceCardShimmer(isHorizontal: true),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              _buildLane(
                title: 'Trending Right Now',
                subtitle:
                    'Mixed live picks across coaching, hotels, PG, doctors and library.',
                services: _ranked(services),
                tint: AppTheme.accent,
              ),
              _buildLane(
                title: 'Nearby Doctors',
                subtitle: 'Slot-ready consultations you can book in minutes.',
                services: _byCategory(services, 'doctor'),
                tint: const Color(0xFF2B7A78),
              ),
              _buildLane(
                title: 'Nearby PG',
                subtitle: 'Move-in ready spaces with map-first discovery.',
                services: _byCategory(services, 'pg'),
                tint: AppTheme.pgColor,
              ),
              _buildLane(
                title: 'Hotels & Stays',
                subtitle: 'Booking.com style stays with verified pricing.',
                services: _byCategory(services, 'hotel'),
                tint: AppTheme.hotelColor,
              ),
              _buildLane(
                title: 'Library & Study',
                subtitle: 'Seat-style study booking and focused prep spaces.',
                services: _byCategory(services, 'library'),
                tint: AppTheme.libraryColor,
              ),
              _buildLane(
                title: 'PW Style Coaching',
                subtitle:
                    'Core batches, test series and mentor-focused centers.',
                services: _byCategory(services, 'coaching'),
                tint: AppTheme.coachingColor,
              ),
              if (services.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(24, 40, 24, 120),
                    child: _EmptyState(),
                  ),
                )
              else
                const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          ],
        ),
      ),
    );
  }

  List<ServiceModel> _byCategory(List<ServiceModel> items, String category) {
    return items
        .where((service) => service.category == category)
        .take(4)
        .toList();
  }

  List<ServiceModel> _ranked(List<ServiceModel> items) {
    final ranked = [...items];
    ranked.sort((a, b) {
      final left =
          (a.rating * 12) + a.reviewCount + (100000 / math.max(a.price, 1));
      final right =
          (b.rating * 12) + b.reviewCount + (100000 / math.max(b.price, 1));
      return right.compareTo(left);
    });
    return ranked.take(6).toList();
  }

  SliverToBoxAdapter _buildLane({
    required String title,
    required String subtitle,
    required List<ServiceModel> services,
    required Color tint,
  }) {
    if (services.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
        child: Column(
          children: [
            _LaneHeader(title: title, subtitle: subtitle, tint: tint),
            const SizedBox(height: 14),
            SizedBox(
              height: 250,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: services.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final service = services[index];
                  return SizedBox(
                    width: 200,
                    child: _LaneCard(
                      service: service,
                      tint: tint,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ServiceDetailScreen(service: service),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopHeader extends StatelessWidget {
  final String city;
  final int unreadCount;

  const _TopHeader({required this.city, required this.unreadCount});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withOpacity(0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.location_on_rounded,
                      color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Current Location',
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        city,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        _HeaderButton(
          icon: Icons.search_rounded,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ExploreScreen()),
            );
          },
        ),
        const SizedBox(width: 10),
        _HeaderButton(
          icon: Icons.notifications_none_rounded,
          badge: unreadCount,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const NotificationCenterScreen()),
            );
          },
        ),
      ],
    );
  }
}

class _HeaderButton extends StatelessWidget {
  final IconData icon;
  final int badge;
  final VoidCallback onTap;

  const _HeaderButton({
    required this.icon,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withOpacity(0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Icon(icon, color: AppTheme.textPrimary),
          ),
          if (badge > 0)
            Positioned(
              right: -2,
              top: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.error,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge > 9 ? '9+' : '$badge',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  final String name;
  final int serviceCount;

  const _HeroCard({required this.name, required this.serviceCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.heroGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withOpacity(0.22),
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Welcome back',
            style:
                TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Book smarter, post better, and manage doctor slots, hotels, PG, coaching and library from one premium dashboard.',
            style: TextStyle(color: Colors.white70, height: 1.4),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                _MiniMetric(label: 'Map-ready picks', value: '$serviceCount'),
                const SizedBox(width: 12),
                const _MiniMetric(label: 'Live lanes', value: '5'),
                const SizedBox(width: 12),
                const _MiniMetric(label: 'Slot flow', value: 'Doctor'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;

  const _MiniMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _QuickCategoryRow extends StatelessWidget {
  final void Function(String category) onCategoryTap;

  const _QuickCategoryRow({required this.onCategoryTap});

  @override
  Widget build(BuildContext context) {
    const categories = [
      _CategoryShortcut(
          'Hotels', 'hotel', Icons.hotel_rounded, AppTheme.hotelColor),
      _CategoryShortcut(
          'Coaching', 'coaching', Icons.school_rounded, AppTheme.coachingColor),
      _CategoryShortcut('Doctors', 'doctor', Icons.medical_services_rounded,
          Color(0xFF2B7A78)),
      _CategoryShortcut(
          'PG & More', 'pg', Icons.apartment_rounded, AppTheme.pgColor),
      _CategoryShortcut('Library', 'library', Icons.local_library_rounded,
          AppTheme.libraryColor),
    ];

    return SizedBox(
      height: 142,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = categories[index];
          return GestureDetector(
            onTap: () => onCategoryTap(item.category),
            child: Container(
              width: 96,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppTheme.stroke),
              ),
              child: Column(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: item.color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(item.icon, color: item.color),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 34,
                    child: Center(
                      child: Text(
                        item.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LaneHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color tint;

  const _LaneHeader({
    required this.title,
    required this.subtitle,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(top: 8),
          decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 21, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(subtitle,
                  style:
                      const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
            ],
          ),
        ),
        TextButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ExploreScreen()),
            );
          },
          child: const Text('View all'),
        ),
      ],
    );
  }
}

class _LaneCard extends StatelessWidget {
  final ServiceModel service;
  final Color tint;
  final VoidCallback onTap;

  const _LaneCard({
    required this.service,
    required this.tint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppTheme.stroke),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(26)),
              child: Stack(
                children: [
                  CachedNetworkImage(
                    imageUrl: service.images.isNotEmpty
                        ? service.images.first
                        : 'https://picsum.photos/300/220',
                    height: 124,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Shimmer.fromColors(
                      baseColor: Colors.grey.shade300,
                      highlightColor: Colors.grey.shade100,
                      child: Container(height: 124, color: Colors.white),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      height: 124,
                      color: Colors.grey.shade200,
                    ),
                  ),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: tint,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        service.category.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.92),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Map ready',
                        style: TextStyle(
                            fontSize: 10, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${service.city}, ${service.state}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppTheme.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          color: Colors.amber, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '${service.rating}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      Text(
                        'Rs ${service.price.toStringAsFixed(0)}',
                        style: TextStyle(
                          color: tint,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            gradient: AppTheme.heroGradient,
            borderRadius: BorderRadius.circular(30),
          ),
          child: const Icon(Icons.layers_clear_rounded,
              color: Colors.white, size: 44),
        ),
        const SizedBox(height: 18),
        const Text(
          'No premium listings found yet',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        const Text(
          'Post your first service with map location and it will start showing here after approval.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.textMuted, height: 1.4),
        ),
      ],
    );
  }
}

class _CategoryShortcut {
  final String label;
  final String category;
  final IconData icon;
  final Color color;

  const _CategoryShortcut(this.label, this.category, this.icon, this.color);
}
