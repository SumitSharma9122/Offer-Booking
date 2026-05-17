import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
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

  String _category = 'hotel';
  String? _state;
  String? _city;
  LatLng? _location;
  final List<File> _images = [];
  bool _submitting = false;

  // Dynamic extra fields
  final List<String> _testSeries = [];
  final List<String> _batchTimings = [];
  final _testSeriesCtrl = TextEditingController();
  final _batchCtrl = TextEditingController();

  Color _catColor() {
    switch (_category) {
      case 'hotel': return AppTheme.hotelColor;
      case 'coaching': return AppTheme.coachingColor;
      case 'library': return AppTheme.libraryColor;
      case 'pg': return AppTheme.pgColor;
      default: return AppTheme.primary;
    }
  }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final files = await picker.pickMultiImage(imageQuality: 70);
    if (files.isNotEmpty) {
      setState(() {
        _images.addAll(files.map((x) => File(x.path)));
      });
    }
  }

  Future<void> _pickLocation() async {
    final result = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          initial: _location ?? (_city != null ? IndiaLocationData.coordOf(_city!) : null),
        ),
      ),
    );
    if (result != null) setState(() => _location = result);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_state == null || _city == null) {
      _snack('Select state and city', Colors.orange);
      return;
    }
    if (_location == null) {
      _snack('Pick location on map', Colors.orange);
      return;
    }
    if (_images.isEmpty) {
      _snack('Add at least 1 image', Colors.orange);
      return;
    }

    setState(() => _submitting = true);
    final repo = context.read<ServiceRepository>();
    final auth = context.read<AuthRepository>();

    // Upload images
    final imageUrls = <String>[];
    for (final img in _images) {
      final url = await repo.uploadPhoto(img.path);
      if (url != null) imageUrls.add(url);
    }

    // Build extras
    final extras = <String, dynamic>{};
    if (_category == 'coaching') {
      extras['test_series'] = _testSeries;
      extras['batch_timings'] = _batchTimings;
    }

    final ok = await repo.createService({
      'title': _title.text.trim(),
      'description': _desc.text.trim(),
      'category': _category,
      'price': double.tryParse(_price.text) ?? 0,
      'state': _state,
      'city': _city,
      'address': _address.text.trim(),
      'latitude': _location!.latitude,
      'longitude': _location!.longitude,
      'images': imageUrls,
      'vendor_id': auth.user?.id,
      'vendor_name': auth.user?.name,
      'vendor_phone': auth.user?.phone,
      'extra_fields': extras,
    });

    setState(() => _submitting = false);
    if (!mounted) return;
    if (ok) {
      _snack('Service submitted! Awaiting admin approval.', Colors.green);
      _resetForm();
    } else {
      _snack('Failed to submit. Try again.', Colors.red);
    }
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _title.clear(); _desc.clear(); _price.clear(); _address.clear();
    setState(() {
      _images.clear();
      _location = null;
      _state = null; _city = null;
      _testSeries.clear(); _batchTimings.clear();
    });
  }

  void _snack(String msg, Color c) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(msg), backgroundColor: c),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Post Your Service')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Category selector
            const Text('Select Category',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            SizedBox(
              height: 90,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _catTile('hotel', 'Hotel', Icons.hotel, AppTheme.hotelColor),
                  _catTile('coaching', 'Coaching', Icons.school, AppTheme.coachingColor),
                  _catTile('library', 'Library', Icons.local_library, AppTheme.libraryColor),
                  _catTile('pg', 'PG/Hostel', Icons.apartment, AppTheme.pgColor),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Images
            const Text('Images', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            SizedBox(
              height: 120,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  GestureDetector(
                    onTap: _pickImages,
                    child: Container(
                      width: 120, height: 120,
                      decoration: BoxDecoration(
                        color: _catColor().withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _catColor(), style: BorderStyle.solid, width: 2),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo, size: 40, color: _catColor()),
                          const SizedBox(height: 8),
                          Text('Add Photos', style: TextStyle(color: _catColor())),
                        ],
                      ),
                    ),
                  ),
                  ..._images.asMap().entries.map((e) => Container(
                    width: 120, height: 120,
                    margin: const EdgeInsets.only(left: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      image: DecorationImage(image: FileImage(e.value), fit: BoxFit.cover),
                    ),
                    child: Align(
                      alignment: Alignment.topRight,
                      child: GestureDetector(
                        onTap: () => setState(() => _images.removeAt(e.key)),
                        child: Container(
                          margin: const EdgeInsets.all(4),
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.red, shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close, color: Colors.white, size: 16),
                        ),
                      ),
                    ),
                  )),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Title
            TextFormField(
              controller: _title,
              validator: (v) => Validators.required(v, 'Title'),
              decoration: const InputDecoration(
                labelText: 'Service Title',
                prefixIcon: Icon(Icons.title),
              ),
            ),
            const SizedBox(height: 16),

            // Description
            TextFormField(
              controller: _desc,
              maxLines: 4,
              validator: (v) => Validators.required(v, 'Description'),
              decoration: const InputDecoration(
                labelText: 'Description',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),

            // Price
            TextFormField(
              controller: _price,
              keyboardType: TextInputType.number,
              validator: (v) => Validators.required(v, 'Price'),
              decoration: const InputDecoration(
                labelText: 'Price (₹)',
                prefixIcon: Icon(Icons.currency_rupee),
              ),
            ),
            const SizedBox(height: 16),

            // State
            DropdownButtonFormField<String>(
              value: _state,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'State',
                prefixIcon: Icon(Icons.map),
              ),
              items: IndiaLocationData.allStates.map((s) =>
                  DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) => setState(() { _state = v; _city = null; }),
              validator: (v) => v == null ? 'Select state' : null,
            ),
            const SizedBox(height: 16),

            // City
            if (_state != null)
              DropdownButtonFormField<String>(
                value: _city,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'City',
                  prefixIcon: Icon(Icons.location_city),
                ),
                items: IndiaLocationData.citiesOf(_state!).map((c) =>
                    DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _city = v),
                validator: (v) => v == null ? 'Select city' : null,
              ),
            const SizedBox(height: 16),

            // Address
            TextFormField(
              controller: _address,
              validator: (v) => Validators.required(v, 'Address'),
              decoration: const InputDecoration(
                labelText: 'Full Address',
                prefixIcon: Icon(Icons.home),
              ),
            ),
            const SizedBox(height: 16),

            // Location Picker
            InkWell(
              onTap: _pickLocation,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(children: [
                  Icon(Icons.location_on, color: _catColor()),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _location == null
                          ? 'Pick location on map'
                          : '📍 ${_location!.latitude.toStringAsFixed(4)}, ${_location!.longitude.toStringAsFixed(4)}',
                      style: TextStyle(
                        color: _location == null ? Colors.grey.shade600 : Colors.black87,
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 14),
                ]),
              ),
            ),
            const SizedBox(height: 24),

            // Dynamic Coaching Fields
            if (_category == 'coaching') ...[
              const Divider(),
              const SizedBox(height: 12),
              const Text('Coaching Details',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              _chipInput(
                'Test Series',
                _testSeriesCtrl,
                _testSeries,
                (v) => setState(() => _testSeries.add(v)),
                (i) => setState(() => _testSeries.removeAt(i)),
              ),
              const SizedBox(height: 16),
              _chipInput(
                'Batch Timings',
                _batchCtrl,
                _batchTimings,
                (v) => setState(() => _batchTimings.add(v)),
                (i) => setState(() => _batchTimings.removeAt(i)),
              ),
              const SizedBox(height: 24),
            ],

            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(backgroundColor: _catColor()),
                child: _submitting
                    ? const SizedBox(
                        width: 24, height: 24,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('SUBMIT SERVICE',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _catTile(String v, String label, IconData icon, Color c) {
    final sel = _category == v;
    return GestureDetector(
      onTap: () => setState(() => _category = v),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 100,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: sel ? c : c.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c, width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: sel ? Colors.white : c, size: 32),
            const SizedBox(height: 6),
            Text(label,
                style: TextStyle(
                    color: sel ? Colors.white : c,
                    fontWeight: FontWeight.w600,
                    fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _chipInput(String label, TextEditingController ctrl, List<String> items,
      Function(String) onAdd, Function(int) onRemove) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: TextField(
              controller: ctrl,
              decoration: InputDecoration(hintText: 'Add $label'),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: () {
              if (ctrl.text.isNotEmpty) {
                onAdd(ctrl.text);
                ctrl.clear();
              }
            },
            icon: const Icon(Icons.add),
          ),
        ]),
        if (items.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: items.asMap().entries.map((e) => Chip(
              label: Text(e.value),
              onDeleted: () => onRemove(e.key),
            )).toList(),
          ),
        ],
      ],
    );
  }
}
