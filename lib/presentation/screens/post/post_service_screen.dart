import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../data/india_location_data.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/service_repository.dart';
import 'map_picker_screen.dart';

class PostServiceScreen extends StatefulWidget {
  const PostServiceScreen({super.key});

  @override
  State<PostServiceScreen> createState() => _PostServiceScreenState();
}

class _PostServiceScreenState extends State<PostServiceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _price = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _website = TextEditingController();
  final _tagCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _pincodeCtrl = TextEditingController();

  // Category-specific controllers
  // Doctor
  final _docSpeciality = TextEditingController();
  final _docExperience = TextEditingController();
  final _docDegrees = TextEditingController();
  final _slotCtrl = TextEditingController();
  String _doctorMode = 'In-clinic + Video';
  final List<String> _doctorSlots = [];

  // Coaching
  final _coachSubjectCtrl = TextEditingController();
  final _coachBatchCount = TextEditingController();
  final _coachFacultyCount = TextEditingController();
  final _coachTestCtrl = TextEditingController();
  final List<String> _coachSubjects = [];
  final List<String> _coachTestSeries = [];
  DateTime? _coachNextBatch;

  // Hotel
  final _hotelRoomCount = TextEditingController();
  final _hotelRoomTypeCtrl = TextEditingController();
  String _hotelCheckIn = '12:00 PM';
  String _hotelCheckOut = '11:00 AM';
  String _hotelMealPlan = 'EP (Room only)';
  final List<String> _hotelRoomTypes = [];

  // Library
  final _libTotalSeats = TextEditingController();
  final _libTimings = TextEditingController();
  final _libSeatTypeCtrl = TextEditingController();
  final _libShiftNameCtrl = TextEditingController();
  final _libShiftTimeCtrl = TextEditingController();
  final List<String> _libSeatTypes = [];
  final List<Map<String, String>> _libShifts = [];
  bool _libHasWifi = true;
  bool _libHasAC = true;
  bool _libHasLocker = true;
  String _libraryShift = 'Open desk';

  // PG
  final _pgSharingCtrl = TextEditingController();
  final _pgSharingPriceCtrl = TextEditingController();
  final _pgCurfew = TextEditingController();
  String _pgGender = 'Unisex';
  bool _pgFoodIncluded = true;
  String _pgMealType = 'Veg + Non-Veg';
  DateTime? _pgMoveIn;
  final List<Map<String, String>> _pgSharingOptions = [];

  String _category = 'hotel';
  String? _state;
  String? _city;
  LatLng? _location;
  final List<File> _images = [];
  final List<String> _tags = [];
  bool _submitting = false;
  bool _showPreview = false;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _price.dispose();
    _address.dispose();
    _phone.dispose();
    _email.dispose();
    _website.dispose();
    _tagCtrl.dispose();
    _notesCtrl.dispose();
    _pincodeCtrl.dispose();
    _docSpeciality.dispose();
    _docExperience.dispose();
    _docDegrees.dispose();
    _slotCtrl.dispose();
    _coachSubjectCtrl.dispose();
    _coachBatchCount.dispose();
    _coachFacultyCount.dispose();
    _coachTestCtrl.dispose();
    _hotelRoomCount.dispose();
    _hotelRoomTypeCtrl.dispose();
    _libTotalSeats.dispose();
    _libTimings.dispose();
    _libSeatTypeCtrl.dispose();
    _libShiftNameCtrl.dispose();
    _libShiftTimeCtrl.dispose();
    _pgSharingCtrl.dispose();
    _pgSharingPriceCtrl.dispose();
    _pgCurfew.dispose();
    super.dispose();
  }

  Color get _accent {
    switch (_category) {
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
        return AppTheme.primary;
    }
  }

  Future<void> _pickImages() async {
    final files = await ImagePicker().pickMultiImage(imageQuality: 75);
    if (files.isEmpty) return;
    setState(() => _images.addAll(files.map((file) => File(file.path))));
  }

  Future<void> _pickLocation() async {
    final result = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          initial: _location ??
              (_city != null ? IndiaLocationData.coordOf(_city!) : null),
        ),
      ),
    );
    if (result != null) setState(() => _location = result);
  }

  Map<String, dynamic> _buildExtraData() {
    final extra = <String, dynamic>{
      'highlights': _tags,
      'notes': _notesCtrl.text.trim(),
    };

    switch (_category) {
      case 'doctor':
        extra.addAll({
          'speciality': _docSpeciality.text.trim(),
          'experience_years': int.tryParse(_docExperience.text.trim()) ?? 0,
          'degrees': _docDegrees.text.trim(),
          'consultation_type': _doctorMode,
          'available_slots': _doctorSlots.isNotEmpty
              ? _doctorSlots
              : ['09:00', '10:00', '13:00', '16:30'],
        });
        break;
      case 'coaching':
        extra.addAll({
          'subjects': _coachSubjects,
          'batch_count': int.tryParse(_coachBatchCount.text.trim()) ?? 1,
          'faculty_count': int.tryParse(_coachFacultyCount.text.trim()) ?? 1,
          'test_series': _coachTestSeries,
          'next_batch_date': _coachNextBatch?.toIso8601String(),
          'batch_style': 'Core + Test Series',
        });
        break;
      case 'hotel':
        extra.addAll({
          'room_count': int.tryParse(_hotelRoomCount.text.trim()) ?? 0,
          'check_in': _hotelCheckIn,
          'check_out': _hotelCheckOut,
          'room_types': _hotelRoomTypes.isNotEmpty
              ? _hotelRoomTypes
              : ['Standard', 'Deluxe'],
          'meal_plan': _hotelMealPlan,
          'amenities': _tags,
        });
        break;
      case 'library':
        extra.addAll({
          'total_seats': int.tryParse(_libTotalSeats.text.trim()) ?? 0,
          'timings': _libTimings.text.trim(),
          'seat_types': _libSeatTypes.isNotEmpty
              ? _libSeatTypes.map((t) => {'name': t}).toList()
              : null,
          'shifts': _libShifts.isNotEmpty ? _libShifts : null,
          'has_wifi': _libHasWifi,
          'has_ac': _libHasAC,
          'has_locker': _libHasLocker,
          'recommended_shift': _libraryShift,
        });
        break;
      case 'pg':
        extra.addAll({
          'sharing_options': _pgSharingOptions.isNotEmpty
              ? _pgSharingOptions
              : [
                  {'type': 'Double', 'price': _price.text.trim()}
                ],
          'food_included': _pgFoodIncluded,
          'meal_type': _pgFoodIncluded ? _pgMealType : null,
          'curfew': _pgCurfew.text.trim(),
          'gender': _pgGender,
          'move_in_date': _pgMoveIn?.toIso8601String(),
          'move_in_support': true,
        });
        break;
    }

    // Remove null entries
    extra.removeWhere((_, v) => v == null);
    return extra;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_state == null || _city == null) {
      _snack('Select state and city first.');
      return;
    }
    if (_location == null) {
      _snack('Pick a location from the map.');
      return;
    }
    if (_images.isEmpty) {
      _snack('Add at least one image.');
      return;
    }

    setState(() => _submitting = true);
    final repo = context.read<ServiceRepository>();
    final auth = context.read<AuthRepository>();

    final imageUrls = <String>[];
    for (final image in _images) {
      final url = await repo.uploadPhoto(image.path);
      if (url != null) imageUrls.add(url);
    }

    final ok = await repo.createService({
      'title': _title.text.trim(),
      'description': _desc.text.trim(),
      'category': _category,
      'price': double.tryParse(_price.text.trim()) ?? 0,
      'state': _state,
      'city': _city,
      'address': _address.text.trim(),
      'pincode': _pincodeCtrl.text.trim(),
      'latitude': _location!.latitude,
      'longitude': _location!.longitude,
      'images': imageUrls,
      'vendor_id': auth.user?.id,
      'vendor_name': auth.user?.name,
      'vendor_phone':
          _phone.text.trim().isEmpty ? auth.user?.phone : _phone.text.trim(),
      'phone':
          _phone.text.trim().isEmpty ? auth.user?.phone : _phone.text.trim(),
      'email':
          _email.text.trim().isEmpty ? auth.user?.email : _email.text.trim(),
      'website': _website.text.trim(),
      'price_range': 'Rs ${_price.text.trim()}',
      'extra_fields': _buildExtraData(),
    });

    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      _reset();
      _snack('Post submitted successfully. Admin approval pending.');
    } else {
      _snack('Submission failed. Please try again.');
    }
  }

  void _reset() {
    _formKey.currentState?.reset();
    _title.clear();
    _desc.clear();
    _price.clear();
    _address.clear();
    _phone.clear();
    _email.clear();
    _website.clear();
    _tagCtrl.clear();
    _notesCtrl.clear();
    _pincodeCtrl.clear();
    _docSpeciality.clear();
    _docExperience.clear();
    _docDegrees.clear();
    _slotCtrl.clear();
    _coachSubjectCtrl.clear();
    _coachBatchCount.clear();
    _coachFacultyCount.clear();
    _coachTestCtrl.clear();
    _hotelRoomCount.clear();
    _hotelRoomTypeCtrl.clear();
    _libTotalSeats.clear();
    _libTimings.clear();
    _libSeatTypeCtrl.clear();
    _libShiftNameCtrl.clear();
    _libShiftTimeCtrl.clear();
    _pgSharingCtrl.clear();
    _pgSharingPriceCtrl.clear();
    _pgCurfew.clear();
    setState(() {
      _category = 'hotel';
      _state = null;
      _city = null;
      _doctorMode = 'In-clinic + Video';
      _libraryShift = 'Open desk';
      _location = null;
      _images.clear();
      _tags.clear();
      _doctorSlots.clear();
      _coachSubjects.clear();
      _coachTestSeries.clear();
      _coachNextBatch = null;
      _hotelCheckIn = '12:00 PM';
      _hotelCheckOut = '11:00 AM';
      _hotelMealPlan = 'EP (Room only)';
      _hotelRoomTypes.clear();
      _libSeatTypes.clear();
      _libShifts.clear();
      _libHasWifi = true;
      _libHasAC = true;
      _libHasLocker = true;
      _pgGender = 'Unisex';
      _pgFoodIncluded = true;
      _pgMealType = 'Veg + Non-Veg';
      _pgMoveIn = null;
      _pgSharingOptions.clear();
      _showPreview = false;
    });
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Premium Post')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            _heroCard(),
            const SizedBox(height: 18),
            _sectionCard(
              title: 'Select service lane',
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _categoryTile('hotel', Icons.hotel_rounded, 'Hotel'),
                  _categoryTile('coaching', Icons.school_rounded, 'Coaching'),
                  _categoryTile(
                      'doctor', Icons.medical_services_rounded, 'Doctor'),
                  _categoryTile(
                      'library', Icons.local_library_rounded, 'Library'),
                  _categoryTile('pg', Icons.apartment_rounded, 'PG/Hostel'),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _sectionCard(
              title: 'Photos',
              child: Column(
                children: [
                  SizedBox(
                    height: 118,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        GestureDetector(
                          onTap: _pickImages,
                          child: Container(
                            width: 118,
                            decoration: BoxDecoration(
                              color: _accent.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(22),
                              border:
                                  Border.all(color: _accent.withOpacity(0.35)),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_a_photo_rounded,
                                    color: _accent, size: 32),
                                const SizedBox(height: 8),
                                Text('Add photos',
                                    style: TextStyle(color: _accent)),
                              ],
                            ),
                          ),
                        ),
                        ..._images.asMap().entries.map(
                              (entry) => Container(
                                width: 118,
                                margin: const EdgeInsets.only(left: 10),
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.file(entry.value, fit: BoxFit.cover),
                                    Positioned(
                                      right: 8,
                                      top: 8,
                                      child: GestureDetector(
                                        onTap: () => setState(
                                            () => _images.removeAt(entry.key)),
                                        child: Container(
                                          width: 28,
                                          height: 28,
                                          decoration: const BoxDecoration(
                                            color: Colors.black54,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.close,
                                              color: Colors.white, size: 16),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _sectionCard(
              title: 'Primary details',
              child: Column(
                children: [
                  TextFormField(
                    controller: _title,
                    validator: (value) => Validators.required(value, 'Title'),
                    decoration: InputDecoration(
                      labelText: _titleLabel(),
                      prefixIcon: const Icon(Icons.title_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _desc,
                    minLines: 4,
                    maxLines: 5,
                    validator: (value) =>
                        Validators.required(value, 'Description'),
                    decoration: InputDecoration(
                      labelText: _descriptionLabel(),
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    validator: (value) => Validators.required(value, 'Price'),
                    decoration: InputDecoration(
                      labelText: _priceLabel(),
                      prefixIcon: const Icon(Icons.currency_rupee_rounded),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // ─── CATEGORY-SPECIFIC FIELDS ────────────────────────
            _buildCategoryFields(),
            const SizedBox(height: 18),

            _sectionCard(
              title: 'Location and contact',
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _state,
                    decoration: const InputDecoration(
                      labelText: 'State',
                      prefixIcon: Icon(Icons.map_outlined),
                    ),
                    items: IndiaLocationData.allStates
                        .map((state) =>
                            DropdownMenuItem(value: state, child: Text(state)))
                        .toList(),
                    onChanged: (value) => setState(() {
                      _state = value;
                      _city = null;
                    }),
                    validator: (value) => value == null ? 'Select state' : null,
                  ),
                  const SizedBox(height: 14),
                  if (_state != null)
                    DropdownButtonFormField<String>(
                      initialValue: _city,
                      decoration: const InputDecoration(
                        labelText: 'City',
                        prefixIcon: Icon(Icons.location_city_rounded),
                      ),
                      items: IndiaLocationData.citiesOf(_state!)
                          .map((city) =>
                              DropdownMenuItem(value: city, child: Text(city)))
                          .toList(),
                      onChanged: (value) => setState(() => _city = value),
                      validator: (value) =>
                          value == null ? 'Select city' : null,
                    ),
                  if (_state != null) const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _address,
                          validator: (value) =>
                              Validators.required(value, 'Address'),
                          decoration: const InputDecoration(
                            labelText: 'Full address',
                            prefixIcon: Icon(Icons.home_work_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _pincodeCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Pincode',
                            prefixIcon: Icon(Icons.pin_rounded),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Phone',
                            prefixIcon: Icon(Icons.call_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _website,
                    decoration: const InputDecoration(
                      labelText: 'Website / Google Maps link',
                      prefixIcon: Icon(Icons.language_rounded),
                    ),
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: _pickLocation,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [_accent.withOpacity(0.12), AppTheme.surface],
                        ),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.location_pin, color: _accent, size: 28),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _location == null
                                  ? 'Tap to pin exact location on map'
                                  : 'Pinned: ${_location!.latitude.toStringAsFixed(4)}, ${_location!.longitude.toStringAsFixed(4)}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _sectionCard(
              title: 'Premium highlights',
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _tagCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Add feature / amenity / skill',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: () {
                          final value = _tagCtrl.text.trim();
                          if (value.isEmpty) return;
                          setState(() {
                            _tags.add(value);
                            _tagCtrl.clear();
                          });
                        },
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_tags.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _tags.asMap().entries.map((entry) {
                        return Chip(
                          label: Text(entry.value),
                          onDeleted: () =>
                              setState(() => _tags.removeAt(entry.key)),
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _notesCtrl,
                    minLines: 3,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Admin note / extra selling points',
                      alignLabelWithHint: true,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // ─── PREVIEW ────────────────────────
            if (!_showPreview)
              OutlinedButton.icon(
                onPressed: () {
                  if (_title.text.trim().isEmpty) {
                    _snack('Enter a title to see preview');
                    return;
                  }
                  setState(() => _showPreview = true);
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  side: BorderSide(color: _accent),
                  foregroundColor: _accent,
                ),
                icon: const Icon(Icons.preview_rounded),
                label: const Text('Preview listing before submit'),
              )
            else
              _buildPreviewCard(),

            const SizedBox(height: 18),
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(backgroundColor: _accent),
                child: _submitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : Text(_submitLabel()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // CATEGORY SPECIFIC FIELDS
  // ═══════════════════════════════════════════════════════════

  Widget _buildCategoryFields() {
    switch (_category) {
      case 'doctor':
        return _buildDoctorFields();
      case 'coaching':
        return _buildCoachingFields();
      case 'hotel':
        return _buildHotelFields();
      case 'library':
        return _buildLibraryFields();
      case 'pg':
        return _buildPGFields();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildDoctorFields() {
    return _sectionCard(
      title: 'Doctor details',
      child: Column(
        children: [
          DropdownButtonFormField<String>(
            initialValue:
                _docSpeciality.text.isNotEmpty ? _docSpeciality.text : null,
            decoration: const InputDecoration(
              labelText: 'Speciality',
              prefixIcon: Icon(Icons.medical_information_rounded),
            ),
            items: const [
              DropdownMenuItem(
                  value: 'General Physician', child: Text('General Physician')),
              DropdownMenuItem(
                  value: 'Cardiologist', child: Text('Cardiologist')),
              DropdownMenuItem(
                  value: 'Dermatologist', child: Text('Dermatologist')),
              DropdownMenuItem(value: 'Orthopedic', child: Text('Orthopedic')),
              DropdownMenuItem(
                  value: 'Pediatrician', child: Text('Pediatrician')),
              DropdownMenuItem(
                  value: 'Gynecologist', child: Text('Gynecologist')),
              DropdownMenuItem(
                  value: 'ENT Specialist', child: Text('ENT Specialist')),
              DropdownMenuItem(value: 'Dentist', child: Text('Dentist')),
              DropdownMenuItem(
                  value: 'Ophthalmologist', child: Text('Ophthalmologist')),
              DropdownMenuItem(
                  value: 'Neurologist', child: Text('Neurologist')),
              DropdownMenuItem(
                  value: 'Psychiatrist', child: Text('Psychiatrist')),
              DropdownMenuItem(
                  value: 'Physiotherapist', child: Text('Physiotherapist')),
            ],
            onChanged: (v) => setState(() => _docSpeciality.text = v ?? ''),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _docExperience,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Experience (years)',
                    prefixIcon: Icon(Icons.work_history_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _docDegrees,
                  decoration: const InputDecoration(
                    labelText: 'Degrees (MBBS, MD...)',
                    prefixIcon: Icon(Icons.school_rounded),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _doctorMode,
            decoration: const InputDecoration(
              labelText: 'Consultation mode',
              prefixIcon: Icon(Icons.video_call_rounded),
            ),
            items: const [
              DropdownMenuItem(
                  value: 'In-clinic + Video', child: Text('In-clinic + Video')),
              DropdownMenuItem(
                  value: 'In-clinic only', child: Text('In-clinic only')),
              DropdownMenuItem(value: 'Video only', child: Text('Video only')),
            ],
            onChanged: (v) => setState(() => _doctorMode = v ?? _doctorMode),
          ),
          const SizedBox(height: 14),
          // Slot management
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _slotCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Add slot (e.g. 09:00 AM)',
                    prefixIcon: Icon(Icons.access_time_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  final v = _slotCtrl.text.trim();
                  if (v.isEmpty) return;
                  setState(() {
                    _doctorSlots.add(v);
                    _slotCtrl.clear();
                  });
                },
                child: const Text('Add'),
              ),
            ],
          ),
          if (_doctorSlots.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _doctorSlots.asMap().entries.map((e) {
                return Chip(
                  avatar: const Icon(Icons.schedule, size: 16),
                  label: Text(e.value),
                  onDeleted: () => setState(() => _doctorSlots.removeAt(e.key)),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCoachingFields() {
    return _sectionCard(
      title: 'Coaching details',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _coachBatchCount,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Active batches',
                    prefixIcon: Icon(Icons.groups_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _coachFacultyCount,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Faculty count',
                    prefixIcon: Icon(Icons.person_rounded),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Subjects
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _coachSubjectCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Add subject (Physics, Maths...)',
                    prefixIcon: Icon(Icons.book_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  final v = _coachSubjectCtrl.text.trim();
                  if (v.isEmpty) return;
                  setState(() {
                    _coachSubjects.add(v);
                    _coachSubjectCtrl.clear();
                  });
                },
                child: const Text('Add'),
              ),
            ],
          ),
          if (_coachSubjects.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _coachSubjects.asMap().entries.map((e) {
                return Chip(
                    label: Text(e.value),
                    onDeleted: () =>
                        setState(() => _coachSubjects.removeAt(e.key)));
              }).toList(),
            ),
          ],
          const SizedBox(height: 14),
          // Test series
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _coachTestCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Add test series name',
                    prefixIcon: Icon(Icons.quiz_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  final v = _coachTestCtrl.text.trim();
                  if (v.isEmpty) return;
                  setState(() {
                    _coachTestSeries.add(v);
                    _coachTestCtrl.clear();
                  });
                },
                child: const Text('Add'),
              ),
            ],
          ),
          if (_coachTestSeries.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _coachTestSeries.asMap().entries.map((e) {
                return Chip(
                    label: Text(e.value),
                    onDeleted: () =>
                        setState(() => _coachTestSeries.removeAt(e.key)));
              }).toList(),
            ),
          ],
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: DateTime.now().add(const Duration(days: 7)),
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (d != null) setState(() => _coachNextBatch = d);
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.stroke),
              ),
              child: Row(
                children: [
                  const Icon(Icons.event_rounded, color: AppTheme.textMuted),
                  const SizedBox(width: 12),
                  Text(
                    _coachNextBatch == null
                        ? 'Select next batch start date'
                        : 'Next batch: ${DateFormat('dd MMM yyyy').format(_coachNextBatch!)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHotelFields() {
    return _sectionCard(
      title: 'Hotel details',
      child: Column(
        children: [
          TextFormField(
            controller: _hotelRoomCount,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Total room count',
              prefixIcon: Icon(Icons.king_bed_rounded),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _hotelCheckIn,
                  decoration: const InputDecoration(
                    labelText: 'Check-in time',
                    prefixIcon: Icon(Icons.login_rounded),
                  ),
                  items: ['12:00 PM', '1:00 PM', '2:00 PM', '3:00 PM']
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _hotelCheckIn = v ?? _hotelCheckIn),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _hotelCheckOut,
                  decoration: const InputDecoration(
                    labelText: 'Check-out time',
                    prefixIcon: Icon(Icons.logout_rounded),
                  ),
                  items: ['10:00 AM', '11:00 AM', '12:00 PM']
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _hotelCheckOut = v ?? _hotelCheckOut),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _hotelMealPlan,
            decoration: const InputDecoration(
              labelText: 'Meal plan',
              prefixIcon: Icon(Icons.restaurant_rounded),
            ),
            items: const [
              DropdownMenuItem(
                  value: 'EP (Room only)', child: Text('EP - Room only')),
              DropdownMenuItem(
                  value: 'CP (Breakfast)',
                  child: Text('CP - Breakfast included')),
              DropdownMenuItem(
                  value: 'MAP (Breakfast + Lunch/Dinner)',
                  child: Text('MAP - Half board')),
              DropdownMenuItem(
                  value: 'AP (All meals)', child: Text('AP - Full board')),
            ],
            onChanged: (v) =>
                setState(() => _hotelMealPlan = v ?? _hotelMealPlan),
          ),
          const SizedBox(height: 14),
          // Room types
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _hotelRoomTypeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Add room type (Standard, Suite...)',
                    prefixIcon: Icon(Icons.meeting_room_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  final v = _hotelRoomTypeCtrl.text.trim();
                  if (v.isEmpty) return;
                  setState(() {
                    _hotelRoomTypes.add(v);
                    _hotelRoomTypeCtrl.clear();
                  });
                },
                child: const Text('Add'),
              ),
            ],
          ),
          if (_hotelRoomTypes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _hotelRoomTypes.asMap().entries.map((e) {
                return Chip(
                    label: Text(e.value),
                    onDeleted: () =>
                        setState(() => _hotelRoomTypes.removeAt(e.key)));
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLibraryFields() {
    return _sectionCard(
      title: 'Library details',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _libTotalSeats,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Total seats',
                    prefixIcon: Icon(Icons.event_seat_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _libTimings,
                  decoration: const InputDecoration(
                    labelText: 'Timings (6 AM - 11 PM)',
                    prefixIcon: Icon(Icons.schedule_rounded),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Facility toggles
          Row(
            children: [
              Expanded(
                child: _toggleRow(Icons.wifi_rounded, 'WiFi', _libHasWifi,
                    (v) => setState(() => _libHasWifi = v)),
              ),
              Expanded(
                child: _toggleRow(Icons.ac_unit_rounded, 'AC', _libHasAC,
                    (v) => setState(() => _libHasAC = v)),
              ),
              Expanded(
                child: _toggleRow(Icons.lock_rounded, 'Locker', _libHasLocker,
                    (v) => setState(() => _libHasLocker = v)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Seat types
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _libSeatTypeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Add seat type (Open, Cabin...)',
                    prefixIcon: Icon(Icons.chair_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  final v = _libSeatTypeCtrl.text.trim();
                  if (v.isEmpty) return;
                  setState(() {
                    _libSeatTypes.add(v);
                    _libSeatTypeCtrl.clear();
                  });
                },
                child: const Text('Add'),
              ),
            ],
          ),
          if (_libSeatTypes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _libSeatTypes.asMap().entries.map((e) {
                return Chip(
                    label: Text(e.value),
                    onDeleted: () =>
                        setState(() => _libSeatTypes.removeAt(e.key)));
              }).toList(),
            ),
          ],
          const SizedBox(height: 14),
          // Shifts
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _libShiftNameCtrl,
                  decoration: const InputDecoration(labelText: 'Shift name'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _libShiftTimeCtrl,
                  decoration: const InputDecoration(labelText: 'Shift timing'),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  final name = _libShiftNameCtrl.text.trim();
                  final time = _libShiftTimeCtrl.text.trim();
                  if (name.isEmpty || time.isEmpty) return;
                  setState(() {
                    _libShifts.add({'name': name, 'timing': time});
                    _libShiftNameCtrl.clear();
                    _libShiftTimeCtrl.clear();
                  });
                },
                child: const Text('Add'),
              ),
            ],
          ),
          if (_libShifts.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...Iterable.generate(_libShifts.length, (i) {
              final s = _libShifts[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    const Icon(Icons.schedule_rounded,
                        size: 16, color: AppTheme.libraryColor),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text('${s['name']} — ${s['timing']}',
                            style:
                                const TextStyle(fontWeight: FontWeight.w600))),
                    GestureDetector(
                      onTap: () => setState(() => _libShifts.removeAt(i)),
                      child: const Icon(Icons.close_rounded,
                          size: 18, color: AppTheme.error),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildPGFields() {
    return _sectionCard(
      title: 'PG / Hostel details',
      child: Column(
        children: [
          DropdownButtonFormField<String>(
            initialValue: _pgGender,
            decoration: const InputDecoration(
              labelText: 'Gender preference',
              prefixIcon: Icon(Icons.wc_rounded),
            ),
            items: const [
              DropdownMenuItem(value: 'Boys', child: Text('Boys only')),
              DropdownMenuItem(value: 'Girls', child: Text('Girls only')),
              DropdownMenuItem(
                  value: 'Unisex', child: Text('Unisex / Co-living')),
            ],
            onChanged: (v) => setState(() => _pgGender = v ?? _pgGender),
          ),
          const SizedBox(height: 14),
          // Sharing options
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _pgSharingCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Sharing type (Single, Double...)',
                    prefixIcon: Icon(Icons.bed_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _pgSharingPriceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Price (Rs)',
                    prefixIcon: Icon(Icons.currency_rupee_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  final type = _pgSharingCtrl.text.trim();
                  final price = _pgSharingPriceCtrl.text.trim();
                  if (type.isEmpty || price.isEmpty) return;
                  setState(() {
                    _pgSharingOptions.add({'type': type, 'price': price});
                    _pgSharingCtrl.clear();
                    _pgSharingPriceCtrl.clear();
                  });
                },
                child: const Text('Add'),
              ),
            ],
          ),
          if (_pgSharingOptions.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...Iterable.generate(_pgSharingOptions.length, (i) {
              final o = _pgSharingOptions[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    const Icon(Icons.bed_rounded,
                        size: 16, color: AppTheme.pgColor),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text('${o['type']} — Rs ${o['price']}/mo',
                            style:
                                const TextStyle(fontWeight: FontWeight.w600))),
                    GestureDetector(
                        onTap: () =>
                            setState(() => _pgSharingOptions.removeAt(i)),
                        child: const Icon(Icons.close_rounded,
                            size: 18, color: AppTheme.error)),
                  ],
                ),
              );
            }),
          ],
          const SizedBox(height: 14),
          // Food toggle
          SwitchListTile(
            value: _pgFoodIncluded,
            onChanged: (v) => setState(() => _pgFoodIncluded = v),
            title: const Text('Food included',
                style: TextStyle(fontWeight: FontWeight.w700)),
            secondary: const Icon(Icons.restaurant_rounded),
            contentPadding: EdgeInsets.zero,
          ),
          if (_pgFoodIncluded)
            DropdownButtonFormField<String>(
              initialValue: _pgMealType,
              decoration: const InputDecoration(
                labelText: 'Meal type',
                prefixIcon: Icon(Icons.fastfood_rounded),
              ),
              items: const [
                DropdownMenuItem(value: 'Veg only', child: Text('Veg only')),
                DropdownMenuItem(
                    value: 'Veg + Non-Veg', child: Text('Veg + Non-Veg')),
                DropdownMenuItem(
                    value: 'Non-Veg only', child: Text('Non-Veg only')),
              ],
              onChanged: (v) => setState(() => _pgMealType = v ?? _pgMealType),
            ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _pgCurfew,
            decoration: const InputDecoration(
              labelText: 'Curfew time (e.g. 10:30 PM)',
              prefixIcon: Icon(Icons.nightlight_round),
            ),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: DateTime.now().add(const Duration(days: 1)),
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (d != null) setState(() => _pgMoveIn = d);
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.stroke),
              ),
              child: Row(
                children: [
                  const Icon(Icons.move_to_inbox_rounded,
                      color: AppTheme.textMuted),
                  const SizedBox(width: 12),
                  Text(
                    _pgMoveIn == null
                        ? 'Select earliest move-in date'
                        : 'Move-in: ${DateFormat('dd MMM yyyy').format(_pgMoveIn!)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toggleRow(
      IconData icon, String label, bool value, ValueChanged<bool> onChanged) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: value ? AppTheme.success.withOpacity(0.08) : AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: value ? AppTheme.success.withOpacity(0.3) : AppTheme.stroke,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 16, color: value ? AppTheme.success : AppTheme.textMuted),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: value ? AppTheme.success : AppTheme.textMuted,
                  )),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // PREVIEW
  // ═══════════════════════════════════════════════════════════

  Widget _buildPreviewCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('Listing preview',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const Spacer(),
            IconButton(
              onPressed: () => setState(() => _showPreview = false),
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppTheme.stroke),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withOpacity(0.06),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image placeholder
              Container(
                height: 160,
                decoration: BoxDecoration(
                  color: _accent.withOpacity(0.1),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(23)),
                ),
                child: _images.isNotEmpty
                    ? ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(23)),
                        child: Image.file(_images.first,
                            fit: BoxFit.cover, width: double.infinity),
                      )
                    : Center(
                        child: Icon(Icons.photo_rounded,
                            size: 48, color: _accent.withOpacity(0.4)),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _accent.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(_category.toUpperCase(),
                              style: TextStyle(
                                  color: _accent,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10)),
                        ),
                        const SizedBox(width: 8),
                        if (_state != null)
                          Text('${_city ?? ''}, ${_state ?? ''}',
                              style: const TextStyle(
                                  color: AppTheme.textMuted, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                        _title.text.trim().isEmpty
                            ? 'Your listing title'
                            : _title.text.trim(),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 18)),
                    const SizedBox(height: 6),
                    Text(
                      _desc.text.trim().isEmpty
                          ? 'Description will appear here...'
                          : _desc.text.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppTheme.textMuted, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.currency_rupee_rounded,
                            size: 16, color: _accent),
                        Text(
                          _price.text.trim().isEmpty ? '0' : _price.text.trim(),
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: _accent),
                        ),
                        Text(_priceUnit(),
                            style: const TextStyle(
                                color: AppTheme.textMuted, fontSize: 13)),
                        const Spacer(),
                        if (_tags.isNotEmpty) ...[
                          Icon(Icons.auto_awesome_rounded,
                              size: 14, color: _accent),
                          const SizedBox(width: 4),
                          Text('${_tags.length} highlights',
                              style: TextStyle(
                                  color: _accent,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12)),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _priceUnit() {
    switch (_category) {
      case 'doctor':
        return '/visit';
      case 'library':
        return '/mo';
      case 'coaching':
        return '/course';
      case 'pg':
        return '/mo';
      default:
        return '/night';
    }
  }

  // ═══════════════════════════════════════════════════════════
  // HELPER WIDGETS
  // ═══════════════════════════════════════════════════════════

  Widget _heroCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.heroGradient,
        borderRadius: BorderRadius.circular(28),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Create a premium listing',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800)),
          SizedBox(height: 8),
          Text(
            'Post hotel, coaching, doctor, library or PG with real map location, deep details and polished listing quality.',
            style: TextStyle(color: Colors.white70, height: 1.4),
          ),
          SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeroChip('Map backed'),
              _HeroChip('Admin reviewed'),
              _HeroChip('Premium UI'),
              _HeroChip('Category fields'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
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

  Widget _categoryTile(String value, IconData icon, String label) {
    final selected = _category == value;
    return GestureDetector(
      onTap: () => setState(() => _category = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 104,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: selected ? AppTheme.heroGradient : null,
          color: selected ? null : AppTheme.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
              color: selected ? Colors.transparent : AppTheme.stroke),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? Colors.white : _accent, size: 28),
            const SizedBox(height: 8),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? Colors.white : AppTheme.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                )),
          ],
        ),
      ),
    );
  }

  String _titleLabel() {
    switch (_category) {
      case 'doctor':
        return 'Doctor / clinic name';
      case 'library':
        return 'Library name';
      case 'coaching':
        return 'Coaching institute name';
      case 'pg':
        return 'PG / hostel name';
      default:
        return 'Hotel / property name';
    }
  }

  String _descriptionLabel() {
    switch (_category) {
      case 'doctor':
        return 'Expertise, experience, slot style, patient trust';
      case 'library':
        return 'Environment, seating, materials, timings';
      case 'coaching':
        return 'Batches, faculty, test series, outcomes';
      case 'pg':
        return 'Room quality, food, safety, move-in support';
      default:
        return 'Amenities, room types, nearby benefits';
    }
  }

  String _priceLabel() {
    switch (_category) {
      case 'doctor':
        return 'Consultation fee';
      case 'library':
        return 'Membership / seat fee';
      case 'coaching':
        return 'Course starting fee';
      case 'pg':
        return 'Monthly rent';
      default:
        return 'Starting price';
    }
  }

  String _submitLabel() {
    switch (_category) {
      case 'doctor':
        return 'Submit Doctor Listing';
      case 'library':
        return 'Submit Library Listing';
      case 'coaching':
        return 'Submit Coaching Listing';
      case 'pg':
        return 'Submit PG Listing';
      default:
        return 'Submit Hotel Listing';
    }
  }
}

class _HeroChip extends StatelessWidget {
  final String label;
  const _HeroChip(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w700)),
    );
  }
}
