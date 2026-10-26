import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hygen_technician/core/constants/colors.dart';
import 'package:hygen_technician/core/widgets/shimmer_widgets.dart';
import 'package:hygen_technician/features/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:hygen_technician/features/tasks/presentation/bloc/tasks_event.dart';
import 'package:hygen_technician/features/tasks/presentation/bloc/tasks_state.dart';
import 'package:hygen_technician/features/tasks/presentation/pages/task_checklist_page.dart';
import 'package:hygen_technician/features/tasks/presentation/pages/task_detail_page.dart';

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  // Design shows only these four filter chips.
  final List<String> _filters = [
    'All Tasks',
    'Pending',
    'Completed',
    'Cancelled',
  ];

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<TasksBloc>().add(const TasksFetchRequested());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFD),
      body: SafeArea(
        child: BlocBuilder<TasksBloc, TasksState>(
          builder: (context, state) {
            final selectedFilter =
                (state is TasksLoaded) ? state.selectedFilter : 'All Tasks';

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                _buildSearchBar(context),
                _buildFilters(context, selectedFilter),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      context.read<TasksBloc>().add(
                        const TasksRefreshRequested(),
                      );
                    },
                    color: AppColors.primary,
                    child: _buildBody(context, state),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, TasksState state) {
    if (state is TasksLoading) {
      return ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 4,
        itemBuilder: (_, __) => const TaskCardShimmer(),
      );
    }

    if (state is TasksError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: Color(0xFFEF4444),
              ),
              const SizedBox(height: 12),
              Text(
                state.message,
                style: const TextStyle(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  context.read<TasksBloc>().add(const TasksFetchRequested());
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final tasks = (state is TasksLoaded) ? state.filteredTasks : [];

    if (tasks.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.35,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.assignment_outlined,
                    size: 48,
                    color: AppColors.textSecondary.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'No tasks found',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      itemCount: tasks.length,
      separatorBuilder: (context, index) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final item = tasks[index];
        if (item is Map<String, dynamic>) {
          return TaskCard(task: item);
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Today’s Tasks',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 22,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Manage and track your tasks',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF3F8),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) {
                  setState(() {});
                  context.read<TasksBloc>().add(TasksSearchChanged(val));
                },
                decoration: InputDecoration(
                  hintText: 'Search by contract Id, customer or product',
                  hintStyle: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 12,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Color(0xFF94A3B8),
                    size: 20,
                  ),
                  suffixIcon:
                      _searchController.text.isNotEmpty
                          ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                              context.read<TasksBloc>().add(
                                const TasksSearchChanged(''),
                              );
                            },
                          )
                          : null,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  fillColor: Colors.transparent,
                  filled: true,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
    );
  }

  Widget _buildFilters(BuildContext context, String currentFilter) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      child: Row(
        children: List.generate(_filters.length, (index) {
          final filter = _filters[index];
          final isSelected = filter == currentFilter;

          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: GestureDetector(
              onTap: () {
                context.read<TasksBloc>().add(TasksFilterChanged(filter));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color:
                      isSelected ? AppColors.primary : const Color(0xFFEEF2F6),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    color: isSelected ? Colors.white : const Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class TaskCard extends StatelessWidget {
  final Map<String, dynamic> task;

  const TaskCard({super.key, required this.task});

  static const _months = [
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
    'Dec',
  ];

  /// "2026-09-10" -> "Sep 10, 2026". Falls back to the raw text.
  String _formatDate(String raw) {
    final d = DateTime.tryParse(raw);
    if (d == null) return raw;
    return '${_months[d.month - 1]} ${d.day}, ${d.year}';
  }

  /// Label shown on the badge (matches the design naming).
  String _badgeLabel(String type) {
    final lower = type.toLowerCase();
    if (lower.contains('amc') || lower.contains('fmc')) {
      return 'AMC/FMC Service';
    }
    if (lower.contains('psc') || lower.contains('complaint')) {
      return 'Complaint Service';
    }
    return type;
  }

  @override
  Widget build(BuildContext context) {
    final taskType =
        task['task_type_display']?.toString() ??
        (task['task_type'] == 'site_visit'
            ? 'Site Visit'
            : task['task_type'] == 'installation'
            ? 'Installation'
            : task['task_type'] == 'amc'
            ? 'AMC'
            : task['task_type'] == 'fmc'
            ? 'FMC'
            : task['task_type'] == 'psc'
            ? 'PSC'
            : task['taskType']?.toString() ?? 'Site Visit');

    final status =
        task['status_display']?.toString() ??
        (task['status'] == 'completed'
            ? 'Completed'
            : task['status'] == 'in_progress'
            ? 'In Progress'
            : task['status'] == 'assigned'
            ? 'Assigned'
            : task['status'] == 'not_started'
            ? 'Not Started'
            : task['status'] == 'cancelled'
            ? 'Cancelled'
            : task['status']?.toString() ?? 'Pending');

    Map<String, dynamic>? asMap(dynamic val) {
      if (val is Map<String, dynamic>) return val;
      if (val is Map) return Map<String, dynamic>.from(val);
      return null;
    }

    final customerDetails = asMap(task['customer_details']);
    final customer = asMap(task['customer']);
    final siteDetails = asMap(task['site_details']);
    final productDetails = asMap(task['product_details']);
    final product = asMap(task['product']);
    final scheduleDetails = asMap(task['schedule_details']);
    final contractDetails = asMap(task['contract_details']);
    final contract = asMap(task['contract']);

    final customerName =
        customerDetails?['customer_name']?.toString() ??
        customer?['customer_name']?.toString() ??
        siteDetails?['contact_person']?.toString() ??
        task['customerName']?.toString() ??
        'Customer';

    final customerPhone =
        customerDetails?['contact_number']?.toString() ??
        customerDetails?['whatsapp_number']?.toString() ??
        customer?['contact_number']?.toString() ??
        siteDetails?['contact_number']?.toString() ??
        task['customerPhone']?.toString() ??
        '';

    final productName =
        productDetails?['product_name']?.toString() ??
        product?['product_name']?.toString() ??
        task['productName']?.toString() ??
        'Commercial RO System';

    final siteArea = siteDetails?['area']?.toString();
    final city =
        customerDetails?['city']?.toString() ?? customer?['city']?.toString();
    final country =
        customerDetails?['country']?.toString() ??
        customer?['country']?.toString();
    final location =
        (siteArea != null && siteArea.trim().isNotEmpty)
            ? siteArea
            : [
              city,
              country,
            ].where((s) => s != null && s.trim().isNotEmpty).join(', ');

    final locationLink = siteDetails?['location_link']?.toString() ??
        customerDetails?['location_link']?.toString();

    final date =
        task['scheduled_date']?.toString() ??
        scheduleDetails?['scheduled_date']?.toString() ??
        task['date']?.toString() ??
        'Today';
    final displayDate = _formatDate(date);

    final taskId =
        contractDetails?['contract_code']?.toString() ??
        contract?['contract_code']?.toString() ??
        (task['id'] != null
            ? '#TS${task['id']}'
            : task['task_id'] != null
            ? '#TS${task['task_id']}'
            : '#TS1025');

    final dynamic rawPoints = task['points'] ?? task['points_earned'];
    String points = '+50';
    if (rawPoints is Map) {
      final earned =
          rawPoints['points_earned'] ??
          rawPoints['points'] ??
          rawPoints['total'] ??
          rawPoints['base_points'] ??
          rawPoints['value'];
      if (earned != null) {
        final s =
            earned
                .toString()
                .replaceAll(' Points', '')
                .replaceAll(' points', '')
                .trim();
        points = s.startsWith('+') || s.startsWith('-') ? s : '+$s';
      }
    } else if (rawPoints is num) {
      final formatted =
          rawPoints == rawPoints.roundToDouble()
              ? rawPoints.toInt().toString()
              : rawPoints.toStringAsFixed(1);
      points = '+$formatted';
    } else if (rawPoints != null) {
      final s =
          rawPoints
              .toString()
              .replaceAll(' Points', '')
              .replaceAll(' points', '')
              .trim();
      if (s.isNotEmpty) {
        points = s.startsWith('+') || s.startsWith('-') ? s : '+$s';
      }
    }

    final isCompleted = status.toLowerCase().contains('complete');

    return GestureDetector(
      onTap: () {
        if (isCompleted) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => TaskDetailPage(
                rawTaskId: task['id'] ?? task['task_id'],
                rawTask: task,
                taskId: taskId,
                customerName: customerName,
                customerPhone: customerPhone,
                customerLandline: customerDetails?['phone_number']?.toString() ??
                    customer?['phone_number']?.toString() ??
                    '',
                productName: productName,
                productCategory:
                    productDetails?['category']?.toString() ?? 'Commercial',
                productItemName:
                    productDetails?['item_name']?.toString() ?? productName,
                itemCode: productDetails?['item_code']?.toString() ??
                    product?['item_code']?.toString() ??
                    '',
                taskType: taskType,
                location: location.isNotEmpty ? location : 'Palakkad, Kerala',
                date: date,
                points: points,
                locationLink: locationLink,
              ),
            ),
          );
          return;
        }

        Navigator.of(context).push(
          PageRouteBuilder(
            pageBuilder:
                (context, animation, secondaryAnimation) => TaskChecklistPage(
                  rawTaskId: task['id'] ?? task['task_id'],
                  rawTask: task,
                  taskId: taskId,
                  customerName: customerName,
                  customerPhone: customerPhone,
                  customerLandline:
                      customerDetails?['phone_number']?.toString() ??
                      customer?['phone_number']?.toString() ??
                      '+91 484 1234567',
                  productName: productName,
                  productCategory:
                      productDetails?['category']?.toString() ?? 'Domestic',
                  productItemName:
                      productDetails?['item_name']?.toString() ?? productName,
                  itemCode:
                      productDetails?['item_code']?.toString() ??
                      product?['item_code']?.toString() ??
                      'PF-D100',
                  taskType: taskType,
                  location: location.isNotEmpty ? location : 'Palakkad, Kerala',
                  date: date,
                  preferredDate:
                      scheduleDetails?['preferred_date']?.toString() ??
                      task['scheduled_date']?.toString() ??
                      '15 Sep 2026',
                  preferredTime:
                      scheduleDetails?['preferred_time']?.toString() ??
                      task['preferred_time']?.toString() ??
                      '10:00 AM - 12:00 PM',
                  address:
                      siteDetails?['villa_flat_no']?.toString() ??
                      siteDetails?['address']?.toString() ??
                      customerDetails?['address_line1']?.toString() ??
                      customerDetails?['address']?.toString() ??
                      'Door No. 12/456, Green Valley Apartments, Olavakkode Road, Palakkad, Kerala - 678001',
                  locationLink:
                      siteDetails?['location_link']?.toString() ??
                      customerDetails?['location_link']?.toString(),
                  points: points,
                  status: status,
                  initialStep:
                      status.toLowerCase().contains('progress') ? 1 : 0,
                ),
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top: type badge (left) + points seal (right, only if completed)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: _buildTaskTypeBadge(_badgeLabel(taskType)),
                  ),
                ),
                if (isCompleted) _buildPointsBadge(points, isCompleted),
              ],
            ),
            isCompleted
                ? Transform.translate(
                    offset: const Offset(0, -14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          customerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppColors.textPrimary,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          productName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          customerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppColors.textPrimary,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          productName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
            const SizedBox(height: 0),
            const Divider(height: 1, thickness: 1, color: Color(0xFFE9EEF4)),
            const SizedBox(height: 12),
            // Bottom: location, date, status
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: Color(0xFF94A3B8),
                ),
                const SizedBox(width: 6),
                Flexible(
                  flex: 3,
                  child: Text(
                    location.isNotEmpty ? location : 'Palakkad, Kerala',
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 16),
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 15,
                  color: Color(0xFF94A3B8),
                ),
                const SizedBox(width: 6),
                Flexible(
                  flex: 3,
                  child: Text(
                    displayDate,
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Spacer(),
                _buildStatusBadge(status),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskTypeBadge(String type) {
    Color bgColor;
    Color textColor;

    final lower = type.toLowerCase();
    if (lower.contains('site_visit') || lower.contains('site visit')) {
      bgColor = const Color(0xFFE5F0FF);
      textColor = const Color(0xFF0066FF);
    } else if (lower.contains('installation')) {
      bgColor = const Color(0xFFF3E8FF);
      textColor = const Color(0xFF8B5CF6);
    } else if (lower.contains('amc') || lower.contains('fmc')) {
      bgColor = const Color(0xFFE0F7FA);
      textColor = const Color(0xFF0BB5C9);
    } else if (lower.contains('psc') || lower.contains('complaint')) {
      bgColor = const Color(0xFFFFEEED);
      textColor = const Color(0xFFDC2626);
    } else {
      bgColor = const Color(0xFFF1F5F9);
      textColor = const Color(0xFF64748B);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        type,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  /// Scalloped "seal" badge. Purple when completed, grey otherwise.
  Widget _buildPointsBadge(String points, bool completed) {
    final fill = completed ? const Color(0xFFF1E8FF) : const Color(0xFFF1F3F6);
    final textColor =
        completed ? const Color(0xFFA855F7) : const Color(0xFF64748B);

    return SizedBox(
      width: 52,
      height: 52,
      child: CustomPaint(
        painter: _SealPainter(fill),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                points,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  height: 1.1,
                ),
              ),
              const Text(
                'Points',
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 9,
                  height: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bgColor;
    Color textColor;

    final lower = status.toLowerCase();
    if (lower.contains('completed')) {
      bgColor = AppColors.successBackground;
      textColor = AppColors.success;
    } else if (lower.contains('progress')) {
      bgColor = Colors.orange.shade50;
      textColor = Colors.orange;
    } else if (lower.contains('assigned')) {
      bgColor = const Color(0xFFE0F2FE);
      textColor = const Color(0xFF0284C7);
    } else if (lower.contains('cancelled')) {
      bgColor = Colors.red.shade50;
      textColor = Colors.red;
    } else {
      bgColor = AppColors.warningBackground;
      textColor = AppColors.warning;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: textColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            status,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws a 12-lobe scalloped circle (the points "seal").
class _SealPainter extends CustomPainter {
  final Color color;
  const _SealPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = size.width / 2;
    final base = outer * 0.92;
    final amp = outer * 0.08;
    const lobes = 12;

    final path = Path();
    for (var deg = 0; deg <= 360; deg += 2) {
      final a = deg * math.pi / 180;
      final r = base + amp * math.cos(lobes * a);
      final p = Offset(
        center.dx + r * math.cos(a),
        center.dy + r * math.sin(a),
      );
      if (deg == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();

    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SealPainter old) => old.color != color;
}
