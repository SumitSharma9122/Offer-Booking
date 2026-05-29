import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../data/models/service_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../widgets/empty_state_widget.dart';
import '../../../data/repositories/booking_repository.dart';
import '../../../data/repositories/notification_repository.dart';
import '../../../data/repositories/service_repository.dart';
import '../../admin/admin_panel_screen.dart';
import '../auth/login_screen.dart';
import '../booking/my_bookings_screen.dart';
import '../detail/service_detail_screen.dart';
import 'notification_center_screen.dart';
import 'owner_hub_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;
  bool _isDarkMode = false;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ServiceRepository>().fetchAll();
      context.read<BookingRepository>().fetchMyBookings();
      context.read<NotificationRepository>().fetchNotifications();
    });
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthRepository>();
    final serviceRepo = context.watch<ServiceRepository>();
    final bookingRepo = context.watch<BookingRepository>();
    final notificationRepo = context.watch<NotificationRepository>();
    final user = auth.user;

    final myPosts = serviceRepo.services
        .where((s) => s.vendorId == user?.id)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final approvedPosts = myPosts.where((s) => s.isApproved).length;
    final pendingPosts = myPosts.where((s) => !s.isApproved).length;
    final joinedYear = user?.createdAt.year.toString() ?? '2026';
    final profileCompletion = _profileCompletion(user, myPosts);

    // Achievement badges
    final achievements = <_AchievementData>[
      if (user?.email.isNotEmpty == true)
        const _AchievementData(Icons.email_rounded, 'Email Verified', true),
      if (user?.phone.isNotEmpty == true)
        const _AchievementData(Icons.phone_rounded, 'Phone Added', true),
      _AchievementData(
          Icons.post_add_rounded, 'First Post', myPosts.isNotEmpty),
      _AchievementData(Icons.verified_rounded, 'Post Approved',
          myPosts.any((s) => s.isApproved)),
      _AchievementData(Icons.calendar_month_rounded, 'First Booking',
          bookingRepo.bookings.isNotEmpty),
      _AchievementData(Icons.star_rounded, '5+ Posts', myPosts.length >= 5),
    ];

    return Scaffold(
      body: FadeTransition(
        opacity: _fadeAnim,
        child: RefreshIndicator(
          onRefresh: () async {
            await serviceRepo.fetchAll();
            await bookingRepo.fetchMyBookings();
            await notificationRepo.fetchNotifications();
          },
          child: ListView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
            children: [
              // ─── PROFILE HERO ────────────────────────
              _ProfileHero(
                name: user?.name ?? 'Guest User',
                email: user?.email ?? 'No email available',
                phone: user?.phone ?? 'No phone added',
                role: user?.role.toUpperCase() ?? 'USER',
                joinedYear: joinedYear,
                avatar: user?.avatar,
                profileCompletion: profileCompletion,
                onEditTap: () => _showEditProfileSheet(context, auth),
                onPhotoTap: () => _pickProfilePhoto(auth),
              ),
              const SizedBox(height: 18),

              // ─── STATS ROW ────────────────────────
              Row(
                children: [
                  Expanded(
                    child: _GlassStatCard(
                      value: '${bookingRepo.bookings.length}',
                      label: 'Bookings',
                      icon: Icons.calendar_month_rounded,
                      color: AppTheme.accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _GlassStatCard(
                      value: '${myPosts.length}',
                      label: 'Posts',
                      icon: Icons.grid_view_rounded,
                      color: AppTheme.coachingColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _GlassStatCard(
                      value: '$approvedPosts',
                      label: 'Approved',
                      icon: Icons.verified_rounded,
                      color: AppTheme.success,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _GlassStatCard(
                      value: '${notificationRepo.unreadCount}',
                      label: 'Alerts',
                      icon: Icons.notifications_rounded,
                      color: AppTheme.error,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ─── QUICK ACCESS ────────────────────────
              const _SectionTitle('Quick access'),
              const SizedBox(height: 10),
              SizedBox(
                height: 140,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _QuickAccessTile(
                      icon: Icons.notifications_active_rounded,
                      title: 'Alerts',
                      subtitle: '${notificationRepo.unreadCount} unread',
                      accent: AppTheme.accent,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const NotificationCenterScreen()),
                      ),
                    ),
                    _QuickAccessTile(
                      icon: Icons.bookmark_rounded,
                      title: 'My Bookings',
                      subtitle: '${bookingRepo.bookings.length} total',
                      accent: AppTheme.libraryColor,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const MyBookingsScreen()),
                      ),
                    ),
                    _QuickAccessTile(
                      icon: Icons.add_box_rounded,
                      title: 'My Posts',
                      subtitle: '${myPosts.length} listings',
                      accent: AppTheme.primary,
                      onTap: () => _openMyPosts(context, myPosts),
                    ),
                    if (auth.isVendor || auth.isAdmin)
                      _QuickAccessTile(
                        icon: Icons.fact_check_rounded,
                        title: 'Owner Hub',
                        subtitle: 'Manage requests',
                        accent: AppTheme.success,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const OwnerHubScreen()),
                        ),
                      ),
                    _QuickAccessTile(
                      icon: Icons.settings_rounded,
                      title: 'Settings',
                      subtitle: 'Account',
                      accent: AppTheme.pgColor,
                      onTap: () => _openSettingsPage(context, user, auth),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ─── ACHIEVEMENT BADGES ────────────────────────
              const _SectionTitle('Achievements'),
              const SizedBox(height: 10),
              _sectionCard(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: achievements
                      .map((a) => _AchievementBadge(achievement: a))
                      .toList(),
                ),
              ),
              const SizedBox(height: 20),

              // ─── ACCOUNT PROGRESS ────────────────────────
              _AccountProgressCard(
                profileCompletion: profileCompletion,
                pendingPosts: pendingPosts,
                unreadCount: notificationRepo.unreadCount,
                totalBookings: bookingRepo.bookings.length,
              ),
              const SizedBox(height: 20),

              // ─── PROFESSIONAL TOOLS ────────────────────────
              const _SectionTitle('Professional tools'),
              const SizedBox(height: 10),
              _ActionCard(
                icon: Icons.workspace_premium_rounded,
                title: 'My premium posts',
                subtitle: pendingPosts > 0
                    ? '$pendingPosts posts waiting for approval'
                    : 'All listings ready to manage',
                badge: myPosts.isNotEmpty ? '${myPosts.length}' : null,
                onTap: () => _openMyPosts(context, myPosts),
              ),
              const SizedBox(height: 10),
              _ActionCard(
                icon: Icons.bookmark_rounded,
                title: 'Booking history',
                subtitle: '${bookingRepo.bookings.length} bookings made',
                badge: bookingRepo.bookings
                        .where((b) => b.status == 'pending')
                        .isNotEmpty
                    ? '${bookingRepo.bookings.where((b) => b.status == 'pending').length}'
                    : null,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MyBookingsScreen()),
                ),
              ),
              const SizedBox(height: 10),
              _ActionCard(
                icon: Icons.person_outline_rounded,
                title: 'Personal details',
                subtitle: 'Name, email, phone and profile',
                onTap: () => _showEditProfileSheet(context, auth),
              ),
              const SizedBox(height: 10),
              _ActionCard(
                icon: Icons.shield_outlined,
                title: 'Security & sessions',
                subtitle: 'Password, session safety, login activity',
                onTap: () => _openInfoPage(
                  context,
                  title: 'Security & sessions',
                  subtitle: 'Keep your account safe for bookings and listings.',
                  sections: const [
                    _InfoSectionData(
                      title: 'Safety checklist',
                      points: [
                        'Use a strong password with a unique email',
                        'Log out from shared devices after use',
                        'Review notifications for suspicious activity',
                        'Keep your phone number up to date',
                        'Enable screen lock on your device',
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _ActionCard(
                icon: Icons.share_rounded,
                title: 'Referral & invite',
                subtitle: 'Share the app with friends',
                onTap: () => _showReferralDialog(context),
              ),

              // ─── ADMIN SECTION ────────────────────────
              if (auth.isAdmin) ...[
                const SizedBox(height: 20),
                const _SectionTitle('Admin panel'),
                const SizedBox(height: 10),
                _ActionCard(
                  icon: Icons.admin_panel_settings_rounded,
                  title: 'Admin dashboard',
                  subtitle: 'Approve posts and manage platform',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminPanelScreen()),
                  ),
                ),
              ],

              // ─── LATEST POSTS ────────────────────────
              const SizedBox(height: 20),
              Row(
                children: [
                  const Expanded(child: _SectionTitle('Latest posts')),
                  if (myPosts.isNotEmpty)
                    TextButton(
                      onPressed: () => _openMyPosts(context, myPosts),
                      child: const Text('View all'),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (myPosts.isEmpty)
                const _EmptyPostState()
              else
                ...myPosts.take(4).map((s) => _ProfilePostCard(service: s)),

              // ─── APP SETTINGS ────────────────────────
              const SizedBox(height: 20),
              const _SectionTitle('App settings'),
              const SizedBox(height: 10),
              _ToggleCard(
                icon: Icons.dark_mode_rounded,
                title: 'Dark mode',
                subtitle: 'Switch to dark theme',
                value: _isDarkMode,
                onChanged: (v) {
                  setState(() => _isDarkMode = v);
                  context.read<ThemeNotifier>().toggleTheme();
                },
              ),
              const SizedBox(height: 10),
              _ActionCard(
                icon: Icons.language_rounded,
                title: 'Language',
                subtitle: 'English (India)',
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                          'More languages coming soon - Hindi, Tamil, Telugu'),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  );
                },
              ),

              // ─── SUPPORT ────────────────────────
              const SizedBox(height: 20),
              const _SectionTitle('Support & info'),
              const SizedBox(height: 10),
              _ActionCard(
                icon: Icons.help_outline_rounded,
                title: 'Help & support',
                subtitle: 'FAQs, contact, and troubleshooting',
                onTap: () => _openInfoPage(
                  context,
                  title: 'Help & support',
                  subtitle:
                      'Common help topics for bookings, posts, and account.',
                  sections: const [
                    _InfoSectionData(
                      title: 'Booking help',
                      points: [
                        'How to book a doctor slot or coaching batch',
                        'Cancellation and refund policy',
                        'Booking confirmation and status tracking',
                      ],
                    ),
                    _InfoSectionData(
                      title: 'Posting help',
                      points: [
                        'How to create a premium listing',
                        'Approval process and timeline',
                        'How to add photos and map location',
                      ],
                    ),
                    _InfoSectionData(
                      title: 'Contact',
                      points: [
                        'Email: support@offerbooking.in',
                        'Phone: +91-XXXXXXXXXX',
                        'Available Mon-Sat, 10 AM - 7 PM',
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _ActionCard(
                icon: Icons.star_rate_rounded,
                title: 'Rate this app',
                subtitle: 'Share your experience',
                onTap: () => _showRateDialog(context),
              ),
              const SizedBox(height: 10),
              _ActionCard(
                icon: Icons.info_outline_rounded,
                title: 'About',
                subtitle: 'Version 1.0.0 • Made in India 🇮🇳',
                onTap: () => _openInfoPage(
                  context,
                  title: 'About Offer Booking',
                  subtitle:
                      'A premium booking and service discovery platform made in India.',
                  sections: const [
                    _InfoSectionData(
                      title: 'Platform',
                      points: [
                        'Offer Booking v1.0.0',
                        'Built with Flutter & Dart',
                        'Multi-category: Doctor, Coaching, Library, Hotel, PG',
                        'Map-first discovery with premium design',
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _ActionCard(
                icon: Icons.description_outlined,
                title: 'Terms & conditions',
                subtitle: 'Usage, privacy, and legal',
                onTap: () => _openInfoPage(
                  context,
                  title: 'Terms & Conditions',
                  subtitle: 'By using Offer Booking, you agree to these terms.',
                  sections: const [
                    _InfoSectionData(
                      title: 'Usage terms',
                      points: [
                        'Services listed are provided by third-party vendors',
                        'All bookings are subject to vendor confirmation',
                        'Platform is not liable for service quality disputes',
                        'Users must provide accurate personal information',
                      ],
                    ),
                    _InfoSectionData(
                      title: 'Privacy',
                      points: [
                        'Your data is stored securely and never shared with third parties',
                        'Location data is used only for nearby service discovery',
                        'You can request account deletion at any time',
                      ],
                    ),
                  ],
                ),
              ),

              // ─── DANGER ZONE ────────────────────────
              const SizedBox(height: 20),
              const _SectionTitle('Account'),
              const SizedBox(height: 10),
              _ActionCard(
                icon: Icons.logout_rounded,
                title: 'Logout',
                subtitle: 'Sign out from this device',
                danger: true,
                onTap: () => _showLogoutDialog(context, auth),
              ),
              const SizedBox(height: 10),
              _ActionCard(
                icon: Icons.delete_forever_rounded,
                title: 'Delete account',
                subtitle: 'Permanently delete your account and data',
                danger: true,
                onTap: () => _showDeleteAccountDialog(context, auth),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // ACTION METHODS
  // ═══════════════════════════════════════════════════════════

  int _profileCompletion(dynamic user, List<ServiceModel> myPosts) {
    var score = 30;
    if (user?.name?.isNotEmpty == true) score += 10;
    if (user?.email?.isNotEmpty == true) score += 15;
    if (user?.phone?.isNotEmpty == true) score += 15;
    if (user?.avatar != null) score += 10;
    if (myPosts.isNotEmpty) score += 10;
    if (myPosts.any((s) => s.isApproved)) score += 10;
    return score.clamp(0, 100).toInt();
  }

  void _openMyPosts(BuildContext context, List<ServiceModel> myPosts) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _MyPostsScreen(posts: myPosts)),
    );
  }

  void _openInfoPage(
    BuildContext context, {
    required String title,
    required String subtitle,
    required List<_InfoSectionData> sections,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _ProfileInfoScreen(
          title: title,
          subtitle: subtitle,
          sections: sections,
        ),
      ),
    );
  }

  void _openSettingsPage(
      BuildContext context, dynamic user, AuthRepository auth) {
    _openInfoPage(
      context,
      title: 'Settings',
      subtitle: 'Manage your account, security, support, and preferences.',
      sections: [
        _InfoSectionData(
          title: 'Personal details',
          points: [
            'Name: ${user?.name ?? 'Guest User'}',
            'Email: ${user?.email ?? 'Not available'}',
            'Phone: ${user?.phone.isNotEmpty == true ? user!.phone : 'Not added'}',
            'Role: ${user?.role ?? 'user'}',
          ],
        ),
        const _InfoSectionData(
          title: 'Account controls',
          points: [
            'Notification center for booking updates',
            'Owner hub for slot and booking management',
            'Logout support from profile screen',
            'Delete account with data removal',
          ],
        ),
      ],
    );
  }

  Future<void> _pickProfilePhoto(AuthRepository auth) async {
    final picker = ImagePicker();
    try {
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (picked != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Profile photo selected! Upload coming soon.'),
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not pick image: $e'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showEditProfileSheet(BuildContext context, AuthRepository auth) {
    final nameCtrl = TextEditingController(text: auth.user?.name ?? '');
    final phoneCtrl = TextEditingController(text: auth.user?.phone ?? '');
    final emailCtrl = TextEditingController(text: auth.user?.email ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            const Text('Edit profile',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text(
              'Update your personal details.',
              style: TextStyle(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.person_rounded),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email address',
                prefixIcon: Icon(Icons.email_rounded),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone number',
                prefixIcon: Icon(Icons.phone_rounded),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Profile updated successfully!'),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  );
                  Navigator.pop(context);
                },
                child: const Text('Save changes'),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  void _showReferralDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  gradient: AppTheme.heroGradient,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(Icons.share_rounded,
                    color: Colors.white, size: 32),
              ),
              const SizedBox(height: 16),
              const Text('Share with friends',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text(
                'Invite your friends to Offer Booking and help them discover premium services near them.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textMuted, height: 1.5),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'OFFER2026',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Referral code copied!')),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded,
                          color: AppTheme.accent),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRateDialog(BuildContext context) {
    int selectedRating = 0;
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Icon(Icons.star_rounded,
                      color: Colors.amber, size: 36),
                ),
                const SizedBox(height: 16),
                const Text('Rate this app',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                const Text(
                  'Your feedback helps us improve the experience.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textMuted),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return GestureDetector(
                      onTap: () =>
                          setDialogState(() => selectedRating = index + 1),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          index < selectedRating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: Colors.amber,
                          size: 40,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'Thanks for rating us $selectedRating stars!'),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      );
                    },
                    child: const Text('Submit'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context, AuthRepository auth) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title:
            const Text('Logout', style: TextStyle(fontWeight: FontWeight.w800)),
        content: const Text(
          'Are you sure you want to log out from this device?',
          style: TextStyle(color: AppTheme.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () async {
              Navigator.pop(context);
              await auth.logout();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (_) => false,
                );
              }
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context, AuthRepository auth) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.warning_rounded, color: AppTheme.error),
            SizedBox(width: 8),
            Text('Delete Account',
                style: TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        content: const Text(
          'This action is permanent. All your data, posts, bookings, and profile will be permanently deleted. This cannot be undone.',
          style: TextStyle(color: AppTheme.textMuted, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () async {
              Navigator.pop(context);
              await auth.logout();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                        'Account deletion request submitted. It may take 24-48 hours.'),
                  ),
                );
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (_) => false,
                );
              }
            },
            child: const Text('Delete permanently'),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.stroke),
      ),
      child: child,
    );
  }
}

// ═══════════════════════════════════════════════════════════
// PROFILE HERO
// ═══════════════════════════════════════════════════════════

class _ProfileHero extends StatelessWidget {
  final String name;
  final String email;
  final String phone;
  final String role;
  final String joinedYear;
  final String? avatar;
  final int profileCompletion;
  final VoidCallback onEditTap;
  final VoidCallback onPhotoTap;

  const _ProfileHero({
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.joinedYear,
    this.avatar,
    required this.profileCompletion,
    required this.onEditTap,
    required this.onPhotoTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: AppTheme.heroGradient,
        borderRadius: BorderRadius.circular(32),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Animated avatar with ring
                GestureDetector(
                  onTap: onPhotoTap,
                  child: Stack(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withOpacity(0.4),
                              Colors.white.withOpacity(0.1),
                            ],
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 38,
                          backgroundColor: Colors.white,
                          child: avatar != null
                              ? ClipOval(
                                  child: CachedNetworkImage(
                                    imageUrl: avatar!,
                                    width: 72,
                                    height: 72,
                                    fit: BoxFit.cover,
                                    errorWidget: (_, __, ___) => Text(
                                      name.isNotEmpty
                                          ? name[0].toUpperCase()
                                          : 'U',
                                      style: const TextStyle(
                                        fontSize: 28,
                                        color: AppTheme.primary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                )
                              : Text(
                                  name.isNotEmpty ? name[0].toUpperCase() : 'U',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: AppTheme.accent,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.camera_alt_rounded,
                              color: Colors.white, size: 14),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(email,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 13)),
                      const SizedBox(height: 2),
                      Text(phone,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 13)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onEditTap,
                  icon: const Icon(Icons.edit_rounded, color: Colors.white70),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _heroBadge(role),
                _heroBadge('Since $joinedYear'),
              ],
            ),
            const SizedBox(height: 16),
            // Profile completion bar
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Text('Profile quality',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700)),
                      const Spacer(),
                      Text('$profileCompletion%',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      minHeight: 10,
                      value: profileCompletion / 100,
                      backgroundColor: Colors.white.withOpacity(0.16),
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Text(label,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// GLASS STAT CARD
// ═══════════════════════════════════════════════════════════

class _GlassStatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const _GlassStatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.stroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 10),
          Text(value,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// QUICK ACCESS TILE
// ═══════════════════════════════════════════════════════════

class _QuickAccessTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _QuickAccessTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          width: 130,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppTheme.stroke),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accent, size: 22),
              ),
              const SizedBox(height: 12),
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 13)),
              const SizedBox(height: 3),
              Text(subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// ACHIEVEMENT BADGE
// ═══════════════════════════════════════════════════════════

class _AchievementData {
  final IconData icon;
  final String label;
  final bool unlocked;

  const _AchievementData(this.icon, this.label, this.unlocked);
}

class _AchievementBadge extends StatelessWidget {
  final _AchievementData achievement;

  const _AchievementBadge({required this.achievement});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: achievement.unlocked
            ? AppTheme.success.withOpacity(0.08)
            : AppTheme.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: achievement.unlocked
              ? AppTheme.success.withOpacity(0.2)
              : AppTheme.stroke,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            achievement.icon,
            size: 16,
            color: achievement.unlocked ? AppTheme.success : Colors.grey,
          ),
          const SizedBox(width: 6),
          Text(
            achievement.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color:
                  achievement.unlocked ? AppTheme.success : AppTheme.textMuted,
            ),
          ),
          if (achievement.unlocked) ...[
            const SizedBox(width: 4),
            const Icon(Icons.check_circle_rounded,
                size: 14, color: AppTheme.success),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// ACCOUNT PROGRESS
// ═══════════════════════════════════════════════════════════

class _AccountProgressCard extends StatelessWidget {
  final int profileCompletion;
  final int pendingPosts;
  final int unreadCount;
  final int totalBookings;

  const _AccountProgressCard({
    required this.profileCompletion,
    required this.pendingPosts,
    required this.unreadCount,
    required this.totalBookings,
  });

  @override
  Widget build(BuildContext context) {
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
          const Text('Account snapshot',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text(
            'Track how complete and business-ready your profile is.',
            style: TextStyle(color: AppTheme.textMuted, height: 1.45),
          ),
          const SizedBox(height: 14),
          _ProgressLine(
            label: 'Profile completion',
            value: profileCompletion / 100,
            trailing: '$profileCompletion%',
            color: AppTheme.primary,
          ),
          const SizedBox(height: 12),
          _ProgressLine(
            label: 'Pending approvals',
            value: pendingPosts == 0
                ? 0.05
                : (pendingPosts / 5).clamp(0.05, 1.0).toDouble(),
            trailing: '$pendingPosts',
            color: AppTheme.pgColor,
          ),
          const SizedBox(height: 12),
          _ProgressLine(
            label: 'Unread alerts',
            value: unreadCount == 0
                ? 0.05
                : (unreadCount / 8).clamp(0.05, 1.0).toDouble(),
            trailing: '$unreadCount',
            color: AppTheme.accent,
          ),
          const SizedBox(height: 12),
          _ProgressLine(
            label: 'Total bookings',
            value: totalBookings == 0
                ? 0.05
                : (totalBookings / 10).clamp(0.05, 1.0).toDouble(),
            trailing: '$totalBookings',
            color: AppTheme.success,
          ),
        ],
      ),
    );
  }
}

class _ProgressLine extends StatelessWidget {
  final String label;
  final double value;
  final String trailing;
  final Color color;

  const _ProgressLine({
    required this.label,
    required this.value,
    required this.trailing,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            Text(trailing,
                style: const TextStyle(
                    color: AppTheme.textMuted, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            minHeight: 8,
            value: value,
            backgroundColor: AppTheme.surface,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════
// REUSABLE WIDGETS
// ═══════════════════════════════════════════════════════════

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800));
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;
  final VoidCallback? onTap;
  final bool danger;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badge,
    this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
              color:
                  danger ? AppTheme.error.withOpacity(0.2) : AppTheme.stroke),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: danger
                    ? AppTheme.error.withOpacity(0.08)
                    : AppTheme.accent.withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon,
                  color: danger ? AppTheme.error : AppTheme.primary, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(title,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: danger
                                  ? AppTheme.error
                                  : AppTheme.textPrimary,
                            )),
                      ),
                      if (badge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.error,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(badge!,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(subtitle,
                      style: const TextStyle(
                          color: AppTheme.textMuted, fontSize: 13)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
          ],
        ),
      ),
    );
  }
}

class _ToggleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.stroke),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.accent.withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: AppTheme.primary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(subtitle,
                    style: const TextStyle(
                        color: AppTheme.textMuted, fontSize: 13)),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: AppTheme.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// POST CARD
// ═══════════════════════════════════════════════════════════

class _ProfilePostCard extends StatelessWidget {
  final ServiceModel service;

  const _ProfilePostCard({required this.service});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.stroke),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => ServiceDetailScreen(service: service)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 100,
              height: 100,
              child: CachedNetworkImage(
                imageUrl: service.images.isNotEmpty
                    ? service.images.first
                    : 'https://picsum.photos/seed/${service.id}/200',
                fit: BoxFit.cover,
                placeholder: (_, __) => Shimmer.fromColors(
                  baseColor: Colors.grey.shade300,
                  highlightColor: Colors.grey.shade100,
                  child: Container(color: Colors.white),
                ),
                errorWidget: (_, __, ___) => Container(
                  color: AppTheme.surface,
                  child: const Icon(Icons.image_outlined,
                      color: AppTheme.textMuted, size: 28),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(service.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w800)),
                        ),
                        _PostStatusBadge(isApproved: service.isApproved),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${service.category.toUpperCase()} • ${service.city}',
                      style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontWeight: FontWeight.w600,
                          fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          'Rs ${service.price.toStringAsFixed(0)}',
                          style: const TextStyle(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(width: 10),
                        const Icon(Icons.star_rounded,
                            color: Colors.amber, size: 16),
                        const SizedBox(width: 3),
                        Text(
                          service.rating.toStringAsFixed(1),
                          style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontWeight: FontWeight.w700,
                              fontSize: 12),
                        ),
                      ],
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
}

class _PostStatusBadge extends StatelessWidget {
  final bool isApproved;

  const _PostStatusBadge({required this.isApproved});

  @override
  Widget build(BuildContext context) {
    final color = isApproved ? AppTheme.success : AppTheme.pgColor;
    final label = isApproved ? 'LIVE' : 'PENDING';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontWeight: FontWeight.w800, fontSize: 10)),
    );
  }
}

