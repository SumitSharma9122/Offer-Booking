import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/india_location_data.dart';
import '../../../data/models/service_model.dart';
import '../../../data/repositories/service_repository.dart';
import '../../widgets/service_card.dart';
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

  List<ServiceModel> _filtered(List<ServiceModel> all) {
    var list = all.where((s) => s.isApproved).toList();

    if (_category != null) list = list.where((s) => s.category == _category).toList();
    if (_state != null) list = list.where((s) => s.state == _state).toList();
    if (_city != null) list = list.where((s) => s.city == _city).toList();
    list = list.where((s) => s.price >= _minPrice && s.price <= _maxPrice).toList();

    if (_searchCtrl.text.isNotEmpty) {
      final q = _searchCtrl.text.toLowerCase();
      list = list.where((s) =>
          s.title.toLowerCase().contains(q) ||
          s.description.toLowerCase().contains(q) ||
          s.city.toLowerCase().contains(q)).toList();
    }

    if (_sortBy == 'rating') list.sort((a, b) => b.rating.compareTo(a.rating));
    if (_sortBy == 'price_low') list.sort((a, b) => a.price.compareTo(b.price));
    if (_sortBy == 'price_high') list.sort((a, b) => b.price.compareTo(a.price));

    return list;
  }

  void _openFilters() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => Container(
          padding: const EdgeInsets.all(20),
          height: MediaQuery.of(context).size.height * 0.85,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Filters',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Expanded(
                child: ListView(
                  children: [
                    const Text('Category', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: ['hotel', 'coaching', 'library', 'pg'].map((c) {
                        return ChoiceChip(
                          label: Text(c.toUpperCase()),
                          selected: _category == c,
                          onSelected: (v) => setS(() => _category = v ? c : null),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    const Text('State', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _state,
                      isExpanded: true,
                      decoration: const InputDecoration(hintText: 'Select State'),
                      items: IndiaLocationData.allStates.map((s) =>
                          DropdownMenuItem(value: s, child: Text(s))).toList(),
                      onChanged: (v) => setS(() {
                        _state = v;
                        _city = null;
                      }),
                    ),
                    const SizedBox(height: 16),
                    if (_state != null) ...[
                      const Text('City', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: _city,
                        isExpanded: true,
                        decoration: const InputDecoration(hintText: 'Select City'),
                        items: IndiaLocationData.citiesOf(_state!).map((c) =>
                            DropdownMenuItem(value: c, child: Text(c))).toList(),
                        onChanged: (v) => setS(() => _city = v),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Text('Price: ₹${_minPrice.toInt()} - ₹${_maxPrice.toInt()}',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    RangeSlider(
                      values: RangeValues(_minPrice, _maxPrice),
                      min: 0, max: 50000,
                      divisions: 50,
                      activeColor: AppTheme.primary,
                      labels: RangeLabels('₹${_minPrice.toInt()}', '₹${_maxPrice.toInt()}'),
                      onChanged: (v) => setS(() {
                        _minPrice = v.start;
                        _maxPrice = v.end;
                      }),
                    ),
                    const SizedBox(height: 20),
                    const Text('Sort By', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ['rating', 'Top Rated'],
                        ['price_low', 'Price: Low'],
                        ['price_high', 'Price: High'],
                      ].map((s) => ChoiceChip(
                        label: Text(s[1]),
                        selected: _sortBy == s[0],
                        onSelected: (v) => setS(() => _sortBy = s[0]),
                      )).toList(),
                    ),
                  ],
                ),
              ),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setS(() {
                        _category = null;
                        _state = null;
                        _city = null;
                        _minPrice = 0;
                        _maxPrice = 50000;
                        _sortBy = 'rating';
                      });
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text('RESET'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() {});
                      Navigator.pop(context);
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text('APPLY'),
                    ),
                  ),
                ),
              ]),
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
      appBar: AppBar(
        title: const Text('Explore'),
        actions: [
          IconButton(icon: const Icon(Icons.tune), onPressed: _openFilters),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search services...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isEmpty ? null : IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() {});
                  },
                ),
              ),
            ),
          ),
          if (_category != null || _state != null || _city != null)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                if (_category != null)
                  _chip(_category!, () => setState(() => _category = null)),
                if (_state != null) _chip(_state!, () => setState(() => _state = null)),
                if (_city != null) _chip(_city!, () => setState(() => _city = null)),
              ]),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: repo.isLoading
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                    ? _emptyState()
                    : AnimationLimiter(
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: items.length,
                          itemBuilder: (_, i) => AnimationConfiguration.staggeredList(
                            position: i,
                            duration: const Duration(milliseconds: 400),
                            child: SlideAnimation(
                              verticalOffset: 50,
                              child: FadeInAnimation(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: ServiceCard(
                                    service: items[i],
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ServiceDetailScreen(service: items[i]),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, VoidCallback onDelete) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Chip(
      label: Text(label),
      deleteIcon: const Icon(Icons.close, size: 16),
      onDeleted: onDelete,
      backgroundColor: AppTheme.primary.withOpacity(0.1),
    ),
  );

  Widget _emptyState() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.search_off, size: 80, color: Colors.grey.shade400),
        const SizedBox(height: 16),
        const Text('No results found',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Text('Try different filters',
            style: TextStyle(color: Colors.grey.shade600)),
      ],
    ),
  );
}
