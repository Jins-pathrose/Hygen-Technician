import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hygen_technician/core/constants/colors.dart';
import 'package:hygen_technician/core/widgets/shimmer_widgets.dart';
import 'package:hygen_technician/features/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:hygen_technician/features/tasks/presentation/bloc/tasks_event.dart';
import 'package:hygen_technician/features/tasks/presentation/bloc/tasks_state.dart';
import 'package:hygen_technician/features/tasks/presentation/pages/task_checklist_page.dart';
import 'package:hygen_technician/features/tasks/presentation/pages/task_completed_page.dart';

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  final List<String> _filters = [
    'All Tasks',
    'Pending',
    'Assigned',
    'In Progress',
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
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: BlocBuilder<TasksBloc, TasksState>(
          builder: (context, state) {
            final selectedFilter =
                (state is TasksLoaded) ? state.selectedFilter : 'All Tasks';

            return RefreshIndicator(
              onRefresh: () async {
                context.read<TasksBloc>().add(const TasksRefreshRequested());
              },
              color: AppColors.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context),
                  _buildSearchBar(context),
                  _buildFilters(context, selectedFilter),
                  Expanded(child: _buildBody(context, state)),
                ],
              ),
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
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      itemCount: tasks.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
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
            'Tasks',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Manage and track your tasks',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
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
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) {
                  context.read<TasksBloc>().add(TasksSearchChanged(val));
                },
                decoration: InputDecoration(
                  hintText: 'Search by contract Id, customer or product',
                  hintStyle: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 13,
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
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFE5F0FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.filter_list, color: AppColors.primary),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(BuildContext context, String currentFilter) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Row(
        children: List.generate(_filters.length, (index) {
          final filter = _filters[index];
          final isSelected = filter == currentFilter;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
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
                      isSelected ? AppColors.primary : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    color: isSelected ? Colors.white : const Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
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

    final date =
        task['scheduled_date']?.toString() ??
        scheduleDetails?['scheduled_date']?.toString() ??
        task['date']?.toString() ??
        'Today';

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

    return GestureDetector(
      onTap: () {
        if (status.toLowerCase() == 'completed') {
          Navigator.of(context).push(
            PageRouteBuilder(
              pageBuilder:
                  (context, animation, secondaryAnimation) => TaskCompletedPage(
                    rawTaskId: task['id'] ?? task['task_id'],
                    rawTask: task,
                    taskId: taskId,
                    customerName: customerName,
                    productName: productName,
                    taskType: taskType,
                    location: location.isNotEmpty ? location : 'Palakkad, Kerala',
                    date: date,
                    points: points,
                  ),
              transitionDuration: Duration.zero,
              reverseTransitionDuration: Duration.zero,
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
                      siteDetails?['address']?.toString() ??
                      customerDetails?['address']?.toString() ??
                      'Door No. 12/456, Green Valley Apartments, Olavakkode Road, Palakkad, Kerala - 678001',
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
        constraints: const BoxConstraints(minHeight: 131),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTaskTypeBadge(taskType),
                const Spacer(),
                _buildPointsBadge(points),
              ],
            ),
            const SizedBox(height: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customerName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  productName,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 15,
                  color: Color(0xFF94A3B8),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    location.isNotEmpty ? location : 'Palakkad, Kerala',
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 14,
                  color: Color(0xFF94A3B8),
                ),
                const SizedBox(width: 4),
                Text(
                  date,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 12),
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
      textColor = const Color(0xFF9333EA);
    } else if (lower.contains('amc') || lower.contains('fmc')) {
      bgColor = const Color(0xFFE6FFFA);
      textColor = const Color(0xFF0D9488);
    } else if (lower.contains('psc') || lower.contains('complaint')) {
      bgColor = const Color(0xFFFFEEED);
      textColor = const Color(0xFFDC2626);
    } else {
      bgColor = const Color(0xFFF1F5F9);
      textColor = const Color(0xFF64748B);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        type,
        style: TextStyle(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildPointsBadge(String points) {
    Color pointsColor = const Color(0xFFA855F7);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            points,
            style: TextStyle(
              color: pointsColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
              height: 1.1,
            ),
          ),
          const Text(
            'Points',
            style: TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 8,
              height: 1.0,
            ),
          ),
        ],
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
          const SizedBox(width: 4),
          Text(
            status,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
