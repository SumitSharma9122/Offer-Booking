import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/service_model.dart';
import '../booking/booking_screen.dart';

class ServiceDetailScreen extends StatefulWidget {
  final ServiceModel service;
  const ServiceDetailScreen({super.key, required this.service});

  @override
  State<ServiceDetailScreen> createState() => _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends State<ServiceDetailScreen> {
  int _currentImage = 0;
  final _pageController = PageController();

  @override
  Widget build(BuildContext context) {
    final s = widget.service;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: Colors.white,
            leading: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)],
              ),
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            actions: [
              Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)],
                ),
                child: IconButton(
                  icon: const Icon(Icons.favorite_border, color: Colors.black),
                  onPressed: () {},
                ),
              ),
              Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)],
                ),
                child: IconButton(
                  icon: const Icon(Icons.share, color: Colors.black),
                  onPressed: () {},
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                children: [
                  Hero(
                    tag: 'service_${s.id}',
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (i) => setState(() => _currentImage = i),
                      itemCount: s.images.isEmpty ? 1 : s.images.length,
                      itemBuilder: (_, i) => CachedNetworkImage(
                        imageUrl: s.images.isNotEmpty ? s.images[i] : 'https://picsum.photos/400/300',
                        fit: BoxFit.cover,
                        width: double.infinity,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 16,
                    left: 0, right: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        s.images.isEmpty ? 1 : s.images.length,
                        (i) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: _currentImage == i ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _currentImage == i ? Colors.white : Colors.white54,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(s.category.toUpperCase(),
                        style: const TextStyle(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 11)),
                  ),
                  const SizedBox(height: 12),
                  Text(s.title,
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Row(children: [
                    const Icon(Icons.star, color: Colors.amber, size: 20),
                    Text(' ${s.rating}  ', style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('(${s.reviewCount} reviews)', style: TextStyle(color: Colors.grey.shade600)),
                  ]),
                  const SizedBox(height: 16),
                  Row(children: [
                    Icon(Icons.location_on, color: Colors.grey.shade600, size: 18),
                    const SizedBox(width: 4),
                    Expanded(child: Text('${s.address}, ${s.city}, ${s.state}')),
                  ]),
                  const SizedBox(height: 24),
                  const Text('About',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(s.description, style: TextStyle(color: Colors.grey.shade700, height: 1.5)),
                  if (s.extraFields.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const Text('Details',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    ...s.extraFields.entries.map((e) => _extraRow(e.key, e.value)),
                  ],
                  const SizedBox(height: 24),
                  const Text('Location',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Container(
                    height: 220,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: LatLng(s.latitude, s.longitude),
                        initialZoom: 14,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        ),
                        MarkerLayer(markers: [
                          Marker(
                            point: LatLng(s.latitude, s.longitude),
                            width: 60, height: 60,
                            child: const Icon(Icons.location_pin,
                                color: AppTheme.error, size: 50),
                          ),
                        ]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: AppTheme.primary.withOpacity(0.1),
                          child: const Icon(Icons.store, color: AppTheme.primary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.vendorName, style: const TextStyle(fontWeight: FontWeight.bold)),
                              Text('Verified Vendor',
                                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => launchUrl(Uri.parse('tel:${s.vendorPhone}')),
                          icon: const Icon(Icons.call, color: AppTheme.success),
                        ),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomSheet: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20)],
        ),
        child: SafeArea(
          child: Row(children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('₹${s.price.toStringAsFixed(0)}',
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.primary)),
                Text('per night', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
              ],
            ),
            const Spacer(),
            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => BookingScreen(service: s)),
                  );
                },
                icon: const Icon(Icons.book_online),
                label: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text('BOOK NOW', style: TextStyle(fontSize: 15)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _extraRow(String k, dynamic v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle, color: AppTheme.success, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: DefaultTextStyle.of(context).style,
                children: [
                  TextSpan(text: '${k.replaceAll('_', ' ').toUpperCase()}: ',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  TextSpan(text: v is List ? v.join(', ') : v.toString()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
