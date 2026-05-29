import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/service_model.dart';
import '../../../data/repositories/favorites_repository.dart';
import '../booking/booking_screen.dart';

class ServiceDetailScreen extends StatefulWidget {
  final ServiceModel service;

  const ServiceDetailScreen({super.key, required this.service});

  @override
  State<ServiceDetailScreen> createState() => _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends State<ServiceDetailScreen>
    with TickerProviderStateMixin {
  int _currentImage = 0;
  final PageController _pageController = PageController();
  late AnimationController _fadeCtrl;
  late AnimationController _slideCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;
  bool _descExpanded = false;
  bool _rulesExpanded = false;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOut));
    _fadeCtrl.forward();
    _slideCtrl.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _fadeCtrl.dispose();
    _slideCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          _buildHeroAppBar(service),
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 140),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSummaryStrip(service),
                      const SizedBox(height: 20),
                      _buildLocationCard(service),
                      const SizedBox(height: 20),
                      _buildAboutSection(service),
                      const SizedBox(height: 20),
                      ..._buildCategorySpecificSections(service),
                      const SizedBox(height: 20),
                      _buildQuickFacts(service),
                      const SizedBox(height: 20),
                      _buildExtraDetails(service),
                      const SizedBox(height: 20),
                      _buildMapSection(service),
                      const SizedBox(height: 20),
                      _buildVendorCard(service),
                      const SizedBox(height: 20),
                      _buildActionButtons(service),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomSheet: _buildBottomBar(service),
    );
  }

  // ─── HERO APP BAR ──────────────────────────────────────────
  SliverAppBar _buildHeroAppBar(ServiceModel service) {
    final imageCount = service.images.isEmpty ? 1 : service.images.length;
    return SliverAppBar(
      expandedHeight: 380,
      pinned: true,
      backgroundColor: Colors.white,
      leading: _circleButton(
        icon: Icons.arrow_back_rounded,
        onTap: () => Navigator.pop(context),
      ),
      actions: [
        Consumer<FavoritesRepository>(
          builder: (context, favRepo, _) {
            final isFav = favRepo.isFavorite(service.id);
            return _circleButton(
              icon: isFav
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: isFav ? AppTheme.error : AppTheme.textPrimary,
              onTap: () {
                favRepo.toggleFavorite(service.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(isFav
                        ? 'Removed from favorites'
                        : 'Added to favorites!'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            );
          },
        ),
        _circleButton(
            icon: Icons.share_rounded,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Share link copied!')),
              );
            }),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            Hero(
              tag: 'service_${service.id}',
              child: PageView.builder(
                controller: _pageController,
                itemCount: imageCount,
                onPageChanged: (i) => setState(() => _currentImage = i),
                itemBuilder: (_, index) => CachedNetworkImage(
                  imageUrl: service.images.isNotEmpty
                      ? service.images[index]
                      : 'https://picsum.photos/seed/${service.id}/900/700',
                  fit: BoxFit.cover,
                  width: double.infinity,
                  placeholder: (_, __) => Shimmer.fromColors(
                    baseColor: Colors.grey.shade300,
                    highlightColor: Colors.grey.shade100,
                    child: Container(color: Colors.white),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: AppTheme.surface,
                    child: const Center(
                      child: Icon(Icons.image_outlined,
                          size: 60, color: AppTheme.textMuted),
                    ),
                  ),
                ),
              ),
            ),
            // Gradient overlay
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.15),
                    Colors.transparent,
                    Colors.black.withOpacity(0.6),
                  ],
                  stops: const [0, 0.4, 1],
                ),
              ),
            ),
            // Bottom info
            Positioned(
              left: 18,
              right: 18,
              bottom: 22,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _heroBadge(
                        service.category.toUpperCase(),
                        _categoryColor(service.category),
                      ),
                      _heroBadge(_heroTagline(service), null),
                      if (service.isApproved)
                        _heroBadge('✓ VERIFIED', AppTheme.success),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    service.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          color: Colors.amber, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        service.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '(${service.reviewCount} reviews)',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const Spacer(),
                      // Page indicator dots
                      Row(
                        children: List.generate(
                          imageCount,
                          (i) => AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: _currentImage == i ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: _currentImage == i
                                  ? Colors.white
                                  : Colors.white54,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Image counter badge
            Positioned(
              right: 18,
              bottom: 90,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.photo_library_rounded,
                        color: Colors.white, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      '${_currentImage + 1}/$imageCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── SUMMARY STRIP ──────────────────────────────────────────
  Widget _buildSummaryStrip(ServiceModel service) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.white, AppTheme.surface],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppTheme.stroke),
      ),
      child: Row(
        children: [
          Expanded(
            child: _summaryMetric(
              icon: Icons.payments_rounded,
              label: _priceLabel(service),
              value: 'Rs ${service.price.toStringAsFixed(0)}',
              color: _categoryColor(service.category),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _summaryMetric(
              icon: Icons.star_rounded,
              label: '${service.reviewCount} reviews',
              value: service.rating.toStringAsFixed(1),
              color: Colors.amber.shade700,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _summaryMetric(
              icon: service.isApproved
                  ? Icons.verified_rounded
                  : Icons.schedule_rounded,
              label: service.isApproved ? 'Active Now' : 'Under Review',
              value: service.isApproved ? 'LIVE' : 'PENDING',
              color: service.isApproved ? AppTheme.success : AppTheme.pgColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryMetric({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }

  // ─── LOCATION CARD ──────────────────────────────────────────
  Widget _buildLocationCard(ServiceModel service) {
    return _sectionCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child:
                const Icon(Icons.location_on_rounded, color: AppTheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${service.address}, ${service.city}, ${service.state}',
                  style: const TextStyle(
                      height: 1.45, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  _locationSubtitle(service),
                  style:
                      const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              final url =
                  'https://www.google.com/maps/dir/?api=1&destination=${service.latitude},${service.longitude}';
              launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
            },
            icon: const Icon(Icons.directions_rounded, color: AppTheme.accent),
          ),
        ],
      ),
    );
  }

  // ─── ABOUT SECTION ──────────────────────────────────────────
  Widget _buildAboutSection(ServiceModel service) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(_aboutTitle(service)),
        const SizedBox(height: 10),
        _sectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 300),
                crossFadeState: _descExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                firstChild: Text(
                  service.description,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    height: 1.6,
                    fontSize: 14,
                  ),
                ),
                secondChild: Text(
                  service.description,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    height: 1.6,
                    fontSize: 14,
                  ),
                ),
              ),
              if (service.description.length > 200) ...[
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => setState(() => _descExpanded = !_descExpanded),
                  child: Text(
                    _descExpanded ? 'Show less' : 'Read more',
                    style: const TextStyle(
                      color: AppTheme.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ─── CATEGORY SPECIFIC SECTIONS ──────────────────────────────
  List<Widget> _buildCategorySpecificSections(ServiceModel service) {
    switch (service.category) {
      case 'doctor':
        return _buildDoctorSections(service);
      case 'coaching':
        return _buildCoachingSections(service);
      case 'library':
        return _buildLibrarySections(service);
      case 'hotel':
        return _buildHotelSections(service);
      case 'pg':
        return _buildPGSections(service);
      default:
        return [_buildGenericHighlights(service)];
    }
  }

  // ─── DOCTOR SECTIONS ──────────────────────────────────────────
  List<Widget> _buildDoctorSections(ServiceModel service) {
    final extra = service.extraFields;
    final speciality = extra['speciality']?.toString() ??
        extra['specialty']?.toString() ??
        'General Physician';
    final experience = extra['experience_years']?.toString() ??
        extra['experience']?.toString() ??
        '';
    final qualification =
        extra['qualification']?.toString() ?? extra['degree']?.toString() ?? '';
    final consultType = extra['consultation_type']?.toString() ??
        extra['consult_type']?.toString() ??
        '';
    final timings = extra['timings']?.toString() ??
        extra['working_hours']?.toString() ??
        '';
    final languages = extra['languages'] is List
        ? (extra['languages'] as List).map((e) => e.toString()).toList()
        : <String>[];
    final followUpFee = extra['follow_up_fee']?.toString();
    final emergencyFee = extra['emergency_fee']?.toString();
    final clinicName =
        extra['clinic_name']?.toString() ?? extra['hospital']?.toString();
    final regNo =
        extra['registration_no']?.toString() ?? extra['reg_no']?.toString();

    // Parse slots from extraFields if available
    final morningSlots = extra['morning_slots'] is List
        ? (extra['morning_slots'] as List).map((e) => e.toString()).toList()
        : <String>[];
    final afternoonSlots = extra['afternoon_slots'] is List
        ? (extra['afternoon_slots'] as List).map((e) => e.toString()).toList()
        : <String>[];
    final eveningSlots = extra['evening_slots'] is List
        ? (extra['evening_slots'] as List).map((e) => e.toString()).toList()
        : <String>[];
    final allSlots = extra['slots'] is List
        ? (extra['slots'] as List).map((e) => e.toString()).toList()
        : <String>[];

    return [
      // Doctor Profile Card
      _sectionTitle('Doctor profile'),
      const SizedBox(height: 10),
      _sectionCard(
        child: Row(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF2B7A78).withOpacity(0.15),
                    const Color(0xFF2B7A78).withOpacity(0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: service.images.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: CachedNetworkImage(
                        imageUrl: service.images.first,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => const Center(
                          child: Icon(Icons.person, color: Color(0xFF2B7A78)),
                        ),
                        errorWidget: (_, __, ___) => const Center(
                          child: Icon(Icons.person,
                              color: Color(0xFF2B7A78), size: 36),
                        ),
                      ),
                    )
                  : const Center(
                      child: Icon(Icons.person_rounded,
                          color: Color(0xFF2B7A78), size: 36),
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.vendorName.isNotEmpty
                        ? service.vendorName
                        : service.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (speciality.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      speciality,
                      style: const TextStyle(
                        color: Color(0xFF2B7A78),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  if (qualification.isNotEmpty || experience.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (qualification.isNotEmpty) qualification,
                        if (experience.isNotEmpty) '$experience yrs exp'
                      ].join(' • '),
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                  if (clinicName != null) ...[
                    const SizedBox(height: 4),
                    Text(clinicName,
                        style: const TextStyle(
                            color: AppTheme.textMuted, fontSize: 12)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),

      // Qualification & Trust Badges
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (qualification.isNotEmpty)
            _trustBadge(Icons.school_rounded, qualification),
          if (experience.isNotEmpty)
            _trustBadge(Icons.work_history_rounded, '$experience yrs'),
          if (regNo != null) _trustBadge(Icons.badge_rounded, 'Reg: $regNo'),
          if (service.isApproved)
            _trustBadge(Icons.verified_rounded, 'Verified'),
          _trustBadge(
              Icons.star_rounded, '${service.rating.toStringAsFixed(1)} rated'),
        ],
      ),
      const SizedBox(height: 20),

      // Consultation Types (only if data exists)
      if (consultType.isNotEmpty) ...[
        _sectionTitle('Consultation types'),
        const SizedBox(height: 10),
        _sectionCard(
          child: Column(
            children: [
              _consultTypeRow(
                Icons.local_hospital_rounded,
                'In-clinic visit',
                'Visit at ${clinicName ?? service.address}',
                consultType.toLowerCase().contains('clinic') ||
                    consultType.toLowerCase().contains('in-person'),
              ),
              const Divider(height: 20),
              _consultTypeRow(
                Icons.videocam_rounded,
                'Video consultation',
                'Consult from home via video call',
                consultType.toLowerCase().contains('video') ||
                    consultType.toLowerCase().contains('online'),
              ),
              const Divider(height: 20),
              _consultTypeRow(
                Icons.home_rounded,
                'Home visit',
                'Doctor visits your home',
                consultType.toLowerCase().contains('home'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],

      // Available Slots (dynamic from extraFields)
      if (timings.isNotEmpty ||
          morningSlots.isNotEmpty ||
          allSlots.isNotEmpty) ...[
        _sectionTitle('Available time slots'),
        const SizedBox(height: 10),
        _sectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (timings.isNotEmpty)
                Row(
                  children: [
                    const Icon(Icons.access_time_rounded,
                        color: Color(0xFF2B7A78), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(timings,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700))),
                  ],
                ),
              if (morningSlots.isNotEmpty) ...[
                const SizedBox(height: 14),
                _slotSection('Morning', morningSlots),
              ],
              if (afternoonSlots.isNotEmpty) ...[
                const SizedBox(height: 12),
                _slotSection('Afternoon', afternoonSlots),
              ],
              if (eveningSlots.isNotEmpty) ...[
                const SizedBox(height: 12),
                _slotSection('Evening', eveningSlots),
              ],
              if (allSlots.isNotEmpty && morningSlots.isEmpty) ...[
                const SizedBox(height: 14),
                _slotSection('Available', allSlots),
              ],
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF2B7A78).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline_rounded,
                        color: Color(0xFF2B7A78), size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Book a slot to confirm your appointment time',
                        style: TextStyle(
                            color: Color(0xFF2B7A78),
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],

      // Fee Breakdown
      _sectionTitle('Fee details'),
      const SizedBox(height: 10),
      _sectionCard(
        child: Column(
          children: [
            _feeRow('Consultation fee',
                'Rs ${service.price.toStringAsFixed(0)}', false),
            if (followUpFee != null) ...[
              const SizedBox(height: 10),
              _feeRow('Follow-up', 'Rs $followUpFee', false),
            ],
            if (emergencyFee != null) ...[
              const SizedBox(height: 10),
              _feeRow('Emergency / Priority', 'Rs $emergencyFee', false),
            ],
            const Divider(height: 24),
            _feeRow('Starting from', 'Rs ${service.price.toStringAsFixed(0)}',
                true),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // Languages (only if data exists)
      if (languages.isNotEmpty) ...[
        _sectionTitle('Languages spoken'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: languages.map((lang) => _chipTag(lang)).toList(),
        ),
        const SizedBox(height: 20),
      ],

      // Why this doctor
      _sectionTitle('Why choose this doctor'),
      const SizedBox(height: 10),
      _sectionCard(
        child: Column(
          children: [
            if (service.isApproved)
              _whyRow(Icons.verified_user_rounded, 'Verified profile',
                  'Credentials and qualifications verified by our team'),
            if (service.isApproved) const SizedBox(height: 12),
            _whyRow(Icons.schedule_rounded, 'Slot booking',
                'Book exact appointment slots with instant confirmation'),
            const SizedBox(height: 12),
            _whyRow(Icons.thumb_up_alt_rounded, 'Patient satisfaction',
                '${service.rating.toStringAsFixed(1)} rating from ${service.reviewCount} patients'),
            const SizedBox(height: 12),
            _whyRow(Icons.location_on_rounded, 'Accessible location',
                '${service.address}, ${service.city}'),
          ],
        ),
      ),
    ];
  }

  // ─── COACHING SECTIONS (PW SKILLS STYLE) ────────────────────
  List<Widget> _buildCoachingSections(ServiceModel service) {
    final extra = service.extraFields;
    final batchStyle = extra['batch_style']?.toString() ?? 'Offline + Online';
    final subjects = extra['subjects'] is List
        ? (extra['subjects'] as List).map((e) => e.toString()).toList()
        : ['Physics', 'Chemistry', 'Mathematics'];
    final timings = extra['timings']?.toString() ?? '7:00 AM - 8:00 PM';
    final targetExams = extra['target_exams'] is List
        ? (extra['target_exams'] as List).map((e) => e.toString()).toList()
        : ['JEE', 'NEET', 'Board'];

    return [
      // Institute Banner
      _sectionTitle('Institute overview'),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0F6B5B), Color(0xFF0A9B84)],
          ),
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(Icons.school_rounded,
                      color: Colors.white, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${service.city} • $batchStyle',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _coachingStatBadge('${service.rating}', 'Rating'),
                const SizedBox(width: 10),
                _coachingStatBadge('${service.reviewCount}', 'Students'),
                const SizedBox(width: 10),
                _coachingStatBadge(
                    'Rs ${service.price.toStringAsFixed(0)}', 'Starting'),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // Target Exams
      _sectionTitle('Target exams & programs'),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: targetExams.map((exam) => _examBadge(exam)).toList(),
      ),
      const SizedBox(height: 20),

      // Courses / Batches from extraFields
      _sectionTitle('Available batches'),
      const SizedBox(height: 10),
      if (extra['batches'] is List)
        ...((extra['batches'] as List).map((b) {
          final batch =
              b is Map ? Map<String, dynamic>.from(b) : <String, dynamic>{};
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _batchCard(
              batch['name']?.toString() ?? 'Batch',
              batch['description']?.toString() ??
                  batch['desc']?.toString() ??
                  '',
              'Rs ${batch['fee']?.toString() ?? service.price.toStringAsFixed(0)}',
              batch['duration']?.toString() ?? '',
              batch['available'] != false,
            ),
          );
        }).toList())
      else ...[
        _batchCard(
          extra['batch_name']?.toString() ?? service.title,
          extra['batch_desc']?.toString() ??
              '${subjects.join(', ')} • $batchStyle',
          'Rs ${service.price.toStringAsFixed(0)}',
          extra['duration']?.toString() ?? '',
          true,
        ),
      ],
      const SizedBox(height: 20),

      // Subjects Offered
      _sectionTitle('Subjects offered'),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: subjects.map((sub) => _chipTag(sub)).toList(),
      ),
      const SizedBox(height: 20),

      // Schedule
      _sectionTitle('Batch schedule'),
      const SizedBox(height: 10),
      _sectionCard(
        child: Column(
          children: [
            if (timings.isNotEmpty)
              _scheduleRow(Icons.access_time_rounded, 'Timings', timings),
            if (timings.isNotEmpty) const SizedBox(height: 12),
            _scheduleRow(
                Icons.calendar_today_rounded,
                'Days',
                extra['days']?.toString() ??
                    extra['working_days']?.toString() ??
                    'Mon - Sat'),
            const SizedBox(height: 12),
            _scheduleRow(Icons.laptop_mac_rounded, 'Mode', batchStyle),
            if (extra['test_series'] != null) ...[
              const SizedBox(height: 12),
              _scheduleRow(Icons.quiz_rounded, 'Test series',
                  extra['test_series'].toString()),
            ],
          ],
        ),
      ),
      const SizedBox(height: 20),

      // Why join
      _sectionTitle('Why join this institute'),
      const SizedBox(height: 10),
      _sectionCard(
        child: Column(
          children: [
            _whyRow(Icons.emoji_events_rounded, 'Proven results',
                'Consistent track record of selections in top exams'),
            const SizedBox(height: 12),
            _whyRow(Icons.people_alt_rounded, 'Expert faculty',
                'Experienced mentors with years of teaching excellence'),
            const SizedBox(height: 12),
            _whyRow(Icons.menu_book_rounded, 'Study material',
                'Comprehensive notes, DPP sheets, and test series included'),
            const SizedBox(height: 12),
            _whyRow(Icons.support_agent_rounded, 'Doubt support',
                'Dedicated doubt clearing sessions and personal mentoring'),
            const SizedBox(height: 12),
            _whyRow(Icons.assessment_rounded, 'Performance tracking',
                'Regular tests with detailed analysis and ranking'),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // Admission Process
      _sectionTitle('Admission process'),
      const SizedBox(height: 10),
      _admissionStep(1, 'Fill enquiry form',
          'Submit your basic details and preferred batch', true),
      _admissionStep(2, 'Counseling session',
          'Get guidance on the right batch and schedule', true),
      _admissionStep(
          3, 'Fee payment', 'Pay admission fee online or at the center', true),
      _admissionStep(4, 'Start learning',
          'Get batch schedule, login credentials and materials', false),
    ];
  }

  // ─── LIBRARY SECTIONS ──────────────────────────────────────────
  List<Widget> _buildLibrarySections(ServiceModel service) {
    final extra = service.extraFields;
    final timings = extra['timings']?.toString() ?? '6:00 AM - 11:00 PM';
    final seatCapacity = extra['seat_capacity']?.toString() ?? '100';
    final amenitiesList = extra['amenities'] is List
        ? (extra['amenities'] as List).map((e) => e.toString()).toList()
        : ['WiFi', 'AC', 'Locker', 'Cafeteria', 'Printer'];

    return [
      // Seat Types
      _sectionTitle('Seat types available'),
      const SizedBox(height: 10),
      if (extra['seat_types'] is List)
        ...((extra['seat_types'] as List).map((st) {
          final s =
              st is Map ? Map<String, dynamic>.from(st) : <String, dynamic>{};
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _seatTypeCard(
              Icons.chair_rounded,
              s['name']?.toString() ?? s['type']?.toString() ?? 'Regular',
              s['description']?.toString() ?? s['desc']?.toString() ?? '',
              'Rs ${s['price']?.toString() ?? service.price.toStringAsFixed(0)}/mo',
            ),
          );
        }).toList())
      else ...[
        Row(
          children: [
            Expanded(
                child: _seatTypeCard(
                    Icons.chair_rounded,
                    'Regular',
                    'Open hall seating',
                    'Rs ${service.price.toStringAsFixed(0)}/mo')),
            const SizedBox(width: 10),
            Expanded(
                child: _seatTypeCard(
                    Icons.ac_unit_rounded,
                    'AC Cabin',
                    'Private AC cabin',
                    'Rs ${(service.price * 1.5).toStringAsFixed(0)}/mo')),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
                child: _seatTypeCard(
                    Icons.desktop_mac_rounded,
                    'Premium',
                    'Desk + Power + Locker',
                    'Rs ${(service.price * 1.3).toStringAsFixed(0)}/mo')),
            const SizedBox(width: 10),
            Expanded(
                child: _seatTypeCard(
                    Icons.meeting_room_rounded,
                    'Discussion',
                    'Group study room',
                    'Rs ${(service.price * 0.8).toStringAsFixed(0)}/mo')),
          ],
        ),
      ],
      const SizedBox(height: 20),

      // Shift Timings
      _sectionTitle('Shift timings'),
      const SizedBox(height: 10),
      if (extra['shifts'] is List)
        ...((extra['shifts'] as List).map((sh) {
          final s =
              sh is Map ? Map<String, dynamic>.from(sh) : <String, dynamic>{};
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _shiftCard(
              Icons.schedule_rounded,
              s['name']?.toString() ?? 'Shift',
              s['timing']?.toString() ?? s['time']?.toString() ?? '',
              AppTheme.libraryColor,
            ),
          );
        }).toList())
      else ...[
        _shiftCard(Icons.wb_sunny_rounded, 'Morning shift', '6:00 AM - 2:00 PM',
            Colors.orange.shade700),
        const SizedBox(height: 8),
        _shiftCard(Icons.wb_twilight_rounded, 'Evening shift',
            '2:00 PM - 10:00 PM', AppTheme.accent),
        const SizedBox(height: 8),
        _shiftCard(
            Icons.schedule_rounded, 'Full day', timings, AppTheme.libraryColor),
        const SizedBox(height: 8),
        _shiftCard(Icons.nightlight_round, 'Night owl', '8:00 PM - 6:00 AM',
            AppTheme.primary),
      ],
      const SizedBox(height: 20),

      // Amenities
      _sectionTitle('Amenities & facilities'),
      const SizedBox(height: 10),
      _sectionCard(
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _amenityItem(Icons.wifi_rounded, 'Free WiFi'),
            _amenityItem(Icons.ac_unit_rounded, 'Air Conditioned'),
            _amenityItem(Icons.lock_rounded, 'Personal Locker'),
            _amenityItem(Icons.local_cafe_rounded, 'Cafeteria'),
            _amenityItem(Icons.print_rounded, 'Printer'),
            _amenityItem(Icons.power_rounded, 'Power Backup'),
            _amenityItem(Icons.water_drop_rounded, 'RO Water'),
            _amenityItem(Icons.local_parking_rounded, 'Parking'),
            ...amenitiesList
                .where((a) => !['WiFi', 'AC', 'Locker', 'Cafeteria', 'Printer']
                    .contains(a))
                .map((a) => _amenityItem(Icons.check_circle_outline, a)),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // Capacity
      _sectionTitle('Library capacity'),
      const SizedBox(height: 10),
      _sectionCard(
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppTheme.libraryColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Center(
                child: Text(
                  seatCapacity,
                  style: const TextStyle(
                    color: AppTheme.libraryColor,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total seats',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                  SizedBox(height: 4),
                  Text(
                    'Multiple seat types with individual desk and charging points',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // Rules
      _sectionTitle('Rules & regulations'),
      const SizedBox(height: 10),
      _sectionCard(
        child: Column(
          children: [
            GestureDetector(
              onTap: () => setState(() => _rulesExpanded = !_rulesExpanded),
              child: Row(
                children: [
                  const Icon(Icons.rule_rounded, color: AppTheme.libraryColor),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('Tap to view library rules',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  AnimatedRotation(
                    turns: _rulesExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(Icons.keyboard_arrow_down_rounded),
                  ),
                ],
              ),
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 300),
              crossFadeState: _rulesExpanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: const SizedBox.shrink(),
              secondChild: Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: extra['rules'] is List
                      ? (extra['rules'] as List)
                          .map((r) => _RuleItem(r.toString()))
                          .toList()
                      : const [
                          _RuleItem('Maintain silence in the study area'),
                          _RuleItem('No food or drinks near the desks'),
                          _RuleItem('Carry your ID card at all times'),
                          _RuleItem('Personal belongings in locker only'),
                          _RuleItem('No mobile phone usage in quiet zones'),
                          _RuleItem('Follow the shift timings strictly'),
                        ],
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // Why choose
      _sectionTitle('Why choose this library'),
      const SizedBox(height: 10),
      _sectionCard(
        child: Column(
          children: [
            _whyRow(Icons.event_seat_rounded, 'Seat booking',
                'Reserve your preferred seat type and shift online'),
            const SizedBox(height: 12),
            _whyRow(Icons.ac_unit_rounded, 'Climate controlled',
                'Fully air conditioned with comfortable seating'),
            const SizedBox(height: 12),
            _whyRow(Icons.security_rounded, 'Safe & secure',
                'CCTV monitoring, lockers, and secure entry access'),
            const SizedBox(height: 12),
            _whyRow(Icons.schedule_rounded, 'Flexible hours',
                'Multiple shifts from early morning to late night'),
          ],
        ),
      ),
    ];
  }

  // ─── HOTEL SECTIONS ──────────────────────────────────────────
  List<Widget> _buildHotelSections(ServiceModel service) {
    final extra = service.extraFields;
    final checkIn = extra['check_in']?.toString() ?? '12:00 PM';
    final checkOut = extra['check_out']?.toString() ?? '11:00 AM';

    return [
      // Hotel Overview Banner
      _sectionTitle('Hotel overview'),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2C3E50), Color(0xFF3498DB)],
          ),
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(Icons.hotel_rounded,
                      color: Colors.white, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${service.city} • ${extra['hotel_type']?.toString() ?? extra['property_type']?.toString() ?? service.category.toUpperCase()}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _coachingStatBadge('${service.rating}', 'Rating'),
                const SizedBox(width: 10),
                _coachingStatBadge(
                    extra['star_rating']?.toString() ??
                        extra['hotel_type']?.toString() ??
                        service.category.toUpperCase(),
                    'Type'),
                const SizedBox(width: 10),
                _coachingStatBadge(
                    'Rs ${service.price.toStringAsFixed(0)}', 'Starting'),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // Room Types
      _sectionTitle('Available room types'),
      const SizedBox(height: 10),
      _sectionCard(
        child: Column(
          children: [
            if (extra['room_types'] is List)
              ...((extra['room_types'] as List).asMap().entries.map((entry) {
                final r = entry.value is Map
                    ? Map<String, dynamic>.from(entry.value)
                    : <String, dynamic>{};
                return Column(children: [
                  if (entry.key > 0) const Divider(height: 24),
                  _roomTypeCard(
                    r['name']?.toString() ?? 'Room',
                    'Rs ${r['price']?.toString() ?? service.price.toStringAsFixed(0)}',
                    r['bed']?.toString() ?? r['bed_type']?.toString() ?? '',
                    r['capacity']?.toString() ?? r['guests']?.toString() ?? '',
                    r['view']?.toString() ?? '',
                    Icons.king_bed_rounded,
                  ),
                ]);
              }).toList())
            else ...[
              _roomTypeCard(
                extra['room_type']?.toString() ?? 'Standard Room',
                'Rs ${service.price.toStringAsFixed(0)}',
                extra['bed_type']?.toString() ?? '',
                extra['max_guests']?.toString() ?? '',
                '',
                Icons.king_bed_rounded,
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 20),

      // Key Policies
      _sectionTitle('Property policies'),
      const SizedBox(height: 10),
      _sectionCard(
        child: Column(
          children: [
            _scheduleRow(Icons.login_rounded, 'Check-in time', checkIn),
            const SizedBox(height: 12),
            _scheduleRow(Icons.logout_rounded, 'Check-out time', checkOut),
            const SizedBox(height: 12),
            _scheduleRow(Icons.child_care_rounded, 'Children & extra beds',
                'Children of any age are welcome. Extra beds on request.'),
            const SizedBox(height: 12),
            _scheduleRow(Icons.pets_rounded, 'Pets',
                'Pets are not allowed in this property.'),
            const SizedBox(height: 12),
            _scheduleRow(Icons.credit_card_rounded, 'Payment types',
                'Credit cards, UPI, and Cash accepted at the property.'),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // Premium Amenities
      _sectionTitle('Premium amenities'),
      const SizedBox(height: 10),
      _sectionCard(
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _amenityItem(Icons.wifi_rounded, 'High-speed WiFi'),
            _amenityItem(Icons.ac_unit_rounded, 'Air Conditioning'),
            _amenityItem(Icons.tv_rounded, 'Smart TV with OTT'),
            _amenityItem(Icons.room_service_rounded, '24/7 Room Service'),
            _amenityItem(Icons.local_parking_rounded, 'Valet Parking'),
            _amenityItem(Icons.pool_rounded, 'Swimming Pool'),
            _amenityItem(Icons.fitness_center_rounded, 'Gymnasium'),
            _amenityItem(Icons.restaurant_rounded, 'Multi-cuisine Dining'),
            _amenityItem(Icons.spa_rounded, 'Spa & Wellness'),
            _amenityItem(
                Icons.local_laundry_service_rounded, 'Laundry Service'),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // Safety & Hygiene
      _sectionTitle('Safety & hygiene standards'),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.success.withOpacity(0.08),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppTheme.success.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            _whyRow(Icons.sanitizer_rounded, 'Daily Sanitization',
                'Rooms and common areas are sanitized daily.'),
            const SizedBox(height: 12),
            _whyRow(Icons.health_and_safety_rounded, 'Contactless Check-in',
                'Safe and secure digital check-in process.'),
            const SizedBox(height: 12),
            _whyRow(Icons.medical_services_rounded, 'Medical Kit',
                'First aid and emergency contacts available 24/7.'),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // Nearby Attractions (only if provided by backend)
      if (extra['nearby'] is List || extra['landmarks'] is List) ...[
        _sectionTitle('Nearby attractions'),
        const SizedBox(height: 10),
        _sectionCard(
          child: Column(
            children:
                ((extra['nearby'] ?? extra['landmarks']) as List).map((item) {
              final landmark = item is Map
                  ? Map<String, dynamic>.from(item)
                  : <String, dynamic>{'name': item.toString()};
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _scheduleRow(
                  Icons.place_rounded,
                  landmark['name']?.toString() ?? '',
                  landmark['distance']?.toString() ?? '',
                ),
              );
            }).toList(),
          ),
        ),
      ],
      const SizedBox(height: 20),

      // Why choose
      _sectionTitle('Why choose this stay'),
      const SizedBox(height: 10),
      _sectionCard(
        child: Column(
          children: [
            _whyRow(Icons.verified_rounded, 'Verified property',
                'Photos and details are physically verified by our team'),
            const SizedBox(height: 12),
            _whyRow(Icons.payments_rounded, 'Transparent pricing',
                'No hidden charges, final price shown upfront with taxes'),
            const SizedBox(height: 12),
            _whyRow(Icons.thumb_up_alt_rounded, 'Guest favorite',
                'Highly rated for cleanliness, service, and comfort'),
          ],
        ),
      ),
    ];
  }

  Widget _roomTypeCard(String name, String price, String bed, String capacity,
      String view, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: AppTheme.accent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: AppTheme.primary, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (bed.isNotEmpty) _miniChip(Icons.king_bed_rounded, bed),
                  if (capacity.isNotEmpty)
                    _miniChip(Icons.person_rounded, capacity),
                  if (view.isNotEmpty) _miniChip(Icons.landscape_rounded, view),
                ],
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(price,
                style: const TextStyle(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 16)),
            const Text('/ night',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
          ],
        ),
      ],
    );
  }

  Widget _miniChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppTheme.textMuted),
        const SizedBox(width: 4),
        Text(label,
            style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
      ],
    );
  }

  // ─── PG SECTIONS ──────────────────────────────────────────
  List<Widget> _buildPGSections(ServiceModel service) {
    final extra = service.extraFields;
    final sharingType =
        extra['sharing_type']?.toString() ?? 'Single / Double / Triple';
    final gender = extra['gender']?.toString() ?? 'Co-ed';

    return [
      // PG Overview Banner
      _sectionTitle('PG overview'),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF8E44AD), Color(0xFF9B59B6)],
          ),
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(Icons.home_work_rounded,
                      color: Colors.white, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${service.city} • $gender PG',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _coachingStatBadge('${service.rating}', 'Rating'),
                const SizedBox(width: 10),
                _coachingStatBadge(sharingType.split(' ')[0], 'Sharing'),
                const SizedBox(width: 10),
                _coachingStatBadge(
                    'Rs ${service.price.toStringAsFixed(0)}', 'Starting'),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // Sharing Options
      _sectionTitle('Room sharing options'),
      const SizedBox(height: 10),
      _sectionCard(
        child: Column(
          children: [
            if (extra['rooms'] is List)
              ...((extra['rooms'] as List).asMap().entries.map((entry) {
                final r = entry.value is Map
                    ? Map<String, dynamic>.from(entry.value)
                    : <String, dynamic>{};
                return Column(children: [
                  if (entry.key > 0) const Divider(height: 24),
                  _pgRoomCard(
                    r['name']?.toString() ?? r['type']?.toString() ?? 'Room',
                    'Rs ${r['price']?.toString() ?? service.price.toStringAsFixed(0)}',
                    r['description']?.toString() ?? r['desc']?.toString() ?? '',
                    Icons.people_rounded,
                  ),
                ]);
              }).toList())
            else ...[
              _pgRoomCard(
                sharingType,
                'Rs ${service.price.toStringAsFixed(0)}',
                extra['room_desc']?.toString() ??
                    'Furnished room with basic amenities',
                Icons.people_rounded,
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 20),

      // Meal Plan (only show if meal data exists)
      if (extra['meal_plan'] != null ||
          extra['meals'] != null ||
          extra['food_type'] != null) ...[
        _sectionTitle('Food & meal plan'),
        const SizedBox(height: 10),
        _sectionCard(
          child: Column(
            children: [
              _scheduleRow(
                  Icons.restaurant_menu_rounded,
                  'Cuisine Type',
                  extra['meal_plan']?.toString() ??
                      extra['food_type']?.toString() ??
                      'Included'),
              if (extra['breakfast_time'] != null) ...[
                const SizedBox(height: 12),
                _scheduleRow(Icons.breakfast_dining_rounded, 'Breakfast',
                    extra['breakfast_time'].toString()),
              ],
              if (extra['lunch_time'] != null) ...[
                const SizedBox(height: 12),
                _scheduleRow(Icons.lunch_dining_rounded, 'Lunch',
                    extra['lunch_time'].toString()),
              ],
              if (extra['dinner_time'] != null) ...[
                const SizedBox(height: 12),
                _scheduleRow(Icons.dinner_dining_rounded, 'Dinner',
                    extra['dinner_time'].toString()),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],

      // Included Amenities
      _sectionTitle('Included amenities'),
      const SizedBox(height: 10),
      _sectionCard(
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _amenityItem(Icons.wifi_rounded, 'Unlimited High-Speed WiFi'),
            _amenityItem(Icons.ac_unit_rounded, 'Air Conditioned Rooms'),
            _amenityItem(
                Icons.local_laundry_service_rounded, 'Washing Machine access'),
            _amenityItem(Icons.cleaning_services_rounded, 'Daily Housekeeping'),
            _amenityItem(Icons.security_rounded, '24/7 CCTV & Guard'),
            _amenityItem(Icons.power_rounded, '100% Power Backup'),
            _amenityItem(Icons.kitchen_rounded, 'Shared Refrigerator'),
            _amenityItem(Icons.water_drop_rounded, 'RO Purified Water'),
            _amenityItem(Icons.tv_rounded, 'Common TV Area'),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // Rules & Regulations (only if provided)
      if (extra['rules'] is List ||
          extra['curfew'] != null ||
          extra['visitor_policy'] != null) ...[
        _sectionTitle('House rules'),
        const SizedBox(height: 10),
        _sectionCard(
          child: Column(
            children: [
              if (extra['curfew'] != null)
                _scheduleRow(Icons.schedule_rounded, 'Curfew',
                    extra['curfew'].toString()),
              if (extra['visitor_policy'] != null) ...[
                const SizedBox(height: 12),
                _scheduleRow(Icons.group_add_rounded, 'Visitors',
                    extra['visitor_policy'].toString()),
              ],
              if (extra['notice_period'] != null) ...[
                const SizedBox(height: 12),
                _scheduleRow(Icons.calendar_month_rounded, 'Notice period',
                    extra['notice_period'].toString()),
              ],
              if (extra['rules'] is List)
                ...((extra['rules'] as List)
                    .map((rule) => Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: _scheduleRow(
                              Icons.rule_rounded, '', rule.toString()),
                        ))
                    .toList()),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],

      // Why choose this PG
      _sectionTitle('Why choose this PG'),
      const SizedBox(height: 10),
      _sectionCard(
        child: Column(
          children: [
            _whyRow(Icons.home_rounded, 'Move-in ready',
                'Fully furnished with bed, mattress, wardrobe, and study table.'),
            const SizedBox(height: 12),
            _whyRow(Icons.payments_rounded, 'No brokerage',
                'Direct booking with transparent deposit structure.'),
            const SizedBox(height: 12),
            _whyRow(Icons.group_rounded, 'Vibrant community',
                'Regular events, festive celebrations, and a great crowd.'),
            const SizedBox(height: 12),
            _whyRow(Icons.support_agent_rounded, 'Quick maintenance',
                'In-house app for raising plumbing, electrical, or cleaning tickets.'),
          ],
        ),
      ),
    ];
  }

  Widget _pgRoomCard(String name, String price, String details, IconData icon) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFF8E44AD).withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: const Color(0xFF8E44AD)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 4),
              Text(details,
                  style:
                      const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(price,
                style: const TextStyle(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 16)),
            const Text('/ month',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 11)),
          ],
        ),
      ],
    );
  }

  Widget _buildGenericHighlights(ServiceModel service) {
    return const SizedBox.shrink();
  }

  // ─── QUICK FACTS ──────────────────────────────────────────
  Widget _buildQuickFacts(ServiceModel service) {
    final facts = _quickFactsList(service);
    if (facts.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Quick facts'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children:
              facts.map((f) => _factCard(f['label']!, f['value']!)).toList(),
        ),
      ],
    );
  }

  // ─── EXTRA DETAILS ──────────────────────────────────────────
  Widget _buildExtraDetails(ServiceModel service) {
    final entries = _filteredExtraEntries(service);
    if (entries.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(_detailsTitle(service)),
        const SizedBox(height: 10),
        _sectionCard(
          child: Column(
            children: entries.map((e) => _detailRow(e.key, e.value)).toList(),
          ),
        ),
      ],
    );
  }

  // ─── MAP SECTION ──────────────────────────────────────────
  Widget _buildMapSection(ServiceModel service) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Location on map'),
        const SizedBox(height: 10),
        Container(
          height: 220,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppTheme.stroke),
          ),
          child: FlutterMap(
            options: MapOptions(
              initialCenter: LatLng(service.latitude, service.longitude),
              initialZoom: 14,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: LatLng(service.latitude, service.longitude),
                    width: 60,
                    height: 60,
                    child: const Icon(Icons.location_pin,
                        color: AppTheme.error, size: 50),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─── VENDOR CARD ──────────────────────────────────────────
  Widget _buildVendorCard(ServiceModel service) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Vendor / operator'),
        const SizedBox(height: 10),
        _sectionCard(
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AppTheme.accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.storefront_rounded,
                    color: AppTheme.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.vendorName.isEmpty
                          ? service.title
                          : service.vendorName,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _vendorSubtitle(service),
                      style: const TextStyle(color: AppTheme.textMuted),
                    ),
                  ],
                ),
              ),
              if (service.vendorPhone.isNotEmpty) ...[
                IconButton(
                  onPressed: () =>
                      launchUrl(Uri.parse('tel:${service.vendorPhone}')),
                  icon: const Icon(Icons.call_rounded, color: AppTheme.success),
                ),
                IconButton(
                  onPressed: () => launchUrl(Uri.parse(
                      'https://wa.me/${service.vendorPhone.replaceAll('+', '')}')),
                  icon:
                      const Icon(Icons.chat_rounded, color: Color(0xFF25D366)),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ─── ACTION BUTTONS ──────────────────────────────────────────
  Widget _buildActionButtons(ServiceModel service) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () {
              if (service.vendorPhone.isNotEmpty) {
                launchUrl(Uri.parse('tel:${service.vendorPhone}'));
              }
            },
            icon: const Icon(Icons.call_rounded),
            label: const Text('Call Now'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () {
              final url =
                  'https://www.google.com/maps/dir/?api=1&destination=${service.latitude},${service.longitude}';
              launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
            },
            icon: const Icon(Icons.directions_rounded),
            label: const Text('Directions'),
          ),
        ),
      ],
    );
  }

  // ─── BOTTOM BAR ──────────────────────────────────────────
  Widget _buildBottomBar(ServiceModel service) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 22,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Rs ${service.price.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: _categoryColor(service.category),
                  ),
                ),
                Text(
                  _ctaPriceSubtitle(service),
                  style:
                      const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                ),
              ],
            ),
            const Spacer(),
            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _categoryColor(service.category),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => BookingScreen(service: service)),
                  );
                },
                icon: Icon(_ctaIcon(service)),
                label: Text(_ctaLabel(service)),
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

  Widget _circleButton({required IconData icon, required VoidCallback onTap, Color? color}) {
    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: IconButton(
          onPressed: onTap, icon: Icon(icon, color: color ?? AppTheme.textPrimary)),
    );
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppTheme.stroke),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String title) {
    return Text(title,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800));
  }

  Widget _heroBadge(String label, Color? bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg ?? Colors.black.withOpacity(0.38),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label,
          style: const TextStyle(
              color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
    );
  }

  Widget _trustBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.stroke),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF2B7A78)),
          const SizedBox(width: 6),
          Text(label,
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _consultTypeRow(
      IconData icon, String title, String subtitle, bool available) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: available
                ? const Color(0xFF2B7A78).withOpacity(0.1)
                : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon,
              color: available ? const Color(0xFF2B7A78) : Colors.grey),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(subtitle,
                  style:
                      const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: available
                ? AppTheme.success.withOpacity(0.1)
                : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            available ? 'Available' : 'N/A',
            style: TextStyle(
              color: available ? AppTheme.success : Colors.grey,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _slotSection(String label, List<String> slots) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: AppTheme.textMuted)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: slots.map((slot) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.stroke),
              ),
              child: Text(slot,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600)),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _feeRow(String label, String value, bool bold) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                color: bold ? AppTheme.textPrimary : AppTheme.textMuted,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              )),
          Text(value,
              style: TextStyle(
                color: bold ? const Color(0xFF2B7A78) : AppTheme.textPrimary,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              )),
        ],
      ),
    );
  }

  Widget _chipTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.stroke),
      ),
      child: Text(text,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
    );
  }

  Widget _whyRow(IconData icon, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppTheme.success.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppTheme.success, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(subtitle,
                  style: const TextStyle(
                      color: AppTheme.textMuted, fontSize: 13, height: 1.4)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _coachingStatBadge(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14)),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _examBadge(String exam) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.coachingColor.withOpacity(0.12),
            AppTheme.coachingColor.withOpacity(0.04),
          ],
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.coachingColor.withOpacity(0.2)),
      ),
      child: Text(exam,
          style: const TextStyle(
              color: AppTheme.coachingColor,
              fontWeight: FontWeight.w800,
              fontSize: 13)),
    );
  }

  Widget _batchCard(
      String name, String desc, String fee, String duration, bool available) {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(desc,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
          const SizedBox(height: 10),
          Row(
            children: [
              _batchMeta(Icons.payments_rounded, fee),
              const SizedBox(width: 14),
              _batchMeta(Icons.schedule_rounded, duration),
            ],
          ),
        ],
      ),
    );
  }

  Widget _batchMeta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppTheme.coachingColor),
        const SizedBox(width: 4),
        Text(text,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
      ],
    );
  }

  Widget _scheduleRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppTheme.primary, size: 20),
        const SizedBox(width: 10),
        SizedBox(
          width: 100,
          child: Text(label,
              style: const TextStyle(
                  color: AppTheme.textMuted, fontWeight: FontWeight.w600)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }

  Widget _admissionStep(int step, String title, String desc, bool done) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _sectionCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.coachingColor.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text('$step',
                    style: const TextStyle(
                        color: AppTheme.coachingColor,
                        fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(desc,
                      style: const TextStyle(
                          color: AppTheme.textMuted, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _seatTypeCard(IconData icon, String name, String desc, String price) {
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
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.libraryColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppTheme.libraryColor),
          ),
          const SizedBox(height: 10),
          Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(desc,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
          const SizedBox(height: 8),
          Text(price,
              style: const TextStyle(
                  color: AppTheme.libraryColor, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _shiftCard(IconData icon, String name, String timing, Color color) {
    return _sectionCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(timing,
                    style: const TextStyle(
                        color: AppTheme.textMuted, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _amenityItem(IconData icon, String label) {
    return SizedBox(
      width: 110,
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppTheme.primary, size: 22),
          ),
          const SizedBox(height: 6),
          Text(label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _factCard(String label, String value) {
    return Container(
      width: 158,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.stroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(value,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontWeight: FontWeight.w800, height: 1.25)),
        ],
      ),
    );
  }

  Widget _detailRow(String key, dynamic value) {
    final label = key.replaceAll('_', ' ').trim();
    final normalizedKey = label.toLowerCase();
    if (normalizedKey.contains('photo') ||
        normalizedKey.contains('image') ||
        normalizedKey.contains('gallery')) {
      return const SizedBox.shrink();
    }
    final values = value is List
        ? value
            .map((i) => i.toString().trim())
            .where((i) =>
                i.isNotEmpty &&
                !i.startsWith('http') &&
                !i.contains('images.unsplash.com'))
            .toList()
        : <String>[value.toString().trim()]
            .where((i) =>
                i.isNotEmpty &&
                !i.startsWith('http') &&
                !i.contains('images.unsplash.com'))
            .toList();
    if (values.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Icon(Icons.check_circle_rounded,
                color: AppTheme.success, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_toTitleCase(label),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                if (values.length == 1)
                  Text(values.first,
                      style: const TextStyle(
                          color: AppTheme.textMuted, height: 1.45))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: values
                        .map((item) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(item,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700)),
                            ))
                        .toList(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // HELPER METHODS
  // ═══════════════════════════════════════════════════════════

  Color _categoryColor(String category) {
    switch (category) {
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

  String _heroTagline(ServiceModel s) {
    switch (s.category) {
      case 'doctor':
        return 'Slot booking';
      case 'coaching':
        return 'Institute page';
      case 'library':
        return 'Seat ready';
      case 'hotel':
        return 'Stay booking';
      case 'pg':
        return 'Move-in ready';
      default:
        return 'Premium listing';
    }
  }

  String _aboutTitle(ServiceModel s) {
    switch (s.category) {
      case 'doctor':
        return 'About the doctor';
      case 'coaching':
        return 'About this institute';
      case 'library':
        return 'About this library';
      case 'hotel':
        return 'About this stay';
      case 'pg':
        return 'About this PG';
      default:
        return 'About this place';
    }
  }

  String _locationSubtitle(ServiceModel s) {
    switch (s.category) {
      case 'doctor':
        return 'Clinic / hospital location';
      case 'coaching':
        return 'Institute campus location';
      case 'library':
        return 'Study center location';
      default:
        return 'Property location';
    }
  }

  String _priceLabel(ServiceModel s) {
    switch (s.category) {
      case 'doctor':
        return 'Consultation';
      case 'coaching':
        return 'Course fee';
      case 'library':
        return 'Monthly plan';
      case 'pg':
        return 'Monthly rent';
      default:
        return 'Starting at';
    }
  }

  String _detailsTitle(ServiceModel s) {
    switch (s.category) {
      case 'doctor':
        return 'Consultation details';
      case 'library':
        return 'Study details';
      case 'coaching':
        return 'Program details';
      case 'hotel':
        return 'Stay details';
      case 'pg':
        return 'Property details';
      default:
        return 'Service details';
    }
  }

  String _vendorSubtitle(ServiceModel s) {
    switch (s.category) {
      case 'doctor':
        return 'Doctor / clinic contact';
      case 'library':
        return 'Library operator';
      case 'coaching':
        return 'Coaching center';
      case 'hotel':
        return 'Hotel management';
      case 'pg':
        return 'Property contact';
      default:
        return 'Verified service partner';
    }
  }

  String _ctaPriceSubtitle(ServiceModel s) {
    switch (s.category) {
      case 'doctor':
        return 'consultation fee';
      case 'library':
        return 'membership / seat plan';
      case 'coaching':
        return 'course starting fee';
      case 'pg':
        return 'monthly starting rent';
      default:
        return 'starting price';
    }
  }

  String _ctaLabel(ServiceModel s) {
    switch (s.category) {
      case 'doctor':
        return 'Book Slot';
      case 'library':
        return 'Reserve Seat';
      case 'coaching':
        return 'Enroll Now';
      default:
        return 'Book Now';
    }
  }

  IconData _ctaIcon(ServiceModel s) {
    switch (s.category) {
      case 'doctor':
        return Icons.schedule_rounded;
      case 'library':
        return Icons.event_seat_rounded;
      case 'coaching':
        return Icons.menu_book_rounded;
      default:
        return Icons.book_online_rounded;
    }
  }

  List<Map<String, String>> _quickFactsList(ServiceModel s) {
    final items = <Map<String, String>>[
      {'label': 'City', 'value': s.city},
      {'label': 'Category', 'value': s.category.toUpperCase()},
    ];
    final e = s.extraFields;
    if (e['consultation_type'] != null) {
      items.add({
        'label': 'Consultation',
        'value': e['consultation_type'].toString()
      });
    }
    if (e['experience_years'] != null) {
      items.add(
          {'label': 'Experience', 'value': '${e['experience_years']} years'});
    }
    if (e['speciality'] != null) {
      items.add({'label': 'Speciality', 'value': e['speciality'].toString()});
    }
    if (e['timings'] != null) {
      items.add({'label': 'Timings', 'value': e['timings'].toString()});
    }
    if (e['check_in'] != null) {
      items.add({'label': 'Check-in', 'value': e['check_in'].toString()});
    }
    if (e['batch_style'] != null) {
      items.add({'label': 'Batch style', 'value': e['batch_style'].toString()});
    }
    return items.take(6).toList();
  }

  List<MapEntry<String, dynamic>> _filteredExtraEntries(ServiceModel s) {
    final ignoredKeys = {
      'photos',
      'images',
      'image',
      'gallery',
      'latitude',
      'longitude',
      'speciality',
      'experience_years',
      'qualification',
      'consultation_type',
      'timings',
      'languages',
      'batch_style',
      'subjects',
      'target_exams',
      'seat_capacity',
      'amenities',
      'check_in',
      'check_out',
      'meal_plan',
      'room_type',
      'sharing_type',
      'gender',
      'min_stay',
    };
    return s.extraFields.entries.where((e) {
      final k = e.key.toLowerCase();
      if (ignoredKeys.contains(k) ||
          k.contains('photo') ||
          k.contains('image') ||
          k.contains('gallery')) {
        return false;
      }
      if (e.value == null) return false;
      if (e.value is String) {
        final v = e.value.toString().trim();
        if (v.isEmpty || v.startsWith('http')) return false;
      }
      if (e.value is List) {
        final list = (e.value as List)
            .map((i) => i.toString().trim())
            .where((i) => i.isNotEmpty && !i.startsWith('http'))
            .toList();
        return list.isNotEmpty;
      }
      return true;
    }).toList();
  }

  String _toTitleCase(String value) {
    return value
        .split(' ')
        .where((w) => w.trim().isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}

// ─── RULE ITEM WIDGET ──────────────────────────────────────────
class _RuleItem extends StatelessWidget {
  final String text;
  const _RuleItem(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 3),
            child: Icon(Icons.fiber_manual_record,
                size: 8, color: AppTheme.textMuted),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    color: AppTheme.textMuted, fontSize: 13, height: 1.4)),
          ),
        ],
      ),
    );
  }
}
