import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';


import '../../../core/theme/app_theme.dart';
import '../../../data/models/service_model.dart';
import '../../../data/repositories/booking_repository.dart';

class BookingScreen extends StatefulWidget {
  final ServiceModel service;

  const BookingScreen({super.key, required this.service});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen>
    with TickerProviderStateMixin {
  // Controllers
  final _notesCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  // State
  DateTime _startDate = DateTime.now().add(const Duration(days: 1));
  DateTime _endDate = DateTime.now().add(const Duration(days: 2));
  String _paymentMethod = 'upi';
  String? _selectedSlot;
  String _selectedShift = 'Morning Seat';
  String _selectedSeatType = 'Regular';
  String _selectedGender = 'Male';
  String _selectedBatch = 'Target Batch';
  int _guests = 1;
  bool _submitting = false;
  bool _termsAccepted = false;
  int _currentStep = 0;

  // Animations
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;



  // Category helpers
  bool get _isStayCategory =>
      widget.service.category == 'hotel' || widget.service.category == 'pg';
  bool get _isDoctor => widget.service.category == 'doctor';
  bool get _isLibrary => widget.service.category == 'library';
  bool get _isCoaching => widget.service.category == 'coaching';

  int get _nights => (_endDate.difference(_startDate).inDays).clamp(1, 365);
  double get _baseAmount =>
      _isStayCategory ? widget.service.price * _nights : widget.service.price;
  double get _platformFee => _baseAmount * 0.02;
  double get _tax => _baseAmount * 0.18;
  double get _grandTotal => _baseAmount + _tax + _platformFee;

  int get _totalSteps {
    if (_isDoctor) return 4;
    if (_isCoaching) return 3;
    if (_isLibrary) return 3;
    return 3;
  }

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();

    if (_isDoctor) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadDoctorSlots());
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _phoneCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDoctorSlots() async {
    final repo = context.read<BookingRepository>();
    final slots = await repo.fetchAvailableSlots(widget.service.id, _startDate);
    final firstAvailable = slots.firstWhere(
      (slot) => slot['available'] == true,
      orElse: () => <String, dynamic>{},
    );
    if (mounted && firstAvailable.isNotEmpty) {
      setState(() => _selectedSlot = firstAvailable['time']?.toString());
    }
  }

  Future<void> _pickDate({required bool start}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: start ? _startDate : _endDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;

    setState(() {
      if (start) {
        _startDate = picked;
        if (_endDate.isBefore(_startDate) || _endDate == _startDate) {
          _endDate = _startDate.add(const Duration(days: 1));
        }
      } else {
        _endDate = picked.isAfter(_startDate)
            ? picked
            : _startDate.add(const Duration(days: 1));
      }
    });

    if (_isDoctor) {
      await _loadDoctorSlots();
    }
  }

