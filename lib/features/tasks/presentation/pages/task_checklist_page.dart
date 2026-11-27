import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:hygen_technician/core/di/injection.dart';
import 'package:hygen_technician/features/home/presentation/bloc/home_bloc.dart';
import 'package:hygen_technician/features/home/presentation/bloc/home_event.dart';
import 'package:hygen_technician/features/home/presentation/pages/main_screen.dart';
import 'package:hygen_technician/features/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:hygen_technician/features/tasks/presentation/bloc/tasks_event.dart';
import 'package:hygen_technician/features/tasks/presentation/pages/task_completed_page.dart';
import 'package:hygen_technician/features/tasks/data/models/spare_part_model.dart';
import 'package:url_launcher/url_launcher.dart';

class TaskChecklistPage extends StatefulWidget {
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
  final String preferredDate;
  final String preferredTime;
  final String address;
  final String points;
  final String status;
  final int initialStep;
  final String? locationLink;

  const TaskChecklistPage({
    super.key,
    this.rawTaskId,
    this.rawTask,
    this.taskId = '#INS1025',
    this.customerName = 'Ahmed Mohammed',
    this.customerPhone = '+91 98765 43210',
    this.customerLandline = '+91 484 1234567',
    this.productName = 'Commercial RO System',
    this.productCategory = 'Domestic',
    this.productItemName = 'PureFlow D100',
    this.itemCode = 'PF-D100',
    this.taskType = 'Site Visit',
    this.location = 'Palakkad, Kerala',
    this.date = 'Sep 10, 2026',
    this.preferredDate = '15 Sep 2026',
    this.preferredTime = '10:00 AM - 12:00 PM',
    this.address =
        'Door No. 12/456, Green Valley Apartments, Olavakkode Road, Palakkad, Kerala - 678001',
    this.points = '+50',
    this.status = 'Pending',
    this.initialStep = 0,
    this.locationLink,
  });

  @override
  State<TaskChecklistPage> createState() => _TaskChecklistPageState();
}

class _SitePhoto {
  final File? file;
  final ImageProvider? image;
  const _SitePhoto({this.file, this.image});
}

class _ProductItem {
  final int id;
  final String name;
  const _ProductItem({required this.id, required this.name});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _ProductItem &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

enum _BtnStyle { filled, tonal, outlined }

class _TaskChecklistPageState extends State<TaskChecklistPage> {
  // ---- Design tokens ----
  static const Color _blue = Color(0xFF0082FB);
  static const Color _ink = Color(0xFF0F172A);
  static const Color _slate = Color(0xFF334155);
  static const Color _muted = Color(0xFF64748B);
  static const Color _faint = Color(0xFF94A3B8);
  static const Color _line = Color(0xFFE2E8F0);
  static const Color _pageBg = Color(0xFFF8FAFC);
  static const Color _chipBg = Color(0xFFEEF2F7);

  late int _currentStep;
  int _selectedOutcome = 0; // 0: Proceed, 1: WIP, 2: Not in Our Scope
  bool _isStartingTask = false;
  bool _isCompletingTask = false;
  bool _isSavingStep = false;
  DateTime? _taskStartedAt;

  Map<String, dynamic>? _taskDetails;

  String _formatDuration(DateTime start, DateTime end) {
    final diff = end.difference(start).abs();
    if (diff.inHours > 0) {
      final mins = diff.inMinutes % 60;
      return mins > 0 ? '${diff.inHours} hr $mins mins' : '${diff.inHours} hr';
    } else if (diff.inMinutes > 0) {
      return '${diff.inMinutes} mins';
    } else if (diff.inSeconds > 0) {
      return '${diff.inSeconds} secs';
    } else {
      return '1 min';
    }
  }

  bool get isInstallation {
    final t = widget.taskType.toLowerCase();
    final rawType =
        widget.rawTask?['task_type']?.toString().toLowerCase() ?? '';
    final rawTypeDisplay =
        widget.rawTask?['task_type_display']?.toString().toLowerCase() ?? '';
    final fetchedType =
        _taskDetails?['task_type']?.toString().toLowerCase() ?? '';
    final fetchedTypeDisplay =
        _taskDetails?['task_type_display']?.toString().toLowerCase() ?? '';
    return t.contains('installation') ||
        rawType.contains('installation') ||
        rawTypeDisplay.contains('installation') ||
        fetchedType.contains('installation') ||
        fetchedTypeDisplay.contains('installation') ||
        (widget.rawTask?['installation_details'] != null &&
            widget.rawTask!['installation_details'] is Map &&
            (widget.rawTask!['installation_details'] as Map).isNotEmpty);
  }

  String get effectiveCustomerName =>
      _taskDetails?['customer_details']?['customer_name']?.toString() ??
      _taskDetails?['customer']?['customer_name']?.toString() ??
      widget.customerName;

  String get effectiveCustomerPhone =>
      _taskDetails?['customer_details']?['contact_number']?.toString() ??
      _taskDetails?['customer']?['contact_number']?.toString() ??
      widget.customerPhone;

  String? get siteLocationLink {
    final s1 = _taskDetails?['site_details']?['location_link']?.toString();
    if (s1 != null && s1.trim().isNotEmpty) return s1.trim();
    final s2 = widget.rawTask?['site_details']?['location_link']?.toString();
    if (s2 != null && s2.trim().isNotEmpty) return s2.trim();
    return null;
  }

  String? get customerLocationLink {
    final c1 = _taskDetails?['customer_details']?['location_link']?.toString();
    if (c1 != null && c1.trim().isNotEmpty) return c1.trim();
    final c2 =
        widget.rawTask?['customer_details']?['location_link']?.toString();
    if (c2 != null && c2.trim().isNotEmpty) return c2.trim();
    return null;
  }

  String? get effectiveLocationLink {
    final siteLink = siteLocationLink;
    if (siteLink != null) return siteLink;

    final custLink = customerLocationLink;
    if (custLink != null) return custLink;

    final top1 = _taskDetails?['location_link']?.toString();
    if (top1 != null && top1.trim().isNotEmpty) return top1.trim();
    final top2 = widget.rawTask?['location_link']?.toString();
    if (top2 != null && top2.trim().isNotEmpty) return top2.trim();

    if (widget.locationLink != null && widget.locationLink!.trim().isNotEmpty) {
      return widget.locationLink!.trim();
    }
    return null;
  }

  String get effectiveAddress {
    final siteDetails =
        _taskDetails?['site_details'] as Map? ??
        widget.rawTask?['site_details'] as Map?;
    final villaFlat = siteDetails?['villa_flat_no']?.toString();
    final siteAddr = siteDetails?['address']?.toString();
    if (villaFlat != null && villaFlat.trim().isNotEmpty) {
      return villaFlat.trim();
    }
    if (siteAddr != null && siteAddr.trim().isNotEmpty) {
      return siteAddr.trim();
    }

    final customerDetails =
        _taskDetails?['customer_details'] as Map? ??
        widget.rawTask?['customer_details'] as Map?;
    final line1 = customerDetails?['address_line1']?.toString();
    final line2 = customerDetails?['address_line2']?.toString();
    final city = customerDetails?['city']?.toString();
    final custAddr = [
      line1,
      line2,
      city,
    ].where((s) => s != null && s.trim().isNotEmpty).join(', ');
    if (custAddr.isNotEmpty) return custAddr;

    final customerAddr = customerDetails?['address']?.toString();
    if (customerAddr != null && customerAddr.trim().isNotEmpty) {
      return customerAddr.trim();
    }

    return widget.address;
  }

  String get effectiveArea {
    final siteDetails =
        _taskDetails?['site_details'] as Map? ??
        widget.rawTask?['site_details'] as Map?;
    final siteArea = siteDetails?['area']?.toString();
    if (siteArea != null && siteArea.trim().isNotEmpty) return siteArea.trim();

    final customerDetails =
        _taskDetails?['customer_details'] as Map? ??
        widget.rawTask?['customer_details'] as Map?;
    final custArea = customerDetails?['area']?.toString();
    if (custArea != null && custArea.trim().isNotEmpty) return custArea.trim();

    return widget.location.split(',').first.trim();
  }

  String get effectiveSiteContactPerson {
    final siteDetails =
        _taskDetails?['site_details'] as Map? ??
        widget.rawTask?['site_details'] as Map?;
    final cp = siteDetails?['contact_person']?.toString();
    if (cp != null && cp.trim().isNotEmpty) return cp.trim();
    return effectiveCustomerName;
  }

  String get effectiveSiteContactNumber {
    final siteDetails =
        _taskDetails?['site_details'] as Map? ??
        widget.rawTask?['site_details'] as Map?;
    final cn = siteDetails?['contact_number']?.toString();
    if (cn != null && cn.trim().isNotEmpty) return cn.trim();
    return effectiveCustomerPhone;
  }

  Future<void> _openLocationLink(String urlString) async {
    final cleanUrl = urlString.trim();
    if (cleanUrl.isEmpty) return;
    try {
      final uri = Uri.parse(cleanUrl);
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        final fallbackLaunched = await launchUrl(uri);
        if (!fallbackLaunched && mounted) {
          _copyAndNotify(cleanUrl);
        }
      }
    } catch (_) {
      if (mounted) {
        _copyAndNotify(cleanUrl);
      }
    }
  }

