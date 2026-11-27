import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hygen_technician/core/constants/colors.dart';
import 'package:hygen_technician/core/widgets/shimmer_widgets.dart';
import 'package:hygen_technician/features/home/presentation/bloc/home_bloc.dart';
import 'package:hygen_technician/features/home/presentation/bloc/home_event.dart';
import 'package:hygen_technician/features/home/presentation/bloc/home_state.dart';
import 'package:hygen_technician/features/home/presentation/pages/main_screen.dart';
import 'package:hygen_technician/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:hygen_technician/features/profile/presentation/bloc/profile_event.dart';
import 'package:hygen_technician/features/profile/presentation/bloc/profile_state.dart';
import 'package:hygen_technician/features/notifications/presentation/bloc/notification_bloc.dart';
import 'package:hygen_technician/features/notifications/presentation/bloc/notification_event.dart';
import 'package:hygen_technician/features/notifications/presentation/bloc/notification_state.dart';
import 'package:hygen_technician/features/notifications/presentation/pages/notifications_page.dart';
import 'package:hygen_technician/features/tasks/presentation/widgets/task_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late List<DateTime> _weekDays;
  int _selectedDayIndex = 0;

  @override
  void initState() {
    super.initState();
    _initWeekDays();
    context.read<HomeBloc>().add(const HomeFetchRequested());
    context.read<ProfileBloc>().add(const ProfileFetchRequested());
    context.read<NotificationBloc>().add(const NotificationUnreadCountFetchRequested());
  }

  void _initWeekDays() {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    _weekDays = List.generate(7, (i) => monday.add(Duration(days: i)));
    _selectedDayIndex = now.weekday - 1;
  }

  Future<void> _onRefresh() async {
    context.read<HomeBloc>().add(const HomeRefreshRequested());
    context.read<ProfileBloc>().add(const ProfileRefreshRequested());
    context.read<NotificationBloc>().add(const NotificationUnreadCountFetchRequested());
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _onRefresh,
          color: AppColors.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header (Safe against long technician names, prevents 1125px overflow)
                _buildHeader(textTheme),
                const SizedBox(height: 24),

                // Performance Card
                _buildPerformanceCard(textTheme),
                const SizedBox(height: 24),

                // Overview Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Overview',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        height: 20 / 16,
                        letterSpacing: -0.35,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          'Today',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Icon(
                          Icons.keyboard_arrow_down,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Overview Cards with BLoC and Shimmer
                BlocBuilder<HomeBloc, HomeState>(
                  builder: (context, state) {
                    if (state is HomeLoading) {
                      return const OverviewCardsShimmer();
                    }

                    final summary =
                        (state is HomeLoaded)
                            ? state.summary
                            : <String, dynamic>{};

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildOverviewCard(
                          (summary['assigned'] ?? 0).toString().padLeft(2, '0'),
                          'Assigned',
                          Icons.assignment_outlined,
                          Colors.blue,
                        ),
                        _buildOverviewCard(
                          (summary['in_progress'] ?? 0).toString().padLeft(
                            2,
                            '0',
                          ),
                          'In Progress',
                          Icons.sync,
                          Colors.orange,
                        ),
                        _buildOverviewCard(
                          (summary['completed'] ?? 0).toString().padLeft(
                            2,
                            '0',
                          ),
                          'Completed',
                          Icons.check_circle_outline,
                          AppColors.success,
                        ),
                        _buildOverviewCard(
                          (summary['not_started'] ?? summary['total'] ?? 0)
                              .toString()
                              .padLeft(2, '0'),
                          'Upcoming',
                          Icons.calendar_today_outlined,
                          Colors.purple,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),

                // Today's Tasks Header
                _buildSectionHeader(
                  'Today\'s Tasks',
                  textTheme,
                  onSeeAll: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const MainScreen(initialIndex: 1),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Today's Tasks Section with BLoC and Shimmer
                BlocBuilder<HomeBloc, HomeState>(
                  builder: (context, state) {
                    if (state is HomeLoading) {
                      return const TodayTasksSectionShimmer(count: 2);
                    }

                    if (state is HomeError) {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFF1F5F9)),
                        ),
                        child: Column(
                          children: [
                            Text(
                              state.message,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () {
                                context.read<HomeBloc>().add(
                                  const HomeFetchRequested(),
                                );
                              },
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      );
                    }

                    final tasks = (state is HomeLoaded) ? state.todayTasks : [];

                    if (tasks.isEmpty) {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 24,
                          horizontal: 16,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFF1F5F9)),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.assignment_turned_in_outlined,
                              size: 36,
                              color: AppColors.textSecondary.withValues(
                                alpha: 0.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'No tasks scheduled for today',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return Column(
                      children:
                          tasks
                              .map(
                                (task) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _buildTaskCardFromApi(task, textTheme),
                                ),
                              )
                              .toList(),
                    );
                  },
                ),
                const SizedBox(height: 24),

                // This Week's Task Header
                _buildSectionHeader(
                  'This Week\'s Task',
                  textTheme,
                  titleStyle: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    height: 28 / 16,
                    letterSpacing: -0.45,
                    color: const Color(0xFF0F172A),
                  ),
                  onSeeAll: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const MainScreen(initialIndex: 1),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Calendar View
                SizedBox(
                  height: 74,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _weekDays.length,
                    itemBuilder: (context, index) {
                      final dayDate = _weekDays[index];
                      const dayNames = [
                        'Mon',
                        'Tue',
                        'Wed',
                        'Thu',
                        'Fri',
                        'Sat',
                        'Sun',
                      ];
                      final dayName = dayNames[dayDate.weekday - 1];
                      final isSelected = index == _selectedDayIndex;

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedDayIndex = index;
                          });
                          context.read<HomeBloc>().add(
                            HomeDateSelected(dayDate),
                          );
                        },
                        child: Container(
                          width: 50,
                          height: 73.6,
                          margin: const EdgeInsets.only(right: 10),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color:
                                isSelected
                                    ? AppColors.primary
                                    : const Color(0xFFFFFFFF),
                            borderRadius: BorderRadius.circular(10),
                            border:
                                isSelected
                                    ? null
                                    : Border.all(
                                      color: const Color(0xFFF1F5F9),
                                      width: 1,
                                    ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                dayName,
                                style: TextStyle(
                                  color:
                                      isSelected
                                          ? Colors.white
                                          : AppColors.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                '${dayDate.day}',
                                style: TextStyle(
                                  color:
                                      isSelected
                                          ? Colors.white
                                          : const Color(0xFF0F172A),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                isSelected ? 'Selected' : 'View',
                                style: TextStyle(
                                  color:
                                      isSelected
                                          ? Colors.white.withValues(alpha: 0.8)
                                          : AppColors.textSecondary,
                                  fontSize: 8,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),

                // Selected Date Tasks with Shimmer & State
                BlocBuilder<HomeBloc, HomeState>(
                  builder: (context, state) {
                    if (state is HomeLoading) {
                      return const TodayTasksSectionShimmer(count: 1);
                    }

                    if (state is HomeLoaded) {
                      if (state.isDateLoading) {
                        return const TodayTasksSectionShimmer(count: 1);
                      }

                      if (state.selectedDateTasks.isEmpty) {
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            vertical: 24,
                            horizontal: 16,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFF1F5F9)),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 32,
                                color: AppColors.textSecondary.withValues(
                                  alpha: 0.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'No tasks scheduled for this day',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return Column(
                        children:
                            state.selectedDateTasks
                                .map(
                                  (task) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _buildTaskCardFromApi(
                                      task,
                                      textTheme,
                                    ),
                                  ),
                                )
                                .toList(),
                      );
                    }

                    return const SizedBox.shrink();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Header widget wrapped in Expanded with text ellipsis to prevent overflow
  Widget _buildHeader(TextTheme textTheme) {
    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, profileState) {
        String displayName = 'Technician';
        if (profileState is ProfileLoaded) {
          final data = profileState.profileData;
          final name = data['full_name'] ?? data['name'] ?? data['username'];
          if (name != null && name.toString().trim().isNotEmpty) {
            displayName = name.toString().trim();
          }
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Good morning,',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$displayName 👋',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      height: 36 / 22,
                      letterSpacing: -0.75,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Let\'s keep our customers happy.',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Row(
              children: [
                BlocBuilder<NotificationBloc, NotificationState>(
                  builder: (context, state) {
                    final unreadCount = state.unreadCount;

                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        InkWell(
                          onTap: () {
                            Navigator.of(context)
                                .push(
                                  MaterialPageRoute(
                                    builder: (_) => const NotificationsPage(),
                                  ),
                                )
                                .then((_) {
                                  if (context.mounted) {
                                    context.read<NotificationBloc>().add(
                                          const NotificationUnreadCountFetchRequested(),
                                        );
                                  }
                                });
                          },
                          customBorder: const CircleBorder(),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: const Icon(
                              Icons.notifications_none,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (unreadCount > 0)
                          Positioned(
                            right: -2,
                            top: -2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 18,
                                minHeight: 18,
                              ),
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  unreadCount > 99 ? '99+' : '$unreadCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  String _formatPoints(dynamic val) {
    if (val == null) return '0';
    final numVal = double.tryParse(val.toString());
    if (numVal == null) return val.toString();
    if (numVal == numVal.toInt()) {
      final intVal = numVal.toInt();
      final s = intVal.abs().toString();
      final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
      final formatted = s.replaceAllMapped(reg, (Match m) => '${m[1]},');
      return intVal < 0 ? '-$formatted' : formatted;
    }
    return numVal.toStringAsFixed(1);
  }

  Widget _buildPerformanceCard(TextTheme textTheme) {
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {
        if (state is HomeLoading) {
          return const PerformanceCardShimmer();
        }

        final pointsSummary =
            (state is HomeLoaded) ? state.pointsSummary : <String, dynamic>{};

        final dynamic rawTotal =
            pointsSummary['total_points'] ??
            pointsSummary['monthly_net_points'] ??
            pointsSummary['current_monthly_earned_points'] ??
            0;
        final String totalPts = '${_formatPoints(rawTotal)} pts';

        final dynamic rawEarned =
            pointsSummary['current_monthly_earned_points'] ??
            pointsSummary['monthly_points_breakdown']?['base_points'] ??
            pointsSummary['total_points'] ??
            0;
        final String earnedPts = '+${_formatPoints(rawEarned)}';

        final dynamic rawNegative =
            pointsSummary['monthly_negative_points'] ??
            pointsSummary['negative_points'] ??
            pointsSummary['total_negative_points'] ??
            pointsSummary['monthly_points_breakdown']?['penalty_points'] ??
            0;
        final double negDouble =
            (double.tryParse(rawNegative.toString()) ?? 0.0).abs();
        final String negativePts = '-${_formatPoints(negDouble)}';

        final periodLabel =
            pointsSummary['period']?['label']?.toString() ??
            pointsSummary['period']?['month_name']?.toString();

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.blue.shade100),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.star, color: Colors.white),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your Performance',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          totalPts,
                          style: textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Icon(
                        Icons.bar_chart,
                        color: AppColors.primary,
                        size: 32,
                      ),
                      Text(
                        periodLabel != null && periodLabel.isNotEmpty
                            ? periodLabel
                            : 'Keep up the work!',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Wrap with Wrap to prevent right side overflow on small devices
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildStatChip(
                        Icons.arrow_upward,
                        earnedPts,
                        'Earned',
                        AppColors.success,
                        Colors.green.shade50,
                      ),
                      const SizedBox(width: 10),
                      _buildStatChip(
                        Icons.arrow_downward,
                        negativePts,
                        'Negative',
                        Colors.red,
                        Colors.red.shade50,
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const MainScreen(initialIndex: 2),
                        ),
                      );
                    },
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Leaderboard',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward,
                          size: 16,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatChip(
    IconData icon,
    String value,
    String label,
    Color color,
    Color bgColor,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOverviewCard(
    String count,
    String label,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        height: 97,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  count,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    height: 1.1,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                    height: 1.1,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    String title,
    TextTheme textTheme, {
    TextStyle? titleStyle,
    VoidCallback? onSeeAll,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style:
              titleStyle ??
              GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 20 / 16,
                letterSpacing: -0.35,
                color: const Color(0xFF1E293B),
              ),
        ),
        TextButton(
          onPressed: onSeeAll,
          child: const Row(
            children: [
              Text(
                'See All',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Icon(Icons.chevron_right, color: AppColors.primary, size: 18),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTaskCardFromApi(dynamic taskItem, TextTheme textTheme) {
    if (taskItem is! Map) {
      return const SizedBox.shrink();
    }
    return TaskCard(task: Map<String, dynamic>.from(taskItem));
  }
}

