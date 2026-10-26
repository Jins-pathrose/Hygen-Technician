import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hygen_technician/core/constants/colors.dart';
import 'package:hygen_technician/core/update/app_update.dart';
import 'package:hygen_technician/core/widgets/shimmer_widgets.dart';
import 'package:hygen_technician/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hygen_technician/features/auth/presentation/bloc/auth_event.dart';
import 'package:hygen_technician/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:hygen_technician/features/profile/presentation/bloc/profile_event.dart';
import 'package:hygen_technician/features/profile/presentation/bloc/profile_state.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const Color _danger = Color(0xFFEF4444);
  static const Color _divider = Color(0xFFF1F5F9);
  static const Color _cardBorder = Color(0xFFE9EEF5);
  static const Color _iconBg = Color(0xFFF1F5F9);
  static const Color _muted = Color(0xFF94A3B8);

  @override
  void initState() {
    super.initState();
    context.read<ProfileBloc>().add(const ProfileFetchRequested());
  }

  // ───────────────────────── Logout dialog ─────────────────────────

  Future<void> _showLogoutConfirmation() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 64,
                  width: 64,
                  decoration: BoxDecoration(
                    color: _danger.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.logout_rounded,
                    color: _danger,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Log out?',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'You will need to sign in again to see your jobs and schedule.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: _danger,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Log out',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirm == true && mounted) {
      context.read<AuthBloc>().add(const AuthLogoutRequested());
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
    }
  }

  // ───────────────────────── Build ─────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: BlocBuilder<ProfileBloc, ProfileState>(
          builder: (context, state) {
            if (state is ProfileLoading) {
              return const ProfileShimmer();
            }

            if (state is ProfileError) {
              return _buildError(state.message);
            }

            final Map<String, dynamic> profileData =
                (state is ProfileLoaded)
                    ? state.profileData
                    : <String, dynamic>{};

            return Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      context.read<ProfileBloc>().add(
                        const ProfileRefreshRequested(),
                      );
                    },
                    color: AppColors.primary,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      child: Column(
                        children: [
                          _buildProfileCard(profileData),
                          const SizedBox(height: 16),
                          _buildPersonalInfoCard(profileData),
                          const SizedBox(height: 16),
                          _buildSupportCard(),
                          const SizedBox(height: 24),
                          _buildLogoutButton(),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 72,
              width: 72,
              decoration: BoxDecoration(
                color: _danger.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 34,
                color: _danger,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Could not load your profile',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                context.read<ProfileBloc>().add(const ProfileFetchRequested());
              },
              icon: const Icon(Icons.refresh_rounded, size: 20),
              label: const Text('Try again'),
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── Top bar ─────────────────────────

  Widget _buildTopBar() {
    final bool canPop = Navigator.of(context).canPop();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          if (canPop)
            InkWell(
              onTap: () => Navigator.of(context).maybePop(),
              borderRadius: BorderRadius.circular(20),
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 20,
                  color: AppColors.textPrimary,
                ),
              ),
            )
          else
            const SizedBox(width: 8),
          const SizedBox(width: 8),
          const Text(
            'Profile',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────────── Profile card ─────────────────────────

  Widget _buildProfileCard(Map<String, dynamic> profileData) {
    final String name =
        (profileData['full_name'] ?? profileData['name'] ?? 'Technician')
            .toString();
    final String jobRole = (profileData['job_role'] ?? 'Technician').toString();
    final String employeeId = (profileData['employee_id'] ?? 'N/A').toString();
    final String? imageUrl =
        (profileData['profile_image'] ?? profileData['photo'])?.toString();
    // Adjust this key to whatever your API returns for availability.
    final bool available = profileData['is_available'] != false;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      decoration: _cardDecoration(radius: 28),
      child: Column(
        children: [
          _buildAvatar(imageUrl),
          const SizedBox(height: 16),
          Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$jobRole | HYGEN',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              _buildPill(
                label: 'ID: $employeeId',
                color: AppColors.primary,
                background: AppColors.primary.withValues(alpha: 0.1),
              ),
              _buildPill(
                label: available ? 'Available' : 'Unavailable',
                color: available ? AppColors.success : _danger,
                background:
                    available
                        ? AppColors.successBackground
                        : _danger.withValues(alpha: 0.1),
                showDot: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(String? imageUrl) {
    final bool hasImage = imageUrl != null && imageUrl.isNotEmpty;

    final Widget fallback = Container(
      color: AppColors.primary.withValues(alpha: 0.1),
      child: const Icon(
        Icons.engineering_rounded,
        size: 44,
        color: AppColors.primary,
      ),
    );

    return Container(
      height: 84,
      width: 84,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.primary, width: 2.5),
      ),
      child: ClipOval(
        child:
            hasImage
                ? Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => fallback,
                )
                : fallback,
      ),
    );
  }

  Widget _buildPill({
    required String label,
    required Color color,
    required Color background,
    bool showDot = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              height: 8,
              width: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────────── Personal information ─────────────────────────

  Widget _buildPersonalInfoCard(Map<String, dynamic> profileData) {
    String v(String key) {
      final dynamic value = profileData[key];
      if (value == null || value.toString().trim().isEmpty) return '-';
      return value.toString();
    }

    return _buildSectionCard(
      title: 'Personal Information',
      children: [
        _buildInfoRow(Icons.mail_outline_rounded, 'Email', v('email')),
        _buildInfoRow(Icons.phone_outlined, 'Phone', v('phone')),
        _buildInfoRow(Icons.alternate_email_rounded, 'Username', v('username')),
        _buildInfoRow(Icons.badge_outlined, 'Emirates ID', v('emirates_id')),
        _buildInfoRow(
          Icons.event_outlined,
          'Emirates ID Expiry',
          v('emirates_id_expiry'),
        ),
        _buildInfoRow(Icons.flag_outlined, 'Nationality', v('nationality')),
      ],
    );
  }

  Widget _buildSupportCard() {
    return _buildSectionCard(
      title: 'Support',
      children: [
        _buildActionRow(
          icon: Icons.help_outline_rounded,
          title: 'Help & support',
          subtitle: 'FAQ and contact information',
          onTap: () {},
        ),
        _buildActionRow(
          icon: Icons.system_update_rounded,
          title: 'App update',
          subtitle: 'Check Google Play Store for updates',
          onTap: () {
            context.read<AppUpdateBloc>().add(
              const AppUpdateCheckRequested(forceCheck: true, isManual: true),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSectionCard({
    required String title,
    required List<Widget> children,
  }) {
    final List<Widget> rows = [];
    for (int i = 0; i < children.length; i++) {
      rows.add(children[i]);
      if (i != children.length - 1) {
        rows.add(
          const Divider(height: 1, thickness: 1, indent: 80, color: _divider),
        );
      }
    }

    return Container(
      width: double.infinity,
      decoration: _cardDecoration(radius: 28),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Material(
          color: Colors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const Divider(height: 1, thickness: 1, color: _divider),
              ...rows,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIconBox(IconData icon) {
    return Container(
      height: 40,
      width: 40,
      decoration: BoxDecoration(
        color: _iconBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: AppColors.primary, size: 18),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          _buildIconBox(icon),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            _buildIconBox(icon),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: _muted),
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration({required double radius}) {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: _cardBorder),
    );
  }

  // ───────────────────────── Logout ─────────────────────────

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: TextButton.icon(
        onPressed: _showLogoutConfirmation,
        icon: const Icon(Icons.logout_rounded, color: _danger, size: 20),
        label: const Text(
          'Log out',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _danger,
          ),
        ),
        style: TextButton.styleFrom(
          backgroundColor: _danger.withValues(alpha: 0.08),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
