import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// Base shimmer effect wrapper with consistent theme colors
class AppShimmer extends StatelessWidget {
  final Widget child;
  final Color? baseColor;
  final Color? highlightColor;

  const AppShimmer({
    super.key,
    required this.child,
    this.baseColor,
    this.highlightColor,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: baseColor ?? const Color(0xFFE2E8F0),
      highlightColor: highlightColor ?? const Color(0xFFF8FAFC),
      child: child,
    );
  }
}

/// Generic rounded rectangle shimmer box
class ShimmerBox extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry? margin;

  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 8,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Generic circular shimmer widget
class ShimmerCircle extends StatelessWidget {
  final double size;
  final EdgeInsetsGeometry? margin;

  const ShimmerCircle({
    super.key,
    required this.size,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      margin: margin,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
    );
  }
}

/// Shimmer skeleton for Performance Card
class PerformanceCardShimmer extends StatelessWidget {
  const PerformanceCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Container(
        height: 140,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}

/// Shimmer skeleton for Overview 4-Card row
class OverviewCardsShimmer extends StatelessWidget {
  const OverviewCardsShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(4, (index) {
          return Container(
            width: 80,
            height: 85,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
          );
        }),
      ),
    );
  }
}

/// Shimmer skeleton matching real Task Cards
class TaskCardShimmer extends StatelessWidget {
  const TaskCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row with status badge & ID
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    ShimmerBox(width: 80, height: 22, borderRadius: 12),
                    SizedBox(width: 8),
                    ShimmerBox(width: 60, height: 22, borderRadius: 12),
                  ],
                ),
                ShimmerBox(width: 45, height: 20, borderRadius: 8),
              ],
            ),
            SizedBox(height: 12),
            // Title
            ShimmerBox(width: 220, height: 16, borderRadius: 6),
            SizedBox(height: 8),
            // Product subtitle
            ShimmerBox(width: 160, height: 13, borderRadius: 4),
            SizedBox(height: 12),
            Divider(height: 1, color: Color(0xFFE2E8F0)),
            SizedBox(height: 12),
            // Details row: Customer & Location
            Row(
              children: [
                ShimmerCircle(size: 16),
                SizedBox(width: 8),
                ShimmerBox(width: 100, height: 12),
                Spacer(),
                ShimmerCircle(size: 16),
                SizedBox(width: 8),
                ShimmerBox(width: 120, height: 12),
              ],
            ),
            SizedBox(height: 12),
            // Time and phone row
            Row(
              children: [
                ShimmerCircle(size: 16),
                SizedBox(width: 8),
                ShimmerBox(width: 90, height: 12),
                Spacer(),
                ShimmerBox(width: 70, height: 28, borderRadius: 8),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Shimmer skeleton for Home Page Today's Tasks section
class TodayTasksSectionShimmer extends StatelessWidget {
  final int count;
  const TodayTasksSectionShimmer({super.key, this.count = 2});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(count, (_) => const TaskCardShimmer()),
    );
  }
}

/// Shimmer skeleton for Horizontal Weekly Calendar
class CalendarWeekShimmer extends StatelessWidget {
  const CalendarWeekShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: SizedBox(
        height: 75,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 7,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, __) => Container(
            width: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shimmer for the entire Tasks Page
class TaskListShimmer extends StatelessWidget {
  final int count;
  const TaskListShimmer({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Filter pills shimmer
        AppShimmer(
          child: SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 5,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, index) => Container(
                width: index == 0 ? 80 : 95,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Task card skeletons
        Expanded(
          child: ListView.builder(
            itemCount: count,
            physics: const NeverScrollableScrollPhysics(),
            itemBuilder: (_, __) => const TaskCardShimmer(),
          ),
        ),
      ],
    );
  }
}

/// Shimmer for the Profile Page
class ProfileShimmer extends StatelessWidget {
  const ProfileShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            // Avatar
            const Center(child: ShimmerCircle(size: 90)),
            const SizedBox(height: 16),
            // Name
            const Center(child: ShimmerBox(width: 180, height: 22, borderRadius: 6)),
            const SizedBox(height: 8),
            // ID / Role
            const Center(child: ShimmerBox(width: 110, height: 14, borderRadius: 4)),
            const SizedBox(height: 24),
            // Stats card
            Container(
              height: 80,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            const SizedBox(height: 24),
            // Section 1
            Container(
              height: 180,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            const SizedBox(height: 16),
            // Section 2
            Container(
              height: 140,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shimmer for the Leaderboard Page
class LeaderboardShimmer extends StatelessWidget {
  const LeaderboardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const SizedBox(height: 16),
            // Top performers podium
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Container(
                    height: 160,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    height: 190,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    height: 140,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // User summary card
            Container(
              height: 80,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            const SizedBox(height: 24),
            // List items
            ...List.generate(4, (_) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              height: 65,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
            )),
          ],
        ),
      ),
    );
  }
}
