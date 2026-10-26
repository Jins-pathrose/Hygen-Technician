import 'package:flutter/material.dart';
import 'package:hygen_technician/core/di/injection.dart';
import 'package:hygen_technician/features/home/presentation/pages/main_screen.dart';
import 'package:hygen_technician/features/tasks/presentation/pages/task_detail_page.dart';

class TaskCompletedPage extends StatefulWidget {
  final dynamic rawTaskId;
  final Map<String, dynamic>? rawTask;
  final Map<String, dynamic>? completionResponse;
  final String taskId;
  final String customerName;
  final String productName;
  final String taskType;
  final String location;
  final String date;
  final String duration;
  final String outcome;
  final int photosCount;
  final String points;
  final String? startedAt;
  final String? completedAt;

  const TaskCompletedPage({
    super.key,
    this.rawTaskId,
    this.rawTask,
    this.completionResponse,
    this.taskId = '#TS1024',
    this.customerName = 'Customer',
    this.productName = 'Commercial RO System',
    this.taskType = 'Site Visit',
    this.location = 'Palakkad, Kerala',
    this.date = '',
    this.duration = '',
    this.outcome = 'Proceed to Installation',
    this.photosCount = 0,
    this.points = '+50',
    this.startedAt,
    this.completedAt,
  });

  @override
  State<TaskCompletedPage> createState() => _TaskCompletedPageState();
}

class _TaskCompletedPageState extends State<TaskCompletedPage> {
  Map<String, dynamic>? _taskDetails;

  @override
  void initState() {
    super.initState();
    if (widget.rawTask != null) {
      _taskDetails = Map<String, dynamic>.from(widget.rawTask!);
    }
    _fetchCompletedTaskDetails();
  }

