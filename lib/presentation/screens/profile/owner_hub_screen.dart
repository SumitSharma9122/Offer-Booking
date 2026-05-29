import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/management_repository.dart';
import '../../widgets/empty_state_widget.dart';

class OwnerHubScreen extends StatefulWidget {
  const OwnerHubScreen({super.key});

  @override
  State<OwnerHubScreen> createState() => _OwnerHubScreenState();
}

class _OwnerHubScreenState extends State<OwnerHubScreen>
    with TickerProviderStateMixin {
  late TabController _tabCtrl;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;
  String _filterStatus = 'all';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ManagementRepository>().fetchPanel();
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ManagementRepository>();
    final panel = repo.panel;
    final summary = Map<String, dynamic>.from(panel?['summary'] ?? const {});
    final bookings =
        List<Map<String, dynamic>>.from(panel?['recent_bookings'] ?? const []);

    final pendingCount =
        bookings.where((b) => (b['status'] ?? '') == 'pending').length;
    final confirmedCount =
        bookings.where((b) => (b['status'] ?? '') == 'confirmed').length;
    final cancelledCount =
        bookings.where((b) => (b['status'] ?? '') == 'cancelled').length;

    // Filtered bookings
    final filteredBookings = _filterStatus == 'all'
        ? bookings
        : bookings.where((b) => (b['status'] ?? '') == _filterStatus).toList();

    return Scaffold(
      body: FadeTransition(
        opacity: _fadeAnim,
        child: RefreshIndicator(
          onRefresh: () => repo.fetchPanel(),
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              // ─── HERO HEADER ────────────────────────
              SliverToBoxAdapter(
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: AppTheme.heroGradient,
                        borderRadius: BorderRadius.circular(30),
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
                                    Text(
                                      'Owner Hub',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 28,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'Manage booking requests, accept or reject customers, and track your revenue.',
                                      style: TextStyle(
                                          color: Colors.white70, height: 1.4),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => Navigator.pop(context),
                                icon: const Icon(Icons.close_rounded,
                                    color: Colors.white70),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              _summaryBadge(
                                '${summary['pending_bookings'] ?? pendingCount}',
                                'Pending',
                                Icons.hourglass_top_rounded,
                              ),
                              const SizedBox(width: 10),
                              _summaryBadge(
                                '${summary['confirmed_bookings'] ?? confirmedCount}',
                                'Confirmed',
                                Icons.check_circle_rounded,
                              ),
                              const SizedBox(width: 10),
                              _summaryBadge(
                                '${summary['active_services'] ?? 0}',
                                'Active posts',
                                Icons.grid_view_rounded,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // ─── ACCEPT ALL / FILTER BAR ────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Column(
                    children: [
                      // Accept All / Reject All buttons
                      if (pendingCount > 0)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: AppTheme.stroke),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: AppTheme.accent.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(Icons.checklist_rounded,
                                    color: AppTheme.primary),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Bulk actions',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w800)),
                                    Text(
                                      '$pendingCount pending requests',
                                      style: const TextStyle(
                                          color: AppTheme.textMuted,
                                          fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              OutlinedButton(
                                onPressed: () =>
                                    _bulkAction(context, bookings, 'cancelled'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppTheme.error,
                                  side: const BorderSide(color: AppTheme.error),
                                ),
                                child: const Text('Reject all'),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: () =>
                                    _bulkAction(context, bookings, 'confirmed'),
                                child: const Text('Accept all'),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 14),

                      // Filter chips
                      SizedBox(
                        height: 42,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          children: [
                            _filterChip('All', 'all', bookings.length),
                            _filterChip('Pending', 'pending', pendingCount),
                            _filterChip(
                                'Confirmed', 'confirmed', confirmedCount),
                            _filterChip(
                                'Cancelled', 'cancelled', cancelledCount),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ─── BOOKING CARDS ────────────────────────
              if (repo.isLoading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (filteredBookings.isEmpty)
                SliverFillRemaining(
                  child: _EmptyOwnerState(
                    message: _filterStatus == 'all'
                        ? 'No booking requests yet'
                        : 'No $_filterStatus bookings',
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 80),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _PremiumBookingCard(
                        booking: filteredBookings[index],
                        onAccept: () => _reviewBooking(
                          context,
                          filteredBookings[index]['id'].toString(),
                          'confirmed',
                        ),
                        onReject: () => _reviewBooking(
                          context,
                          filteredBookings[index]['id'].toString(),
                          'cancelled',
                        ),
                      ),
                      childCount: filteredBookings.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // ACTIONS
  // ═══════════════════════════════════════════════════════════

  Future<void> _reviewBooking(
      BuildContext context, String bookingId, String status) async {
    final ok = await context
        .read<ManagementRepository>()
        .ownerReviewBooking(bookingId, status);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'Booking ${status == 'confirmed' ? 'accepted' : 'rejected'} successfully!'
            : 'Could not update booking. Please try again.'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _bulkAction(BuildContext context,
      List<Map<String, dynamic>> bookings, String status) async {
    final pendingBookings =
        bookings.where((b) => (b['status'] ?? '') == 'pending').toList();
    if (pendingBookings.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          status == 'confirmed' ? 'Accept all?' : 'Reject all?',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'This will ${status == 'confirmed' ? 'accept' : 'reject'} all ${pendingBookings.length} pending booking requests.',
          style: const TextStyle(color: AppTheme.textMuted, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: status == 'cancelled'
                ? ElevatedButton.styleFrom(backgroundColor: AppTheme.error)
                : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(status == 'confirmed' ? 'Accept all' : 'Reject all'),
          ),
        ],
      ),
    );

    if (confirm != true || !context.mounted) return;

    final repo = context.read<ManagementRepository>();
    int success = 0;
    for (final booking in pendingBookings) {
      final ok =
          await repo.ownerReviewBooking(booking['id'].toString(), status);
      if (ok) success++;
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            '$success/${pendingBookings.length} bookings ${status == 'confirmed' ? 'accepted' : 'rejected'}'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // WIDGETS
  // ═══════════════════════════════════════════════════════════

  Widget _summaryBadge(String value, String label, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.white70, size: 18),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String label, String value, int count) {
    final isSelected = _filterStatus == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: isSelected,
        showCheckmark: false,
        selectedColor: AppTheme.primary,
        backgroundColor: Colors.white,
        side:
            BorderSide(color: isSelected ? AppTheme.primary : AppTheme.stroke),
        label: Text(
          '$label ($count)',
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.textMuted,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        onSelected: (_) => setState(() => _filterStatus = value),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// PREMIUM BOOKING CARD
// ═══════════════════════════════════════════════════════════

class _PremiumBookingCard extends StatelessWidget {
  final Map<String, dynamic> booking;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  const _PremiumBookingCard({
    required this.booking,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final status = (booking['status'] ?? 'pending').toString();
    final createdAt =
        DateTime.tryParse((booking['created_at'] ?? '').toString());
    final bookingDate =
        DateTime.tryParse((booking['booking_date'] ?? '').toString());
    final itemName = (booking['item_name'] ?? 'Booking').toString();
    final bookingType =
        (booking['booking_type'] ?? 'service').toString().toUpperCase();
    final customerName =
        (booking['user_name'] ?? booking['customer_name'] ?? 'Customer')
            .toString();
    final customerPhone =
        (booking['user_phone'] ?? booking['customer_phone'] ?? '').toString();
    final amount = (booking['amount'] ?? booking['total_amount'] ?? 0);
    final slotTime =
        (booking['slot_time'] ?? booking['time_slot'] ?? '').toString();
    final notes = (booking['notes'] ?? booking['symptoms'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: status == 'pending'
              ? AppTheme.accent.withOpacity(0.3)
              : AppTheme.stroke,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card header with status
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _statusBgColor(status),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(25)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(_typeIcon(bookingType),
                      color: _statusColor(status), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        itemName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        bookingType,
                        style: TextStyle(
                          color: _statusColor(status),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                _StatusBadge(status: status),
              ],
            ),
          ),

          // Customer details
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Section title
                const Text('BOOKED BY',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primary,
                        letterSpacing: 0.5)),
                const SizedBox(height: 10),

                // Customer info row
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppTheme.accent.withOpacity(0.1),
                      child: Text(
                        customerName.isNotEmpty
                            ? customerName[0].toUpperCase()
                            : 'C',
                        style: const TextStyle(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customerName,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                          if (customerPhone.isNotEmpty)
                            Text(
                              customerPhone,
                              style: const TextStyle(
                                  color: AppTheme.textMuted, fontSize: 13),
                            ),
                        ],
                      ),
                    ),
                    if (customerPhone.isNotEmpty)
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppTheme.success.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.call_rounded,
                            color: AppTheme.success, size: 18),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 14),

                // Booking details grid
                Row(
                  children: [
                    Expanded(
                      child: _detailColumn(
                        Icons.numbers_rounded,
                        'Booking ID',
                        booking['id']?.toString() ?? 'N/A',
                      ),
                    ),
                    Expanded(
                      child: _detailColumn(
                        Icons.calendar_month_rounded,
                        'Date',
                        bookingDate != null
                            ? DateFormat('dd MMM').format(bookingDate)
                            : 'Not set',
                      ),
                    ),
                    if (slotTime.isNotEmpty)
                      Expanded(
                        child: _detailColumn(
                          Icons.access_time_rounded,
                          'Slot',
                          slotTime,
                        ),
                      ),
                    Expanded(
                      child: _detailColumn(
                        Icons.payments_rounded,
                        'Amount',
                        amount is num && amount > 0
                            ? 'Rs ${amount.toStringAsFixed(0)}'
                            : 'Pending',
                      ),
                    ),
                  ],
                ),

                if (createdAt != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.schedule_rounded,
                          color: AppTheme.textMuted, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        'Requested ${_timeAgo(createdAt)}',
                        style: const TextStyle(
                            color: AppTheme.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ],

                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.notes_rounded,
                            color: AppTheme.textMuted, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            notes,
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Accept / Reject buttons for pending
          if (status == 'pending') ...[
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () => _showRejectDialog(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.error,
                          side: const BorderSide(color: AppTheme.error),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        icon: const Icon(Icons.close_rounded, size: 20),
                        label: const Text('Reject',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: onAccept,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.success,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 20),
                        label: const Text('Accept',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else
            const SizedBox(height: 18),
        ],
      ),
    );
  }

  void _showRejectDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Reject booking?',
            style: TextStyle(fontWeight: FontWeight.w800)),
        content: const Text(
          'This will notify the customer that their booking has been rejected. They can still rebook another slot.',
          style: TextStyle(color: AppTheme.textMuted, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () {
              Navigator.pop(context);
              onReject();
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  Widget _detailColumn(IconData icon, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppTheme.textMuted),
            const SizedBox(width: 4),
            Flexible(
              child: Text(label,
                  style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        ),
      ],
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('dd MMM').format(dt);
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'confirmed':
        return AppTheme.success;
      case 'cancelled':
        return AppTheme.error;
      case 'completed':
        return AppTheme.primary;
      default:
        return AppTheme.accent;
    }
  }

  Color _statusBgColor(String status) {
    switch (status) {
      case 'confirmed':
        return AppTheme.success.withOpacity(0.06);
      case 'cancelled':
        return AppTheme.error.withOpacity(0.06);
      default:
        return AppTheme.accent.withOpacity(0.06);
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'DOCTOR':
        return Icons.medical_services_rounded;
      case 'COACHING':
        return Icons.school_rounded;
      case 'LIBRARY':
        return Icons.menu_book_rounded;
      case 'HOTEL':
        return Icons.hotel_rounded;
      case 'PG':
        return Icons.home_work_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }
}

// ═══════════════════════════════════════════════════════════
// STATUS BADGE
// ═══════════════════════════════════════════════════════════

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = status == 'confirmed'
        ? AppTheme.success
        : status == 'cancelled'
            ? AppTheme.error
            : status == 'completed'
                ? AppTheme.primary
                : AppTheme.accent;
    final icon = status == 'confirmed'
        ? Icons.check_circle_rounded
        : status == 'cancelled'
            ? Icons.cancel_rounded
            : status == 'completed'
                ? Icons.verified_rounded
                : Icons.hourglass_top_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            status.toUpperCase(),
            style: TextStyle(
                color: color, fontWeight: FontWeight.w800, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// EMPTY STATE
// ═══════════════════════════════════════════════════════════

class _EmptyOwnerState extends StatelessWidget {
  final String message;

  const _EmptyOwnerState({this.message = 'No incoming requests yet'});

  @override
  Widget build(BuildContext context) {
    return EmptyStateWidget(
      icon: Icons.inbox_rounded,
      title: message,
      subtitle:
          'Doctor slot bookings, hotel stays and library requests\nwill appear here with customer name and details.',
    );
  }
}
