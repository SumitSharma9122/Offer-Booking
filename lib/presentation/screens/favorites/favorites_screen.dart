import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/favorites_repository.dart';
import '../../../data/repositories/service_repository.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/service_card.dart';
import '../detail/service_detail_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favoritesRepo = context.watch<FavoritesRepository>();
    final serviceRepo = context.watch<ServiceRepository>();

    final favoriteServices = serviceRepo.services
        .where((s) => favoritesRepo.isFavorite(s.id))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Services'),
      ),
      body: favoriteServices.isEmpty
          ? const _FavoritesEmptyState()
          : AnimationLimiter(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
                itemCount: favoriteServices.length,
                itemBuilder: (context, index) {
                  final service = favoriteServices[index];
                  return AnimationConfiguration.staggeredList(
                    position: index,
                    duration: const Duration(milliseconds: 360),
                    child: SlideAnimation(
                      verticalOffset: 30,
                      child: FadeInAnimation(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: ServiceCard(
                            service: service,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ServiceDetailScreen(service: service),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class _FavoritesEmptyState extends StatelessWidget {
  const _FavoritesEmptyState();

  @override
  Widget build(BuildContext context) {
    return const EmptyStateWidget(
      icon: Icons.favorite_border_rounded,
      title: 'No saved services',
      subtitle:
          'You haven\'t added any services to your favorites yet. Explore to find what you need.',
    );
  }
}
