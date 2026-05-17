import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/booking_model.dart';
import '../../../data/repositories/booking_repository.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BookingRepository>().fetchMyBookings();
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<BookingRepository>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings'),
        bottom: TabBar(
          controller: _tab,
          labelColor: AppTheme.primary,
          indicatorColor: AppTheme.primary,
          tabs: const [
            Tab(text: 'Upcoming'),
            Tab(text: 'Completed'),
            Tab(text: 'Cancelled'),
          ],
        ),
      ),
      body: repo.isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tab,
              children: [
                _list(repo.bookings.where((b) => b.status == 'pending' || b.status == 'confirmed').toList()),
                _list(repo.bookings.where((b) => b.status == 'completed').toList()),
                _list(repo.bookings.where((b) => b.status == 'cancelled').toList()),
              ],
            ),
    );
  }

  Widget _list(List<BookingModel> items) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bookmark_border, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text('No bookings yet', style: TextStyle(fontSize: 18)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (_, i) => _bookingCard(items[i]),
    );
  }

  Widget _bookingCard(BookingModel b) {
    final df = DateFormat('dd MMM yyyy');
    Color statusColor = b.status == 'confirmed'
        ? AppTheme.success
        : b.status == 'pending'
            ? Colors.orange
            : b.status == 'cancelled'
                ? Colors.red
                : Colors.grey;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(b.serviceTitle,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(b.status.toUpperCase(),
                    style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Icon(Icons.calendar_today, size: 14, color: Colors.grey.shade600),
              const SizedBox(width: 6),
              Text('${df.format(b.checkIn)}${b.checkOut != null ? ' - ${df.format(b.checkOut!)}' : ''}',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Icon(Icons.payment, size: 14, color: Colors.grey.shade600),
              const SizedBox(width: 6),
              Text('₹${b.amount.toStringAsFixed(0)} • ${b.paymentStatus}',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
            ]),
            if (b.status == 'pending' || b.status == 'confirmed') ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      context.read<BookingRepository>().cancelBooking(b.id);
                    },
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {},
                    child: const Text('View Details'),
                  ),
                ),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}
