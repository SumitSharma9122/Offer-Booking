import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/service_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/booking_repository.dart';
import '../../data/repositories/management_repository.dart';
import '../../data/repositories/service_repository.dart';
import '../screens/auth/login_screen.dart';
import '../screens/detail/service_detail_screen.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen>
    with TickerProviderStateMixin {
  late TabController _tabCtrl;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;
  final TextEditingController _searchCtrl = TextEditingController();
  String _categoryFilter = 'all';
  String _sortBy = 'newest';
  String _bookingFilter = 'all';
  String _userRoleFilter = 'all';
  final Set<String> _selectedServiceIds = {};
  bool _selectMode = false;

  static const List<_CategoryFilter> _categoryFilters = [
    _CategoryFilter('all', 'All'),
    _CategoryFilter('hotel', 'Hotels'),
    _CategoryFilter('coaching', 'Coaching'),
    _CategoryFilter('doctor', 'Doctors'),
    _CategoryFilter('library', 'Library'),
    _CategoryFilter('pg', 'PG'),
  ];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 5, vsync: this);
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ServiceRepository>().fetchAll();
      context.read<BookingRepository>().fetchMyBookings();
      context.read<ManagementRepository>().fetchPanel();
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _fadeCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FadeTransition(
        opacity: _fadeAnim,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFF7FAFF),
                AppTheme.surface,
                Color(0xFFEFF4FF),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // ─── TOP BAR ────────────────────────
                _buildTopBar(),
                const SizedBox(height: 6),
                // ─── TAB BAR ────────────────────────
                _buildTabBar(),
                const SizedBox(height: 6),
                // ─── TAB VIEWS ────────────────────────
                Expanded(
                  child: TabBarView(
                    controller: _tabCtrl,
                    children: [
                      _buildOverviewTab(),
                      _buildServicesTab(),
                      _buildBookingsTab(),
                      _buildUsersTab(),
                      _buildReportsTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TOP BAR
  // ═══════════════════════════════════════════════════════════
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: AppTheme.heroGradient,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.admin_panel_settings_rounded,
                color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Admin Console',
                    style:
                        TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                Text('Production control center',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Refresh all data',
            onPressed: _refreshAll,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: () async {
              await context.read<AuthRepository>().logout();
              if (!mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.stroke),
      ),
      child: TabBar(
        controller: _tabCtrl,
        isScrollable: true,
        labelColor: Colors.white,
        unselectedLabelColor: AppTheme.textMuted,
        dividerColor: Colors.transparent,
        indicator: BoxDecoration(
          gradient: AppTheme.heroGradient,
          borderRadius: BorderRadius.circular(16),
        ),
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        tabAlignment: TabAlignment.start,
        tabs: const [
          Tab(text: '  Overview  '),
          Tab(text: '  Services  '),
          Tab(text: '  Bookings  '),
          Tab(text: '  Users  '),
          Tab(text: '  Reports  '),
        ],
      ),
    );
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      context.read<ServiceRepository>().fetchAll(),
      context.read<BookingRepository>().fetchMyBookings(),
      context.read<ManagementRepository>().fetchPanel(),
    ]);
  }

  // ═══════════════════════════════════════════════════════════
  // TAB 1: OVERVIEW
  // ═══════════════════════════════════════════════════════════
  Widget _buildOverviewTab() {
    final repo = context.watch<ServiceRepository>();
    final bookingRepo = context.watch<BookingRepository>();
    final mgmt = context.watch<ManagementRepository>();
    final allServices = repo.services;
    final bookings = bookingRepo.bookings;
    final panel = mgmt.panel;

    final pendingCount = allServices.where((s) => !s.isApproved).length;
    final approvedCount =
        allServices.where((s) => s.isApproved && s.isActive).length;
    final totalBookings = bookings.length;
    final confirmedBookings =
        bookings.where((b) => b.status == 'confirmed').length;
    final totalRevenue = bookings
        .where((b) => b.status == 'confirmed' || b.status == 'completed')
        .fold(0.0, (sum, b) => sum + b.amount);
    final thisMonthRevenue = bookings
        .where((b) =>
            (b.status == 'confirmed' || b.status == 'completed') &&
            b.bookingDate.month == DateTime.now().month &&
            b.bookingDate.year == DateTime.now().year)
        .fold(0.0, (sum, b) => sum + b.amount);

    // Category breakdown
    final catCounts = <String, int>{};
    for (final s in allServices) {
      catCounts[s.category] = (catCounts[s.category] ?? 0) + 1;
    }

    // Unique vendors & cities
    final uniqueVendors = allServices.map((s) => s.vendorId).toSet().length;
    final uniqueCities = allServices.map((s) => s.city).toSet().length;

    // Platform health
    final approvalRate = allServices.isEmpty
        ? 0
        : (approvedCount / allServices.length * 100).round();
    final mapReady =
        allServices.where((s) => s.latitude != 0 && s.longitude != 0).length;
    final profileComplete = allServices
        .where((s) =>
            s.images.isNotEmpty &&
            s.vendorPhone.isNotEmpty &&
            s.description.isNotEmpty)
        .length;
    final profileScore = allServices.isEmpty
        ? 0
        : (profileComplete / allServices.length * 100).round();

    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: ListView(
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
        children: [
          // ─── REVENUE HERO ────────────────────────
          _AnimatedEntrance(
            delay: 0,
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: AppTheme.heroGradient,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withOpacity(0.18),
                    blurRadius: 36,
                    offset: const Offset(0, 18),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Platform Revenue',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 13)),
                            SizedBox(height: 4),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.trending_up_rounded,
                                color: Colors.greenAccent, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              '${DateTime.now().month == 1 ? 'Jan' : DateFormat('MMM').format(DateTime.now())} ${DateTime.now().year}',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Rs ${_formatAmount(totalRevenue)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'This month: Rs ${_formatAmount(thisMonthRevenue)}',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      _overviewMini(Icons.inventory_2_rounded,
                          '${allServices.length}', 'Total services'),
                      const SizedBox(width: 10),
                      _overviewMini(Icons.receipt_long_rounded,
                          '$totalBookings', 'Bookings'),
                      const SizedBox(width: 10),
                      _overviewMini(
                          Icons.people_rounded, '$uniqueVendors', 'Vendors'),
                      const SizedBox(width: 10),
                      _overviewMini(Icons.location_city_rounded,
                          '$uniqueCities', 'Cities'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ─── KPI CARDS ────────────────────────
          _AnimatedEntrance(
            delay: 80,
            child: Row(
              children: [
                Expanded(
                    child: _KpiCard(
                        value: '$pendingCount',
                        label: 'Pending',
                        icon: Icons.hourglass_top_rounded,
                        color: AppTheme.pgColor)),
                const SizedBox(width: 10),
                Expanded(
                    child: _KpiCard(
                        value: '$approvedCount',
                        label: 'Approved',
                        icon: Icons.verified_rounded,
                        color: AppTheme.success)),
                const SizedBox(width: 10),
                Expanded(
                    child: _KpiCard(
                        value: '$confirmedBookings',
                        label: 'Confirmed',
                        icon: Icons.check_circle_rounded,
                        color: AppTheme.accent)),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ─── CATEGORY BREAKDOWN ────────────────────────
          _AnimatedEntrance(
            delay: 140,
            child: _glassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Category breakdown',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  const Text('Service distribution across all categories.',
                      style: TextStyle(color: AppTheme.textMuted, height: 1.4)),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: catCounts.entries.map((entry) {
                      return _CategoryCountChip(
                        category: entry.key,
                        count: entry.value,
                        total: allServices.length,
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ─── PLATFORM HEALTH ────────────────────────
          _AnimatedEntrance(
            delay: 200,
            child: _glassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Platform health',
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w800)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: approvalRate >= 70
                              ? AppTheme.success.withOpacity(0.1)
                              : AppTheme.pgColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          approvalRate >= 70 ? 'Healthy' : 'Needs attention',
                          style: TextStyle(
                            color: approvalRate >= 70
                                ? AppTheme.success
                                : AppTheme.pgColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _HealthMetric(
                          label: 'Approval rate',
                          value: '$approvalRate%',
                          icon: Icons.verified_rounded,
                          color: approvalRate >= 70
                              ? AppTheme.success
                              : AppTheme.pgColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _HealthMetric(
                          label: 'Map readiness',
                          value:
                              '${allServices.isEmpty ? 0 : (mapReady / allServices.length * 100).round()}%',
                          icon: Icons.map_rounded,
                          color: AppTheme.accent,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _HealthMetric(
                          label: 'Profile score',
                          value: '$profileScore%',
                          icon: Icons.person_rounded,
                          color: AppTheme.coachingColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ─── RECENT ACTIVITY ────────────────────────
          _AnimatedEntrance(
            delay: 260,
            child: _glassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Recent activity',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  const Text('Latest platform events and actions.',
                      style: TextStyle(color: AppTheme.textMuted, height: 1.4)),
                  const SizedBox(height: 14),
                  ..._buildActivityTimeline(allServices, bookings),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildActivityTimeline(
      List<ServiceModel> services, List bookings) {
    final events = <_ActivityEvent>[];

    // Service events
    for (final s in services.take(5)) {
      events.add(_ActivityEvent(
        icon: s.isApproved
            ? Icons.verified_rounded
            : Icons.pending_actions_rounded,
        color: s.isApproved ? AppTheme.success : AppTheme.pgColor,
        title: '${s.isApproved ? 'Approved' : 'New submission'}: ${s.title}',
        subtitle:
            '${s.vendorName.isNotEmpty ? s.vendorName : 'Vendor'} · ${s.city}, ${s.state}',
        time: s.createdAt,
      ));
    }

    // Booking events
    for (final b in bookings.take(5)) {
      events.add(_ActivityEvent(
        icon: b.status == 'confirmed'
            ? Icons.check_circle_rounded
            : b.status == 'cancelled'
                ? Icons.cancel_rounded
                : Icons.schedule_rounded,
        color: b.status == 'confirmed'
            ? AppTheme.success
            : b.status == 'cancelled'
                ? AppTheme.error
                : AppTheme.accent,
        title: 'Booking ${b.status}: ${b.serviceTitle}',
        subtitle: '${b.userName} · Rs ${b.amount.toStringAsFixed(0)}',
        time: b.bookingDate,
      ));
    }

    events.sort((a, b) => b.time.compareTo(a.time));

    if (events.isEmpty) {
      return [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: Center(
            child: Text('No recent activity',
                style: TextStyle(color: AppTheme.textMuted)),
          ),
        ),
      ];
    }

    return events.take(8).map((event) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: event.color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(event.icon, color: event.color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(event.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(event.subtitle,
                      style: const TextStyle(
                          color: AppTheme.textMuted, fontSize: 12)),
                ],
              ),
            ),
            Text(_timeAgo(event.time),
                style:
                    const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
          ],
        ),
      );
    }).toList();
  }

  Widget _overviewMini(IconData icon, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white70, size: 16),
            const SizedBox(height: 6),
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(color: Colors.white60, fontSize: 10)),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TAB 2: SERVICES
  // ═══════════════════════════════════════════════════════════
  Widget _buildServicesTab() {
    final repo = context.watch<ServiceRepository>();
    final allServices = repo.services;
    final filtered = _applyFilters(allServices);

    final pending = filtered.where((s) => !s.isApproved).toList();
    final approved = filtered.where((s) => s.isApproved && s.isActive).toList();
    final combined = [...pending, ...approved];

    return RefreshIndicator(
      onRefresh: () => repo.fetchAll(),
      child: Column(
        children: [
          // Search + Filters
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Column(
              children: [
                // Search bar
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.92),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppTheme.stroke),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search services, vendors, cities...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchCtrl.text.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close_rounded)),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Category + Sort row
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          children: _categoryFilters.map((f) {
                            final isSelected = _categoryFilter == f.value;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: FilterChip(
                                selected: isSelected,
                                showCheckmark: false,
                                selectedColor: AppTheme.primary,
                                backgroundColor: Colors.white,
                                side: BorderSide(
                                    color: isSelected
                                        ? AppTheme.primary
                                        : AppTheme.stroke),
                                label: Text(f.label,
                                    style: TextStyle(
                                      color: isSelected
                                          ? Colors.white
                                          : AppTheme.textMuted,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    )),
                                onSelected: (_) =>
                                    setState(() => _categoryFilter = f.value),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      tooltip: 'Sort',
                      onSelected: (v) => setState(() => _sortBy = v),
                      icon: const Icon(Icons.sort_rounded, size: 22),
                      itemBuilder: (_) => [
                        _sortItem('newest', 'Newest first'),
                        _sortItem('oldest', 'Oldest first'),
                        _sortItem('price_high', 'Price: High to Low'),
                        _sortItem('price_low', 'Price: Low to High'),
                        _sortItem('rating', 'Highest rated'),
                        _sortItem('reviews', 'Most reviewed'),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Bulk action bar
                if (_selectMode && _selectedServiceIds.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.accent.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(18),
                      border:
                          Border.all(color: AppTheme.accent.withOpacity(0.2)),
                    ),
                    child: Row(
                      children: [
                        Text(
                          '${_selectedServiceIds.length} selected',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primary),
                        ),
                        const Spacer(),
                        OutlinedButton(
                          onPressed: () =>
                              _bulkServiceAction(context, 'reject'),
                          style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.error,
                              side: const BorderSide(color: AppTheme.error)),
                          child: const Text('Reject All'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () =>
                              _bulkServiceAction(context, 'approve'),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.success),
                          child: const Text('Approve All'),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: () => setState(() {
                            _selectMode = false;
                            _selectedServiceIds.clear();
                          }),
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                      ],
                    ),
                  ),
                if (!_selectMode && pending.isNotEmpty)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => setState(() => _selectMode = true),
                      icon: const Icon(Icons.checklist_rounded, size: 18),
                      label: const Text('Select'),
                    ),
                  ),
              ],
            ),
          ),

          // Service list
          Expanded(
            child: repo.isLoading
                ? const Center(child: CircularProgressIndicator())
                : combined.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off_rounded,
                                size: 64, color: Colors.grey.shade400),
                            const SizedBox(height: 12),
                            const Text('No services found',
                                style: TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 16)),
                            const SizedBox(height: 4),
                            const Text('Try adjusting your filters',
                                style: TextStyle(color: AppTheme.textMuted)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                        itemCount: combined.length,
                        itemBuilder: (ctx, i) {
                          final service = combined[i];
                          final isSelected =
                              _selectedServiceIds.contains(service.id);
                          return _AnimatedEntrance(
                            delay: 40 + (i * 30),
                            child: _AdminServiceCard(
                              service: service,
                              isSelected: isSelected,
                              selectMode: _selectMode,
                              onSelect: (selected) {
                                setState(() {
                                  if (selected) {
                                    _selectedServiceIds.add(service.id);
                                  } else {
                                    _selectedServiceIds.remove(service.id);
                                  }
                                });
                              },
                              onApprove: () => _confirmAction(
                                context,
                                title: 'Approve service?',
                                message:
                                    'This will make "${service.title}" visible to all users.',
                                actionLabel: 'Approve',
                                isDestructive: false,
                                onConfirm: () async {
                                  final ok = await context
                                      .read<ServiceRepository>()
                                      .approveService(service.id);
                                  if (!context.mounted) return;
                                  _showSnack(
                                      ok
                                          ? 'Service approved successfully'
                                          : 'Failed to approve',
                                      ok);
                                },
                              ),
                              onReject: () => _confirmAction(
                                context,
                                title: 'Reject service?',
                                message:
                                    'This will remove "${service.title}" from the platform.',
                                actionLabel: 'Reject',
                                isDestructive: true,
                                onConfirm: () async {
                                  final ok = await context
                                      .read<ServiceRepository>()
                                      .rejectService(service.id);
                                  if (!context.mounted) return;
                                  _showSnack(
                                      ok
                                          ? 'Service rejected'
                                          : 'Failed to reject',
                                      ok);
                                },
                              ),
                              onPreview: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ServiceDetailScreen(service: service),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TAB 3: BOOKINGS
  // ═══════════════════════════════════════════════════════════
  Widget _buildBookingsTab() {
    final bookingRepo = context.watch<BookingRepository>();
    final allBookings = bookingRepo.bookings;
    final filteredBookings = _bookingFilter == 'all'
        ? allBookings
        : allBookings.where((b) => b.status == _bookingFilter).toList();

    final totalRevenue = allBookings
        .where((b) => b.status == 'confirmed' || b.status == 'completed')
        .fold(0.0, (s, b) => s + b.amount);
    final pendingRevenue = allBookings
        .where((b) => b.status == 'pending')
        .fold(0.0, (s, b) => s + b.amount);

    return RefreshIndicator(
      onRefresh: () => bookingRepo.fetchMyBookings(),
      child: ListView(
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          // Revenue summary
          _AnimatedEntrance(
            delay: 0,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F6B5B), Color(0xFF158A62)],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Confirmed revenue',
                            style:
                                TextStyle(color: Colors.white70, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text('Rs ${_formatAmount(totalRevenue)}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 40,
                    color: Colors.white24,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Pending',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text('Rs ${_formatAmount(pendingRevenue)}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Filter chips
          _AnimatedEntrance(
            delay: 60,
            child: SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                children: [
                  _bookingFilterChip('All', 'all', allBookings.length),
                  _bookingFilterChip('Pending', 'pending',
                      allBookings.where((b) => b.status == 'pending').length),
                  _bookingFilterChip('Confirmed', 'confirmed',
                      allBookings.where((b) => b.status == 'confirmed').length),
                  _bookingFilterChip('Cancelled', 'cancelled',
                      allBookings.where((b) => b.status == 'cancelled').length),
                  _bookingFilterChip('Completed', 'completed',
                      allBookings.where((b) => b.status == 'completed').length),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Booking cards
          if (filteredBookings.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Icon(Icons.receipt_long_rounded,
                      size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 12),
                  Text(
                      'No ${_bookingFilter == 'all' ? '' : _bookingFilter} bookings',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 16)),
                ],
              ),
            )
          else
            ...filteredBookings.asMap().entries.map((entry) {
              final b = entry.value;
              return _AnimatedEntrance(
                delay: 80 + entry.key * 30,
                child: _AdminBookingCard(booking: b),
              );
            }),
        ],
      ),
    );
  }

  Widget _bookingFilterChip(String label, String value, int count) {
    final isSelected = _bookingFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: isSelected,
        showCheckmark: false,
        selectedColor: AppTheme.primary,
        backgroundColor: Colors.white,
        side:
            BorderSide(color: isSelected ? AppTheme.primary : AppTheme.stroke),
        label: Text('$label ($count)',
            style: TextStyle(
              color: isSelected ? Colors.white : AppTheme.textMuted,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            )),
        onSelected: (_) => setState(() => _bookingFilter = value),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TAB 4: USERS
  // ═══════════════════════════════════════════════════════════
  Widget _buildUsersTab() {
    final repo = context.watch<ServiceRepository>();
    final bookingRepo = context.watch<BookingRepository>();
    final mgmt = context.watch<ManagementRepository>();

    // Build user list from services + bookings
    final userMap = <String, Map<String, dynamic>>{};

    for (final s in repo.services) {
      if (s.vendorId.isNotEmpty) {
        userMap.putIfAbsent(
            s.vendorId,
            () => {
                  'id': s.vendorId,
                  'name': s.vendorName.isNotEmpty ? s.vendorName : 'Vendor',
                  'phone': s.vendorPhone,
                  'email': '',
                  'role': 'vendor',
                  'posts': 0,
                  'bookings': 0,
                  'joined': s.createdAt,
                });
        userMap[s.vendorId]!['posts'] =
            (userMap[s.vendorId]!['posts'] as int) + 1;
      }
    }

    for (final b in bookingRepo.bookings) {
      if (b.userId.isNotEmpty) {
        userMap.putIfAbsent(
            b.userId,
            () => {
                  'id': b.userId,
                  'name': b.userName.isNotEmpty ? b.userName : 'User',
                  'phone': b.userPhone,
                  'email': '',
                  'role': 'user',
                  'posts': 0,
                  'bookings': 0,
                  'joined': b.bookingDate,
                });
        userMap[b.userId]!['bookings'] =
            (userMap[b.userId]!['bookings'] as int) + 1;
      }
    }

    var users = userMap.values.toList();
    if (_userRoleFilter != 'all') {
      users = users.where((u) => u['role'] == _userRoleFilter).toList();
    }

    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: ListView(
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          // Summary
          _AnimatedEntrance(
            delay: 0,
            child: _glassCard(
              child: Row(
                children: [
                  Expanded(
                    child: _HealthMetric(
                      label: 'Total users',
                      value: '${userMap.length}',
                      icon: Icons.people_rounded,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HealthMetric(
                      label: 'Vendors',
                      value:
                          '${userMap.values.where((u) => u['role'] == 'vendor').length}',
                      icon: Icons.store_rounded,
                      color: AppTheme.coachingColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HealthMetric(
                      label: 'Customers',
                      value:
                          '${userMap.values.where((u) => u['role'] == 'user').length}',
                      icon: Icons.person_rounded,
                      color: AppTheme.accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Filter
          _AnimatedEntrance(
            delay: 60,
            child: SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                children: [
                  _userFilterChip('All', 'all', userMap.length),
                  _userFilterChip(
                      'Vendors',
                      'vendor',
                      userMap.values
                          .where((u) => u['role'] == 'vendor')
                          .length),
                  _userFilterChip('Users', 'user',
                      userMap.values.where((u) => u['role'] == 'user').length),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          if (users.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Icon(Icons.people_outline_rounded,
                      size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 12),
                  const Text('No users found',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ],
              ),
            )
          else
            ...users.asMap().entries.map((entry) {
              final u = entry.value;
              return _AnimatedEntrance(
                delay: 80 + entry.key * 30,
                child: _AdminUserCard(user: u),
              );
            }),
        ],
      ),
    );
  }

  Widget _userFilterChip(String label, String value, int count) {
    final isSelected = _userRoleFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: isSelected,
        showCheckmark: false,
        selectedColor: AppTheme.primary,
        backgroundColor: Colors.white,
        side:
            BorderSide(color: isSelected ? AppTheme.primary : AppTheme.stroke),
        label: Text('$label ($count)',
            style: TextStyle(
              color: isSelected ? Colors.white : AppTheme.textMuted,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            )),
        onSelected: (_) => setState(() => _userRoleFilter = value),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TAB 5: REPORTS
  // ═══════════════════════════════════════════════════════════
  Widget _buildReportsTab() {
    final repo = context.watch<ServiceRepository>();
    final bookingRepo = context.watch<BookingRepository>();
    final allServices = repo.services;
    final bookings = bookingRepo.bookings;

    // Category stats
    final catStats = <String, Map<String, int>>{};
    for (final s in allServices) {
      catStats.putIfAbsent(
          s.category, () => {'total': 0, 'approved': 0, 'pending': 0});
      catStats[s.category]!['total'] = catStats[s.category]!['total']! + 1;
      if (s.isApproved) {
        catStats[s.category]!['approved'] =
            catStats[s.category]!['approved']! + 1;
      } else {
        catStats[s.category]!['pending'] =
            catStats[s.category]!['pending']! + 1;
      }
    }

    // City stats
    final cityMap = <String, int>{};
    for (final s in allServices) {
      if (s.city.isNotEmpty) {
        cityMap[s.city] = (cityMap[s.city] ?? 0) + 1;
      }
    }
    final topCities = cityMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Top vendors
    final vendorMap = <String, Map<String, dynamic>>{};
    for (final s in allServices) {
      if (s.vendorName.isNotEmpty) {
        vendorMap.putIfAbsent(s.vendorName,
            () => {'name': s.vendorName, 'count': 0, 'approved': 0});
        vendorMap[s.vendorName]!['count']++;
        if (s.isApproved) vendorMap[s.vendorName]!['approved']++;
      }
    }
    final topVendors = vendorMap.values.toList()
      ..sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));

    // Monthly bookings
    final monthMap = <String, int>{};
    for (final b in bookings) {
      final key = DateFormat('MMM yyyy').format(b.bookingDate);
      monthMap[key] = (monthMap[key] ?? 0) + 1;
    }

    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: ListView(
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          // Category breakdown
          _AnimatedEntrance(
            delay: 0,
            child: _glassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.pie_chart_rounded,
                          color: AppTheme.accent, size: 20),
                      SizedBox(width: 8),
                      Text('Category-wise breakdown',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ...catStats.entries.map((entry) {
                    final cat = entry.key;
                    final stats = entry.value;
                    final pct = allServices.isEmpty
                        ? 0
                        : (stats['total']! / allServices.length * 100).round();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(_catIcon(cat),
                                  size: 18, color: _catColor(cat)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  cat[0].toUpperCase() + cat.substring(1),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                              Text(
                                '${stats['total']} ($pct%)',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.primary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: pct / 100,
                              minHeight: 6,
                              backgroundColor: AppTheme.stroke,
                              valueColor:
                                  AlwaysStoppedAnimation(_catColor(cat)),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${stats['approved']} approved · ${stats['pending']} pending',
                            style: const TextStyle(
                                color: AppTheme.textMuted, fontSize: 12),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // City distribution
          _AnimatedEntrance(
            delay: 80,
            child: _glassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.location_city_rounded,
                          color: AppTheme.coachingColor, size: 20),
                      SizedBox(width: 8),
                      Text('Top cities',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (topCities.isEmpty)
                    const Text('No city data available',
                        style: TextStyle(color: AppTheme.textMuted))
                  else
                    ...topCities.take(8).map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            const Icon(Icons.place_rounded,
                                size: 16, color: AppTheme.textMuted),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(entry.key,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.coachingColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${entry.value} services',
                                style: const TextStyle(
                                  color: AppTheme.coachingColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Top vendors
          _AnimatedEntrance(
            delay: 140,
            child: _glassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.leaderboard_rounded,
                          color: AppTheme.pgColor, size: 20),
                      SizedBox(width: 8),
                      Text('Top vendors',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (topVendors.isEmpty)
                    const Text('No vendor data available',
                        style: TextStyle(color: AppTheme.textMuted))
                  else
                    ...topVendors.take(6).toList().asMap().entries.map((entry) {
                      final v = entry.value;
                      final rank = entry.key + 1;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: rank <= 3
                                    ? AppTheme.pgColor.withOpacity(0.1)
                                    : AppTheme.surface,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Text(
                                  '#$rank',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                    color: rank <= 3
                                        ? AppTheme.pgColor
                                        : AppTheme.textMuted,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(v['name'],
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700)),
                                  Text(
                                    '${v['approved']}/${v['count']} approved',
                                    style: const TextStyle(
                                        color: AppTheme.textMuted,
                                        fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${v['count']} posts',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.primary),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Monthly trend
          _AnimatedEntrance(
            delay: 200,
            child: _glassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.trending_up_rounded,
                          color: AppTheme.accent, size: 20),
                      SizedBox(width: 8),
                      Text('Monthly booking trend',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (monthMap.isEmpty)
                    const Text('No booking data available',
                        style: TextStyle(color: AppTheme.textMuted))
                  else
                    ...monthMap.entries.take(6).map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_month_rounded,
                                size: 16, color: AppTheme.textMuted),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(entry.key,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.accent.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${entry.value} bookings',
                                style: const TextStyle(
                                  color: AppTheme.accent,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // HELPERS
  // ═══════════════════════════════════════════════════════════

  List<ServiceModel> _applyFilters(List<ServiceModel> input) {
    final query = _searchCtrl.text.trim().toLowerCase();
    var result = input.where((service) {
      final matchesCategory =
          _categoryFilter == 'all' || service.category == _categoryFilter;
      final matchesSearch = query.isEmpty ||
          service.title.toLowerCase().contains(query) ||
          service.city.toLowerCase().contains(query) ||
          service.state.toLowerCase().contains(query) ||
          service.vendorName.toLowerCase().contains(query);
      return matchesCategory && matchesSearch;
    }).toList();

    switch (_sortBy) {
      case 'oldest':
        result.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case 'price_high':
        result.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'price_low':
        result.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'rating':
        result.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case 'reviews':
        result.sort((a, b) => b.reviewCount.compareTo(a.reviewCount));
        break;
      default:
        result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return result;
  }

  PopupMenuItem<String> _sortItem(String value, String label) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          if (_sortBy == value)
            const Icon(Icons.check_rounded, size: 18, color: AppTheme.accent)
          else
            const SizedBox(width: 18),
          const SizedBox(width: 8),
          Text(label),
        ],
      ),
    );
  }

  Future<void> _confirmAction(
    BuildContext context, {
    required String title,
    required String message,
    required String actionLabel,
    required bool isDestructive,
    required Future<void> Function() onConfirm,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        content: Text(message,
            style: const TextStyle(color: AppTheme.textMuted, height: 1.45)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: isDestructive
                ? ElevatedButton.styleFrom(backgroundColor: AppTheme.error)
                : ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
            onPressed: () => Navigator.pop(context, true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
    if (confirmed == true) await onConfirm();
  }

  Future<void> _bulkServiceAction(BuildContext context, String action) async {
    final count = _selectedServiceIds.length;
    await _confirmAction(
      context,
      title: '${action == 'approve' ? 'Approve' : 'Reject'} $count services?',
      message:
          'This will ${action == 'approve' ? 'approve' : 'reject'} all $count selected services.',
      actionLabel: '${action == 'approve' ? 'Approve' : 'Reject'} all',
      isDestructive: action != 'approve',
      onConfirm: () async {
        final repo = context.read<ServiceRepository>();
        int success = 0;
        for (final id in _selectedServiceIds) {
          final ok = action == 'approve'
              ? await repo.approveService(id)
              : await repo.rejectService(id);
          if (ok) success++;
        }
        setState(() {
          _selectMode = false;
          _selectedServiceIds.clear();
        });
        if (!context.mounted) return;
        _showSnack(
            '$success/$count services ${action == 'approve' ? 'approved' : 'rejected'}',
            true);
      },
    );
  }

  void _showSnack(String msg, bool ok) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: ok ? AppTheme.success : AppTheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  String _formatAmount(double amount) {
    if (amount >= 100000) {
      return '${(amount / 100000).toStringAsFixed(1)}L';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(1)}K';
    }
    return amount.toStringAsFixed(0);
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('dd MMM').format(dt);
  }

  IconData _catIcon(String cat) {
    switch (cat) {
      case 'hotel':
        return Icons.hotel_rounded;
      case 'coaching':
        return Icons.school_rounded;
      case 'doctor':
        return Icons.medical_services_rounded;
      case 'library':
        return Icons.menu_book_rounded;
      case 'pg':
        return Icons.apartment_rounded;
      default:
        return Icons.grid_view_rounded;
    }
  }

  Color _catColor(String cat) {
    switch (cat) {
      case 'hotel':
        return AppTheme.hotelColor;
      case 'coaching':
        return AppTheme.coachingColor;
      case 'doctor':
        return const Color(0xFF2B7A78);
      case 'library':
        return AppTheme.libraryColor;
      case 'pg':
        return AppTheme.pgColor;
      default:
        return AppTheme.accent;
    }
  }

  Widget _glassCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.96),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.stroke),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withOpacity(0.04),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

// ═══════════════════════════════════════════════════════════
// REUSABLE WIDGETS
// ═══════════════════════════════════════════════════════════

class _KpiCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const _KpiCard(
      {required this.value,
      required this.label,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.stroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 10),
          Text(value,
              style: TextStyle(
                  fontSize: 24, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontWeight: FontWeight.w600,
                  fontSize: 12)),
        ],
      ),
    );
  }
}

class _HealthMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _HealthMetric(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _CategoryCountChip extends StatelessWidget {
  final String category;
  final int count;
  final int total;

  const _CategoryCountChip(
      {required this.category, required this.count, required this.total});

  Color get _color {
    switch (category) {
      case 'hotel':
        return AppTheme.hotelColor;
      case 'coaching':
        return AppTheme.coachingColor;
      case 'doctor':
        return const Color(0xFF2B7A78);
      case 'library':
        return AppTheme.libraryColor;
      case 'pg':
        return AppTheme.pgColor;
      default:
        return AppTheme.accent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0 : (count / total * 100).round();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: _color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${category[0].toUpperCase()}${category.substring(1)}: $count',
            style: TextStyle(
              color: _color,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 4),
          Text('($pct%)',
              style: TextStyle(color: _color.withOpacity(0.6), fontSize: 11)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// ADMIN SERVICE CARD
// ═══════════════════════════════════════════════════════════

class _AdminServiceCard extends StatefulWidget {
  final ServiceModel service;
  final bool isSelected;
  final bool selectMode;
  final ValueChanged<bool> onSelect;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onPreview;

  const _AdminServiceCard({
    required this.service,
    required this.isSelected,
    required this.selectMode,
    required this.onSelect,
    required this.onApprove,
    required this.onReject,
    required this.onPreview,
  });

  @override
  State<_AdminServiceCard> createState() => _AdminServiceCardState();
}

class _AdminServiceCardState extends State<_AdminServiceCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.service;
    final dateText = DateFormat('dd MMM yyyy').format(s.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: widget.isSelected
              ? AppTheme.accent
              : s.isApproved
                  ? AppTheme.success.withOpacity(0.2)
                  : AppTheme.pgColor.withOpacity(0.2),
          width: widget.isSelected ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: s.isApproved
                  ? AppTheme.success.withOpacity(0.04)
                  : AppTheme.pgColor.withOpacity(0.04),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(23)),
            ),
            child: Row(
              children: [
                if (widget.selectMode)
                  Checkbox(
                    value: widget.isSelected,
                    onChanged: (v) => widget.onSelect(v ?? false),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6)),
                  ),
                // Vendor avatar
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppTheme.accent.withOpacity(0.1),
                  child: Text(
                    s.vendorName.isNotEmpty
                        ? s.vendorName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                        color: AppTheme.primary, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 15)),
                      const SizedBox(height: 2),
                      Text(
                        '${s.vendorName.isEmpty ? 'Unknown vendor' : s.vendorName} · ${s.city}, ${s.state}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppTheme.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: s.isApproved
                        ? AppTheme.success.withOpacity(0.1)
                        : AppTheme.pgColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    s.isApproved ? 'APPROVED' : 'PENDING',
                    style: TextStyle(
                      color: s.isApproved ? AppTheme.success : AppTheme.pgColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Meta pills
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _MetaPill(s.category.toUpperCase(), _catColorOf(s.category)),
                _MetaPill('Rs ${s.price.toStringAsFixed(0)}', AppTheme.primary),
                _MetaPill('★ ${s.rating.toStringAsFixed(1)}', AppTheme.pgColor),
                _MetaPill('${s.reviewCount} reviews', AppTheme.textMuted),
                _MetaPill('${s.images.length} photos', AppTheme.accent),
                _MetaPill(dateText, AppTheme.textMuted),
              ],
            ),
          ),

          // Audit strip
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _AuditPill('Map', s.latitude != 0 && s.longitude != 0),
                _AuditPill('Images', s.images.isNotEmpty),
                _AuditPill('Contact', s.vendorPhone.isNotEmpty),
                _AuditPill('Details', s.extraFields.isNotEmpty),
              ],
            ),
          ),

          // Expand toggle
          GestureDetector(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: AppTheme.accent,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _expanded ? 'Hide details' : 'Show details',
                    style: const TextStyle(
                        color: AppTheme.accent,
                        fontWeight: FontWeight.w700,
                        fontSize: 13),
                  ),
                ],
              ),
            ),
          ),

          // Expandable details
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 250),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.description,
                        style: const TextStyle(
                            color: AppTheme.textMuted,
                            height: 1.4,
                            fontSize: 13)),
                    if (s.address.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.place_rounded,
                              size: 14, color: AppTheme.textMuted),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(s.address,
                                style: const TextStyle(
                                    fontSize: 12, color: AppTheme.textMuted)),
                          ),
                        ],
                      ),
                    ],
                    if (s.vendorPhone.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.call_rounded,
                              size: 14, color: AppTheme.textMuted),
                          const SizedBox(width: 4),
                          Text(s.vendorPhone,
                              style: const TextStyle(
                                  fontSize: 12, color: AppTheme.textMuted)),
                        ],
                      ),
                    ],
                    if (s.extraFields.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      const Divider(height: 1),
                      const SizedBox(height: 10),
                      const Text('Extra fields',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 12)),
                      const SizedBox(height: 6),
                      ...s.extraFields.entries.take(8).map((e) {
                        final value = e.value is List
                            ? (e.value as List).join(', ')
                            : e.value.toString();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${e.key.replaceAll('_', ' ')}: ',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    color: AppTheme.primary),
                              ),
                              Expanded(
                                child: Text(value,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textMuted)),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // Action buttons
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.onPreview,
                    icon: const Icon(Icons.visibility_rounded, size: 18),
                    label: const Text('Preview'),
                  ),
                ),
                if (!s.isApproved) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.onReject,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.error,
                        side: const BorderSide(color: AppTheme.error),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: widget.onApprove,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.success),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Approve'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _catColorOf(String cat) {
    switch (cat) {
      case 'hotel':
        return AppTheme.hotelColor;
      case 'coaching':
        return AppTheme.coachingColor;
      case 'doctor':
        return const Color(0xFF2B7A78);
      case 'library':
        return AppTheme.libraryColor;
      case 'pg':
        return AppTheme.pgColor;
      default:
        return AppTheme.accent;
    }
  }
}

class _MetaPill extends StatelessWidget {
  final String label;
  final Color color;

  const _MetaPill(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontWeight: FontWeight.w700, fontSize: 11)),
    );
  }
}

class _AuditPill extends StatelessWidget {
  final String label;
  final bool passed;

  const _AuditPill(this.label, this.passed);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: passed
            ? AppTheme.success.withOpacity(0.08)
            : AppTheme.error.withOpacity(0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            passed ? Icons.check_circle_rounded : Icons.error_rounded,
            size: 14,
            color: passed ? AppTheme.success : AppTheme.error,
          ),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                color: passed ? AppTheme.success : AppTheme.error,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              )),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// ADMIN BOOKING CARD
// ═══════════════════════════════════════════════════════════

class _AdminBookingCard extends StatelessWidget {
  final dynamic booking;

  const _AdminBookingCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    final status = booking.status;
    final statusColor = status == 'confirmed'
        ? AppTheme.success
        : status == 'cancelled'
            ? AppTheme.error
            : status == 'completed'
                ? AppTheme.primary
                : AppTheme.pgColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.stroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: statusColor.withOpacity(0.1),
                child: Text(
                  booking.userName.isNotEmpty
                      ? booking.userName[0].toUpperCase()
                      : 'U',
                  style: TextStyle(
                      color: statusColor, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(booking.serviceTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(
                      'by ${booking.userName.isNotEmpty ? booking.userName : 'Unknown user'} · ${booking.userPhone}',
                      style: const TextStyle(
                          color: AppTheme.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _bookingMeta(Icons.numbers_rounded, 'ID', booking.id),
              _bookingMeta(
                Icons.calendar_month_rounded,
                'Date',
                DateFormat('dd MMM').format(booking.checkIn),
              ),
              if (booking.slotTime.isNotEmpty)
                _bookingMeta(
                    Icons.access_time_rounded, 'Slot', booking.slotTime),
              _bookingMeta(Icons.payments_rounded, 'Amount',
                  'Rs ${booking.amount.toStringAsFixed(0)}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bookingMeta(IconData icon, String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: AppTheme.textMuted),
              const SizedBox(width: 4),
              Text(label,
                  style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 2),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// ADMIN USER CARD
// ═══════════════════════════════════════════════════════════

class _AdminUserCard extends StatelessWidget {
  final Map<String, dynamic> user;

  const _AdminUserCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final role = (user['role'] ?? 'user').toString();
    final roleColor =
        role == 'vendor' ? AppTheme.coachingColor : AppTheme.accent;
    final joined = user['joined'] is DateTime
        ? DateFormat('dd MMM yyyy').format(user['joined'])
        : 'Unknown';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.stroke),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: roleColor.withOpacity(0.1),
            child: Text(
              (user['name'] ?? 'U')[0].toUpperCase(),
              style: TextStyle(
                  color: roleColor, fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(user['name'] ?? 'Unknown',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 14)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: roleColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(role.toUpperCase(),
                          style: TextStyle(
                              color: roleColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 10)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${user['phone'] ?? ''} · Joined $joined',
                  style:
                      const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _userStat(
                        Icons.grid_view_rounded, '${user['posts'] ?? 0} posts'),
                    const SizedBox(width: 12),
                    _userStat(Icons.bookmark_rounded,
                        '${user['bookings'] ?? 0} bookings'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _userStat(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppTheme.textMuted),
        const SizedBox(width: 4),
        Text(label,
            style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════
// UTILITY CLASSES
// ═══════════════════════════════════════════════════════════

class _AnimatedEntrance extends StatelessWidget {
  final Widget child;
  final int delay;

  const _AnimatedEntrance({required this.child, this.delay = 0});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 520 + delay),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0, end: 1),
      child: child,
      builder: (context, value, child) {
        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 22),
            child: child,
          ),
        );
      },
    );
  }
}

class _ActivityEvent {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final DateTime time;

  const _ActivityEvent({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.time,
  });
}

class _CategoryFilter {
  final String value;
  final String label;
  const _CategoryFilter(this.value, this.label);
}
