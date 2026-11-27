import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:hygen_technician/core/di/injection.dart';
import 'package:hygen_technician/features/home/presentation/pages/main_screen.dart';

class TaskDetailPage extends StatefulWidget {
  final dynamic rawTaskId;
  final Map<String, dynamic>? rawTask;
  final String taskId;
  final String customerName;
  final String customerPhone;
  final String customerLandline;
  final String productName;
  final String productCategory;
  final String productItemName;
  final String itemCode;
  final String taskType;
  final String location;
  final String date;
  final String points;
  final String status;
  final String? locationLink;

  const TaskDetailPage({
    super.key,
    this.rawTaskId,
    this.rawTask,
    this.taskId = '#TS1024',
    this.customerName = 'Customer',
    this.customerPhone = '',
    this.customerLandline = '',
    this.productName = 'Commercial RO System',
    this.productCategory = 'Commercial',
    this.productItemName = '',
    this.itemCode = '',
    this.taskType = 'Site Visit',
    this.location = '',
    this.date = '',
    this.points = '+50',
    this.status = 'Completed',
    this.locationLink,
  });

  @override
  State<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends State<TaskDetailPage> {
  // ---- Design Tokens ----
  static const Color _blue = Color(0xFF0082FB);
  static const Color _ink = Color(0xFF0F172A);
  static const Color _slate = Color(0xFF334155);
  static const Color _muted = Color(0xFF64748B);
  static const Color _faint = Color(0xFF94A3B8);
  static const Color _line = Color(0xFFE2E8F0);
  static const Color _pageBg = Color(0xFFF8FAFC);
  static const Color _green = Color(0xFF16A34A);
  static const Color _greenBg = Color(0xFFDCFCE7);
  static const Color _cardBg = Colors.white;

  Map<String, dynamic>? _task;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.rawTask != null) {
      _task = Map<String, dynamic>.from(widget.rawTask!);
    }
    _fetchTaskDetails();
  }

  dynamic get effectiveTaskId {
    if (widget.rawTaskId != null) return widget.rawTaskId;
    final tId = _task?['id'] ?? _task?['task_id'];
    if (tId != null) return tId;
    final digits = widget.taskId.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isNotEmpty) return digits;
    return widget.taskId;
  }

  Future<void> _fetchTaskDetails() async {
    final id = effectiveTaskId;
    if (id == null || id.toString().isEmpty) return;
    if (_task == null) {
      setState(() => _isLoading = true);
    }
    try {
      final details = await taskRepository.getTaskDetails(id);
      if (details.isNotEmpty && mounted) {
        setState(() {
          _task = details;
          _isLoading = false;
        });
      } else if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ---- Getters ----
  String get effectiveTaskCode {
    final code = _task?['task_code']?.toString() ??
        _task?['code']?.toString() ??
        widget.rawTask?['task_code']?.toString() ??
        widget.taskId;
    if (code.startsWith('#') || code.startsWith('TS') || code.startsWith('IN')) {
      return code;
    }
    return '#$code';
  }

  String get effectiveTaskType {
    final t = _task?['task_type_display']?.toString() ??
        _task?['task_type']?.toString() ??
        widget.rawTask?['task_type_display']?.toString() ??
        widget.rawTask?['task_type']?.toString();
    if (t != null && t.trim().isNotEmpty) {
      if (t.toLowerCase() == 'site_visit') return 'Site Visit';
      if (t.toLowerCase() == 'installation') return 'Installation';
      return t;
    }
    return widget.taskType;
  }

  bool get isInstallation =>
      effectiveTaskType.toLowerCase().contains('installation') ||
      (_task?['installation_details'] != null &&
          _task!['installation_details'] is Map &&
          (_task!['installation_details'] as Map).isNotEmpty);

  String get effectiveStatus {
    return _task?['status_display']?.toString() ??
        _task?['status']?.toString() ??
        widget.status;
  }

  String get effectiveCustomerName {
    final name = _task?['customer_details']?['customer_name']?.toString() ??
        _task?['customer']?['customer_name']?.toString() ??
        _task?['customer_name']?.toString() ??
        widget.rawTask?['customer_details']?['customer_name']?.toString();
    if (name != null && name.trim().isNotEmpty) return name.trim();
    return widget.customerName;
  }

  String get effectiveCustomerCode {
    return _task?['customer_details']?['customer_code']?.toString() ??
        widget.rawTask?['customer_details']?['customer_code']?.toString() ??
        '';
  }

  String get effectiveContactPerson {
    final p = _task?['site_details']?['contact_person']?.toString() ??
        _task?['customer_details']?['contact_person']?.toString() ??
        widget.rawTask?['site_details']?['contact_person']?.toString();
    if (p != null && p.trim().isNotEmpty) return p.trim();
    return effectiveCustomerName;
  }

  String get effectiveCustomerPhone {
    final p = _task?['customer_details']?['contact_number']?.toString() ??
        _task?['site_details']?['contact_number']?.toString() ??
        _task?['customer_details']?['whatsapp_number']?.toString() ??
        _task?['customer']?['contact_number']?.toString() ??
        widget.rawTask?['customer_details']?['contact_number']?.toString();
    if (p != null && p.trim().isNotEmpty) return p.trim();
    return widget.customerPhone;
  }

  String get effectiveCustomerWhatsapp {
    return _task?['customer_details']?['whatsapp_number']?.toString() ??
        widget.rawTask?['customer_details']?['whatsapp_number']?.toString() ??
        '';
  }

  String get effectiveCustomerEmail {
    return _task?['customer_details']?['email']?.toString() ??
        widget.rawTask?['customer_details']?['email']?.toString() ??
        '';
  }

  String get effectiveAddress {
    final site = _task?['site_details'] as Map? ??
        widget.rawTask?['site_details'] as Map?;
    final villa = site?['villa_flat_no']?.toString();
    final sAddr = site?['address']?.toString();
    if (villa != null && villa.trim().isNotEmpty) return villa.trim();
    if (sAddr != null && sAddr.trim().isNotEmpty) return sAddr.trim();

    final cust = _task?['customer_details'] as Map? ??
        widget.rawTask?['customer_details'] as Map?;
    final l1 = cust?['address_line1']?.toString();
    final l2 = cust?['address_line2']?.toString();
    final city = cust?['city']?.toString();
    final emirates = cust?['emirates']?.toString();
    final full = [l1, l2, city, emirates]
        .where((s) => s != null && s.trim().isNotEmpty)
        .join(', ');
    if (full.isNotEmpty) return full;

    final cAddr = cust?['address']?.toString();
    if (cAddr != null && cAddr.trim().isNotEmpty) return cAddr.trim();

    return widget.location;
  }

  String get effectiveArea {
    final site = _task?['site_details'] as Map? ??
        widget.rawTask?['site_details'] as Map?;
    final sArea = site?['area']?.toString();
    if (sArea != null && sArea.trim().isNotEmpty) return sArea.trim();

    final cust = _task?['customer_details'] as Map? ??
        widget.rawTask?['customer_details'] as Map?;
    final cArea = cust?['area']?.toString();
    if (cArea != null && cArea.trim().isNotEmpty) return cArea.trim();

    return widget.location.split(',').first.trim();
  }

  String? get effectiveLocationLink {
    final siteLink = _task?['site_details']?['location_link']?.toString() ??
        widget.rawTask?['site_details']?['location_link']?.toString();
    if (siteLink != null && siteLink.trim().isNotEmpty) return siteLink.trim();

    final custLink = _task?['customer_details']?['location_link']?.toString() ??
        widget.rawTask?['customer_details']?['location_link']?.toString();
    if (custLink != null && custLink.trim().isNotEmpty) return custLink.trim();

    final topLink = _task?['location_link']?.toString() ??
        widget.rawTask?['location_link']?.toString();
    if (topLink != null && topLink.trim().isNotEmpty) return topLink.trim();

    if (widget.locationLink != null && widget.locationLink!.trim().isNotEmpty) {
      return widget.locationLink!.trim();
    }
    return null;
  }

  String get effectiveProductName {
    final prod = _task?['product_details']?['product_name']?.toString() ??
        _task?['product']?['product_name']?.toString() ??
        _task?['product_name']?.toString() ??
        widget.rawTask?['product_details']?['product_name']?.toString();
    if (prod != null && prod.trim().isNotEmpty) return prod.trim();
    return widget.productName;
  }

  String get effectiveProductCode {
    return _task?['product_details']?['product_code']?.toString() ??
        _task?['product_details']?['item_code']?.toString() ??
        widget.rawTask?['product_details']?['product_code']?.toString() ??
        widget.itemCode;
  }

  String get effectiveProductCategory {
    return _task?['product_details']?['category']?.toString() ??
        widget.rawTask?['product_details']?['category']?.toString() ??
        widget.productCategory;
  }

  String get effectiveInstallationType {
    return _task?['product_details']?['installation_type']?.toString() ??
        widget.rawTask?['product_details']?['installation_type']?.toString() ??
        '';
  }

  String get effectiveWarranty {
    return _task?['product_details']?['warranty_period']?.toString() ??
        widget.rawTask?['product_details']?['warranty_period']?.toString() ??
        '';
  }

  String get effectiveProductDescription {
    return _task?['product_details']?['description']?.toString() ??
        widget.rawTask?['product_details']?['description']?.toString() ??
        '';
  }

  String get effectivePoints {
    final pts = _task?['points'] ?? widget.rawTask?['points'];
    if (pts is Map) {
      final val = pts['points_earned'] ?? pts['base_points'];
      if (val != null) {
        final numVal = double.tryParse(val.toString()) ?? 0.0;
        return '+${numVal == numVal.toInt() ? numVal.toInt() : numVal}';
      }
    } else if (pts != null) {
      final s = pts.toString().replaceAll('+', '').replaceAll(' points', '').trim();
      if (s.isNotEmpty) return '+$s';
    }
    return widget.points.startsWith('+') ? widget.points : '+${widget.points}';
  }

  String get effectiveScheduledDate {
    return _task?['scheduled_date']?.toString() ??
        _task?['schedule_details']?['scheduled_date']?.toString() ??
        widget.rawTask?['scheduled_date']?.toString() ??
        widget.date;
  }

  String get effectiveScheduledTime {
    return _task?['scheduled_time']?.toString() ??
        _task?['schedule_details']?['scheduled_time']?.toString() ??
        widget.rawTask?['scheduled_time']?.toString() ??
        '';
  }

  String get effectiveStartedAt {
    return _task?['started_at']?.toString() ??
        _task?['schedule_details']?['started_at']?.toString() ??
        widget.rawTask?['started_at']?.toString() ??
        '';
  }

  String get effectiveCompletedAt {
    return _task?['completed_at']?.toString() ??
        _task?['schedule_details']?['completed_at']?.toString() ??
        widget.rawTask?['completed_at']?.toString() ??
        '';
  }

  String get effectiveDuration {
    final started = effectiveStartedAt;
    final completed = effectiveCompletedAt;
    if (started.isNotEmpty && completed.isNotEmpty) {
      try {
        final s = DateTime.parse(started);
        final c = DateTime.parse(completed);
        final diff = c.difference(s);
        if (diff.inHours > 0) {
          return '${diff.inHours} hr ${diff.inMinutes % 60} mins';
        } else if (diff.inMinutes > 0) {
          return '${diff.inMinutes} mins';
        } else if (diff.inSeconds > 0) {
          return '${diff.inSeconds} secs';
        }
      } catch (_) {}
    }
    return '';
  }

  String get effectiveOutcome {
    if (isInstallation) return 'Installation Completed';
    final o = _task?['site_details']?['site_visit_outcome_display']?.toString() ??
        _task?['site_details']?['site_visit_outcome']?.toString() ??
        widget.rawTask?['site_details']?['site_visit_outcome_display']?.toString();
    if (o != null && o.trim().isNotEmpty) {
      if (o == 'proceed_to_installation') return 'Proceed to Installation';
      if (o == 'work_in_progress') return 'Work in Progress Site';
      if (o == 'not_in_our_scope') return 'Not in Our Scope';
      return o;
    }
    return 'Completed';
  }

  List<String> get effectivePhotos {
    final photos = <String>[];
    final site = _task?['site_details'] as Map? ??
        widget.rawTask?['site_details'] as Map?;
    if (site != null) {
      final list = site['site_photos'];
      if (list is List) {
        for (final item in list) {
          if (item is String && item.isNotEmpty) photos.add(item);
          if (item is Map && item['photo'] != null) photos.add(item['photo'].toString());
          if (item is Map && item['url'] != null) photos.add(item['url'].toString());
        }
      }
      for (int i = 1; i <= 4; i++) {
        final p = site['site_photo_$i']?.toString();
        if (p != null && p.trim().isNotEmpty && !photos.contains(p)) {
          photos.add(p);
        }
      }
    }

    final inst = _task?['installation_details'] as Map? ??
        widget.rawTask?['installation_details'] as Map?;
    if (inst != null) {
      final list = inst['photos'] ?? inst['installation_photos'];
      if (list is List) {
        for (final item in list) {
          if (item is String && item.isNotEmpty) photos.add(item);
          if (item is Map && item['photo'] != null) photos.add(item['photo'].toString());
          if (item is Map && item['url'] != null) photos.add(item['url'].toString());
        }
      }
    }
    return photos;
  }

  String _formatImageUrl(String url) {
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    final base = dotenv.env['BASE_URL'] ?? 'http://192.168.1.65:8000';
    final cleanBase = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
    final cleanPath = url.startsWith('/') ? url : '/$url';
    return '$cleanBase$cleanPath';
  }

  // ---- Actions ----
  Future<void> _openLocationLink(String urlString) async {
    final cleanUrl = urlString.trim();
    if (cleanUrl.isEmpty) return;
    try {
      final uri = Uri.parse(cleanUrl);
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        final fallbackLaunched = await launchUrl(uri);
        if (!fallbackLaunched && mounted) {
          _copyAndNotify(cleanUrl, 'Location link');
        }
      }
    } catch (_) {
      if (mounted) {
        _copyAndNotify(cleanUrl, 'Location link');
      }
    }
  }

  Future<void> _callPhone(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (clean.isEmpty) return;
    final uri = Uri.parse('tel:$clean');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        _copyAndNotify(phone, 'Phone number');
      }
    } catch (_) {
      _copyAndNotify(phone, 'Phone number');
    }
  }

  Future<void> _openWhatsApp(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.isEmpty) return;
    final uri = Uri.parse('https://wa.me/$clean');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      _copyAndNotify(phone, 'WhatsApp number');
    }
  }

  Future<void> _sendEmail(String email) async {
    final clean = email.trim();
    if (clean.isEmpty) return;
    final uri = Uri.parse('mailto:$clean');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        _copyAndNotify(clean, 'Email address');
      }
    } catch (_) {
      _copyAndNotify(clean, 'Email address');
    }
  }

  void _copyAndNotify(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied to clipboard'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showImagePreview(BuildContext context, String url) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: InteractiveViewer(
                  maxScale: 4.0,
                  child: Image.network(
                    _formatImageUrl(url),
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.broken_image, size: 48, color: _faint),
                          SizedBox(height: 8),
                          Text(
                            'Unable to load photo',
                            style: TextStyle(color: _muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: _isLoading && _task == null
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: _fetchTaskDetails,
                      color: _blue,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (effectiveStatus.toLowerCase().contains('complete')) ...[
                              _buildCompletedBanner(),
                              const SizedBox(height: 14),
                            ],
                            _buildTaskOverviewCard(),
                            const SizedBox(height: 14),
                            _buildCustomerCard(),
                            const SizedBox(height: 14),
                            _buildExecutionDetailsCard(),
                            const SizedBox(height: 14),
                            _buildVerificationCard(),
                            const SizedBox(height: 14),
                            _buildScheduleTimelineCard(),
                            const SizedBox(height: 14),
                            _buildTechnicianCard(),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // TOP BAR
  // ==========================================
  Widget _buildAppBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _line)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_back,
                color: Color(0xFF1E293B),
                size: 20,
              ),
            ),
          ),
          Column(
            children: [
              const Text(
                'Task Details',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                effectiveTaskCode,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _blue,
                ),
              ),
            ],
          ),
          PopupMenuButton<String>(
            offset: const Offset(0, 48),
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (val) {
              if (val == 'home') _navigateToHome();
              if (val == 'refresh') _fetchTaskDetails();
              if (val == 'map' && effectiveLocationLink != null) {
                _openLocationLink(effectiveLocationLink!);
              }
            },
            itemBuilder: (context) => [
              if (effectiveLocationLink != null)
                const PopupMenuItem(
                  value: 'map',
                  child: Row(
                    children: [
                      Icon(Icons.directions_outlined, size: 18, color: _muted),
                      SizedBox(width: 8),
                      Text('Open in Maps'),
                    ],
                  ),
                ),
              const PopupMenuItem(
                value: 'refresh',
                child: Row(
                  children: [
                    Icon(Icons.refresh, size: 18, color: _muted),
                    SizedBox(width: 8),
                    Text('Refresh Details'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'home',
                child: Row(
                  children: [
                    Icon(Icons.home_outlined, size: 18, color: _muted),
                    SizedBox(width: 8),
                    Text('Back to Home'),
                  ],
                ),
              ),
            ],
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.more_vert,
                color: Color(0xFF1E293B),
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // COMPLETED STATUS BANNER
  // ==========================================
  Widget _buildCompletedBanner() {
    final isCompleted = effectiveStatus.toLowerCase().contains('complete');
    if (!isCompleted) return const SizedBox.shrink();

    final duration = effectiveDuration;
    final completedAt = effectiveCompletedAt;
    String timeDisplay = 'Task completed successfully';
    if (completedAt.isNotEmpty) {
      try {
        final dt = DateTime.parse(completedAt).toLocal();
        final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
        final ampm = dt.hour >= 12 ? 'PM' : 'AM';
        final minute = dt.minute.toString().padLeft(2, '0');
        timeDisplay = 'Completed on ${dt.day}/${dt.month}/${dt.year} at $hour:$minute $ampm';
      } catch (_) {}
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: _green,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_outline,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Task Completed',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF065F46),
                      ),
                    ),
                    if (isCompleted)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD1FAE5),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '$effectivePoints Points',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF047857),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  timeDisplay,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF047857),
                  ),
                ),
                if (duration.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.timer_outlined,
                        size: 13,
                        color: Color(0xFF059669),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Duration: $duration',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF047857),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TASK & PRODUCT OVERVIEW
  // ==========================================
  Widget _buildTaskOverviewCard() {
    return _cardWrapper(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isInstallation
                      ? const Color(0xFFF3E8FF)
                      : const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  effectiveTaskType,
                  style: TextStyle(
                    color: isInstallation
                        ? const Color(0xFF9333EA)
                        : const Color(0xFF0082FB),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Builder(
                builder: (context) {
                  final isComplete =
                      effectiveStatus.toLowerCase().contains('complete');
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isComplete ? _greenBg : const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isComplete) ...[
                          const Icon(Icons.check, size: 12, color: _green),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          effectiveStatus,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isComplete ? _green : const Color(0xFF0082FB),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            effectiveProductName,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: _ink,
            ),
          ),
          if (effectiveProductCode.isNotEmpty || effectiveProductCategory.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              [
                if (effectiveProductCode.isNotEmpty) effectiveProductCode,
                if (effectiveProductCategory.isNotEmpty) effectiveProductCategory,
                if (effectiveInstallationType.isNotEmpty) effectiveInstallationType,
              ].join(' • '),
              style: const TextStyle(fontSize: 13, color: _muted),
            ),
          ],
          if (effectiveWarranty.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.verified_user_outlined, size: 14, color: _faint),
                const SizedBox(width: 4),
                Text(
                  'Warranty: $effectiveWarranty',
                  style: const TextStyle(fontSize: 12, color: _slate),
                ),
              ],
            ),
          ],
          if (effectiveProductDescription.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              effectiveProductDescription,
              style: const TextStyle(
                fontSize: 12,
                color: _muted,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // CUSTOMER DETAILS CARD
  // ==========================================
  Widget _buildCustomerCard() {
    final phone = effectiveCustomerPhone;
    final whatsapp = effectiveCustomerWhatsapp.isNotEmpty
        ? effectiveCustomerWhatsapp
        : phone;
    final email = effectiveCustomerEmail;
    final locationLink = effectiveLocationLink;

    return _sectionCard(
      icon: Icons.person_outline,
      title: 'Customer & Location Details',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Color(0xFFEFF6FF),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  effectiveCustomerName.isNotEmpty
                      ? effectiveCustomerName[0].toUpperCase()
                      : 'C',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _blue,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      effectiveCustomerName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: _ink,
                      ),
                    ),
                    if (effectiveCustomerCode.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Code: $effectiveCustomerCode',
                        style: const TextStyle(fontSize: 12, color: _muted),
                      ),
                    ],
                    if (effectiveContactPerson != effectiveCustomerName &&
                        effectiveContactPerson.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Contact: $effectiveContactPerson',
                        style: const TextStyle(fontSize: 12, color: _slate),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Contact actions (Call & WhatsApp)
          if (phone.isNotEmpty || whatsapp.isNotEmpty) ...[
            Row(
              children: [
                if (phone.isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _callPhone(phone),
                      icon: const Icon(Icons.call, size: 15, color: _blue),
                      label: Text(
                        phone,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _blue,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: const Color(0xFFF0F7FF),
                        side: const BorderSide(color: Color(0xFFBFDBFE)),
                        padding: const EdgeInsets.symmetric(
                          vertical: 9,
                          horizontal: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                if (phone.isNotEmpty && whatsapp.isNotEmpty)
                  const SizedBox(width: 8),
                if (whatsapp.isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openWhatsApp(whatsapp),
                      icon: const Icon(
                        Icons.chat_bubble_outline,
                        size: 15,
                        color: Color(0xFF16A34A),
                      ),
                      label: const Text(
                        'WhatsApp',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF16A34A),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: const Color(0xFFF0FDF4),
                        side: const BorderSide(color: Color(0xFFA7F3D0)),
                        padding: const EdgeInsets.symmetric(
                          vertical: 9,
                          horizontal: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],

          if (email.isNotEmpty) ...[
            _infoRow(
              'Email',
              email,
              onTap: () => _sendEmail(email),
              actionIcon: Icons.email_outlined,
            ),
          ],

          _infoRow('Address', effectiveAddress, multiline: true),
          _infoRow('Area', effectiveArea),

          if (locationLink != null) ...[
            const SizedBox(height: 4),
            _buildLocationCard(locationLink),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // LOCATION CARD
  // ==========================================
  Widget _buildLocationCard(String url) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F7FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _blue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  color: _blue,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Google Maps Location',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      url,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: _muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _copyAndNotify(url, 'Location link'),
                  icon: const Icon(Icons.copy_rounded, size: 15, color: _slate),
                  label: const Text(
                    'Copy Link',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _slate,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: _line),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _openLocationLink(url),
                  icon: const Icon(
                    Icons.directions,
                    size: 16,
                    color: Colors.white,
                  ),
                  label: const Text(
                    'Navigate',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _blue,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // EXECUTION DETAILS (SITE VISIT / INSTALLATION)
  // ==========================================
  Widget _buildExecutionDetailsCard() {
    final photos = effectivePhotos;

    if (isInstallation) {
      final inst = _task?['installation_details'] as Map? ??
          widget.rawTask?['installation_details'] as Map?;
      final serviceType = inst?['service_type']?.toString() ?? 'Standard Installation';
      final stage = inst?['service_stage_done']?.toString() ?? 'Completed';
      final inputTds = inst?['input_tds']?.toString();
      final outputTds = inst?['output_tds']?.toString();
      final parts = inst?['parts_used']?.toString();
      final notes = inst?['additional_notes']?.toString();
      final paymentMode = inst?['payment_mode']?.toString();
      final paymentAmount = inst?['payment_collected']?.toString();

      return _sectionCard(
        icon: Icons.build_circle_outlined,
        title: 'Installation Execution Details',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _infoRow('Service Type', serviceType),
            _infoRow('Stage Completed', stage),

            if (inputTds != null || outputTds != null) ...[
              const SizedBox(height: 6),
              _buildTdsComparison(inputTds, outputTds),
              const SizedBox(height: 12),
            ],

            if (parts != null && parts.isNotEmpty)
              _infoRow('Parts Used', parts, multiline: true),

            if (paymentMode != null && paymentMode.isNotEmpty) ...[
              _infoRow('Payment Mode', paymentMode.toUpperCase()),
              if (paymentAmount != null && paymentAmount.isNotEmpty)
                _infoRow('Amount Collected', 'AED $paymentAmount'),
            ],

            if (notes != null && notes.isNotEmpty)
              _infoRow('Technician Notes', notes, multiline: true),

            if (photos.isNotEmpty) ...[
              const SizedBox(height: 10),
              _buildPhotosGallery(photos),
            ],
          ],
        ),
      );
    } else {
      // Site Visit Details
      final site = _task?['site_details'] as Map? ??
          widget.rawTask?['site_details'] as Map?;
      final outcome = effectiveOutcome;
      final checklist = site?['site_checklist'] as Map?;
      final inputTds = site?['input_tds']?.toString() ??
          site?['water_input_tds']?.toString() ??
          site?['tds_value']?.toString() ??
          site?['water_tds']?.toString() ??
          checklist?['water_input_tds']?.toString() ??
          checklist?['input_tds']?.toString() ??
          checklist?['tds_value']?.toString();
      final outputTds = site?['output_tds']?.toString() ??
          site?['water_output_tds']?.toString() ??
          checklist?['water_output_tds']?.toString() ??
          checklist?['output_tds']?.toString();
      final specialTools = site?['special_materials_tools']?.toString();
      final thirdParty = site?['third_party_scope']?.toString();
      final siteNotes = site?['site_notes']?.toString() ??
          site?['additional_notes']?.toString();

      Color outcomeColor = _blue;
      Color outcomeBg = const Color(0xFFEFF6FF);
      if (outcome.toLowerCase().contains('proceed')) {
        outcomeColor = _green;
        outcomeBg = _greenBg;
      } else if (outcome.toLowerCase().contains('progress')) {
        outcomeColor = const Color(0xFFD97706);
        outcomeBg = const Color(0xFFFEF3C7);
      } else if (outcome.toLowerCase().contains('scope')) {
        outcomeColor = const Color(0xFFDC2626);
        outcomeBg = const Color(0xFFFEE2E2);
      }

      return _sectionCard(
        icon: Icons.fact_check_outlined,
        title: 'Site Visit Findings',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Outcome badge
            Row(
              children: [
                const Text(
                  'Visit Outcome',
                  style: TextStyle(fontSize: 12, color: _muted),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: outcomeBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    outcome,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: outcomeColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (inputTds != null || outputTds != null) ...[
              _buildTdsComparison(inputTds, outputTds),
              const SizedBox(height: 12),
            ],

            // Checklist
            if (checklist != null && checklist.isNotEmpty) ...[
              const SizedBox(height: 6),
              const Text(
                'Site Readiness Checklist',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _slate,
                ),
              ),
              const SizedBox(height: 8),
              _buildChecklistTile(
                'Water Connection Ready',
                checklist['water_ready'] == true || checklist['water'] == true,
              ),
              _buildChecklistTile(
                'Electricity Ready',
                checklist['electricity_ready'] == true ||
                    checklist['electricity'] == true,
              ),
              _buildChecklistTile(
                'Installation Space Ready',
                checklist['site_ready'] == true || checklist['space_ready'] == true,
              ),
              const SizedBox(height: 12),
            ],

            if (specialTools != null && specialTools.isNotEmpty)
              _infoRow('Special Tools / Materials', specialTools, multiline: true),

            if (thirdParty != null && thirdParty.isNotEmpty)
              _infoRow('Third Party Scope', thirdParty, multiline: true),

            if (siteNotes != null && siteNotes.isNotEmpty)
              _infoRow('Site Notes', siteNotes, multiline: true),

            if (photos.isNotEmpty) ...[
              const SizedBox(height: 10),
              _buildPhotosGallery(photos),
            ],
          ],
        ),
      );
    }
  }

  // ==========================================
  // TDS COMPARISON WIDGET
  // ==========================================
  Widget _buildTdsComparison(String? input, String? output) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Column(
            children: [
              const Text(
                'Input TDS',
                style: TextStyle(fontSize: 11, color: _muted),
              ),
              const SizedBox(height: 4),
              Text(
                input != null && input.isNotEmpty ? '$input ppm' : 'N/A',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFDC2626),
                ),
              ),
            ],
          ),
          const Icon(Icons.arrow_forward, size: 18, color: _faint),
          Column(
            children: [
              const Text(
                'Output TDS',
                style: TextStyle(fontSize: 11, color: _muted),
              ),
              const SizedBox(height: 4),
              Text(
                output != null && output.isNotEmpty ? '$output ppm' : 'N/A',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _green,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // CHECKLIST TILE
  // ==========================================
  Widget _buildChecklistTile(String label, bool isChecked) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(
            isChecked ? Icons.check_circle : Icons.cancel,
            size: 16,
            color: isChecked ? _green : _faint,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: isChecked ? _ink : _muted,
              fontWeight: isChecked ? FontWeight.w500 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // PHOTOS GALLERY
  // ==========================================
  Widget _buildPhotosGallery(List<String> photos) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Uploaded Photos',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _slate,
              ),
            ),
            Text(
              '${photos.length} photos',
              style: const TextStyle(fontSize: 11, color: _muted),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: photos.map((url) {
            return GestureDetector(
              onTap: () => _showImagePreview(context, url),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    border: Border.all(color: _line),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Image.network(
                    _formatImageUrl(url),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Center(
                      child: Icon(Icons.image, size: 28, color: _faint),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ==========================================
  // VERIFICATION CARD (OTP / HANDOVER)
  // ==========================================
  Widget _buildVerificationCard() {
    final site = _task?['site_details'] as Map? ??
        widget.rawTask?['site_details'] as Map?;
    final otpVerified = site?['customer_otp_verified'] == true ||
        _task?['customer_otp_verified'] == true;
    final verifiedAt = site?['customer_otp_verified_at']?.toString() ??
        _task?['customer_otp_verified_at']?.toString();

    String verifiedText = 'Customer OTP Verified';
    if (verifiedAt != null && verifiedAt.isNotEmpty) {
      try {
        final dt = DateTime.parse(verifiedAt).toLocal();
        verifiedText = 'Verified on ${dt.day}/${dt.month}/${dt.year} at ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
      } catch (_) {}
    }

    final contract = _task?['contract_details'] as Map? ??
        widget.rawTask?['contract_details'] as Map?;
    final dealCode = contract?['deal_code']?.toString();
    final contractCode = contract?['contract_code']?.toString();

    return _sectionCard(
      icon: Icons.verified_outlined,
      title: 'Handover & Verification',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: otpVerified ? const Color(0xFFECFDF5) : const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: otpVerified ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  otpVerified ? Icons.verified : Icons.info_outline,
                  color: otpVerified ? _green : const Color(0xFFD97706),
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        otpVerified
                            ? 'Customer OTP Verified'
                            : 'OTP Verification Pending',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: otpVerified ? const Color(0xFF065F46) : const Color(0xFF92400E),
                        ),
                      ),
                      if (otpVerified) ...[
                        const SizedBox(height: 2),
                        Text(
                          verifiedText,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF047857),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (dealCode != null && dealCode.isNotEmpty) ...[
            const SizedBox(height: 12),
            _infoRow('Deal Reference', dealCode),
          ],
          if (contractCode != null && contractCode.isNotEmpty)
            _infoRow('Contract Code', contractCode),
        ],
      ),
    );
  }

  // ==========================================
  // SCHEDULE & TIMELINE CARD
  // ==========================================
  Widget _buildScheduleTimelineCard() {
    return _sectionCard(
      icon: Icons.calendar_month_outlined,
      title: 'Schedule & Execution Timeline',
      child: Column(
        children: [
          _infoRow(
            'Scheduled Date',
            [
              if (effectiveScheduledDate.isNotEmpty) effectiveScheduledDate,
              if (effectiveScheduledTime.isNotEmpty) effectiveScheduledTime,
            ].join(', '),
          ),
          if (effectiveStartedAt.isNotEmpty)
            _infoRow('Started At', _formatTimestamp(effectiveStartedAt)),
          if (effectiveCompletedAt.isNotEmpty)
            _infoRow('Completed At', _formatTimestamp(effectiveCompletedAt)),
          if (effectiveDuration.isNotEmpty)
            _infoRow('Total Time Spent', effectiveDuration, isLast: true),
        ],
      ),
    );
  }

  String _formatTimestamp(String raw) {
    try {
      final dt = DateTime.parse(raw).toLocal();
      final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      final minute = dt.minute.toString().padLeft(2, '0');
      return '${dt.day}/${dt.month}/${dt.year}, $hour:$minute $ampm';
    } catch (_) {
      return raw;
    }
  }

  // ==========================================
  // TECHNICIAN CARD
  // ==========================================
  Widget _buildTechnicianCard() {
    final tech = _task?['technician'] as Map? ??
        widget.rawTask?['technician'] as Map?;
    if (tech == null || tech.isEmpty) return const SizedBox.shrink();

    final techName = tech['name']?.toString() ?? 'Technician';
    final empId = tech['employee_id']?.toString() ?? '';
    final area = tech['service_area']?.toString() ?? '';
    final techPhone = tech['phone']?.toString() ?? '';

    return _sectionCard(
      icon: Icons.badge_outlined,
      title: 'Assigned Technician',
      child: Column(
        children: [
          _infoRow('Technician Name', techName),
          if (empId.isNotEmpty) _infoRow('Employee ID', empId),
          if (area.isNotEmpty) _infoRow('Service Area', area),
          if (techPhone.isNotEmpty)
            _infoRow('Phone', techPhone, isLast: true),
        ],
      ),
    );
  }

  // ==========================================
  // SHARED CARD & ROW HELPERS
  // ==========================================
  Widget _cardWrapper({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _sectionCard({
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: _blue),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _infoRow(
    String label,
    String value, {
    bool isLast = false,
    bool multiline = false,
    VoidCallback? onTap,
    IconData? actionIcon,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment:
            multiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: _muted)),
          const SizedBox(width: 16),
          Expanded(
            child: GestureDetector(
              onTap: onTap,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment:
                    multiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                children: [
                  if (actionIcon != null) ...[
                    Icon(actionIcon, size: 14, color: _blue),
                    const SizedBox(width: 4),
                  ],
                  Flexible(
                    child: Text(
                      value,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12,
                        color: onTap != null ? _blue : _ink,
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                        decoration: onTap != null ? TextDecoration.underline : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
