import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/india_location_data.dart';
import '../../../data/models/service_model.dart';
import '../../../data/repositories/service_repository.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/fade_page_route.dart';
import '../../widgets/service_card.dart';
import '../../widgets/service_card_shimmer.dart';
import '../detail/service_detail_screen.dart';

class ExploreScreen extends StatefulWidget {
  final String? initialCategory;

  const ExploreScreen({super.key, this.initialCategory});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  String? _category;
  String? _state;
  String? _city;
  double _minPrice = 0;
  double _maxPrice = 50000;
  String _sortBy = 'rating';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ServiceRepository>().fetchAll();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<ServiceModel> _filtered(List<ServiceModel> all) {
    var list = all.where((s) => s.isApproved && s.isActive).toList();

    if (_category != null) {
      list = list.where((s) => s.category == _category).toList();
    }
    if (_state != null) {
      list = list.where((s) => s.state == _state).toList();
    }
    if (_city != null) {
      list = list.where((s) => s.city == _city).toList();
    }

    list = list
        .where((s) => s.price >= _minPrice && s.price <= _maxPrice)
        .toList();

    if (_searchCtrl.text.isNotEmpty) {
      final query = _searchCtrl.text.toLowerCase();
      list = list
          .where(
            (s) =>
                s.title.toLowerCase().contains(query) ||
                s.description.toLowerCase().contains(query) ||
                s.city.toLowerCase().contains(query),
          )
          .toList();
    }

    if (_sortBy == 'rating') {
      list.sort((a, b) => b.rating.compareTo(a.rating));
    }
    if (_sortBy == 'price_low') {
      list.sort((a, b) => a.price.compareTo(b.price));
    }
    if (_sortBy == 'price_high') {
      list.sort((a, b) => b.price.compareTo(a.price));
    }

    return list;
  }

  void _openFilters() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          height: MediaQuery.of(context).size.height * 0.86,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 56,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppTheme.stroke,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Refine your search',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Apply premium filters for category, city and budget.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
              const SizedBox(height: 22),
              Expanded(
                child: ListView(
                  children: [
                    const Text('Category',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ['hotel', 'coaching', 'doctor', 'library', 'pg']
                          .map(
                            (value) => ChoiceChip(
                              label: Text(value.toUpperCase()),
                              selected: _category == value,
                              onSelected: (selected) {
                                setSheetState(
                                    () => _category = selected ? value : null);
                              },
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 22),
                    const Text('State',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: _state,
                      isExpanded: true,
                      decoration:
                          const InputDecoration(hintText: 'Select state'),
                      items: IndiaLocationData.allStates
                          .map((state) => DropdownMenuItem(
                              value: state, child: Text(state)))
                          .toList(),
                      onChanged: (value) {
                        setSheetState(() {
                          _state = value;
                          _city = null;
                        });
                      },
                    ),
                    const SizedBox(height: 18),
                    if (_state != null) ...[
                      const Text('City',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: _city,
                        isExpanded: true,
                        decoration:
                            const InputDecoration(hintText: 'Select city'),
                        items: IndiaLocationData.citiesOf(_state!)
                            .map((city) => DropdownMenuItem(
                                value: city, child: Text(city)))
                            .toList(),
                        onChanged: (value) =>
                            setSheetState(() => _city = value),
                      ),
                      const SizedBox(height: 18),
                    ],
                    Text(
                      'Price range: Rs ${_minPrice.toInt()} - Rs ${_maxPrice.toInt()}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    RangeSlider(
                      values: RangeValues(_minPrice, _maxPrice),
                      min: 0,
                      max: 50000,
                      divisions: 50,
                      activeColor: AppTheme.accent,
                      labels: RangeLabels(
                        'Rs ${_minPrice.toInt()}',
                        'Rs ${_maxPrice.toInt()}',
                      ),
                      onChanged: (value) {
                        setSheetState(() {
                          _minPrice = value.start;
                          _maxPrice = value.end;
                        });
                      },
                    ),
                    const SizedBox(height: 18),
                    const Text('Sort by',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ['rating', 'Top rated'],
                        ['price_low', 'Price low to high'],
                        ['price_high', 'Price high to low'],
                      ].map((item) {
                        return ChoiceChip(
                          label: Text(item[1]),
                          selected: _sortBy == item[0],
                          onSelected: (_) =>
                              setSheetState(() => _sortBy = item[0]),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setSheetState(() {
                          _category = null;
                          _state = null;
                          _city = null;
                          _minPrice = 0;
                          _maxPrice = 50000;
                          _sortBy = 'rating';
                        });
                      },
                      child: const Text('Reset'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {});
                        Navigator.pop(context);
                      },
                      child: const Text('Apply'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ServiceRepository>();
    final items = _filtered(repo.services);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppTheme.heroGradient,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Explore premium listings',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${items.length} refined results ready for you',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search by city, title or description',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: IconButton(
                          onPressed: _openFilters,
                          icon: const Icon(Icons.tune_rounded),
                        ),
                        fillColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_category != null || _state != null || _city != null)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
                child: Row(
                  children: [
                    if (_category != null)
                      _filterChip(
                          _category!, () => setState(() => _category = null)),
                    if (_state != null)
                      _filterChip(_state!, () => setState(() => _state = null)),
                    if (_city != null)
                      _filterChip(_city!, () => setState(() => _city = null)),
                  ],
                ),
              ),
            Expanded(
              child: repo.isLoading
                  ? ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
                      itemCount: 4,
                      separatorBuilder: (_, __) => const SizedBox(height: 16),
                      itemBuilder: (_, __) => const ServiceCardShimmer(),
                    )
                  : items.isEmpty
                      ? const _ExploreEmptyState()
                      : AnimationLimiter(
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
                            itemCount: items.length,
                            itemBuilder: (context, index) {
                              final service = items[index];
                              return AnimationConfiguration.staggeredList(
                                position: index,
                                duration: const Duration(milliseconds: 360),
                                child: SlideAnimation(
                                  verticalOffset: 30,
                                  child: FadeInAnimation(
                                    child: Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 16),
                                      child: ServiceCard(
                                        service: service,
                                        onTap: () => Navigator.push(
                                          context,
                                          FadePageRoute(
                                            page: ServiceDetailScreen(
                                                service: service),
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String label, VoidCallback onRemove) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Chip(
        label: Text(label),
        deleteIcon: const Icon(Icons.close, size: 18),
        onDeleted: onRemove,
      ),
    );
  }
}

class _ExploreEmptyState extends StatelessWidget {
  const _ExploreEmptyState();

  @override
  Widget build(BuildContext context) {
    return const EmptyStateWidget(
      icon: Icons.search_off_rounded,
      title: 'No result matched your filters',
      subtitle: 'Try a different city, category or budget range.',
    );
  }
}