  dynamic get effectiveTaskId {
    if (widget.rawTaskId != null) return widget.rawTaskId;
    final tId = _taskDetails?['id'] ?? _taskDetails?['task_id'];
    if (tId != null) return tId;
    final digits = widget.taskId.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isNotEmpty) return digits;
    return widget.taskId;
  }

  Future<void> _fetchCompletedTaskDetails() async {
    final id = effectiveTaskId;
    if (id == null || id.toString().isEmpty) return;
    try {
      final details = await taskRepository.getTaskDetails(id);
      if (details.isNotEmpty && mounted) {
        setState(() {
          _taskDetails = details;
        });
      }
    } catch (_) {}
  }

  bool get isInstallation =>
      effectiveTaskType.toLowerCase().contains('installation');

  String get effectiveCustomerName {
    final taskData = _taskDetails ?? widget.rawTask;
    if (taskData != null) {
      final name =
          taskData['customer_details']?['customer_name']?.toString() ??
          taskData['customer']?['customer_name']?.toString() ??
          taskData['customer_name']?.toString();
      if (name != null && name.trim().isNotEmpty) return name.trim();
    }
    return widget.customerName;
  }

  String get effectiveTaskIdCode {
    final taskData = _taskDetails ?? widget.rawTask;
    if (taskData != null) {
      final code =
          taskData['task_code']?.toString() ??
          taskData['code']?.toString() ??
          taskData['task_id']?.toString() ??
          taskData['id']?.toString();
      if (code != null && code.trim().isNotEmpty) {
        return code.startsWith('#') || code.startsWith('TS') ? code : '#$code';
      }
    }
    return widget.taskId;
  }

  String get effectiveProductName {
    final taskData = _taskDetails ?? widget.rawTask;
    if (taskData != null) {
      final prod =
          taskData['product_details']?['product_name']?.toString() ??
          taskData['product']?['product_name']?.toString() ??
          taskData['product_name']?.toString();
      if (prod != null && prod.trim().isNotEmpty) return prod.trim();
    }
    return widget.productName;
  }

  String get effectiveTaskType {
    final taskData = _taskDetails ?? widget.rawTask;
    if (taskData != null) {
      final t =
          taskData['task_type_display']?.toString() ??
          taskData['task_type']?.toString();
      if (t != null && t.trim().isNotEmpty) {
        if (t.toLowerCase() == 'site_visit') return 'Site Visit';
        if (t.toLowerCase() == 'installation') return 'Installation';
        return t;
      }
    }
    return widget.taskType;
  }

  String get effectiveLocation {
    final taskData = _taskDetails ?? widget.rawTask;
    if (taskData != null) {
      final emirate =
          taskData['site_details']?['emirates_region']?.toString() ??
          taskData['customer_details']?['emirates']?.toString() ??
          taskData['customer_details']?['city']?.toString();
      final area =
          taskData['site_details']?['area']?.toString() ??
          taskData['customer_details']?['area']?.toString();
      if (emirate != null &&
          emirate.isNotEmpty &&
          area != null &&
          area.isNotEmpty &&
          emirate != area) {
        return '$area, $emirate';
      } else if (emirate != null && emirate.isNotEmpty) {
        return emirate;
      } else if (area != null && area.isNotEmpty) {
        return area;
      }
      final loc = taskData['location']?.toString();
      if (loc != null && loc.trim().isNotEmpty) return loc;
    }
    return widget.location;
  }

  String get effectiveDate {
    final taskData = _taskDetails ?? widget.rawTask;

    // 1. If completed_at is available, format the real completion timestamp
    final completed =
        taskData?['completed_at']?.toString() ?? widget.completedAt;
    if (completed != null && completed.isNotEmpty) {
      try {
        final dt = DateTime.parse(completed).toLocal();
        final hour =
            dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
        final ampm = dt.hour >= 12 ? 'PM' : 'AM';
        final minute = dt.minute.toString().padLeft(2, '0');
        final months = [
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
        return '${months[dt.month - 1]} ${dt.day}, ${dt.year}, $hour:$minute $ampm';
      } catch (_) {}
    }

    // 2. If widget.date is provided and not the placeholder
    if (widget.date.isNotEmpty && !widget.date.endsWith(', 10:00 AM')) {
      return widget.date;
    }

    // 3. Fallback to scheduled date
    if (taskData != null) {
      final d = taskData['scheduled_date']?.toString();
      final time =
          taskData['scheduled_time']?.toString() ??
          taskData['schedule_details']?['scheduled_time']?.toString();
      if (d != null && d.trim().isNotEmpty) {
        return time != null && time.trim().isNotEmpty ? '$d, $time' : d;
      }
    }

    return widget.date.isNotEmpty ? widget.date : 'Today';
  }

  String get effectiveDuration {
    final taskData = _taskDetails ?? widget.rawTask;

    // 1. Calculate from real start and completion timestamps
    final started =
        taskData?['started_at']?.toString() ??
        taskData?['schedule_details']?['started_at']?.toString() ??
        widget.startedAt;
    final completed =
        taskData?['completed_at']?.toString() ??
        taskData?['schedule_details']?['completed_at']?.toString() ??
        widget.completedAt;

    if (started != null &&
        started.isNotEmpty &&
        completed != null &&
        completed.isNotEmpty) {
      try {
        final s = DateTime.parse(started);
        final c = DateTime.parse(completed);
        final diff = c.difference(s).abs();
        if (diff.inHours > 0) {
          final mins = diff.inMinutes % 60;
          return mins > 0
              ? '${diff.inHours} hr $mins mins'
              : '${diff.inHours} hr';
        } else if (diff.inMinutes > 0) {
          return '${diff.inMinutes} mins';
        } else {
          return '${diff.inSeconds} secs';
        }
      } catch (_) {}
    }

    // 2. Try duration from completion response
    if (widget.completionResponse != null) {
      final d =
          widget.completionResponse!['duration']?.toString() ??
          widget.completionResponse!['duration_taken']?.toString();
      if (d != null && d.trim().isNotEmpty) {
        return d.trim();
      }
    }

    // 3. Try widget.duration if passed and not the old static placeholder
    if (widget.duration.isNotEmpty && widget.duration != '1 hr 20 mins') {
      return widget.duration;
    }

    // 4. If started_at exists without completed_at, compute against now
    if (started != null && started.isNotEmpty) {
      try {
        final s = DateTime.parse(started);
        final diff = DateTime.now().difference(s).abs();
        if (diff.inHours > 0) {
          final mins = diff.inMinutes % 60;
          return mins > 0
              ? '${diff.inHours} hr $mins mins'
              : '${diff.inHours} hr';
        } else if (diff.inMinutes > 0) {
          return '${diff.inMinutes} mins';
        } else {
          return '${diff.inSeconds} secs';
        }
      } catch (_) {}
    }

    return widget.duration.isNotEmpty ? widget.duration : '25 mins';
  }

  String get effectiveOutcome {
    if (isInstallation) return 'Installation Successful';
    final taskData = _taskDetails ?? widget.rawTask;
    if (taskData != null) {
      final o =
          taskData['site_details']?['site_visit_outcome_display']?.toString() ??
          taskData['site_visit_details']?['site_visit_outcome_display']
              ?.toString() ??
          taskData['site_details']?['site_visit_outcome']?.toString();
      if (o != null && o.trim().isNotEmpty) {
        if (o == 'proceed_to_installation') return 'Proceed to Installation';
        if (o == 'work_in_progress') return 'Work in Progress Site';
        if (o == 'not_in_our_scope') return 'Not in Our Scope';
        return o;
      }
    }
    return widget.outcome;
  }

  String get effectivePoints {
    // 1. Check fresh task details from server
    final taskData = _taskDetails ?? widget.rawTask;
    if (taskData != null) {
      final pts =
          taskData['points_earned'] ??
          taskData['points'] ??
          taskData['points_details'] ??
          taskData['earned_points'];
      if (pts is Map) {
        final val =
            pts['points_earned'] ??
            pts['base_points'] ??
            pts['total_points'] ??
            pts['points'];
        if (val != null) {
          final numVal = double.tryParse(val.toString());
          if (numVal != null) {
            return '+${numVal == numVal.toInt() ? numVal.toInt() : numVal}';
          }
        }
      } else if (pts != null) {
        final s =
            pts
                .toString()
                .replaceAll('+', '')
                .replaceAll(' points', '')
                .replaceAll(' Points', '')
                .trim();
        final n = double.tryParse(s);
        if (n != null) {
          return '+${n == n.toInt() ? n.toInt() : n}';
        }
      }
    }

    // 2. Check completion response
    if (widget.completionResponse != null) {
      final res = widget.completionResponse!;
      final pts =
          res['points_earned'] ??
          res['points'] ??
          res['data']?['points_earned'] ??
          res['data']?['points'] ??
          (res['task'] is Map
              ? (res['task']['points_earned'] ?? res['task']['points'])
              : null);
      if (pts != null) {
        if (pts is Map) {
          final val =
              pts['points_earned'] ?? pts['base_points'] ?? pts['points'];
          if (val != null) {
            final n = double.tryParse(val.toString());
            if (n != null) return '+${n == n.toInt() ? n.toInt() : n}';
          }
        } else {
          final s =
              pts
                  .toString()
                  .replaceAll('+', '')
                  .replaceAll(' points', '')
                  .replaceAll(' Points', '')
                  .trim();
          final n = double.tryParse(s);
          if (n != null) return '+${n == n.toInt() ? n.toInt() : n}';
        }
      }
    }

    // 3. Fallback to widget.points
    if (widget.points.isNotEmpty) {
      final s =
          widget.points
              .replaceAll('+', '')
              .replaceAll(' points', '')
              .replaceAll(' Points', '')
              .trim();
      final n = double.tryParse(s);
      if (n != null) {
        return '+${n == n.toInt() ? n.toInt() : n}';
      }
      return widget.points.startsWith('+')
          ? widget.points
          : '+${widget.points}';
    }

    return '+50';
  }

  int get effectivePhotosCount {
    final taskData = _taskDetails ?? widget.rawTask;
    if (taskData != null) {
      final sitePhotos =
          taskData['site_details']?['site_photos'] ??
          taskData['site_visit_details']?['site_photos'];
      if (sitePhotos is List && sitePhotos.isNotEmpty) return sitePhotos.length;
      final instPhotos = taskData['installation_details']?['photos'];
      if (instPhotos is List && instPhotos.isNotEmpty) return instPhotos.length;
    }
    return widget.photosCount;
  }

  void _navigateToHome(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar with Back button on left and Back to Home button on right
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (Navigator.of(context).canPop())
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(
                          color: Color(0xFFEEF2F7),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_back,
                          color: Color(0xFF1E293B),
                          size: 20,
                        ),
                      ),
                    )
                  else
                    const SizedBox(width: 38),
                  GestureDetector(
                    onTap: () => _navigateToHome(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFBFDBFE),
                          width: 1,
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.home_outlined,
                            size: 16,
                            color: Color(0xFF0082FB),
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Back to Home',
                            style: TextStyle(
                              color: Color(0xFF0082FB),
                              fontWeight: FontWeight.w600,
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

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    const SizedBox(height: 10),

                    // Confetti and Success Checkmark Circle
                    SizedBox(
                      height: 140,
                      width: 180,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const CustomPaint(
                            size: Size(180, 140),
                            painter: ConfettiSprinklesPainter(),
                          ),
                          // Outer glow circle
                          Container(
                            width: 96,
                            height: 96,
                            decoration: const BoxDecoration(
                              color: Color(0xFFD1FAE5),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Container(
                              width: 64,
                              height: 64,
                              decoration: const BoxDecoration(
                                color: Color(0xFF22C55E),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 38,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Headings
                    const Text(
                      'Great Work!',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Task Completed',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isInstallation
                          ? 'The installation has been successfully submitted\nand marked as completed.'
                          : 'The site visit has been successfully submitted\nand marked as completed.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF64748B),
                        height: 1.4,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Points Earned Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFA7F3D0).withValues(alpha: 0.6),
                        ),
                      ),
                      child: Row(
                        children: [
                          // Trophy icon container
                          Container(
                            width: 52,
                            height: 52,
                            decoration: const BoxDecoration(
                              color: Color(0xFFFEF3C7),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.emoji_events,
                              color: Color(0xFFF59E0B),
                              size: 32,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'YOU EARNED',
                                style: TextStyle(
                                  color: Color(0xFF059669),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$effectivePoints Points',
                                style: const TextStyle(
                                  color: Color(0xFF059669),
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Keep up the good work!',
                                style: TextStyle(
                                  color: Color(0xFF047857),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Task Summary Card
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Customer Header
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        effectiveCustomerName,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        effectiveTaskIdCode,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        effectiveProductName,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        isInstallation
                                            ? const Color(0xFFF3E8FF)
                                            : const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    effectiveTaskType,
                                    style: TextStyle(
                                      color:
                                          isInstallation
                                              ? const Color(0xFF9333EA)
                                              : const Color(0xFF0284C7),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const Divider(height: 1, color: Color(0xFFF1F5F9)),

                          // Date & Time + Duration
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.calendar_today_outlined,
                                        size: 16,
                                        color: Color(0xFF94A3B8),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Date & Time',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Color(0xFF94A3B8),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              effectiveDate,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF1E293B),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.access_time,
                                      size: 16,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    const SizedBox(width: 8),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Duration',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Color(0xFF94A3B8),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          effectiveDuration,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF1E293B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const Divider(height: 1, color: Color(0xFFF1F5F9)),

                          // Location Tile
                          _buildDetailRow(
                            icon: Icons.location_on_outlined,
                            title: 'Location',
                            value: effectiveLocation,
                          ),

                          const Divider(height: 1, color: Color(0xFFF1F5F9)),

                          // Outcome Tile
                          _buildDetailRow(
                            icon: Icons.description_outlined,
                            title: 'Outcome',
                            value: effectiveOutcome,
                          ),

                          if (!isInstallation && effectivePhotosCount > 0) ...[
                            // Photos Tile
                            _buildDetailRow(
                              icon: Icons.image_outlined,
                              title: 'Photos Uploaded',
                              value: '$effectivePhotosCount photos',
                            ),
                            const Divider(height: 1, color: Color(0xFFF1F5F9)),
                          ],

                          // Points Earned Tile
                          _buildDetailRow(
                            icon: Icons.star_outline,
                            title: 'Points Earned',
                            value: '$effectivePoints points',
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // View Task Details Button
                    GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder:
                                (_) => TaskDetailPage(
                                  rawTaskId:
                                      widget.rawTaskId ?? effectiveTaskId,
                                  rawTask: _taskDetails ?? widget.rawTask,
                                  taskId: effectiveTaskIdCode,
                                  customerName: effectiveCustomerName,
                                  productName: effectiveProductName,
                                  taskType: effectiveTaskType,
                                  location: effectiveLocation,
                                  date: effectiveDate,
                                  points: effectivePoints,
                                ),
                          ),
                        );
                      },
                      child: Container(
                        width: double.infinity,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0082FB),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        alignment: Alignment.center,
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.description_outlined,
                              color: Colors.white,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'View Task Details',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Back to Home Button
                    GestureDetector(
                      onTap: () => _navigateToHome(context),
                      child: Container(
                        width: double.infinity,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        alignment: Alignment.center,
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.home_outlined,
                              color: Color(0xFF0082FB),
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Back To Home',
                              style: TextStyle(
                                color: Color(0xFF0082FB),
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Bottom Navigation Bar (Home, Tasks, Leaderboard, Profile)
            // _buildBottomNav(context),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF94A3B8)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right, size: 18, color: Color(0xFF94A3B8)),
        ],
      ),
    );
  }
}

class ConfettiSprinklesPainter extends CustomPainter {
  const ConfettiSprinklesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final particles = [
      // Left side sprinkles
      _Particle(
        Offset(size.width * 0.22, size.height * 0.20),
        const Color(0xFF3B82F6),
        14,
        4,
        -0.6,
      ),
      _Particle(
        Offset(size.width * 0.18, size.height * 0.38),
        const Color(0xFFF59E0B),
        10,
        4,
        0.4,
      ),
      _Particle(
        Offset(size.width * 0.34, size.height * 0.25),
        const Color(0xFF10B981),
        12,
        4,
        0.8,
      ),
      _Particle(
        Offset(size.width * 0.16, size.height * 0.58),
        const Color(0xFF10B981),
        6,
        6,
        0.0,
        isCircle: true,
      ),
      _Particle(
        Offset(size.width * 0.28, size.height * 0.60),
        const Color(0xFF3B82F6),
        12,
        4,
        0.3,
      ),
      _Particle(
        Offset(size.width * 0.19, size.height * 0.74),
        const Color(0xFFF97316),
        14,
        4,
        -0.5,
      ),

      // Center top sprinkles
      _Particle(
        Offset(size.width * 0.44, size.height * 0.18),
        const Color(0xFF3B82F6),
        12,
        4,
        -0.7,
      ),
      _Particle(
        Offset(size.width * 0.58, size.height * 0.16),
        const Color(0xFFF59E0B),
        6,
        6,
        0.0,
        isCircle: true,
      ),

      // Right side sprinkles
      _Particle(
        Offset(size.width * 0.72, size.height * 0.22),
        const Color(0xFFF97316),
        12,
        4,
        0.6,
      ),
      _Particle(
        Offset(size.width * 0.80, size.height * 0.28),
        const Color(0xFF3B82F6),
        14,
        4,
        -0.4,
      ),
      _Particle(
        Offset(size.width * 0.68, size.height * 0.30),
        const Color(0xFF10B981),
        6,
        6,
        0.0,
        isCircle: true,
      ),
      _Particle(
        Offset(size.width * 0.76, size.height * 0.42),
        const Color(0xFFF59E0B),
        14,
        4,
        0.7,
      ),
      _Particle(
        Offset(size.width * 0.71, size.height * 0.60),
        const Color(0xFF3B82F6),
        12,
        4,
        -0.8,
      ),
      _Particle(
        Offset(size.width * 0.78, size.height * 0.68),
        const Color(0xFF10B981),
        6,
        6,
        0.0,
        isCircle: true,
      ),
      _Particle(
        Offset(size.width * 0.82, size.height * 0.55),
        const Color(0xFF3B82F6),
        10,
        4,
        0.5,
      ),
    ];

    for (final p in particles) {
      final paint =
          Paint()
            ..color = p.color
            ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(p.offset.dx, p.offset.dy);
      canvas.rotate(p.rotation);

      if (p.isCircle) {
        canvas.drawCircle(Offset.zero, p.width / 2, paint);
      } else {
        final rrect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.width,
            height: p.height,
          ),
          const Radius.circular(2),
        );
        canvas.drawRRect(rrect, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Particle {
  final Offset offset;
  final Color color;
  final double width;
  final double height;
  final double rotation;
  final bool isCircle;

  _Particle(
    this.offset,
    this.color,
    this.width,
    this.height,
    this.rotation, {
    this.isCircle = false,
  });
}
