import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_provider.dart';
import 'admin_stats_tab.dart';

class PendingRequest {
  const PendingRequest({
    required this.id,
    required this.patientInitial,
    required this.label,
    required this.unitsNeeded,
    required this.unitsFulfilled,
    required this.hospitalName,
    required this.neededUntil,
    required this.status,
    this.hospitalAddress,
    this.notes,
    this.rejectionReason,
    this.requesterName,
    this.requesterPhone,
  });

  final int id;
  final String patientInitial;
  final String label;
  final int unitsNeeded;
  final int unitsFulfilled;
  final String hospitalName;
  final String? hospitalAddress;
  final String? notes;
  final String? rejectionReason;
  final String status;
  final DateTime neededUntil;
  final String? requesterName;
  final String? requesterPhone;

  factory PendingRequest.fromJson(Map<String, dynamic> json) {
    final requester = json['requester'] is Map
        ? Map<String, dynamic>.from(json['requester'] as Map)
        : <String, dynamic>{};
    return PendingRequest(
      id: json['id'] as int,
      patientInitial: (json['patient_initial'] ?? '-').toString(),
      label: '${json['blood_type']}${json['rhesus']}',
      unitsNeeded: int.parse(json['units_needed'].toString()),
      unitsFulfilled: int.tryParse('${json['units_fulfilled'] ?? 0}') ?? 0,
      hospitalName: json['hospital_name'] as String,
      hospitalAddress: json['hospital_address'] as String?,
      notes: json['notes'] as String?,
      rejectionReason: json['rejection_reason'] as String?,
      status: (json['status'] ?? '').toString(),
      neededUntil: DateTime.parse(json['needed_until'] as String).toLocal(),
      requesterName: requester['name'] as String?,
      requesterPhone: requester['phone'] as String?,
    );
  }
}

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final Dio _dio = ApiClient.instance.dio;

  int _tab = 0;
  String _status = 'menunggu_verifikasi';
  List<PendingRequest> _items = [];
  bool _loading = true;
  String? _error;
  int? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await _dio.get(
        '/admin/blood-requests',
        queryParameters: {'status': _status},
      );
      final body = Map<String, dynamic>.from(res.data as Map);
      final items = (body['data'] as List)
          .map(
            (e) => PendingRequest.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _changeStatus(String status) {
    if (status == _status) return;
    setState(() {
      _status = status;
      _loading = true;
      _items = [];
    });
    _load();
  }

  Future<void> _act(
    PendingRequest item,
    Future<void> Function() action,
    String message,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busyId = item.id);
    try {
      await action();
      await _load();
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _verify(PendingRequest item) {
    return _act(
      item,
      () => _dio.post('/admin/blood-requests/${item.id}/verify'),
      'Permintaan diverifikasi.',
    );
  }

  Future<void> _reject(PendingRequest item) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tolak permintaan'),
        content: TextField(
          controller: controller,
          maxLength: 255,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Alasan penolakan'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) Navigator.pop(ctx, text);
            },
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (reason != null && mounted) {
      await _act(
        item,
        () => _dio.post(
          '/admin/blood-requests/${item.id}/reject',
          data: {'rejection_reason': reason},
        ),
        'Permintaan ditolak.',
      );
    }
  }

  String get _emptyTitle => switch (_status) {
    'aktif' => 'Belum ada permintaan aktif',
    'ditolak' => 'Belum ada permintaan ditolak',
    _ => 'Semua permintaan sudah diperiksa',
  };

  String get _emptyMessage => switch (_status) {
    'aktif' => 'Permintaan yang sudah diverifikasi akan muncul di sini.',
    'ditolak' => 'Permintaan yang kamu tolak akan muncul di sini.',
    _ => 'Tidak ada permintaan yang menunggu verifikasi saat ini.',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tab == 0 ? 'Statistik' : 'Verifikasi permintaan'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthProvider>().logout(),
          ),
        ],
      ),
      body: SafeArea(
        child: _tab == 0 ? const AdminStatsTab() : _buildVerifyTab(),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.insights_outlined),
              selectedIcon: Icon(Icons.insights),
              label: 'Statistik',
            ),
            NavigationDestination(
              icon: Icon(Icons.fact_check_outlined),
              selectedIcon: Icon(Icons.fact_check),
              label: 'Verifikasi',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerifyTab() {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: 'menunggu_verifikasi',
                label: Text('Menunggu'),
              ),
              ButtonSegment(value: 'aktif', label: Text('Aktif')),
              ButtonSegment(value: 'ditolak', label: Text('Ditolak')),
            ],
            selected: {_status},
            onSelectionChanged: (s) => _changeStatus(s.first),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            ErrorBanner(_error!)
          else if (_items.isEmpty)
            EmptyState(
              icon: Icons.fact_check_outlined,
              title: _emptyTitle,
              message: _emptyMessage,
            )
          else ...[
            Text(
              '${_items.length} permintaan',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 10),
            for (final (i, item) in _items.indexed)
              FadeIn(
                index: i,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _RequestCard(
                    item: item,
                    busy: _busyId == item.id,
                    onVerify: () => _verify(item),
                    onReject: () => _reject(item),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.item,
    required this.busy,
    required this.onVerify,
    required this.onReject,
  });

  final PendingRequest item;
  final bool busy;
  final VoidCallback onVerify;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final pending = item.status == 'menunggu_verifikasi';
    final lines = <String>[
      'Pasien: ${item.patientInitial} · ${item.unitsNeeded} kantong',
      if (item.status == 'aktif')
        'Terpenuhi ${item.unitsFulfilled} dari ${item.unitsNeeded} kantong',
      if (item.hospitalAddress != null && item.hospitalAddress!.isNotEmpty)
        item.hospitalAddress!,
      'Dibutuhkan paling lambat ${formatDateTime(item.neededUntil)}',
      if (item.requesterName != null)
        'Pemohon: ${item.requesterName}${item.requesterPhone != null ? ' (${item.requesterPhone})' : ''}',
      if (item.notes != null && item.notes!.isNotEmpty)
        'Catatan: ${item.notes}',
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  item.label,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.hospitalName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                line,
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ),
          if (item.status == 'ditolak' &&
              item.rejectionReason != null &&
              item.rejectionReason!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Alasan penolakan: ${item.rejectionReason}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          if (pending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.teal,
                      minimumSize: const Size(0, 44),
                    ),
                    onPressed: busy ? null : onVerify,
                    child: const Text('Verifikasi'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  onPressed: busy ? null : onReject,
                  child: const Text('Tolak'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
