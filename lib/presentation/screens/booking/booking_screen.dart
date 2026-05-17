import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/service_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/booking_repository.dart';

class BookingScreen extends StatefulWidget {
  final ServiceModel service;
  const BookingScreen({super.key, required this.service});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  DateTime _checkIn = DateTime.now().add(const Duration(days: 1));
  DateTime _checkOut = DateTime.now().add(const Duration(days: 2));
  int _guests = 1;
  String _payment = 'upi';
  bool _submitting = false;

  int get _nights => _checkOut.difference(_checkIn).inDays;
  double get _total => widget.service.price * _nights;
  double get _tax => _total * 0.18;
  double get _grand => _total + _tax;

  Future<void> _pickDate(bool checkIn) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: checkIn ? _checkIn : _checkOut,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        if (checkIn) {
          _checkIn = picked;
          if (_checkOut.isBefore(_checkIn)) {
            _checkOut = _checkIn.add(const Duration(days: 1));
          }
        } else {
          _checkOut = picked;
        }
      });
    }
  }

  Future<void> _confirmBooking() async {
    setState(() => _submitting = true);
    final auth = context.read<AuthRepository>();
    final repo = context.read<BookingRepository>();

    final ok = await repo.createBooking({
      'service_id': widget.service.id,
      'service_title': widget.service.title,
      'user_id': auth.user?.id,
      'user_name': auth.user?.name,
      'user_phone': auth.user?.phone,
      'check_in': _checkIn.toIso8601String(),
      'check_out': _checkOut.toIso8601String(),
      'guests': _guests,
      'amount': _grand,
      'payment_method': _payment,
    });

    setState(() => _submitting = false);
    if (!mounted) return;

    if (ok) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80, height: 80,
                decoration: const BoxDecoration(
                  color: AppTheme.success, shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 50),
              ),
              const SizedBox(height: 16),
              const Text('Booking Confirmed!',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Your booking for ${widget.service.title} is confirmed.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600)),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                    Navigator.pop(context);
                  },
                  child: const Text('DONE'),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking failed'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('EEE, dd MMM');
    return Scaffold(
      appBar: AppBar(title: const Text('Confirm Booking')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    widget.service.images.isNotEmpty
                        ? widget.service.images.first
                        : 'https://picsum.photos/100',
                    width: 80, height: 80, fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.service.title,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('${widget.service.city}, ${widget.service.state}',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                      const SizedBox(height: 4),
                      Row(children: [
                        const Icon(Icons.star, color: Colors.amber, size: 14),
                        Text(' ${widget.service.rating}',
                            style: const TextStyle(fontSize: 12)),
                      ]),
                    ],
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Booking Details',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _dateCard('Check-In', df.format(_checkIn), () => _pickDate(true))),
            const SizedBox(width: 12),
            Expanded(child: _dateCard('Check-Out', df.format(_checkOut), () => _pickDate(false))),
          ]),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                const Icon(Icons.people, color: AppTheme.primary),
                const SizedBox(width: 12),
                const Text('Guests', style: TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                IconButton(
                  onPressed: _guests > 1 ? () => setState(() => _guests--) : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text('$_guests', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                IconButton(
                  onPressed: () => setState(() => _guests++),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Payment Method',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          _paymentTile('upi', 'UPI', Icons.account_balance),
          _paymentTile('card', 'Credit/Debit Card', Icons.credit_card),
          _paymentTile('wallet', 'Wallet', Icons.account_balance_wallet),
          _paymentTile('cash', 'Pay at Property', Icons.money),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                _priceRow('Price × $_nights nights', '₹${_total.toStringAsFixed(0)}'),
                const SizedBox(height: 8),
                _priceRow('Tax (18%)', '₹${_tax.toStringAsFixed(0)}'),
                const Divider(height: 24),
                _priceRow('Total', '₹${_grand.toStringAsFixed(0)}', bold: true),
              ]),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _submitting ? null : _confirmBooking,
              child: _submitting
                  ? const SizedBox(
                      width: 24, height: 24,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text('PAY ₹${_grand.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateCard(String label, String date, VoidCallback onTap) => Card(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            const SizedBox(height: 4),
            Text(date, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    ),
  );

  Widget _paymentTile(String v, String label, IconData icon) => Card(
    child: RadioListTile<String>(
      value: v,
      groupValue: _payment,
      onChanged: (x) => setState(() => _payment = x!),
      title: Row(children: [Icon(icon), const SizedBox(width: 12), Text(label)]),
    ),
  );

  Widget _priceRow(String label, String price, {bool bold = false}) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: TextStyle(fontWeight: bold ? FontWeight.bold : null, fontSize: bold ? 18 : 14)),
      Text(price, style: TextStyle(
          fontWeight: bold ? FontWeight.bold : FontWeight.w600,
          fontSize: bold ? 18 : 14,
          color: bold ? AppTheme.primary : null)),
    ],
  );
}