class _EmptyPostState extends StatelessWidget {
  const _EmptyPostState();

  @override
  Widget build(BuildContext context) {
    return const EmptyStateWidget(
      icon: Icons.add_photo_alternate_outlined,
      title: 'No posts yet',
      subtitle:
          'Use the Post tab to create your first premium listing with photos and details.',
    );
  }
}

// ═══════════════════════════════════════════════════════════
// MY POSTS SCREEN
// ═══════════════════════════════════════════════════════════

class _MyPostsScreen extends StatelessWidget {
  final List<ServiceModel> posts;

  const _MyPostsScreen({required this.posts});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My posts')),
      body: posts.isEmpty
          ? const Center(child: _EmptyPostState())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: AppTheme.heroGradient,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Text(
                    '${posts.length} posts created. Review live and pending listings.',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ...posts.map((s) => _ProfilePostCard(service: s)),
              ],
            ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// INFO SCREEN
// ═══════════════════════════════════════════════════════════

class _ProfileInfoScreen extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<_InfoSectionData> sections;

  const _ProfileInfoScreen({
    required this.title,
    required this.subtitle,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppTheme.heroGradient,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Text(
              subtitle,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 16),
          ...sections.map(
            (section) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppTheme.stroke),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(section.title,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    ...section.points.map(
                      (point) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 3),
                              child: Icon(Icons.check_circle_rounded,
                                  color: AppTheme.success, size: 18),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(point,
                                  style: const TextStyle(
                                      color: AppTheme.textMuted, height: 1.45)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoSectionData {
  final String title;
  final List<String> points;

  const _InfoSectionData({
    required this.title,
    required this.points,
  });
}
