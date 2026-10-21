import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hygen_technician/core/constants/colors.dart';
import 'package:hygen_technician/core/widgets/shimmer_widgets.dart';
import 'package:hygen_technician/features/leaderboard/presentation/bloc/leaderboard_bloc.dart';
import 'package:hygen_technician/features/leaderboard/presentation/bloc/leaderboard_event.dart';
import 'package:hygen_technician/features/leaderboard/presentation/bloc/leaderboard_state.dart';

class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    context.read<LeaderboardBloc>().add(LeaderboardFetchRequested(
          month: now.month,
          year: now.year,
        ));
  }

  String _formatPoints(dynamic val) {
    if (val == null) return '0';
    double? d = double.tryParse(val.toString());
    if (d == null) return val.toString();
    if (d == d.roundToDouble()) {
      return d.toInt().toString();
    }
    return d.toStringAsFixed(1);
  }

  String _formatDate(dynamic dateStr) {
    if (dateStr == null || dateStr.toString().isEmpty) return '';
    try {
      final dt = DateTime.parse(dateStr.toString()).toLocal();
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ];
      final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      final min = dt.minute.toString().padLeft(2, '0');
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $hour:$min $ampm';
    } catch (_) {
      return dateStr.toString();
    }
  }

  void _showPeriodMenu(
    BuildContext context,
    String currentPeriod,
    int? currentMonth,
    int? currentYear,
  ) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];

    final now = DateTime.now();
    final List<Map<String, dynamic>> periodOptions = [];

    // Current month
    periodOptions.add({
      'title': '${months[now.month - 1]} ${now.year} (Current)',
      'label': '${months[now.month - 1]} ${now.year}',
      'month': now.month,
      'year': now.year,
    });

    // Previous 5 months
    for (int i = 1; i <= 5; i++) {
      int m = now.month - i;
      int y = now.year;
      while (m <= 0) {
        m += 12;
        y -= 1;
      }
      periodOptions.add({
        'title': '${months[m - 1]} $y',
        'label': '${months[m - 1]} $y',
        'month': m,
        'year': y,
      });
    }

    // All time option
    periodOptions.add({
      'title': 'All Time',
      'label': 'All Time',
      'month': null,
      'year': null,
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.75,
            ),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Select Leaderboard Period',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: periodOptions.map((opt) {
                          final isSelected = (opt['month'] == currentMonth &&
                                  opt['year'] == currentYear) ||
                              (opt['month'] == null &&
                                  opt['label'] == currentPeriod);

                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            leading: Icon(
                              Icons.calendar_today_outlined,
                              size: 20,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                            title: Text(
                              opt['title'] as String,
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                              ),
                            ),
                            trailing: isSelected
                                ? const Icon(Icons.check_circle,
                                    color: AppColors.primary)
                                : null,
                            onTap: () {
                              Navigator.pop(ctx);
                              context.read<LeaderboardBloc>().add(
                                    LeaderboardPeriodChanged(
                                      period: opt['label'] as String,
                                      month: opt['month'] as int?,
                                      year: opt['year'] as int?,
                                    ),
                                  );
                            },
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showPointsHistoryModal(
    BuildContext context,
    Map<String, dynamic>? pointsData,
    Map<String, dynamic> mySummary,
  ) {
    final historyList = (pointsData?['history'] is List)
        ? (pointsData!['history'] as List)
        : <dynamic>[];

    final totalPoints =
        pointsData?['total_points'] ?? mySummary['points'] ?? 0;
    final thisMonthPoints =
        pointsData?['this_month_points'] ?? mySummary['monthly_points'] ?? 0;
    final todayPoints = pointsData?['today_points'] ?? 0;
    final tasksCompleted =
        pointsData?['total_tasks_completed'] ?? mySummary['tasks_completed'] ?? 0;
    final period = pointsData?['period']?.toString() ?? 'Current Period';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          builder: (_, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Drag Handle & Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                    child: Column(
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Points Breakdown',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  period,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(ctx),
                              icon: const Icon(Icons.close, size: 20),
                              color: AppColors.textSecondary,
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 1, color: Color(0xFFF1F5F9)),

                  // Scrollable Content
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 16),
                      children: [
                        // Quick Stats Row
                        Row(
                          children: [
                            Expanded(
                              child: _buildPointStatCard(
                                title: "Today's Points",
                                value: _formatPoints(todayPoints),
                                icon: Icons.today_rounded,
                                iconColor: const Color(0xFF0284C7),
                                bgColor: const Color(0xFFF0F9FF),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildPointStatCard(
                                title: 'This Month',
                                value: _formatPoints(thisMonthPoints),
                                icon: Icons.calendar_month_rounded,
                                iconColor: AppColors.primary,
                                bgColor: AppColors.primary.withValues(alpha: 0.08),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildPointStatCard(
                                title: 'Total Points',
                                value: _formatPoints(totalPoints),
                                icon: Icons.stars_rounded,
                                iconColor: const Color(0xFFD97706),
                                bgColor: const Color(0xFFFEF3C7),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Tasks completed badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.task_alt_rounded,
                                    size: 18,
                                    color: AppColors.success,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Tasks Completed',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '$tasksCompleted',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Section Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Activity History',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${historyList.length} items',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // History Items or Empty State
                        if (historyList.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(32),
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.history_toggle_off_rounded,
                                  size: 48,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'No Point Activity Yet',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Complete site visits and tasks to earn points and view breakdown here.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        else
                          ...historyList.map((item) {
                            final rawItem = item as Map<String, dynamic>;
                            return _buildHistoryItemCard(rawItem);
                          }),

                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPointStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryItemCard(Map<String, dynamic> item) {
    final activityTitle = item['activity_type_display']?.toString() ??
        item['activity_type']?.toString() ??
        'Task Activity';
    final taskCode = item['task_code']?.toString() ?? '';
    final pointsEarned = _formatPoints(item['points_earned']);
    final basePoints = _formatPoints(item['base_points']);
    final bonusPoints = _formatPoints(item['bonus_points']);
    final penaltyPoints = _formatPoints(item['penalty_points']);
    final isLongTrip = item['is_long_trip'] == true;
    final isRepeated = item['is_repeated_complaint'] == true;
    final locationNote = item['location_note']?.toString() ?? '';
    final notes = item['notes']?.toString() ?? '';
    final createdAt = _formatDate(item['created_at']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Activity Title & Points Earned
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  activityTitle,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '+$pointsEarned pts',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.success,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // Task Code & Date
          Row(
            children: [
              if (taskCode.isNotEmpty) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    taskCode,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              if (createdAt.isNotEmpty)
                Text(
                  createdAt,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),

          const SizedBox(height: 10),

          // Badges Row: Base, Bonus, Penalty, Long trip
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _buildBadgeChip(
                label: 'Base: $basePoints',
                color: const Color(0xFF64748B),
                bgColor: const Color(0xFFF1F5F9),
              ),
              if (double.tryParse(bonusPoints) != null &&
                  double.parse(bonusPoints) > 0)
                _buildBadgeChip(
                  label: 'Bonus: +$bonusPoints',
                  color: const Color(0xFF059669),
                  bgColor: const Color(0xFFECFDF5),
                ),
              if (double.tryParse(penaltyPoints) != null &&
                  double.parse(penaltyPoints) > 0)
                _buildBadgeChip(
                  label: 'Penalty: -$penaltyPoints',
                  color: const Color(0xFFDC2626),
                  bgColor: const Color(0xFFFEF2F2),
                ),
              if (isLongTrip)
                _buildBadgeChip(
                  label: 'Long Trip',
                  icon: Icons.directions_car_outlined,
                  color: const Color(0xFF0284C7),
                  bgColor: const Color(0xFFF0F9FF),
                ),
              if (isRepeated)
                _buildBadgeChip(
                  label: 'Repeated Complaint',
                  icon: Icons.warning_amber_rounded,
                  color: const Color(0xFFD97706),
                  bgColor: const Color(0xFFFEF3C7),
                ),
            ],
          ),

          if (locationNote.isNotEmpty || notes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (locationNote.isNotEmpty)
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          locationNote,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  if (locationNote.isNotEmpty && notes.isNotEmpty)
                    const SizedBox(height: 4),
                  if (notes.isNotEmpty)
                    Text(
                      notes,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBadgeChip({
    required String label,
    IconData? icon,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: BlocBuilder<LeaderboardBloc, LeaderboardState>(
          builder: (context, state) {
            String period = 'This Month';
            int? selectedMonth;
            int? selectedYear;

            if (state is LeaderboardLoaded) {
              period = state.period;
              selectedMonth = state.selectedMonth;
              selectedYear = state.selectedYear;
            }

            if (state is LeaderboardLoading || state is LeaderboardInitial) {
              return Column(
                children: [
                  _buildHeader(period, selectedMonth, selectedYear),
                  const Expanded(child: LeaderboardShimmer()),
                ],
              );
            }

            if (state is LeaderboardError) {
              return Column(
                children: [
                  _buildHeader(period, selectedMonth, selectedYear),
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.error_outline_rounded,
                                size: 48,
                                color: Colors.red,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Unable to load leaderboard',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              state.message,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton.icon(
                              onPressed: () {
                                final now = DateTime.now();
                                context.read<LeaderboardBloc>().add(
                                      LeaderboardFetchRequested(
                                        month: selectedMonth ?? now.month,
                                        year: selectedYear ?? now.year,
                                      ),
                                    );
                              },
                              icon: const Icon(Icons.refresh, size: 18),
                              label: const Text('Try Again'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 24, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }

            if (state is LeaderboardLoaded) {
              final loaded = state;
              final leaderboard = loaded.leaderboard;
              final mySummary = loaded.mySummary;
              final pointsData = loaded.pointsData;

              return RefreshIndicator(
                onRefresh: () async {
                  context
                      .read<LeaderboardBloc>()
                      .add(const LeaderboardRefreshRequested());
                },
                color: AppColors.primary,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    children: [
                      _buildHeader(loaded.period, loaded.selectedMonth,
                          loaded.selectedYear),
                      const SizedBox(height: 16),
                      if (leaderboard.isNotEmpty) ...[
                        _buildTopPerformers(leaderboard),
                        const SizedBox(height: 24),
                      ],
                      _buildUserSummary(
                          mySummary, pointsData, leaderboard.length),
                      const SizedBox(height: 24),
                      _buildLeaderboardList(leaderboard),
                      const SizedBox(height: 24),
                      _buildMotivationCard(),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              );
            }

            return Column(
              children: [
                _buildHeader(period, selectedMonth, selectedYear),
                const Expanded(child: LeaderboardShimmer()),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(
    String period,
    int? currentMonth,
    int? currentYear,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Leaderboard',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Top performers who make a difference!',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => _showPeriodMenu(
              context,
              period,
              currentMonth,
              currentYear,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
                border:
                    Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_month_outlined,
                    color: AppColors.primary,
                    size: 15,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    period,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    color: AppColors.primary,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopPerformers(List<dynamic> leaderboard) {
    final top1 = leaderboard.where((item) => item['rank'] == 1).firstOrNull ??
        (leaderboard.isNotEmpty ? leaderboard[0] : null);
    final top2 = leaderboard.where((item) => item['rank'] == 2).firstOrNull ??
        (leaderboard.length > 1 ? leaderboard[1] : null);
    final top3 = leaderboard.where((item) => item['rank'] == 3).firstOrNull ??
        (leaderboard.length > 2 ? leaderboard[2] : null);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Rank 2 (Left)
          Expanded(
            child: top2 != null
                ? _buildTopPerformerCard(
                    rank: 2,
                    item: top2 as Map<String, dynamic>,
                    isFirst: false,
                    height: 190,
                  )
                : const SizedBox(height: 190),
          ),
          const SizedBox(width: 12),

          // Rank 1 (Center)
          Expanded(
            child: top1 != null
                ? _buildTopPerformerCard(
                    rank: 1,
                    item: top1 as Map<String, dynamic>,
                    isFirst: true,
                    height: 215,
                  )
                : const SizedBox(height: 215),
          ),
          const SizedBox(width: 12),

          // Rank 3 (Right)
          Expanded(
            child: top3 != null
                ? _buildTopPerformerCard(
                    rank: 3,
                    item: top3 as Map<String, dynamic>,
                    isFirst: false,
                    height: 190,
                  )
                : const SizedBox(height: 190),
          ),
        ],
      ),
    );
  }

  Widget _buildTopPerformerCard({
    required int rank,
    required Map<String, dynamic> item,
    required bool isFirst,
    required double height,
  }) {
    Color badgeColor;
    Color borderColor;
    if (rank == 1) {
      badgeColor = const Color(0xFFF59E0B);
      borderColor = const Color(0xFFF59E0B);
    } else if (rank == 2) {
      badgeColor = const Color(0xFF94A3B8);
      borderColor = const Color(0xFFCBD5E1);
    } else {
      badgeColor = const Color(0xFFD97706);
      borderColor = const Color(0xFFFDBA74);
    }

    final name = item['name']?.toString() ?? 'Technician';
    final points =
        _formatPoints(item['points'] ?? item['monthly_points'] ?? 0);
    final tasks = item['tasks_completed'] ?? 0;
    final isMe = item['is_me'] == true;
    final serviceArea = item['service_area']?.toString() ?? '';

    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isFirst
              ? borderColor.withValues(alpha: 0.6)
              : isMe
                  ? AppColors.primary.withValues(alpha: 0.4)
                  : const Color(0xFFF1F5F9),
          width: isFirst || isMe ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isFirst
                ? const Color(0xFFF59E0B).withValues(alpha: 0.15)
                : Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Technician Avatar (Using initials / icon, no images)
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              TechnicianAvatar(
                name: name,
                rank: rank,
                radius: isFirst ? 28 : 24,
                isMe: isMe,
              ),

              // Crown on top of Rank 1
              if (isFirst)
                const Positioned(
                  top: -16,
                  child: Icon(
                    Icons.emoji_events_rounded,
                    color: Color(0xFFF59E0B),
                    size: 20,
                  ),
                ),

              // Rank Number Badge
              Positioned(
                bottom: -8,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: badgeColor.withValues(alpha: 0.4),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    rank.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Name
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  name,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: isFirst ? 13 : 12,
                    color: isMe ? AppColors.primary : AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isMe) ...[
                const SizedBox(width: 3),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'You',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),

          if (serviceArea.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              serviceArea,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],

          const SizedBox(height: 6),

          // Points
          Text(
            points,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: isFirst ? 20 : 17,
              color: AppColors.textPrimary,
              height: 1.1,
            ),
          ),
          const Text(
            'Points',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              height: 1.0,
            ),
          ),

          const SizedBox(height: 8),

          // Tasks Count Chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isFirst
                  ? const Color(0xFFFEF3C7)
                  : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.assignment_outlined,
                  size: 11,
                  color: isFirst
                      ? const Color(0xFFB45309)
                      : const Color(0xFF64748B),
                ),
                const SizedBox(width: 4),
                Text(
                  '$tasks Tasks',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isFirst
                        ? const Color(0xFFB45309)
                        : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserSummary(
    Map<String, dynamic> mySummary,
    Map<String, dynamic>? pointsData,
    int totalParticipants,
  ) {
    final rank = mySummary['rank']?.toString() ?? '-';
    final points = _formatPoints(
      mySummary['points'] ??
          mySummary['monthly_points'] ??
          pointsData?['total_points'] ??
          0,
    );
    final tasks =
        mySummary['tasks_completed'] ?? pointsData?['total_tasks_completed'] ?? 0;
    final serviceArea = mySummary['service_area']?.toString() ?? '';
    final employeeId = mySummary['employee_id']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Rank Column
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your Rank',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '#$rank',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (totalParticipants > 0) ...[
                        const SizedBox(width: 4),
                        Text(
                          'out of $totalParticipants',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),

              // Center Star Badge
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.star, color: AppColors.primary),
              ),

              // Points Column
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Your Points',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    points,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$tasks Tasks done',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),

          if (serviceArea.isNotEmpty || employeeId.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (employeeId.isNotEmpty) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      employeeId,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (serviceArea.isNotEmpty)
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        serviceArea,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],

          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 14),

          // History Tap Row
          InkWell(
            onTap: () => _showPointsHistoryModal(
              context,
              pointsData,
              mySummary,
            ),
            borderRadius: BorderRadius.circular(8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Want to review your point breakdown?',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 15,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'History',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardList(List<dynamic> leaderboard) {
    if (leaderboard.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: Column(
          children: [
            Icon(
              Icons.military_tech_outlined,
              size: 40,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 12),
            const Text(
              'No rankings yet for this period',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Technician rankings will appear once tasks are completed.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Text(
                    '#',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  flex: 4,
                  child: Text(
                    'TECHNICIAN',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'TASKS',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'POINTS',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: leaderboard.length,
            separatorBuilder: (context, index) =>
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
            itemBuilder: (context, index) {
              final raw = leaderboard[index];
              final item =
                  (raw is Map<String, dynamic>) ? raw : <String, dynamic>{};
              return _buildLeaderboardRow(item);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardRow(Map<String, dynamic> item) {
    final bool isYou = item['is_me'] == true;
    final int rank = item['rank'] is int
        ? item['rank'] as int
        : int.tryParse(item['rank']?.toString() ?? '') ?? 0;
    final String name = item['name']?.toString() ?? 'Technician';
    final String serviceArea = item['service_area']?.toString() ?? '';
    final tasks = item['tasks_completed'] ?? 0;
    final points =
        _formatPoints(item['points'] ?? item['monthly_points'] ?? 0);

    Color rankColor = AppColors.textSecondary;
    if (rank == 1) {
      rankColor = const Color(0xFFF59E0B);
    } else if (rank == 2) {
      rankColor = const Color(0xFF94A3B8);
    } else if (rank == 3) {
      rankColor = const Color(0xFFD97706);
    }
    if (isYou) rankColor = AppColors.primary;

    return Container(
      color: isYou
          ? AppColors.primary.withValues(alpha: 0.05)
          : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Rank column
          SizedBox(
            width: 28,
            child: rank <= 3 && rank > 0
                ? Icon(
                    Icons.military_tech_rounded,
                    size: 20,
                    color: rankColor,
                  )
                : Text(
                    rank.toString(),
                    style: TextStyle(
                      color: rankColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
          ),
          const SizedBox(width: 12),

          // Avatar + Name + Service Area
          Expanded(
            flex: 4,
            child: Row(
              children: [
                TechnicianAvatar(
                  name: name,
                  rank: rank,
                  radius: 17,
                  isMe: isYou,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              style: TextStyle(
                                fontWeight:
                                    isYou ? FontWeight.bold : FontWeight.w600,
                                color: isYou
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                                fontSize: 13,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isYou) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'You',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (serviceArea.isNotEmpty)
                        Text(
                          serviceArea,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Tasks Column
          Expanded(
            flex: 2,
            child: Text(
              '$tasks tasks',
              style: TextStyle(
                fontWeight: isYou ? FontWeight.bold : FontWeight.w500,
                color: isYou ? AppColors.primary : AppColors.textPrimary,
                fontSize: 12,
              ),
            ),
          ),

          // Points Column
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                '$points pts',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isYou ? AppColors.primary : AppColors.textPrimary,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMotivationCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.successBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                ),
              ],
            ),
            child: const Icon(
              Icons.emoji_events,
              color: Color(0xFFF59E0B),
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Keep Going!',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Complete more site visits to climb higher on the leaderboard and earn exciting rewards!',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom Technician Avatar that displays clean initials and rank-based accents
/// without relying on external placeholder images.
class TechnicianAvatar extends StatelessWidget {
  final String name;
  final int? rank;
  final double radius;
  final bool isMe;

  const TechnicianAvatar({
    super.key,
    required this.name,
    this.rank,
    this.radius = 24,
    this.isMe = false,
  });

  String _getInitials(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return 'T';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    Color bgStart;
    Color bgEnd;
    Color textColor;

    if (rank == 1) {
      bgStart = const Color(0xFFFEF3C7);
      bgEnd = const Color(0xFFFDE68A);
      textColor = const Color(0xFFB45309);
    } else if (rank == 2) {
      bgStart = const Color(0xFFF1F5F9);
      bgEnd = const Color(0xFFE2E8F0);
      textColor = const Color(0xFF475569);
    } else if (rank == 3) {
      bgStart = const Color(0xFFFFEDD5);
      bgEnd = const Color(0xFFFED7AA);
      textColor = const Color(0xFFC2410C);
    } else if (isMe) {
      bgStart = AppColors.primary.withValues(alpha: 0.15);
      bgEnd = AppColors.primary.withValues(alpha: 0.25);
      textColor = AppColors.primary;
    } else {
      bgStart = const Color(0xFFEEF2F6);
      bgEnd = const Color(0xFFE2E8F0);
      textColor = const Color(0xFF475569);
    }

    final initials = _getInitials(name);

    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bgStart, bgEnd],
        ),
        border: Border.all(
          color: isMe
              ? AppColors.primary
              : (rank != null && rank! <= 3)
                  ? textColor.withValues(alpha: 0.3)
                  : Colors.white,
          width: isMe ? 2 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          color: textColor,
          fontSize: radius * 0.72,
          fontWeight: FontWeight.bold,
          letterSpacing: -0.5,
        ),
      ),
    );
  }
}