  Future<bool?> _showMockPaymentGateway() {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _MockPaymentGateway(amount: _grandTotal),
    );
  }

  Future<void> _submitBooking() async {
    if (_isDoctor && (_selectedSlot == null || _selectedSlot!.isEmpty)) {
      _showSnack('Select a doctor slot first.');
      return;
    }
    if (!_termsAccepted) {
      _showSnack('Please accept terms and conditions.');
      return;
    }

    final paymentSuccess = await _showMockPaymentGateway();
    if (paymentSuccess != true) return;

    setState(() => _submitting = true);
    final repo = context.read<BookingRepository>();

    final payload = <String, dynamic>{
      'booking_type': widget.service.category,
      'service_id': widget.service.id,
      'service_name': widget.service.title,
      'vendor_id': widget.service.vendorId,
      'item_id': _buildItemId(),
      'item_name': _buildItemName(),
      'start_date': _startDate.toIso8601String(),
      'date': _startDate.toIso8601String(),
      if (_isStayCategory) 'end_date': _endDate.toIso8601String(),
      'time': _selectedSlot ?? _selectedShift,
      'amount': _grandTotal,
      'guest_details': {
        'guests': _guests,
        if (_isDoctor) 'slot': _selectedSlot,
        if (_isLibrary) 'shift': _selectedShift,
        if (_isLibrary) 'seat_type': _selectedSeatType,
        if (_isCoaching) 'batch': _selectedBatch,
        if (_nameCtrl.text.isNotEmpty) 'patient_name': _nameCtrl.text,
        if (_ageCtrl.text.isNotEmpty) 'patient_age': _ageCtrl.text,
        if (_phoneCtrl.text.isNotEmpty) 'contact_phone': _phoneCtrl.text,
        'payment_method': _paymentMethod,
      },
      'special_requests':
          _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    };

    final ok = await repo.createBooking(payload);
    if (!mounted) return;
    setState(() => _submitting = false);

    if (ok) {
      _showSuccessDialog();
    } else {
      _showSnack('Booking failed. Please try again.');
    }
  }


  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.success, Color(0xFF2ECC71)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(Icons.check_rounded,
                    color: Colors.white, size: 44),
              ),
              const SizedBox(height: 20),
              const Text(
                'Booking Confirmed! 🎉',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Text(
                _successMessage(),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textMuted, height: 1.5),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _confirmDetailRow('Service', widget.service.title),
                    const SizedBox(height: 6),
                    _confirmDetailRow(
                        'Date', DateFormat('dd MMM yyyy').format(_startDate)),
                    if (_isDoctor && _selectedSlot != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: _confirmDetailRow('Slot', _selectedSlot!),
                      ),
                    const SizedBox(height: 6),
                    _confirmDetailRow(
                        'Total', 'Rs ${_grandTotal.toStringAsFixed(0)}'),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                  },
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _confirmDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppTheme.textMuted, fontWeight: FontWeight.w600)),
        Flexible(
          child: Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }

  String _buildItemId() {
    if (_isDoctor) return '${widget.service.id}_${_selectedSlot ?? 'slot'}';
    if (_isLibrary) {
      return '${widget.service.id}_${_selectedShift.toLowerCase().replaceAll(' ', '_')}';
    }
    if (_isCoaching) {
      return '${widget.service.id}_${_selectedBatch.toLowerCase().replaceAll(' ', '_')}';
    }
    return widget.service.id;
  }

  String _buildItemName() {
    if (_isDoctor) {
      return '${widget.service.title} - ${_selectedSlot ?? 'Slot'}';
    }
    if (_isLibrary) return '${widget.service.title} - $_selectedShift';
    if (_isCoaching) return '${widget.service.title} - $_selectedBatch';
    return widget.service.title;
  }

  String _successMessage() {
    if (_isDoctor) {
      return 'Your appointment request has been sent. The doctor will review and confirm your selected slot.';
    }
    if (_isLibrary) {
      return 'Your library seat has been reserved. Please carry your ID card for verification.';
    }
    if (_isCoaching) {
      return 'Your enrollment has been confirmed. You will receive batch details and schedule soon.';
    }
    return 'Your booking request has been created. You will receive a confirmation shortly.';
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
      _fadeCtrl.reset();
      _fadeCtrl.forward();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _fadeCtrl.reset();
      _fadeCtrl.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingRepo = context.watch<BookingRepository>();

    return Scaffold(
      appBar: AppBar(
        title: Text(_screenTitle()),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (_currentStep > 0) {
              _prevStep();
            } else {
              Navigator.pop(context);
            }
          },
        ),
      ),
      body: Column(
        children: [
          // Step Progress Indicator
          _buildStepIndicator(),
          // Body
          Expanded(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  // Service Card (always visible)
                  _ServiceBookingCard(service: widget.service),
                  const SizedBox(height: 18),
                  // Step Content
                  ..._buildStepContent(bookingRepo),
                ],
              ),
            ),
          ),
          // Bottom Action
          _buildBottomAction(),
        ],
      ),
    );
  }

  // ─── STEP INDICATOR ──────────────────────────────────────────
  Widget _buildStepIndicator() {
    final labels = _stepLabels();
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Row(
        children: List.generate(labels.length, (index) {
          final isActive = index <= _currentStep;
          final isCurrent = index == _currentStep;
          return Expanded(
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    gradient: isActive
                        ? LinearGradient(
                            colors: [
                              _categoryColor(),
                              _categoryColor().withOpacity(0.7),
                            ],
                          )
                        : null,
                    color: !isActive ? AppTheme.surface : null,
                    shape: BoxShape.circle,
                    border: isCurrent
                        ? Border.all(color: _categoryColor(), width: 2)
                        : null,
                  ),
                  child: Center(
                    child: isActive && index < _currentStep
                        ? const Icon(Icons.check_rounded,
                            color: Colors.white, size: 18)
                        : Text(
                            '${index + 1}',
                            style: TextStyle(
                              color:
                                  isActive ? Colors.white : AppTheme.textMuted,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                  ),
                ),
                if (index < labels.length - 1)
                  Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: index < _currentStep
                            ? _categoryColor()
                            : AppTheme.stroke,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  List<String> _stepLabels() {
    if (_isDoctor) return ['Date & Slot', 'Patient', 'Payment', 'Confirm'];
    if (_isCoaching) return ['Batch', 'Details', 'Confirm'];
    if (_isLibrary) return ['Seat & Shift', 'Details', 'Confirm'];
    return ['Dates', 'Details', 'Confirm'];
  }

  // ─── STEP CONTENT ──────────────────────────────────────────
  List<Widget> _buildStepContent(BookingRepository bookingRepo) {
    if (_isDoctor) return _doctorStepContent(bookingRepo);
    if (_isCoaching) return _coachingStepContent();
    if (_isLibrary) return _libraryStepContent();
    return _stayStepContent();
  }

  // ─── DOCTOR STEPS ──────────────────────────────────────────
  List<Widget> _doctorStepContent(BookingRepository bookingRepo) {
    final dateFormat = DateFormat('dd MMM yyyy');
    switch (_currentStep) {
      case 0: // Date & Slot selection
        return [
          _SectionCard(
            title: 'Appointment date',
            child: Column(
              children: [
                _DateActionCard(
                  label: 'Select appointment date',
                  value: dateFormat.format(_startDate),
                  icon: Icons.calendar_month_rounded,
                  onTap: () => _pickDate(start: true),
                ),
                const SizedBox(height: 16),
                _DoctorSlotPicker(
                  slots: bookingRepo.availableSlots,
                  selected: _selectedSlot,
                  onSelect: (v) => setState(() => _selectedSlot = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Consultation type',
            child: Column(
              children: [
                _consultOption(Icons.local_hospital_rounded, 'In-clinic visit',
                    'Visit doctor at the clinic'),
                _consultOption(Icons.videocam_rounded, 'Video consultation',
                    'Consult from home'),
              ],
            ),
          ),
        ];
      case 1: // Patient details
        return [
          _SectionCard(
            title: 'Patient information',
            child: Column(
              children: [
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Patient name',
                    prefixIcon: Icon(Icons.person_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Age',
                          prefixIcon: Icon(Icons.cake_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedGender,
                        decoration: const InputDecoration(
                          labelText: 'Gender',
                          prefixIcon: Icon(Icons.wc_rounded),
                        ),
                        items: ['Male', 'Female', 'Other']
                            .map((g) =>
                                DropdownMenuItem(value: g, child: Text(g)))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _selectedGender = v ?? 'Male'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Contact phone',
                    prefixIcon: Icon(Icons.phone_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _notesCtrl,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Symptoms / notes for doctor',
                    hintText:
                        'Describe your symptoms or anything the doctor should know',
                    prefixIcon: Padding(
                      padding: EdgeInsets.only(bottom: 44),
                      child: Icon(Icons.medical_information_rounded),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ];
      case 2: // Payment
        return [
          _SectionCard(
            title: 'Payment method',
            child: Column(
              children: [
                _paymentTile('upi', Icons.qr_code_rounded, 'UPI / QR Pay',
                    'Instant payment via UPI'),
                _paymentTile('card', Icons.credit_card_rounded,
                    'Credit / Debit Card', 'Visa, Mastercard, RuPay'),
                _paymentTile('wallet', Icons.account_balance_wallet_rounded,
                    'Wallet', 'Paytm, PhonePe, etc.'),
                _paymentTile('cash', Icons.payments_rounded, 'Pay at clinic',
                    'Pay directly at the clinic'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildPriceSummary(),
        ];
      case 3: // Confirm
        return [
          _buildBookingSummary(),
          const SizedBox(height: 16),
          _buildTermsCheckbox(),
        ];
      default:
        return [];
    }
  }

  // ─── COACHING STEPS ──────────────────────────────────────────
  List<Widget> _coachingStepContent() {
    final dateFormat = DateFormat('dd MMM yyyy');
    switch (_currentStep) {
      case 0: // Batch selection
        return [
          _SectionCard(
            title: 'Select batch',
            child: Column(
              children: [
                _batchOption(
                    'Foundation Batch',
                    'For Class 9-10 | Rs ${(widget.service.price * 0.6).toStringAsFixed(0)}/yr',
                    '6 months',
                    true),
                const SizedBox(height: 10),
                _batchOption(
                    'Target Batch',
                    'For Class 11-12 | Rs ${widget.service.price.toStringAsFixed(0)}/yr',
                    '1 year',
                    true),
                const SizedBox(height: 10),
                _batchOption(
                    'Crash Course',
                    'Intensive revision | Rs ${(widget.service.price * 0.4).toStringAsFixed(0)}',
                    '3 months',
                    false),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Enrollment date',
            child: _DateActionCard(
              label: 'Starting from',
              value: dateFormat.format(_startDate),
              icon: Icons.calendar_month_rounded,
              onTap: () => _pickDate(start: true),
            ),
          ),
        ];
      case 1: // Details & Payment
        return [
          _SectionCard(
            title: 'Student details',
            child: Column(
              children: [
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Student name',
                    prefixIcon: Icon(Icons.person_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Parent / guardian phone',
                    prefixIcon: Icon(Icons.phone_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _notesCtrl,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Additional notes',
                    hintText: 'Previous coaching, board, class info',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Payment method',
            child: Column(
              children: [
                _paymentTile('upi', Icons.qr_code_rounded, 'UPI / QR Pay',
                    'Instant payment via UPI'),
                _paymentTile('card', Icons.credit_card_rounded, 'Card Payment',
                    'Visa, Mastercard, RuPay'),
                _paymentTile('cash', Icons.payments_rounded, 'Pay at center',
                    'Pay directly at the coaching center'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildPriceSummary(),
        ];
      case 2: // Confirm
        return [
          _buildBookingSummary(),
          const SizedBox(height: 16),
          _buildTermsCheckbox(),
        ];
      default:
        return [];
    }
  }

  // ─── LIBRARY STEPS ──────────────────────────────────────────
  List<Widget> _libraryStepContent() {
    final dateFormat = DateFormat('dd MMM yyyy');
    switch (_currentStep) {
      case 0: // Seat & Shift
        return [
          _SectionCard(
            title: 'Choose seat type',
            child: Column(
              children: [
                _seatOption(Icons.chair_rounded, 'Regular', 'Open hall seating',
                    'Rs ${widget.service.price.toStringAsFixed(0)}/mo'),
                const SizedBox(height: 10),
                _seatOption(
                    Icons.ac_unit_rounded,
                    'AC Cabin',
                    'Private AC cabin',
                    'Rs ${(widget.service.price * 1.5).toStringAsFixed(0)}/mo'),
                const SizedBox(height: 10),
                _seatOption(
                    Icons.desktop_mac_rounded,
                    'Premium',
                    'Desk + Power + Locker',
                    'Rs ${(widget.service.price * 1.3).toStringAsFixed(0)}/mo'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Select shift',
            child: _ShiftPicker(
              selected: _selectedShift,
              onChanged: (v) => setState(() => _selectedShift = v),
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Start date',
            child: _DateActionCard(
              label: 'Membership starts from',
              value: dateFormat.format(_startDate),
              icon: Icons.calendar_month_rounded,
              onTap: () => _pickDate(start: true),
            ),
          ),
        ];
      case 1: // Details & Payment
        return [
          _SectionCard(
            title: 'Member details',
            child: Column(
              children: [
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Full name',
                    prefixIcon: Icon(Icons.person_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone number',
                    prefixIcon: Icon(Icons.phone_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _notesCtrl,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Special requests',
                    hintText: 'Preferred seat number, timing notes, etc.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Payment method',
            child: Column(
              children: [
                _paymentTile('upi', Icons.qr_code_rounded, 'UPI / QR',
                    'Instant via UPI'),
                _paymentTile('card', Icons.credit_card_rounded, 'Card',
                    'Credit / Debit Card'),
                _paymentTile('cash', Icons.payments_rounded, 'Pay at library',
                    'Pay at the counter'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildPriceSummary(),
        ];
      case 2: // Confirm
        return [
          _buildBookingSummary(),
          const SizedBox(height: 16),
          _buildTermsCheckbox(),
        ];
      default:
        return [];
    }
  }

  // ─── HOTEL/PG STEPS ──────────────────────────────────────────
  List<Widget> _stayStepContent() {
    final dateFormat = DateFormat('dd MMM yyyy');
    switch (_currentStep) {
      case 0: // Dates
        return [
          _SectionCard(
            title: 'Stay dates',
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _DateActionCard(
                        label: 'Check-in',
                        value: dateFormat.format(_startDate),
                        icon: Icons.login_rounded,
                        onTap: () => _pickDate(start: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _DateActionCard(
                        label: 'Check-out',
                        value: dateFormat.format(_endDate),
                        icon: Icons.logout_rounded,
                        onTap: () => _pickDate(start: false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.nightlight_round,
                          color: AppTheme.accent, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        '$_nights night${_nights > 1 ? 's' : ''} selected',
                        style: const TextStyle(
                            color: AppTheme.accent,
                            fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Guest details',
            child: Row(
              children: [
                const Icon(Icons.people_alt_rounded, color: AppTheme.primary),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text('Number of guests',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  onPressed:
                      _guests > 1 ? () => setState(() => _guests--) : null,
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                ),
                Text('$_guests',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
                IconButton(
                  onPressed: () => setState(() => _guests++),
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
              ],
            ),
          ),
        ];
      case 1: // Payment
        return [
          _SectionCard(
            title: 'Special requests',
            child: TextField(
              controller: _notesCtrl,
              minLines: 3,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Room preference, meal plan, early check-in, etc.',
              ),
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Payment method',
            child: Column(
              children: [
                _paymentTile('upi', Icons.qr_code_rounded, 'UPI / QR',
                    'Instant UPI payment'),
                _paymentTile('card', Icons.credit_card_rounded, 'Card',
                    'Credit / Debit Card'),
                _paymentTile('cash', Icons.payments_rounded, 'Pay on arrival',
                    'Pay at the property'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildPriceSummary(),
        ];
      case 2: // Confirm
        return [
          _buildBookingSummary(),
          const SizedBox(height: 16),
          _buildTermsCheckbox(),
        ];
      default:
        return [];
    }
  }

  // ─── PRICE SUMMARY ──────────────────────────────────────────
  Widget _buildPriceSummary() {
    return _SectionCard(
      title: 'Price breakdown',
      child: Column(
        children: [
          _priceRow(_priceLabel(), 'Rs ${_baseAmount.toStringAsFixed(0)}'),
          const SizedBox(height: 8),
          _priceRow(
              'Platform fee (2%)', 'Rs ${_platformFee.toStringAsFixed(0)}'),
          const SizedBox(height: 8),
          _priceRow('GST (18%)', 'Rs ${_tax.toStringAsFixed(0)}'),
          const Divider(height: 24),
          _priceRow('Grand total', 'Rs ${_grandTotal.toStringAsFixed(0)}',
              strong: true),
        ],
      ),
    );
  }

  // ─── BOOKING SUMMARY (CONFIRM STEP) ────────────────────────
  Widget _buildBookingSummary() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_categoryColor(), _categoryColor().withOpacity(0.8)],
        ),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Booking Summary',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          _summaryLine('Service', widget.service.title),
          _summaryLine('Category', widget.service.category.toUpperCase()),
          _summaryLine('Date', DateFormat('dd MMM yyyy').format(_startDate)),
          if (_isDoctor && _selectedSlot != null)
            _summaryLine('Slot', _selectedSlot!),
          if (_isLibrary) ...[
            _summaryLine('Seat type', _selectedSeatType),
            _summaryLine('Shift', _selectedShift),
          ],
          if (_isCoaching) _summaryLine('Batch', _selectedBatch),
          if (_isStayCategory)
            _summaryLine('Duration', '$_nights night${_nights > 1 ? 's' : ''}'),
          _summaryLine('Payment', _paymentMethod.toUpperCase()),
          const Divider(color: Colors.white30, height: 20),
          _summaryLine('Total', 'Rs ${_grandTotal.toStringAsFixed(0)}'),
        ],
      ),
    );
  }

  Widget _summaryLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70)),
          Flexible(
            child: Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  // ─── TERMS CHECKBOX ──────────────────────────────────────────
  Widget _buildTermsCheckbox() {
    return _SectionCard(
      title: 'Terms & conditions',
      child: Column(
        children: [
          const Text(
            'By confirming this booking, you agree to the cancellation policy, payment terms, and service guidelines.',
            style: TextStyle(color: AppTheme.textMuted, height: 1.5),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Checkbox(
                value: _termsAccepted,
                activeColor: _categoryColor(),
                onChanged: (v) => setState(() => _termsAccepted = v ?? false),
              ),
              const Expanded(
                child: Text('I accept the terms and conditions',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── BOTTOM ACTION BAR ──────────────────────────────────────
  Widget _buildBottomAction() {
    final isLastStep = _currentStep == _totalSteps - 1;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            if (_currentStep > 0)
              Expanded(
                flex: 1,
                child: OutlinedButton(
                  onPressed: _prevStep,
                  child: const Text('Back'),
                ),
              ),
            if (_currentStep > 0) const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _categoryColor(),
                  ),
                  onPressed: _submitting
                      ? null
                      : isLastStep
                          ? _submitBooking
                          : _nextStep,
                  child: _submitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : Text(isLastStep ? _ctaLabel() : 'Continue'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // HELPER WIDGETS
  // ═══════════════════════════════════════════════════════════

  Widget _paymentTile(
      String value, IconData icon, String title, String subtitle) {
    final isSelected = _paymentMethod == value;
    return GestureDetector(
      onTap: () => setState(() => _paymentMethod = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? _categoryColor().withOpacity(0.06)
              : AppTheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? _categoryColor() : AppTheme.stroke,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: isSelected
                    ? _categoryColor().withOpacity(0.12)
                    : Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon,
                  color: isSelected ? _categoryColor() : AppTheme.textMuted),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(
                          color: AppTheme.textMuted, fontSize: 12)),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: isSelected ? _categoryColor() : AppTheme.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _consultOption(IconData icon, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.stroke),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFF2B7A78).withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: const Color(0xFF2B7A78)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(
                          color: AppTheme.textMuted, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _batchOption(
      String name, String desc, String duration, bool available) {
    final isSelected = _selectedBatch == name;
    return GestureDetector(
      onTap: available ? () => setState(() => _selectedBatch = name) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.coachingColor.withOpacity(0.06)
              : AppTheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppTheme.coachingColor : AppTheme.stroke,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(name,
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: available
                              ? AppTheme.success.withOpacity(0.1)
                              : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          available ? 'Open' : 'Filled',
                          style: TextStyle(
                            color: available ? AppTheme.success : Colors.grey,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(desc,
                      style: const TextStyle(
                          color: AppTheme.textMuted, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text('Duration: $duration',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? AppTheme.coachingColor : AppTheme.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _seatOption(IconData icon, String name, String desc, String price) {
    final isSelected = _selectedSeatType == name;
    return GestureDetector(
      onTap: () => setState(() => _selectedSeatType = name),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.libraryColor.withOpacity(0.06)
              : AppTheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppTheme.libraryColor : AppTheme.stroke,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.libraryColor.withOpacity(0.12)
                    : Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon,
                  color:
                      isSelected ? AppTheme.libraryColor : AppTheme.textMuted),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(desc,
                      style: const TextStyle(
                          color: AppTheme.textMuted, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(price,
                      style: const TextStyle(
                          color: AppTheme.libraryColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 13)),
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? AppTheme.libraryColor : AppTheme.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _priceRow(String label, String amount, {bool strong = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
              color: strong ? AppTheme.textPrimary : AppTheme.textMuted,
              fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
            )),
        Text(amount,
            style: TextStyle(
              color: strong ? _categoryColor() : AppTheme.textPrimary,
              fontWeight: strong ? FontWeight.w800 : FontWeight.w700,
              fontSize: strong ? 18 : 14,
            )),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════
  // HELPER METHODS
  // ═══════════════════════════════════════════════════════════

  Color _categoryColor() {
    switch (widget.service.category) {
      case 'doctor':
        return const Color(0xFF2B7A78);
      case 'coaching':
        return AppTheme.coachingColor;
      case 'library':
        return AppTheme.libraryColor;
      case 'hotel':
        return AppTheme.hotelColor;
      case 'pg':
        return AppTheme.pgColor;
      default:
        return AppTheme.primary;
    }
  }

  String _screenTitle() {
    if (_isDoctor) return 'Book Doctor Slot';
    if (_isLibrary) return 'Reserve Library Seat';
    if (_isCoaching) return 'Enroll in Coaching';
    if (widget.service.category == 'hotel') return 'Book Hotel Stay';
    return 'Confirm Booking';
  }

  String _priceLabel() {
    if (_isDoctor) return 'Consultation fee';
    if (_isLibrary) return 'Seat membership';
    if (_isCoaching) return 'Program fee';
    return 'Stay amount ($_nights night${_nights > 1 ? 's' : ''})';
  }

  String _ctaLabel() {
    if (_isDoctor) return 'Confirm Appointment';
    if (_isLibrary) return 'Reserve Seat';
    if (_isCoaching) return 'Confirm Enrollment';
    return 'Confirm Booking';
  }
}

// ═══════════════════════════════════════════════════════════
// SUB WIDGETS
// ═══════════════════════════════════════════════════════════

class _ServiceBookingCard extends StatelessWidget {
  final ServiceModel service;

  const _ServiceBookingCard({required this.service});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.stroke),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: CachedNetworkImage(
              imageUrl: service.images.isNotEmpty
                  ? service.images.first
                  : 'https://picsum.photos/seed/${service.id}/120',
              width: 80,
              height: 80,
              fit: BoxFit.cover,
              placeholder: (_, __) => Shimmer.fromColors(
                baseColor: Colors.grey.shade300,
                highlightColor: Colors.grey.shade100,
                child: Container(width: 80, height: 80, color: Colors.white),
              ),
              errorWidget: (_, __, ___) => Container(
                width: 80,
                height: 80,
                color: AppTheme.surface,
                child:
                    const Icon(Icons.image_outlined, color: AppTheme.textMuted),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(service.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 4),
                Text('${service.city}, ${service.state}',
                    style: const TextStyle(
                        color: AppTheme.textMuted, fontSize: 13)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _miniChip(service.category.toUpperCase()),
                    _miniChip('Rs ${service.price.toStringAsFixed(0)}'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.stroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _DateActionCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  const _DateActionCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          color: AppTheme.textMuted, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(value,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 15)),
                ],
              ),
            ),
            const Icon(Icons.edit_calendar_rounded,
                color: AppTheme.textMuted, size: 20),
          ],
        ),
      ),
    );
  }
}

class _DoctorSlotPicker extends StatelessWidget {
  final List<Map<String, dynamic>> slots;
  final String? selected;
  final ValueChanged<String> onSelect;

  const _DoctorSlotPicker({
    required this.slots,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    if (slots.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(
          children: [
            Icon(Icons.info_outline_rounded, color: AppTheme.textMuted),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'No slot data available for this date. Slots will appear once the doctor confirms availability.',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Pick a time slot',
            style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: slots.map((slot) {
            final time = slot['time']?.toString() ?? '--';
            final available = slot['available'] == true;
            final active = selected == time;

            return GestureDetector(
              onTap: available ? () => onSelect(time) : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: !available
                      ? Colors.grey.shade100
                      : active
                          ? const Color(0xFF2B7A78)
                          : AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: active ? const Color(0xFF2B7A78) : AppTheme.stroke,
                  ),
                ),
                child: Text(
                  time,
                  style: TextStyle(
                    color: !available
                        ? Colors.grey
                        : active
                            ? Colors.white
                            : AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _ShiftPicker extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  const _ShiftPicker({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const shifts = [
      {
        'name': 'Morning Seat',
        'time': '6:00 AM - 2:00 PM',
        'icon': Icons.wb_sunny_rounded
      },
      {
        'name': 'Evening Seat',
        'time': '2:00 PM - 10:00 PM',
        'icon': Icons.wb_twilight_rounded
      },
      {
        'name': 'Full Day Seat',
        'time': '6:00 AM - 10:00 PM',
        'icon': Icons.schedule_rounded
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: shifts.map((shift) {
        final isSelected = selected == shift['name'];
        return GestureDetector(
          onTap: () => onChanged(shift['name'] as String),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppTheme.libraryColor.withOpacity(0.06)
                  : AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? AppTheme.libraryColor : AppTheme.stroke,
              ),
            ),
            child: Row(
              children: [
                Icon(shift['icon'] as IconData,
                    color: isSelected
                        ? AppTheme.libraryColor
                        : AppTheme.textMuted),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(shift['name'] as String,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(shift['time'] as String,
                          style: const TextStyle(
                              color: AppTheme.textMuted, fontSize: 12)),
                    ],
                  ),
                ),
                Icon(
                  isSelected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color:
                      isSelected ? AppTheme.libraryColor : AppTheme.textMuted,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _MockPaymentGateway extends StatefulWidget {
  final double amount;
  const _MockPaymentGateway({required this.amount});

  @override
  State<_MockPaymentGateway> createState() => _MockPaymentGatewayState();
}

class _MockPaymentGatewayState extends State<_MockPaymentGateway> {
  String _selectedMethod = 'upi';
  bool _processing = false;

  void _processPayment() async {
    setState(() => _processing = true);
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Complete Payment',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context, false),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Amount to pay',
              style: TextStyle(
                  color: AppTheme.textMuted, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Rs ${widget.amount.toStringAsFixed(0)}',
              style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            _PaymentOption(
              title: 'UPI (GPay, PhonePe, Paytm)',
              icon: Icons.qr_code_scanner_rounded,
              selected: _selectedMethod == 'upi',
              onTap: () => setState(() => _selectedMethod = 'upi'),
            ),
            const SizedBox(height: 12),
            _PaymentOption(
              title: 'Credit / Debit Card',
              icon: Icons.credit_card_rounded,
              selected: _selectedMethod == 'card',
              onTap: () => setState(() => _selectedMethod = 'card'),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _processing ? null : _processPayment,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 18),
                backgroundColor: AppTheme.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              child: _processing
                  ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 3),
                    )
                  : const Text('Pay Now',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentOption({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? AppTheme.accent.withOpacity(0.08) : Colors.white,
          border: Border.all(
              color: selected ? AppTheme.accent : AppTheme.stroke,
              width: selected ? 2 : 1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? AppTheme.accent : AppTheme.textMuted),
            const SizedBox(width: 16),
            Expanded(
              child: Text(title,
                  style: TextStyle(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color:
                          selected ? AppTheme.primary : AppTheme.textPrimary)),
            ),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? AppTheme.accent : AppTheme.stroke,
            ),
          ],
        ),
      ),
    );
  }
}