  void _copyAndNotify(String url) {
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Location link copied to clipboard'),
        action: SnackBarAction(label: 'OK', onPressed: () {}),
      ),
    );
  }

  dynamic get effectiveTaskId {
    if (widget.rawTaskId != null) return widget.rawTaskId;
    final digits = widget.taskId.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isNotEmpty) return digits;
    return widget.taskId;
  }

  String get _enteredOtp => _otpControllers.map((c) => c.text.trim()).join();

  String get _apiOutcomeValue {
    switch (_selectedOutcome) {
      case 0:
        return 'proceed_to_installation';
      case 1:
        return 'work_in_progress';
      case 2:
        return 'not_in_our_scope';
      default:
        return 'proceed_to_installation';
    }
  }

  // Step 2 (Site Visit Details)
  final List<_SitePhoto> _photos = [];
  final TextEditingController _siteInputTdsController = TextEditingController();
  final TextEditingController _siteOutputTdsController = TextEditingController();
  bool _showSiteTdsValidationError = false;
  bool _waterReady = false;
  bool _electricityReady = false;
  bool _siteReady = false;

  List<_ProductItem> _productOptions = [
    const _ProductItem(id: 1, name: 'PureFlow D100'),
    const _ProductItem(id: 2, name: 'Commercial RO System'),
    const _ProductItem(id: 3, name: 'PureFlow D200 UV'),
  ];
  _ProductItem? _selectedProduct;
  bool _isManualProduct = false;
  late final TextEditingController _manualProductController;

  late final TextEditingController _materialsController;
  late final TextEditingController _thirdPartyController;

  // Step 3 (Report)
  late TextEditingController _remarksController;

  // Installation specific state
  String _serviceType = 'Installation';
  final List<String> _serviceTypeOptions = [
    'Installation',
    'RO Purifier Standard Installation',
    'Commercial RO Installation',
    'Water Purifier Relocation & Installation',
    'Filter Replacement & Installation',
  ];

  late final TextEditingController _inputTdsController;
  late final TextEditingController _outputTdsController;

  final List<String> _selectedParts = [];
  final TextEditingController _partsInputController = TextEditingController();
  List<SparePartItem> _availableSpareParts = [];
  bool _isLoadingSpareParts = false;
  bool _showTdsValidationError = false;

  String _serviceStageDone = 'S1 – Site Preparation & Mounting';
  final List<String> _serviceStageOptions = [
    'S1 – Site Preparation & Mounting',
    'S2 – Plumbing & Electrical Connection',
    'S3 – Membrane & Filter Installation',
    'S4 – Flushing, Calibration & Leakage Check',
    'S5 – Customer Demo & Handover',
  ];

  late final TextEditingController _installationNotesController;
  final List<_SitePhoto> _installationPhotos = [];

  String _paymentMode = 'Cash';
  late final TextEditingController _paymentAmountController;

  // Step 4 (OTP) - 4 digits
  final List<TextEditingController> _otpControllers = List.generate(
    4,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _otpFocusNodes = List.generate(4, (_) => FocusNode());
  Timer? _resendTimer;
  int _secondsRemaining = 28;

  String _normalizePaymentMode(String mode) {
    final lower = mode.trim().toLowerCase();
    if (lower.contains('cash')) return 'cash';
    if (lower.contains('cheque') || lower.contains('check')) return 'cheque';
    if (lower.contains('wire') || lower.contains('wired')) {
      return 'wired_transfer';
    }
    if (lower.contains('pos')) return 'pos';
    if (lower.contains('link')) return 'payment_link';
    if (lower.contains('tabby')) return 'tabby';
    return lower.replaceAll(' ', '_');
  }

  String _parsePaymentMode(dynamic raw) {
    if (raw == null) return 'Cash';
    final s = raw.toString().trim().toUpperCase();
    if (s.contains('CHEQUE') || s.contains('CHECK')) return 'Cheque';
    if (s.contains('WIRE')) return 'Wired Transfer';
    if (s.contains('POS')) return 'POS';
    if (s.contains('LINK')) return 'Payment Link';
    if (s.contains('TABBY')) return 'Tabby';
    if (s.contains('CASH')) return 'Cash';
    return 'Cash';
  }

  String _formatPaymentAmount(String raw) {
    final clean =
        raw.replaceAll(',', '').replaceAll(RegExp(r'[^0-9.]'), '').trim();
    if (clean.isEmpty) return '0.00';
    final parsed = double.tryParse(clean);
    if (parsed != null) {
      return parsed.toStringAsFixed(2);
    }
    return clean;
  }

  @override
  void initState() {
    super.initState();
    final rawStarted =
        widget.rawTask?['started_at']?.toString() ??
        widget.rawTask?['schedule_details']?['started_at']?.toString();
    if (rawStarted != null && rawStarted.isNotEmpty) {
      try {
        _taskStartedAt = DateTime.parse(rawStarted);
      } catch (_) {}
    }
    final rawStatus = widget.status.toLowerCase();
    if (_taskStartedAt == null &&
        (rawStatus == 'in_progress' || rawStatus == 'in progress')) {
      _taskStartedAt = DateTime.now();
    }

    if (widget.status.toLowerCase() == 'completed') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder:
                  (_) => TaskCompletedPage(
                    rawTaskId: widget.rawTaskId ?? effectiveTaskId,
                    rawTask: widget.rawTask,
                    taskId: widget.taskId,
                    customerName: effectiveCustomerName,
                    productName: widget.productName,
                    taskType: widget.taskType,
                    location: widget.location,
                    date: widget.date,
                    points: widget.points,
                  ),
            ),
          );
        }
      });
    }
    _currentStep = widget.initialStep;
    _selectedProduct = _productOptions.first;
    _fetchProducts();
    _fetchSpareParts();

    _manualProductController = TextEditingController(text: '');
    _remarksController = TextEditingController(text: '');
    _materialsController = TextEditingController(text: '');
    _thirdPartyController = TextEditingController(text: '');

    // Initialize installation controllers
    final inst = widget.rawTask?['installation_details'];
    if (inst is Map) {
      if (inst['service_type'] != null &&
          inst['service_type'].toString().isNotEmpty) {
        final s = inst['service_type'].toString();
        if (!_serviceTypeOptions.contains(s)) _serviceTypeOptions.add(s);
        _serviceType = s;
      }
      _inputTdsController = TextEditingController(
        text:
            inst['input_tds']?.toString().isNotEmpty == true
                ? inst['input_tds'].toString()
                : '',
      );
      _outputTdsController = TextEditingController(
        text:
            inst['output_tds']?.toString().isNotEmpty == true
                ? inst['output_tds'].toString()
                : '',
      );
      if (inst['parts_used'] != null &&
          inst['parts_used'].toString().isNotEmpty) {
        final partsList =
            inst['parts_used']
                .toString()
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList();
        if (partsList.isNotEmpty) {
          _selectedParts.clear();
          _selectedParts.addAll(partsList);
        }
      }
      if (inst['service_stage_done'] != null &&
          inst['service_stage_done'].toString().isNotEmpty) {
        final s = inst['service_stage_done'].toString();
        if (!_serviceStageOptions.contains(s)) _serviceStageOptions.add(s);
        _serviceStageDone = s;
      }
      _installationNotesController = TextEditingController(
        text: inst['additional_notes']?.toString() ?? '',
      );
      if (inst['payment_mode'] != null &&
          inst['payment_mode'].toString().isNotEmpty) {
        _paymentMode = _parsePaymentMode(inst['payment_mode']);
      }
      _paymentAmountController = TextEditingController(
        text:
            inst['payment_collected']?.toString().isNotEmpty == true
                ? inst['payment_collected'].toString()
                : (widget.rawTask?['payment_collected']?.toString() ?? ''),
      );
    } else {
      _inputTdsController = TextEditingController(text: '');
      _outputTdsController = TextEditingController(text: '');
      _installationNotesController = TextEditingController();
      _paymentAmountController = TextEditingController(text: '');
    }

    final initialSite = widget.rawTask?['site_details'];
    if (initialSite is Map) {
      final inTds = initialSite['input_tds'] ??
          initialSite['water_input_tds'] ??
          initialSite['tds_value'] ??
          initialSite['water_tds'];
      final outTds =
          initialSite['output_tds'] ?? initialSite['water_output_tds'];
      if (inTds != null) _siteInputTdsController.text = inTds.toString();
      if (outTds != null) _siteOutputTdsController.text = outTds.toString();
    }

    _fetchTaskDetails();
    _startResendTimer();
  }

  Future<void> _fetchTaskDetails() async {
    try {
      final details = await taskRepository.getTaskDetails(effectiveTaskId);
      if (details.isNotEmpty && mounted) {
        setState(() {
          _taskDetails = details;
          final startedStr =
              details['started_at']?.toString() ??
              details['schedule_details']?['started_at']?.toString();
          if (startedStr != null && startedStr.isNotEmpty) {
            try {
              _taskStartedAt = DateTime.parse(startedStr);
            } catch (_) {}
          }
          final site = details['site_details'];
          if (site is Map) {
            final inTds = site['input_tds'] ??
                site['water_input_tds'] ??
                site['tds_value'] ??
                site['water_tds'];
            final outTds = site['output_tds'] ?? site['water_output_tds'];
            if (inTds != null && _siteInputTdsController.text.isEmpty) {
              _siteInputTdsController.text = inTds.toString();
            }
            if (outTds != null && _siteOutputTdsController.text.isEmpty) {
              _siteOutputTdsController.text = outTds.toString();
            }
          }
          final inst = details['installation_details'];
          if (inst is Map) {
            if (inst['service_type'] != null &&
                inst['service_type'].toString().isNotEmpty) {
              final s = inst['service_type'].toString();
              if (!_serviceTypeOptions.contains(s)) _serviceTypeOptions.add(s);
              _serviceType = s;
            }
            if (inst['input_tds'] != null &&
                inst['input_tds'].toString().isNotEmpty) {
              _inputTdsController.text = inst['input_tds'].toString();
            }
            if (inst['output_tds'] != null &&
                inst['output_tds'].toString().isNotEmpty) {
              _outputTdsController.text = inst['output_tds'].toString();
            }
            if (inst['parts_used'] != null &&
                inst['parts_used'].toString().isNotEmpty) {
              final partsList =
                  inst['parts_used']
                      .toString()
                      .split(',')
                      .map((e) => e.trim())
                      .where((e) => e.isNotEmpty)
                      .toList();
              if (partsList.isNotEmpty) {
                _selectedParts.clear();
                _selectedParts.addAll(partsList);
              }
            }
            if (inst['service_stage_done'] != null &&
                inst['service_stage_done'].toString().isNotEmpty) {
              final s = inst['service_stage_done'].toString();
              if (!_serviceStageOptions.contains(s)) {
                _serviceStageOptions.add(s);
              }
              _serviceStageDone = s;
            }
            if (inst['additional_notes'] != null &&
                inst['additional_notes'].toString().isNotEmpty) {
              _installationNotesController.text =
                  inst['additional_notes'].toString();
            }
            if (inst['payment_mode'] != null &&
                inst['payment_mode'].toString().isNotEmpty) {
              _paymentMode = _parsePaymentMode(inst['payment_mode']);
            }
            if (inst['payment_collected'] != null &&
                inst['payment_collected'].toString().isNotEmpty) {
              _paymentAmountController.text =
                  inst['payment_collected'].toString();
            }
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchProducts() async {
    try {
      final list = await taskRepository.getProducts();
      if (list.isNotEmpty && mounted) {
        setState(() {
          _productOptions =
              list.map((item) {
                return _ProductItem(
                  id:
                      item['id'] is int
                          ? item['id']
                          : int.tryParse(item['id'].toString()) ?? 1,
                  name:
                      (item['product_name'] ??
                              item['name'] ??
                              'Product ${item['id']}')
                          .toString(),
                );
              }).toList();
          if (_productOptions.isNotEmpty) {
            _selectedProduct = _productOptions.firstWhere(
              (p) => p.id == _selectedProduct?.id,
              orElse: () => _productOptions.first,
            );
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchSpareParts() async {
    if (!isInstallation) return;
    setState(() => _isLoadingSpareParts = true);
    try {
      final list = await taskRepository.getSpareParts();
      if (mounted) {
        setState(() {
          _availableSpareParts = list.where((p) => p.isActive).toList();
          _isLoadingSpareParts = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingSpareParts = false);
      }
    }
  }

  String _getPartDisplayLabel(String partName) {
    for (final p in _availableSpareParts) {
      if (p.name.toLowerCase() == partName.toLowerCase() ||
          p.partCode.toLowerCase() == partName.toLowerCase()) {
        if (p.partCode.isNotEmpty && p.name != p.partCode) {
          return '${p.name} (${p.partCode})';
        }
        return p.name;
      }
    }
    return partName;
  }

  void _showSparePartsSelectorModal() {
    String searchQuery = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final q = searchQuery.toLowerCase().trim();
            final filtered = _availableSpareParts.where((p) {
              if (q.isEmpty) return true;
              return p.name.toLowerCase().contains(q) ||
                  p.partCode.toLowerCase().contains(q) ||
                  p.description.toLowerCase().contains(q);
            }).toList();

            final hasExactMatch = _availableSpareParts.any(
              (p) => p.name.toLowerCase() == q,
            );

            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(top: 12, bottom: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: Color(0xFFE0F2FE),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.build_circle_outlined,
                            color: Color(0xFF0284C7),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Select Spare Parts',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: _ink,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Select parts used from the catalog',
                                style: TextStyle(fontSize: 12, color: _muted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: _muted, size: 20),
                          onPressed: () => Navigator.of(bottomSheetContext).pop(),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: _line),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _line),
                      ),
                      child: TextField(
                        onChanged: (val) {
                          setModalState(() => searchQuery = val);
                        },
                        style: const TextStyle(fontSize: 14, color: _ink),
                        decoration: InputDecoration(
                          hintText: 'Search by part name or code...',
                          hintStyle: const TextStyle(fontSize: 13, color: _faint),
                          prefixIcon: const Icon(Icons.search, color: _muted, size: 20),
                          suffixIcon: searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 16, color: _muted),
                                  onPressed: () {
                                    setModalState(() => searchQuery = '');
                                  },
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _isLoadingSpareParts
                        ? const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 12),
                                Text(
                                  'Loading spare parts...',
                                  style: TextStyle(fontSize: 13, color: _muted),
                                ),
                              ],
                            ),
                          )
                        : _availableSpareParts.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.inventory_2_outlined,
                                      size: 40,
                                      color: _faint,
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'No spare parts found',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: _slate,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Could not load spare parts from server',
                                      style: TextStyle(fontSize: 12, color: _muted),
                                    ),
                                    const SizedBox(height: 12),
                                    OutlinedButton.icon(
                                      onPressed: () async {
                                        setModalState(() {});
                                        await _fetchSpareParts();
                                        setModalState(() {});
                                        if (mounted) setState(() {});
                                      },
                                      icon: const Icon(Icons.refresh, size: 16),
                                      label: const Text('Retry'),
                                    ),
                                  ],
                                ),
                              )
                            : ListView(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 6,
                                ),
                                children: [
                                  if (filtered.isEmpty) ...[
                                    const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 24),
                                      child: Center(
                                        child: Text(
                                          'No catalog spare parts match your search',
                                          style: TextStyle(fontSize: 13, color: _muted),
                                        ),
                                      ),
                                    ),
                                  ],
                                  for (int idx = 0; idx < filtered.length; idx++) ...[
                                    () {
                                      final part = filtered[idx];
                                      final isSelected =
                                          _selectedParts.contains(part.name);

                                      return Column(
                                        children: [
                                          InkWell(
                                            onTap: () {
                                              setState(() {
                                                if (isSelected) {
                                                  _selectedParts.remove(part.name);
                                                } else {
                                                  _selectedParts.add(part.name);
                                                }
                                              });
                                              setModalState(() {});
                                            },
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(
                                                vertical: 12,
                                                horizontal: 4,
                                              ),
                                              child: Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Container(
                                                    width: 22,
                                                    height: 22,
                                                    margin: const EdgeInsets.only(
                                                      top: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: isSelected
                                                          ? const Color(0xFF0284C7)
                                                          : Colors.white,
                                                      borderRadius:
                                                          BorderRadius.circular(6),
                                                      border: Border.all(
                                                        color: isSelected
                                                            ? const Color(0xFF0284C7)
                                                            : const Color(
                                                              0xFFCBD5E1,
                                                            ),
                                                        width: 1.5,
                                                      ),
                                                    ),
                                                    child: isSelected
                                                        ? const Icon(
                                                            Icons.check,
                                                            size: 16,
                                                            color: Colors.white,
                                                          )
                                                        : null,
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Row(
                                                          children: [
                                                            Expanded(
                                                              child: Text(
                                                                part.name,
                                                                style: TextStyle(
                                                                  fontSize: 14,
                                                                  fontWeight:
                                                                      isSelected
                                                                          ? FontWeight.bold
                                                                          : FontWeight.w600,
                                                                  color: isSelected
                                                                      ? const Color(
                                                                        0xFF0369A1,
                                                                      )
                                                                      : _ink,
                                                                ),
                                                              ),
                                                            ),
                                                            if (part.partCode
                                                                .isNotEmpty)
                                                              Container(
                                                                padding:
                                                                    const EdgeInsets.symmetric(
                                                                  horizontal: 8,
                                                                  vertical: 2,
                                                                ),
                                                                decoration: BoxDecoration(
                                                                  color: const Color(
                                                                    0xFFF1F5F9,
                                                                  ),
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                    6,
                                                                  ),
                                                                  border: Border.all(
                                                                    color: const Color(
                                                                      0xFFE2E8F0,
                                                                    ),
                                                                  ),
                                                                ),
                                                                child: Text(
                                                                  part.partCode,
                                                                  style:
                                                                      const TextStyle(
                                                                    fontSize: 11,
                                                                    fontWeight:
                                                                        FontWeight.w600,
                                                                    color: Color(
                                                                      0xFF475569,
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                          ],
                                                        ),
                                                        if (part.description
                                                            .isNotEmpty) ...[
                                                          const SizedBox(
                                                            height: 3,
                                                          ),
                                                          Text(
                                                            part.description,
                                                            style: const TextStyle(
                                                              fontSize: 12,
                                                              color: _muted,
                                                            ),
                                                            maxLines: 2,
                                                            overflow: TextOverflow
                                                                .ellipsis,
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          if (idx < filtered.length - 1)
                                            const Divider(height: 1, color: _line),
                                        ],
                                      );
                                    }(),
                                  ],
                                  if (searchQuery.trim().isNotEmpty &&
                                      !hasExactMatch) ...[
                                    const SizedBox(height: 8),
                                    ListTile(
                                      leading: const Icon(
                                        Icons.add_circle_outline,
                                        color: Color(0xFF0284C7),
                                      ),
                                      title: Text(
                                        'Add "${searchQuery.trim()}"',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: Color(0xFF0284C7),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      subtitle: const Text(
                                        'Add as custom spare part',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: _muted,
                                        ),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        side: const BorderSide(
                                          color: Color(0xFFBAE6FD),
                                        ),
                                      ),
                                      tileColor: const Color(0xFFF0F9FF),
                                      onTap: () {
                                        final custom = searchQuery.trim();
                                        if (!_selectedParts.contains(custom)) {
                                          setState(() => _selectedParts.add(custom));
                                          setModalState(() => searchQuery = '');
                                        }
                                      },
                                    ),
                                  ],
                                ],
                              ),
                  ),
                  Container(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      12,
                      20,
                      MediaQuery.of(context).viewInsets.bottom + 16,
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: _line)),
                    ),
                    child: Row(
                      children: [
                        if (_selectedParts.isNotEmpty)
                          TextButton(
                            onPressed: () {
                              setState(() => _selectedParts.clear());
                              setModalState(() {});
                            },
                            child: const Text(
                              'Clear All',
                              style: TextStyle(
                                color: Color(0xFFEF4444),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        const Spacer(),
                        ElevatedButton(
                          onPressed: () => Navigator.of(bottomSheetContext).pop(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0284C7),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            _selectedParts.isEmpty
                                ? 'Done'
                                : 'Done (${_selectedParts.length})',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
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

  void _startResendTimer() {
    _resendTimer?.cancel();
    _secondsRemaining = 28;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        timer.cancel();
      }
    });
  }

  void _setManualMode(bool manual) {
    setState(() {
      _isManualProduct = manual;
      if (manual &&
          _manualProductController.text.trim().isEmpty &&
          _selectedProduct != null) {
        _manualProductController.text = _selectedProduct!.name;
        _manualProductController.selection = TextSelection.collapsed(
          offset: _manualProductController.text.length,
        );
      }
    });
  }

  @override
  void dispose() {
    _manualProductController.dispose();
    _remarksController.dispose();
    _siteInputTdsController.dispose();
    _siteOutputTdsController.dispose();
    _materialsController.dispose();
    _thirdPartyController.dispose();
    _inputTdsController.dispose();
    _outputTdsController.dispose();
    _partsInputController.dispose();
    _installationNotesController.dispose();
    _paymentAmountController.dispose();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _otpFocusNodes) {
      f.dispose();
    }
    _resendTimer?.cancel();
    super.dispose();
  }

  void _onStepBack() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _onStepNext() async {
    if (!isInstallation) {
      if (_currentStep == 1) {
        final inTds = _siteInputTdsController.text.trim();
        final outTds = _siteOutputTdsController.text.trim();
        if (inTds.isEmpty || outTds.isEmpty) {
          setState(() => _showSiteTdsValidationError = true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Water Input TDS and Output TDS are mandatory fields. Please enter both values.',
              ),
              backgroundColor: Color(0xFFEF4444),
            ),
          );
          return;
        }

        if (_isManualProduct &&
            _manualProductController.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Please enter the suggested product name or select from list',
              ),
              backgroundColor: Color(0xFFEF4444),
            ),
          );
          return;
        }
      }
      if (_currentStep < 3) {
        if (_currentStep == 2) {
          for (final c in _otpControllers) {
            c.clear();
          }
          _startResendTimer();
        }
        setState(() => _currentStep++);
      } else {
        _completeTask();
      }
      return;
    }

    if (_currentStep == 0) {
      setState(() => _currentStep = 1);
    } else if (_currentStep == 1) {
      final inputTds = _inputTdsController.text.trim();
      final outputTds = _outputTdsController.text.trim();
      if (inputTds.isEmpty || outputTds.isEmpty) {
        setState(() => _showTdsValidationError = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Input TDS and Output TDS are mandatory fields. Please enter both values.',
            ),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
        return;
      }
      await _saveInstallationServiceInfo();
    } else if (_currentStep == 2) {
      await _saveInstallationOtherDetails();
    } else if (_currentStep == 3) {
      await _completeInstallationTask();
    }
  }

  Future<void> _saveInstallationServiceInfo() async {
    final inputTds = _inputTdsController.text.trim();
    final outputTds = _outputTdsController.text.trim();
    if (inputTds.isEmpty || outputTds.isEmpty) {
      setState(() => _showTdsValidationError = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Input TDS and Output TDS are mandatory fields. Please enter both values.',
          ),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    setState(() => _isSavingStep = true);
    try {
      final parts = _selectedParts.join(', ');
      await taskRepository.saveInstallationDetails(
        taskId: effectiveTaskId,
        serviceType: _serviceType,
        inputTds: _inputTdsController.text.trim(),
        outputTds: _outputTdsController.text.trim(),
        partsUsed: parts,
        serviceStageDone: _serviceStageDone,
        additionalNotes: _installationNotesController.text.trim(),
      );
      if (mounted) {
        setState(() {
          _isSavingStep = false;
          _currentStep = 2;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSavingStep = false);
        final err = e.toString().replaceAll('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err),
            backgroundColor: const Color(0xFFEF4444),
            action: SnackBarAction(
              label: 'Proceed',
              textColor: Colors.white,
              onPressed: () {
                setState(() => _currentStep = 2);
              },
            ),
          ),
        );
      }
    }
  }

  Future<void> _saveInstallationOtherDetails() async {
    setState(() => _isSavingStep = true);
    try {
      final photoFiles =
          _installationPhotos
              .where((p) => p.file != null)
              .map((p) => p.file!)
              .toList();
      final paymentAmt = _formatPaymentAmount(_paymentAmountController.text);
      final paymentMode = _normalizePaymentMode(_paymentMode);

      // 1. Save payment & photos via /api/technician/tasks/<id>/installation/
      await taskRepository.saveInstallationMediaAndPayment(
        taskId: effectiveTaskId,
        paymentMode: paymentMode,
        paymentCollected: paymentAmt,
        photos: photoFiles,
      );

      // 2. Request customer in-app OTP via POST /api/technician/tasks/<id>/request-customer-otp/
      String? msg;
      try {
        final otpRes = await taskRepository.requestCustomerOtp(effectiveTaskId);
        msg = otpRes['message']?.toString();
      } catch (otpErr) {
        debugPrint('Error requesting customer OTP: $otpErr');
      }

      if (mounted) {
        for (final c in _otpControllers) {
          c.clear();
        }
        _startResendTimer();
        setState(() {
          _isSavingStep = false;
          _currentStep = 3;
        });

        if (msg != null && msg.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(msg),
              backgroundColor: const Color(0xFF16A34A),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSavingStep = false);
        final err = e.toString().replaceAll('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err),
            backgroundColor: const Color(0xFFEF4444),
            action: SnackBarAction(
              label: 'Proceed',
              textColor: Colors.white,
              onPressed: () {
                _startResendTimer();
                setState(() => _currentStep = 3);
              },
            ),
          ),
        );
      }
    }
  }

  Future<void> _completeInstallationTask() async {
    final otp = _enteredOtp;
    if (otp.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter the complete 4-digit customer OTP'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    final inputTdsVal = _inputTdsController.text.trim();
    final outputTdsVal = _outputTdsController.text.trim();
    if (inputTdsVal.isEmpty || outputTdsVal.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Input TDS and Output TDS are mandatory fields. Please enter both values.',
          ),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    setState(() => _isCompletingTask = true);
    try {
      final photoFiles =
          _installationPhotos
              .where((p) => p.file != null)
              .map((p) => p.file!)
              .toList();
      final paymentAmt = _formatPaymentAmount(_paymentAmountController.text);
      final paymentMode = _normalizePaymentMode(_paymentMode);
      final parts = _selectedParts.join(', ');

      final res = await taskRepository.completeInstallation(
        taskId: effectiveTaskId,
        otp: otp,
        serviceType: _serviceType,
        inputTds: _inputTdsController.text.trim().replaceAll(
          RegExp(r'[^0-9.]'),
          '',
        ),
        outputTds: _outputTdsController.text.trim().replaceAll(
          RegExp(r'[^0-9.]'),
          '',
        ),
        partsUsed: parts,
        serviceStageDone: _serviceStageDone,
        additionalNotes: _installationNotesController.text.trim(),
        paymentMode: paymentMode,
        paymentCollected: paymentAmt,
        photos: photoFiles,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res['message']?.toString() ??
                  'Installation completed successfully.',
            ),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );

        context.read<HomeBloc>().add(const HomeRefreshRequested());
        context.read<TasksBloc>().add(const TasksRefreshRequested());

        final now = DateTime.now();
        final startTime = _taskStartedAt ?? now;
        final actualDuration = _formatDuration(startTime, now);

        dynamic earnedPoints =
            res['points_earned'] ??
            res['points'] ??
            res['data']?['points_earned'] ??
            res['data']?['points'] ??
            (res['task'] is Map
                ? (res['task']['points_earned'] ?? res['task']['points'])
                : null);
        final pointsStr =
            earnedPoints != null
                ? (earnedPoints.toString().startsWith('+')
                    ? earnedPoints.toString()
                    : '+$earnedPoints')
                : widget.points;

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder:
                (_) => TaskCompletedPage(
                  rawTaskId: widget.rawTaskId ?? effectiveTaskId,
                  rawTask: _taskDetails ?? widget.rawTask,
                  completionResponse: res,
                  taskId: widget.taskId,
                  customerName: effectiveCustomerName,
                  productName: widget.productName,
                  taskType: 'Installation',
                  location: widget.location,
                  date: widget.date,
                  duration: actualDuration,
                  startedAt: startTime.toIso8601String(),
                  completedAt: now.toIso8601String(),
                  outcome: 'Installation Successful',
                  photosCount: _installationPhotos.length,
                  points: pointsStr,
                ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final err = e.toString().replaceAll('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCompletingTask = false);
      }
    }
  }

  Future<void> _addPhoto({bool forInstallation = false}) async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  forInstallation
                      ? 'Add Installed Unit Photo'
                      : 'Add Site Photo',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined, color: _blue),
                  title: const Text('Take Photo with Camera'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    try {
                      final picker = ImagePicker();
                      final picked = await picker.pickImage(
                        source: ImageSource.camera,
                        imageQuality: 80,
                      );
                      if (picked != null) {
                        final file = File(picked.path);
                        setState(() {
                          final photo = _SitePhoto(
                            file: file,
                            image: FileImage(file),
                          );
                          if (forInstallation) {
                            _installationPhotos.add(photo);
                          } else {
                            _photos.add(photo);
                          }
                        });
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Could not access camera: $e'),
                          ),
                        );
                      }
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: _blue,
                  ),
                  title: const Text('Choose from Gallery'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    try {
                      final picker = ImagePicker();
                      final picked = await picker.pickImage(
                        source: ImageSource.gallery,
                        imageQuality: 80,
                      );
                      if (picked != null) {
                        final file = File(picked.path);
                        setState(() {
                          final photo = _SitePhoto(
                            file: file,
                            image: FileImage(file),
                          );
                          if (forInstallation) {
                            _installationPhotos.add(photo);
                          } else {
                            _photos.add(photo);
                          }
                        });
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Could not access gallery: $e'),
                          ),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _startTask() async {
    final currentStatus = widget.status.toLowerCase();
    if (currentStatus == 'in_progress' || currentStatus == 'in progress') {
      _taskStartedAt ??= DateTime.now();
      _onStepNext();
      return;
    }

    setState(() => _isStartingTask = true);
    try {
      final res = await taskRepository.startTask(effectiveTaskId);
      _taskStartedAt = DateTime.now();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res['message']?.toString() ?? 'Task started successfully.',
            ),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
        context.read<HomeBloc>().add(const HomeRefreshRequested());
        context.read<TasksBloc>().add(const TasksRefreshRequested());
        _onStepNext();
      }
    } catch (e) {
      _taskStartedAt ??= DateTime.now();
      if (mounted) {
        final err = e.toString().replaceAll('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err),
            backgroundColor: const Color(0xFFEF4444),
            action: SnackBarAction(
              label: 'Proceed',
              textColor: Colors.white,
              onPressed: _onStepNext,
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isStartingTask = false);
      }
    }
  }

  Future<void> _completeTask() async {
    final otp = _enteredOtp;
    if (otp.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter the complete 4-digit customer OTP'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    final inTds = _siteInputTdsController.text.trim();
    final outTds = _siteOutputTdsController.text.trim();
    if (inTds.isEmpty || outTds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Water Input TDS and Output TDS are mandatory fields. Please enter both values.',
          ),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    if (_isManualProduct && _manualProductController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter the suggested product name or select from list',
          ),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    setState(() => _isCompletingTask = true);

    try {
      final Map<String, dynamic> siteChecklist = {
        'water_pressure_ok': _waterReady,
        'water_connection_ready': _waterReady,
        'electricity_connection_ready': _electricityReady,
        'site_ready': _siteReady,
        'water_input_tds': inTds,
        'water_output_tds': outTds,
        'input_tds': inTds,
        'output_tds': outTds,
        'tds_value': inTds,
      };

      final List<File> photoFiles =
          _photos.where((p) => p.file != null).map((p) => p.file!).toList();

      final contractType =
          widget.rawTask?['contract_details']?['contract_type']?.toString() ??
          widget.rawTask?['contract']?['contract_type']?.toString() ??
          widget.rawTask?['site_details']?['contract_type']?.toString() ??
          'annual';

      final outcome = _apiOutcomeValue;

      final dynamic suggestedProductVal =
          _isManualProduct
              ? _manualProductController.text.trim()
              : (_selectedProduct?.id ?? 1);

      final res = await taskRepository.completeSiteVisit(
        taskId: effectiveTaskId,
        otp: otp,
        contractType: contractType,
        suggestedProduct: suggestedProductVal,
        specialMaterialsTools:
            _materialsController.text.trim().isNotEmpty
                ? _materialsController.text.trim()
                : '',
        thirdPartyScope:
            _thirdPartyController.text.trim().isNotEmpty
                ? _thirdPartyController.text.trim()
                : '',
        siteChecklist: siteChecklist,
        siteVisitOutcome: outcome,
        additionalNotes:
            _remarksController.text.trim().isNotEmpty
                ? _remarksController.text.trim()
                : '',
        inputTds: inTds,
        outputTds: outTds,
        photos: photoFiles,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res['message']?.toString() ??
                  'Site visit task completed successfully.',
            ),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );

        context.read<HomeBloc>().add(const HomeRefreshRequested());
        context.read<TasksBloc>().add(const TasksRefreshRequested());

        String outcomeText = 'Proceed to Installation';
        if (_selectedOutcome == 1) {
          outcomeText = 'Work in Progress Site';
        } else if (_selectedOutcome == 2) {
          outcomeText = 'Not in Our Scope';
        }

        final now = DateTime.now();
        final startTime = _taskStartedAt ?? now;
        final actualDuration = _formatDuration(startTime, now);

        dynamic earnedPoints =
            res['points_earned'] ??
            res['points'] ??
            res['data']?['points_earned'] ??
            res['data']?['points'] ??
            (res['task'] is Map
                ? (res['task']['points_earned'] ?? res['task']['points'])
                : null);
        final pointsStr =
            earnedPoints != null
                ? (earnedPoints.toString().startsWith('+')
                    ? earnedPoints.toString()
                    : '+$earnedPoints')
                : widget.points;

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder:
                (_) => TaskCompletedPage(
                  rawTaskId: widget.rawTaskId ?? effectiveTaskId,
                  rawTask: _taskDetails ?? widget.rawTask,
                  completionResponse: res,
                  taskId: widget.taskId,
                  customerName: effectiveCustomerName,
                  productName: widget.productName,
                  taskType: widget.taskType,
                  location: widget.location,
                  date: widget.date,
                  duration: actualDuration,
                  startedAt: startTime.toIso8601String(),
                  completedAt: now.toIso8601String(),
                  outcome: outcomeText,
                  photosCount: _photos.length,
                  points: pointsStr,
                ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final err = e.toString().replaceAll('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCompletingTask = false);
      }
    }
  }

  void _navigateToHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MainScreen(
      initialIndex: 1,
      taskChecklist: Scaffold(
        backgroundColor: _pageBg,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildStepper(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: _buildCurrentStepContent(),
                ),
              ),
              _buildBottomActionButtons(),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // SHARED HELPERS
  // ==========================================
  BoxDecoration _cardDecoration({Color? borderColor}) => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    border: borderColor == null ? null : Border.all(color: borderColor),
    boxShadow: const [
      BoxShadow(color: Color(0x120F172A), blurRadius: 12, offset: Offset(0, 2)),
    ],
  );

  Widget _sectionCard({
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: _ink),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: _ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _stepTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _blue,
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(fontSize: 12, color: _muted)),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _infoBanner({
    String? title,
    required String text,
    Color bodyColor = _muted,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: _blue,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Text(
              'i',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                fontStyle: FontStyle.italic,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title,
                    style: const TextStyle(
                      color: _blue,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  text,
                  style: TextStyle(color: bodyColor, fontSize: 13, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, {double radius = 28}) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: c),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 12, color: _faint),
      filled: true,
      fillColor: Colors.white,
      counterText: '',
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      border: border(_line),
      enabledBorder: border(_line),
      focusedBorder: border(_blue),
    );
  }

  Widget _buildTextArea(TextEditingController controller, String hint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          minLines: 3,
          maxLines: 4,
          maxLength: 500,
          style: const TextStyle(fontSize: 15, color: _slate, height: 1.4),
          decoration: _inputDecoration(hint, radius: 20),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            '${controller.text.length}/500',
            style: const TextStyle(fontSize: 12, color: _faint),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // HEADER
  // ==========================================
  Widget _circleIcon(IconData icon) => Container(
    width: 44,
    height: 44,
    decoration: const BoxDecoration(color: _chipBg, shape: BoxShape.circle),
    child: Icon(icon, color: const Color(0xFF1E293B), size: 22),
  );

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: _onStepBack,
            child: _circleIcon(Icons.arrow_back),
          ),
          Column(
            children: [
              const Text(
                'Task Checklist',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.taskId,
                style: const TextStyle(fontSize: 14, color: _faint),
              ),
            ],
          ),
          PopupMenuButton<String>(
            offset: const Offset(0, 48),
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (val) {
              if (val == 'home') _navigateToHome();
              if (val == 'map' && effectiveLocationLink != null) {
                _openLocationLink(effectiveLocationLink!);
              }
            },
            itemBuilder:
                (context) => [
                  const PopupMenuItem(
                    value: 'details',
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, size: 18, color: _muted),
                        SizedBox(width: 8),
                        Text('Task Details'),
                      ],
                    ),
                  ),
                  if (effectiveLocationLink != null)
                    const PopupMenuItem(
                      value: 'map',
                      child: Row(
                        children: [
                          Icon(
                            Icons.directions_outlined,
                            size: 18,
                            color: _muted,
                          ),
                          SizedBox(width: 8),
                          Text('Open in Maps'),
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
            child: _circleIcon(Icons.more_vert),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // STEPPER
  // ==========================================
  Widget _buildStepper() {
    final titles =
        isInstallation
            ? const ['Site Details', 'Service Info', 'Other Details', 'OTP']
            : const ['Site Details', 'Site Visit', 'Report', 'Customer OTP'];
    final count = titles.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: LayoutBuilder(
        builder: (context, c) {
          final cell = c.maxWidth / count;
          final lineStart = cell / 2;
          final lineLength = cell * (count - 1);
          final progress =
              (lineLength / (count - 1)) * _currentStep.clamp(0, count - 1);

          return Stack(
            children: [
              // base line
              Positioned(
                top: 14,
                left: lineStart,
                width: lineLength,
                child: Container(height: 2, color: _line),
              ),
              // progress line
              Positioned(
                top: 14,
                left: lineStart,
                width: progress,
                child: Container(height: 2, color: _blue),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < count; i++)
                    SizedBox(width: cell, child: _buildStepNode(i, titles[i])),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStepNode(int i, String title) {
    final isCompleted = _currentStep > i;
    final isActive = _currentStep == i;
    final highlighted = isCompleted || isActive;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // Only allow jumping back to steps that are already done.
      onTap: isCompleted ? () => setState(() => _currentStep = i) : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: highlighted ? _blue : const Color(0xFFEEF2F7),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child:
                isCompleted
                    ? const Icon(Icons.check, color: Colors.white, size: 18)
                    : Text(
                      '${i + 1}',
                      style: TextStyle(
                        color: isActive ? Colors.white : _muted,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: highlighted ? _blue : _muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentStepContent() {
    if (isInstallation) {
      switch (_currentStep) {
        case 0:
          return _buildSiteDetailsStep();
        case 1:
          return _buildInstallationServiceInfoStep();
        case 2:
          return _buildInstallationOtherDetailsStep();
        case 3:
          return _buildCustomerOtpStep();
        default:
          return _buildSiteDetailsStep();
      }
    } else {
      switch (_currentStep) {
        case 0:
          return _buildSiteDetailsStep();
        case 1:
          return _buildSiteVisitStep();
        case 2:
          return _buildReportStep();
        case 3:
          return _buildCustomerOtpStep();
        default:
          return _buildSiteDetailsStep();
      }
    }
  }

  // ==========================================
  // STEP 1: CUSTOMER & SITE DETAILS
  // ==========================================
  Widget _buildSiteDetailsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle(
          'Customer & Site Details',
          'Verify the Customer and site details',
        ),
        _buildTaskSummaryCard(),
        const SizedBox(height: 14),
        _sectionCard(
          icon: Icons.person,
          title: 'Customer Details',
          child: Column(
            children: [
              _infoRow('Customer Name', effectiveCustomerName),
              _infoRow('Mobile Number', effectiveCustomerPhone),
              _infoRow(
                'Phone No.',
                widget.customerLandline,
                isLast: customerLocationLink == null,
              ),
              if (customerLocationLink != null)
                _infoLinkRow(
                  'Location Link',
                  customerLocationLink!,
                  onTap: () => _openLocationLink(customerLocationLink!),
                  isLast: true,
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _sectionCard(
          icon: Icons.inventory_2,
          title: 'Product Details',
          child: Column(
            children: [
              _infoRow('Product Category', widget.productCategory),
              _infoRow('Product', widget.productItemName),
              _infoRow('Item Code', widget.itemCode, isLast: true),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _sectionCard(
          icon: Icons.content_paste_search,
          title: 'Schedule Details',
          child: Column(
            children: [
              _infoRow('Preferred Date', widget.preferredDate),
              _infoRow('Preferred Time', widget.preferredTime, isLast: true),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _sectionCard(
          icon: Icons.location_on,
          title: 'Installation Site Details',
          child: Column(
            children: [
              _infoRow('Address', effectiveAddress, multiline: true),
              _infoRow('Area', effectiveArea),
              _infoRow('Contact Person', effectiveSiteContactPerson),
              _infoRow('Contact Number', effectiveSiteContactNumber),
              if (effectiveLocationLink != null) ...[
                _infoLinkRow(
                  'Location Link',
                  effectiveLocationLink!,
                  onTap: () => _openLocationLink(effectiveLocationLink!),
                ),
                const SizedBox(height: 6),
                _buildLocationCard(effectiveLocationLink!),
                const SizedBox(height: 12),
              ],
              _infoRow(
                'Remarks',
                _remarksController.text,
                multiline: true,
                isLast: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildTaskSummaryCard() {
    final isCompleted =
        widget.status.toLowerCase().contains('complete') ||
        (_taskDetails?['status']?.toString().toLowerCase().contains(
              'complete',
            ) ??
            false) ||
        (_taskDetails?['status_display']?.toString().toLowerCase().contains(
              'complete',
            ) ??
            false) ||
        (widget.rawTask?['status']?.toString().toLowerCase().contains(
              'complete',
            ) ??
            false);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(borderColor: const Color(0xFFBFDBFE)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: type chip + status
          Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    widget.taskType,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _blue,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              _buildStatusBadge(widget.status),
            ],
          ),
          const SizedBox(height: 12),

          // Row 2: details + points badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      effectiveCustomerName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.taskId,
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.productName,
                      style: const TextStyle(
                        fontSize: 12,
                        color: _slate,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (isCompleted) ...[
                const SizedBox(width: 8),
                _ScallopBadge(
                  label:
                      widget.points.startsWith('+')
                          ? widget.points
                          : '+${widget.points}',
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: _line),
          const SizedBox(height: 12),

          // Row 3: location (+ map chip) and date
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 14, color: _faint),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  effectiveArea.isNotEmpty ? effectiveArea : widget.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
              ),
              if (effectiveLocationLink != null) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _openLocationLink(effectiveLocationLink!),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.directions, size: 12, color: _blue),
                        SizedBox(width: 3),
                        Text(
                          'Map',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: _blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 12),
              const Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: _faint,
              ),
              const SizedBox(width: 4),
              Text(
                widget.date,
                style: const TextStyle(fontSize: 11, color: _muted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final completed = status == 'Completed';
    final bg = completed ? const Color(0xFFDCFCE7) : const Color(0xFFFFF4E5);
    final fg = completed ? const Color(0xFF16A34A) : const Color(0xFFEA580C);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            status,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(
    String label,
    String value, {
    bool isLast = false,
    bool multiline = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: _muted, height: 1.35),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12,
                color: _ink,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoLinkRow(
    String label,
    String url, {
    required VoidCallback onTap,
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: _muted)),
          const SizedBox(width: 16),
          Expanded(
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(4),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.open_in_new, size: 13, color: _blue),
                  SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Open in Maps',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12,
                        color: _blue,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                        decorationColor: _blue,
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
                      style: const TextStyle(fontSize: 11, color: _muted),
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
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: url));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Location link copied to clipboard'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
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
  // STEP 2: SITE VISIT DETAILS
  // ==========================================
  Widget _buildSiteVisitStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('Site Visit Details', 'Inspect and add Site visit Details'),

        // Site Photos
        _sectionCard(
          icon: Icons.camera_alt,
          title: 'Site Photos',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, c) {
                  const gap = 10.0;
                  final tile = (c.maxWidth - gap * 3) / 4;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (var i = 0; i < _photos.length; i++)
                        _buildPhotoTile(i, tile),
                      if (_photos.length < 4) _buildAddPhotoTile(tile),
                    ],
                  );
                },
              ),
              const SizedBox(height: 10),
              const Text(
                'Upload Clear Photos of the installation site',
                style: TextStyle(fontSize: 13, color: _faint),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Water Test Details (Input TDS & Output TDS)
        _sectionCard(
          icon: Icons.water_drop,
          title: 'Water Test Details',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Input TDS
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: (_showSiteTdsValidationError &&
                                  _siteInputTdsController.text.trim().isEmpty)
                              ? const Color(0xFFEF4444)
                              : _line,
                          width: (_showSiteTdsValidationError &&
                                  _siteInputTdsController.text.trim().isEmpty)
                              ? 1.5
                              : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: (_showSiteTdsValidationError &&
                                      _siteInputTdsController.text
                                          .trim()
                                          .isEmpty)
                                  ? const Color(0xFFFEE2E2)
                                  : const Color(0xFFF1F5F9),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.arrow_downward,
                              color: (_showSiteTdsValidationError &&
                                      _siteInputTdsController.text
                                          .trim()
                                          .isEmpty)
                                  ? const Color(0xFFEF4444)
                                  : _slate,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                RichText(
                                  text: const TextSpan(
                                    text: 'Input TDS (ppm) ',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _muted,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: '*',
                                        style: TextStyle(
                                          color: Color(0xFFEF4444),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                TextField(
                                  controller: _siteInputTdsController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  onChanged: (_) {
                                    if (_showSiteTdsValidationError &&
                                        _siteInputTdsController.text
                                            .trim()
                                            .isNotEmpty &&
                                        _siteOutputTdsController.text
                                            .trim()
                                            .isNotEmpty) {
                                      setState(
                                        () =>
                                            _showSiteTdsValidationError = false,
                                      );
                                    } else {
                                      setState(() {});
                                    }
                                  },
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: _ink,
                                  ),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                    border: InputBorder.none,
                                    hintText: 'Required',
                                    hintStyle: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.normal,
                                      color: Color(0xFF94A3B8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Output TDS
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: (_showSiteTdsValidationError &&
                                  _siteOutputTdsController.text.trim().isEmpty)
                              ? const Color(0xFFEF4444)
                              : _line,
                          width: (_showSiteTdsValidationError &&
                                  _siteOutputTdsController.text.trim().isEmpty)
                              ? 1.5
                              : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: (_showSiteTdsValidationError &&
                                      _siteOutputTdsController.text
                                          .trim()
                                          .isEmpty)
                                  ? const Color(0xFFFEE2E2)
                                  : const Color(0xFFF1F5F9),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.arrow_upward,
                              color: (_showSiteTdsValidationError &&
                                      _siteOutputTdsController.text
                                          .trim()
                                          .isEmpty)
                                  ? const Color(0xFFEF4444)
                                  : _slate,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                RichText(
                                  text: const TextSpan(
                                    text: 'Output TDS (ppm) ',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _muted,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: '*',
                                        style: TextStyle(
                                          color: Color(0xFFEF4444),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                TextField(
                                  controller: _siteOutputTdsController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  onChanged: (_) {
                                    if (_showSiteTdsValidationError &&
                                        _siteInputTdsController.text
                                            .trim()
                                            .isNotEmpty &&
                                        _siteOutputTdsController.text
                                            .trim()
                                            .isNotEmpty) {
                                      setState(
                                        () =>
                                            _showSiteTdsValidationError = false,
                                      );
                                    } else {
                                      setState(() {});
                                    }
                                  },
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: _ink,
                                  ),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                    border: InputBorder.none,
                                    hintText: 'Required',
                                    hintStyle: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.normal,
                                      color: Color(0xFF94A3B8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (_showSiteTdsValidationError &&
                  (_siteInputTdsController.text.trim().isEmpty ||
                      _siteOutputTdsController.text.trim().isEmpty)) ...[
                const SizedBox(height: 8),
                const Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 14,
                      color: Color(0xFFEF4444),
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Both Input TDS and Output TDS are mandatory fields',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFFEF4444),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Site Checklist
        _sectionCard(
          icon: Icons.checklist_rounded,
          title: 'Site Checklist',
          child: Column(
            children: [
              _buildCheckTile(
                title: 'Water Connection Ready',
                value: _waterReady,
                onChanged: (v) => setState(() => _waterReady = v),
              ),
              _buildCheckTile(
                title: 'Electricity Connection Ready',
                value: _electricityReady,
                onChanged: (v) => setState(() => _electricityReady = v),
              ),
              _buildCheckTile(
                title: 'Overall Site Ready for connection',
                value: _siteReady,
                onChanged: (v) => setState(() => _siteReady = v),
                showDivider: false,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Suggested Product
        _sectionCard(
          icon: Icons.inventory_2_outlined,
          title: 'Suggested Product',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Segmented / Tab selector
              Container(
                decoration: BoxDecoration(
                  color: _chipBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _setManualMode(false),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color:
                                !_isManualProduct
                                    ? Colors.white
                                    : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow:
                                !_isManualProduct
                                    ? [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.06,
                                        ),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                    : null,
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.format_list_bulleted_rounded,
                                size: 16,
                                color: !_isManualProduct ? _blue : _muted,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Select from List',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight:
                                      !_isManualProduct
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                  color: !_isManualProduct ? _ink : _muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _setManualMode(true),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color:
                                _isManualProduct
                                    ? Colors.white
                                    : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow:
                                _isManualProduct
                                    ? [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.06,
                                        ),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                    : null,
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.edit_note_rounded,
                                size: 18,
                                color: _isManualProduct ? _blue : _muted,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Enter Manually',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight:
                                      _isManualProduct
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                  color: _isManualProduct ? _ink : _muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (!_isManualProduct) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: _line),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<_ProductItem>(
                      isExpanded: true,
                      value:
                          _productOptions.contains(_selectedProduct)
                              ? _selectedProduct
                              : (_productOptions.isNotEmpty
                                  ? _productOptions.first
                                  : null),
                      borderRadius: BorderRadius.circular(16),
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: _slate,
                      ),
                      hint: const Text(
                        'Select Product',
                        style: TextStyle(fontSize: 15, color: _muted),
                      ),
                      style: const TextStyle(fontSize: 15, color: _ink),
                      items: [
                        ..._productOptions.map(
                          (p) =>
                              DropdownMenuItem(value: p, child: Text(p.name)),
                        ),
                        const DropdownMenuItem(
                          value: _ProductItem(
                            id: -1,
                            name: '+ Enter Manually...',
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 16, color: _blue),
                              SizedBox(width: 8),
                              Text(
                                '+ Enter Manually...',
                                style: TextStyle(
                                  color: _blue,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          if (v.id == -1) {
                            _setManualMode(true);
                          } else {
                            setState(() => _selectedProduct = v);
                          }
                        }
                      },
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4),
                  child: GestureDetector(
                    onTap: () => _setManualMode(true),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_circle_outline, size: 14, color: _blue),
                        SizedBox(width: 5),
                        Text(
                          'Can’t find the product? Enter manually',
                          style: TextStyle(
                            fontSize: 12,
                            color: _blue,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                TextField(
                  controller: _manualProductController,
                  style: const TextStyle(fontSize: 15, color: _ink),
                  decoration: _inputDecoration(
                    'Enter suggested product name',
                  ).copyWith(
                    prefixIcon: const Icon(
                      Icons.inventory_2_outlined,
                      size: 20,
                      color: _muted,
                    ),
                    suffixIcon:
                        _manualProductController.text.isNotEmpty
                            ? IconButton(
                              icon: const Icon(
                                Icons.clear,
                                size: 18,
                                color: _faint,
                              ),
                              onPressed: () {
                                setState(() {
                                  _manualProductController.clear();
                                });
                              },
                            )
                            : null,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4),
                  child: GestureDetector(
                    onTap: () => _setManualMode(false),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.arrow_back_rounded, size: 14, color: _blue),
                        SizedBox(width: 5),
                        Text(
                          'Back to product list dropdown',
                          style: TextStyle(
                            fontSize: 12,
                            color: _blue,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Special Materials / Tools
        _sectionCard(
          icon: Icons.construction,
          title: 'Special Materials/Tools Required',
          child: _buildTextArea(
            _materialsController,
            'List any special materials or tools',
          ),
        ),
        const SizedBox(height: 14),

        // Third Party Scope
        _sectionCard(
          icon: Icons.groups,
          title: 'Third Party Scope',
          child: _buildTextArea(
            _thirdPartyController,
            'Describe any third party work',
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildPhotoTile(int index, double size) {
    final photo = _photos[index];
    return SizedBox(
      width: size,
      height: size * 0.9,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child:
                  photo.file != null
                      ? Image.file(photo.file!, fit: BoxFit.cover)
                      : photo.image != null
                      ? Image(image: photo.image!, fit: BoxFit.cover)
                      : Container(
                        color: _line,
                        child: const Icon(
                          Icons.image_outlined,
                          color: _faint,
                          size: 26,
                        ),
                      ),
            ),
          ),
          Positioned(
            top: 5,
            right: 5,
            child: GestureDetector(
              onTap: () => setState(() => _photos.removeAt(index)),
              child: Container(
                width: 20,
                height: 20,
                decoration: const BoxDecoration(
                  color: Color(0xCC0F172A),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 12, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddPhotoTile(double size) {
    return GestureDetector(
      onTap: _addPhoto,
      child: CustomPaint(
        painter: const _DashedRRectPainter(color: _blue, radius: 12),
        child: Container(
          width: size,
          height: size * 0.9,
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.camera_alt, color: _blue, size: 22),
              SizedBox(height: 4),
              Text(
                'Add Photo',
                style: TextStyle(
                  fontSize: 11,
                  color: _blue,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCheckTile({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool showDivider = true,
  }) {
    return Column(
      children: [
        InkWell(
          onTap: () => onChanged(!value),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: value,
                    activeColor: _blue,
                    side: const BorderSide(
                      color: Color(0xFFCBD5E1),
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    onChanged: (v) => onChanged(v ?? false),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontSize: 15, color: _slate),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showDivider) const Divider(height: 1, color: _line),
      ],
    );
  }

  // ==========================================
  // STEP 3: REPORT (SITE VISIT OUTCOME)
  // ==========================================
  Widget _buildReportStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle(
          'Site Visit Outcome',
          'Please choose your Suggestions about the Installation',
        ),
        _buildOutcomeCard(
          index: 0,
          title: 'Proceed to Installation',
          subtitle: 'Site is ready and can proceed with installation.',
          iconBg: const Color(0xFFCFF0DC),
          selectedBg: const Color(0xFFF0FAF5),
          icon: _filledCircleIcon(Icons.check, const Color(0xFF22C55E)),
        ),
        const SizedBox(height: 12),
        _buildOutcomeCard(
          index: 1,
          title: 'Work in Progress Site',
          subtitle: 'Additional work is required before proceeding.',
          iconBg: const Color(0xFFFFF1E6),
          selectedBg: const Color(0xFFFFF8F1),
          icon: _filledCircleIcon(
            Icons.access_time_filled,
            const Color(0xFFFB8C24),
            glyph: false,
          ),
        ),
        const SizedBox(height: 12),
        _buildOutcomeCard(
          index: 2,
          title: 'Not in Our Scope',
          subtitle: 'Requirement is not within our scope.',
          iconBg: const Color(0xFFFEE2E2),
          selectedBg: const Color(0xFFFFF5F5),
          icon: const Icon(Icons.close, color: Color(0xFFEF4444), size: 30),
        ),
        const SizedBox(height: 20),

        // Additional Notes (Remarks)
        _sectionCard(
          icon: Icons.description,
          title: 'Additional Notes (Remarks)',
          child: _buildTextArea(_remarksController, 'Add your remarks'),
        ),
        const SizedBox(height: 16),

        _infoBanner(
          text:
              'After submitting, the next step will be customer OTP verification to complete the site visit.',
          bodyColor: const Color(0xFF0369A1),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  /// Filled circle with a white glyph (check / clock), as used in the
  /// outcome cards. When [glyph] is false the icon itself is used as the
  /// filled circle (e.g. Icons.access_time_filled).
  Widget _filledCircleIcon(IconData icon, Color color, {bool glyph = true}) {
    if (!glyph) {
      return Icon(icon, color: color, size: 30);
    }
    return Container(
      width: 35,
      height: 35,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(icon, color: Colors.white, size: 20),
    );
  }

  Widget _buildOutcomeCard({
    required int index,
    required String title,
    required String subtitle,
    required Widget icon,
    required Color iconBg,
    required Color selectedBg,
  }) {
    final isSelected = _selectedOutcome == index;

    return GestureDetector(
      onTap: () => setState(() => _selectedOutcome = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? selectedBg : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? _blue : _line,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 55,
              height: 55,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: icon,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12.5, color: _faint),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? _blue : const Color(0xFFCBD5E1),
                  width: isSelected ? 2 : 1.5,
                ),
              ),
              alignment: Alignment.center,
              child:
                  isSelected
                      ? Container(
                        width: 14,
                        height: 14,
                        decoration: const BoxDecoration(
                          color: _blue,
                          shape: BoxShape.circle,
                        ),
                      )
                      : null,
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // INSTALLATION STEP 2: SERVICE INFO
  // ==========================================
  Widget _buildInstallationServiceInfoStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle(
          'Service Details',
          'Fill the service details for completing the task',
        ),

        // Water Test Details
        _sectionCard(
          icon: Icons.water_drop,
          title: 'Water Test Details',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Input TDS
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: (_showTdsValidationError &&
                                  _inputTdsController.text.trim().isEmpty)
                              ? const Color(0xFFEF4444)
                              : _line,
                          width: (_showTdsValidationError &&
                                  _inputTdsController.text.trim().isEmpty)
                              ? 1.5
                              : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: (_showTdsValidationError &&
                                      _inputTdsController.text.trim().isEmpty)
                                  ? const Color(0xFFFEE2E2)
                                  : const Color(0xFFF1F5F9),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.arrow_downward,
                              color: (_showTdsValidationError &&
                                      _inputTdsController.text.trim().isEmpty)
                                  ? const Color(0xFFEF4444)
                                  : _slate,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                RichText(
                                  text: const TextSpan(
                                    text: 'Input TDS (ppm) ',
                                    style: TextStyle(fontSize: 11, color: _muted),
                                    children: [
                                      TextSpan(
                                        text: '*',
                                        style: TextStyle(
                                          color: Color(0xFFEF4444),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                TextField(
                                  controller: _inputTdsController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  onChanged: (_) {
                                    if (_showTdsValidationError &&
                                        _inputTdsController.text
                                            .trim()
                                            .isNotEmpty &&
                                        _outputTdsController.text
                                            .trim()
                                            .isNotEmpty) {
                                      setState(
                                        () => _showTdsValidationError = false,
                                      );
                                    } else {
                                      setState(() {});
                                    }
                                  },
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: _ink,
                                  ),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                    border: InputBorder.none,
                                    hintText: 'Required',
                                    hintStyle: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.normal,
                                      color: Color(0xFF94A3B8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Output TDS
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: (_showTdsValidationError &&
                                  _outputTdsController.text.trim().isEmpty)
                              ? const Color(0xFFEF4444)
                              : _line,
                          width: (_showTdsValidationError &&
                                  _outputTdsController.text.trim().isEmpty)
                              ? 1.5
                              : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: (_showTdsValidationError &&
                                      _outputTdsController.text.trim().isEmpty)
                                  ? const Color(0xFFFEE2E2)
                                  : const Color(0xFFF1F5F9),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.arrow_upward,
                              color: (_showTdsValidationError &&
                                      _outputTdsController.text.trim().isEmpty)
                                  ? const Color(0xFFEF4444)
                                  : _slate,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                RichText(
                                  text: const TextSpan(
                                    text: 'Output TDS (ppm) ',
                                    style: TextStyle(fontSize: 11, color: _muted),
                                    children: [
                                      TextSpan(
                                        text: '*',
                                        style: TextStyle(
                                          color: Color(0xFFEF4444),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                TextField(
                                  controller: _outputTdsController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  onChanged: (_) {
                                    if (_showTdsValidationError &&
                                        _inputTdsController.text
                                            .trim()
                                            .isNotEmpty &&
                                        _outputTdsController.text
                                            .trim()
                                            .isNotEmpty) {
                                      setState(
                                        () => _showTdsValidationError = false,
                                      );
                                    } else {
                                      setState(() {});
                                    }
                                  },
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: _ink,
                                  ),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                    border: InputBorder.none,
                                    hintText: 'Required',
                                    hintStyle: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.normal,
                                      color: Color(0xFF94A3B8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (_showTdsValidationError &&
                  (_inputTdsController.text.trim().isEmpty ||
                      _outputTdsController.text.trim().isEmpty)) ...[
                const SizedBox(height: 8),
                const Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 14,
                      color: Color(0xFFEF4444),
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Both Input TDS and Output TDS are mandatory fields',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFFEF4444),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Parts Used
        _sectionCard(
          icon: Icons.build_rounded,
          title: 'Parts Used',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_selectedParts.isNotEmpty) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (int i = 0; i < _selectedParts.length; i++)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2FE),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFBAE6FD)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.build_circle_outlined,
                              size: 14,
                              color: Color(0xFF0284C7),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                _getPartDisplayLabel(_selectedParts[i]),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF0369A1),
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap:
                                  () => setState(
                                    () => _selectedParts.removeAt(i),
                                  ),
                              child: const Icon(
                                Icons.close,
                                size: 14,
                                color: Color(0xFF0284C7),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              InkWell(
                onTap: _showSparePartsSelectorModal,
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: _line),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search, color: _slate, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _selectedParts.isEmpty
                              ? 'Select Parts Used'
                              : '${_selectedParts.length} parts selected (tap to change)',
                          style: TextStyle(
                            fontSize: 14,
                            color: _selectedParts.isEmpty ? _muted : _ink,
                            fontWeight: _selectedParts.isEmpty
                                ? FontWeight.normal
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                      if (_isLoadingSpareParts)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        const Icon(
                          Icons.arrow_drop_down,
                          color: _slate,
                          size: 22,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Additional Notes (Remarks)
        _sectionCard(
          icon: Icons.description_outlined,
          title: 'Additional Notes (Remarks)',
          child: _buildTextArea(
            _installationNotesController,
            'Enter Service notes here...',
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  // ==========================================
  // INSTALLATION STEP 3: OTHER DETAILS
  // ==========================================
  Widget _buildInstallationOtherDetailsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('Upload Photos', 'Upload photos of the Installed Product'),

        // Installed Unit Photos
        _sectionCard(
          icon: Icons.camera_alt,
          title: 'Installed Unit Photos',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, c) {
                  const gap = 10.0;
                  final tile = (c.maxWidth - gap * 3) / 4;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (var i = 0; i < _installationPhotos.length; i++)
                        _buildInstallationPhotoTile(i, tile),
                      if (_installationPhotos.length < 4)
                        _buildAddInstallationPhotoTile(tile),
                    ],
                  );
                },
              ),
              const SizedBox(height: 10),
              const Text(
                'Upload Clear Photos of the Installed Unit & Service Sticker',
                style: TextStyle(fontSize: 12.5, color: _faint),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        _stepTitle(
          'Payment Collection',
          'Confirm the payment details collected',
        ),

        // Payment Details
        _sectionCard(
          icon: Icons.payments_outlined,
          title: 'Payment Details',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Amount Collected',
                          style: TextStyle(fontSize: 12, color: _muted),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _line.withValues(alpha: 0.8),
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _ink.withValues(alpha: 0.06),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: _ink.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'AED',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                    color: _ink,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  textAlign: TextAlign.center,
                                  controller: _paymentAmountController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: _ink,
                                  ),
                                  cursorColor: _ink,
                                  decoration: InputDecoration(
                                    hintText: '0.00',
                                    hintStyle: TextStyle(
                                      color: _ink.withValues(alpha: 0.35),
                                      fontWeight: FontWeight.w500,
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                  ),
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
              const SizedBox(height: 18),
              const Text(
                'Payment Mode Options',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildPaymentOptionTile('Cash', Icons.payments_outlined),
                  const SizedBox(width: 10),
                  _buildPaymentOptionTile(
                    'Cheque',
                    Icons.receipt_long_outlined,
                  ),
                  const SizedBox(width: 10),
                  _buildPaymentOptionTile(
                    'Wired Transfer',
                    Icons.swap_horiz_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildPaymentOptionTile('POS', Icons.point_of_sale_outlined),
                  const SizedBox(width: 10),
                  _buildPaymentOptionTile('Payment Link', Icons.link_rounded),
                  const SizedBox(width: 10),
                  _buildPaymentOptionTile('Tabby', Icons.shopping_bag_outlined),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F8F0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Color(0xFF16A34A),
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Payment details will be shared in the service report.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildPaymentOptionTile(String mode, IconData icon) {
    final isSelected = _paymentMode.toLowerCase() == mode.toLowerCase();
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _paymentMode = mode),
        child: Stack(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFF0F7FF) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? _blue : _line,
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: isSelected ? _blue : _slate, size: 24),
                  const SizedBox(height: 6),
                  Text(
                    mode,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? _blue : _slate,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: const BoxDecoration(
                    color: _blue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, size: 11, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstallationPhotoTile(int index, double size) {
    final photo = _installationPhotos[index];
    return SizedBox(
      width: size,
      height: size * 0.9,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child:
                  photo.file != null
                      ? Image.file(photo.file!, fit: BoxFit.cover)
                      : photo.image != null
                      ? Image(image: photo.image!, fit: BoxFit.cover)
                      : Container(
                        color: _line,
                        child: const Icon(
                          Icons.image_outlined,
                          color: _faint,
                          size: 26,
                        ),
                      ),
            ),
          ),
          Positioned(
            top: 5,
            right: 5,
            child: GestureDetector(
              onTap: () => setState(() => _installationPhotos.removeAt(index)),
              child: Container(
                width: 20,
                height: 20,
                decoration: const BoxDecoration(
                  color: Color(0xCC0F172A),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 12, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddInstallationPhotoTile(double size) {
    return GestureDetector(
      onTap: () => _addPhoto(forInstallation: true),
      child: CustomPaint(
        painter: const _DashedRRectPainter(color: _blue, radius: 12),
        child: Container(
          width: size,
          height: size * 0.9,
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.camera_alt, color: _blue, size: 22),
              SizedBox(height: 4),
              Text(
                'Add Photo',
                style: TextStyle(
                  fontSize: 11,
                  color: _blue,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // STEP 4: CUSTOMER OTP
  // ==========================================
  Widget _buildCustomerOtpStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepTitle('Verify OTP', 'Verify the OTP for Verification'),

        // OTP card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          decoration: _cardDecoration(),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.verified_user,
                  color: Color(0xFF0B6BDE),
                  size: 36,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Enter OTP',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "We have sent a 4-digit OTP \n please enter it here",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: _muted, height: 1.4),
              ),
              const SizedBox(height: 24),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _otpControllers.length,
                    (i) => _buildOtpBox(i),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              GestureDetector(
                onTap: () async {
                  if (_secondsRemaining == 0) {
                    _startResendTimer();
                    for (final c in _otpControllers) {
                      c.clear();
                    }
                    if (_otpFocusNodes.isNotEmpty) {
                      _otpFocusNodes.first.requestFocus();
                    }
                    try {
                      final otpRes = await taskRepository.requestCustomerOtp(
                        effectiveTaskId,
                      );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              otpRes['message']?.toString() ??
                                  'OTP resent successfully!',
                            ),
                            backgroundColor: const Color(0xFF16A34A),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Failed to resend OTP: $e'),
                            backgroundColor: const Color(0xFFEF4444),
                          ),
                        );
                      }
                    }
                  }
                },
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // const Icon(Icons.sync, color: _blue, size: 20),
                    // const SizedBox(width: 6),
                    // const Text(
                    //   'Resend OTP ',
                    //   style: TextStyle(
                    //     color: _blue,
                    //     fontWeight: FontWeight.w600,
                    //     fontSize: 15,
                    //   ),
                    // ),
                    // Text(
                    //   '(00:${_secondsRemaining.toString().padLeft(2, '0')})',
                    //   style: TextStyle(
                    //     color: _secondsRemaining == 0 ? _blue : _muted,
                    //     fontSize: 15,
                    //   ),
                    // ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Customer information
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.person_outline, color: _ink, size: 22),
                  SizedBox(width: 12),
                  Text(
                    'Customer Information',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: _ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.only(left: 34),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      effectiveCustomerName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      effectiveCustomerPhone,
                      style: const TextStyle(fontSize: 16, color: _slate),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9F8F0),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Color(0xFF22C55E),
                      size: 28,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'OTP has been sent successfully',
                            style: TextStyle(
                              color: Color(0xFF1E293B),
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),

                          // SizedBox(height: 2),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        _infoBanner(
          title: "Can't receive OTP?",
          text: "The OTP will be resent automatically shortly. Please wait.",
          bodyColor: _slate,
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildOtpBox(int i) {
    return Container(
      width: 56,
      height: 60,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: _pageBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _otpControllers[i].text.isNotEmpty ? _blue : _line,
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: TextField(
        controller: _otpControllers[i],
        focusNode: _otpFocusNodes[i],
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        textAlign: TextAlign.center,
        maxLength: 1,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: _ink,
        ),
        decoration: const InputDecoration(
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          counterText: '',
          contentPadding: EdgeInsets.zero,
          fillColor: Colors.transparent,
          filled: false,
        ),
        onChanged: (val) {
          if (val.isNotEmpty && i < _otpControllers.length - 1) {
            _otpFocusNodes[i + 1].requestFocus();
          } else if (val.isEmpty && i > 0) {
            _otpFocusNodes[i - 1].requestFocus();
          }
          setState(() {});
        },
      ),
    );
  }

  // ==========================================
  // BOTTOM ACTION BUTTONS
  // ==========================================
  Widget _actionButton({
    required String label,
    required VoidCallback onTap,
    required _BtnStyle style,
    IconData? leading,
    IconData? trailing,
    bool loading = false,
  }) {
    final Color fg = style == _BtnStyle.filled ? Colors.white : _blue;
    final Color bg = switch (style) {
      _BtnStyle.filled => _blue,
      _BtnStyle.tonal => _chipBg,
      _BtnStyle.outlined => Colors.white,
    };

    return Expanded(
      child: GestureDetector(
        onTap: loading ? null : onTap,
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border:
                style == _BtnStyle.outlined
                    ? Border.all(color: _blue, width: 1.5)
                    : null,
            boxShadow:
                style == _BtnStyle.filled
                    ? const [
                      BoxShadow(
                        color: Color(0x400082FB),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ]
                    : null,
          ),
          alignment: Alignment.center,
          child:
              loading
                  ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                  : Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (leading != null) ...[
                          Icon(leading, color: fg, size: 18),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: fg,
                              fontWeight:
                                  style == _BtnStyle.outlined
                                      ? FontWeight.w600
                                      : FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        if (trailing != null) ...[
                          const SizedBox(width: 8),
                          Icon(trailing, color: fg, size: 20),
                        ],
                      ],
                    ),
                  ),
        ),
      ),
    );
  }

  Widget _buildBottomActionButtons() {
    final Widget buttons;

    if (_currentStep == 0) {
      buttons = Row(
        children: [
          _actionButton(
            label: 'Contact Customer',
            style: _BtnStyle.outlined,
            leading: Icons.call,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Calling $effectiveCustomerName ($effectiveCustomerPhone)...',
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          ),
          const SizedBox(width: 14),
          _actionButton(
            label: 'Start Task',
            style: _BtnStyle.filled,
            trailing: _isStartingTask ? null : Icons.check,
            loading: _isStartingTask,
            onTap: _startTask,
          ),
        ],
      );
    } else {
      final isOtpStep = _currentStep == 3;
      final bool isLoading = isOtpStep ? _isCompletingTask : _isSavingStep;
      buttons = Row(
        children: [
          _actionButton(
            label: 'Back',
            style: _BtnStyle.tonal,
            leading: Icons.arrow_back,
            onTap:
                (_isStartingTask || _isCompletingTask || _isSavingStep)
                    ? () {}
                    : _onStepBack,
          ),
          const SizedBox(width: 14),
          _actionButton(
            label: isOtpStep ? 'Complete Task' : 'Next',
            style: _BtnStyle.filled,
            trailing:
                isOtpStep
                    ? (isLoading ? null : Icons.check)
                    : Icons.arrow_forward,
            loading: isLoading,
            onTap:
                isOtpStep
                    ? (isInstallation
                        ? _completeInstallationTask
                        : _completeTask)
                    : _onStepNext,
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x0D0F172A),
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: buttons,
    );
  }
}

// ==========================================
// CUSTOM WIDGETS / PAINTERS
// ==========================================

/// Scalloped "+50 Points" badge from the Figma task card.
class _ScallopBadge extends StatelessWidget {
  final String label;
  const _ScallopBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ScallopPainter(),
      child: SizedBox(
        width: 50,
        height: 50,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF7C3AED),
                height: 1.1,
              ),
            ),
            const Text(
              'Points',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Color(0xFF7C3AED),
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScallopPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const bumps = 12;
    const steps = 180;
    final center = size.center(Offset.zero);
    final outer = size.width / 2;
    final inner = outer * 0.9;

    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final t = i / steps * 2 * math.pi;
      final r = inner + (outer - inner) * (0.5 + 0.5 * math.cos(bumps * t));
      final p = Offset(
        center.dx + r * math.cos(t),
        center.dy + r * math.sin(t),
      );
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();

    canvas.drawPath(path, Paint()..color = const Color(0xFFF3EAFF));
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFE4D2FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Dashed rounded-rect border for the "Add Photo" tile.
class _DashedRRectPainter extends CustomPainter {
  final Color color;
  final double radius;
  const _DashedRRectPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2;

    final path =
        Path()..addRRect(
          RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
        );

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 4), paint);
        distance += 7;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter old) =>
      old.color != color || old.radius != radius;
}
