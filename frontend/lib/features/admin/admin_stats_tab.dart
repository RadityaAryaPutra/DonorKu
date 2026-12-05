import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

class AdminStatsTab extends StatefulWidget {
  const AdminStatsTab({super.key});

  @override
  State<AdminStatsTab> createState() => _AdminStatsTabState();
}

class _AdminStatsTabState extends State<AdminStatsTab> {
  final Dio _dio = ApiClient.instance.dio;

  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  static const _statusLabels = {
    'menunggu_verifikasi': 'Menunggu verifikasi',
    'aktif': 'Aktif',
    'terpenuhi': 'Terpenuhi',
    'ditolak': 'Ditolak',
    'kedaluwarsa': 'Kedaluwarsa',
  };

  static const _statusColors = {
    'menunggu_verifikasi': AppColors.amber,
    'aktif': AppColors.teal,
    'terpenuhi': Color(0xFF2E7D5B),
    'ditolak': AppColors.primary,
    'kedaluwarsa': AppColors.muted,
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await _dio.get('/admin/stats');
      if (!mounted) return;
      setState(() {
        _data = Map<String, dynamic>.from(res.data as Map);
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  int _n(dynamic v) => int.tryParse('$v') ?? 0;

  @override
  Widget build(BuildContext context) {
    final data = _data;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            ErrorBanner(_error!)
          else if (data != null)
            ..._content(data),
        ],
      ),
    );
  }

  List<Widget> _content(Map<String, dynamic> data) {
    final users = Map<String, dynamic>.from(data['users'] as Map);
    final requests = Map<String, dynamic>.from(data['requests'] as Map);
    final types = (data['blood_types'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    final statusRows = [
      for (final key in _statusLabels.keys)
        _BarRow(_statusLabels[key]!, _n(requests[key]), _statusColors[key]!),
    ];
    final typeRows = [
      for (final t in types)
        _BarRow('${t['label']}', _n(t['total']), AppColors.primary),
    ];

    return [
      FadeIn(
        child: Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.volunteer_activism_outlined,
                value: _n(users['pendonor']),
                label: 'Pendonor',
                color: AppColors.teal,
                background: AppColors.tealSoft,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                icon: Icons.person_search_outlined,
                value: _n(users['pemohon']),
                label: 'Pemohon',
                color: AppColors.amber,
                background: AppColors.amberSoft,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      FadeIn(
        index: 1,
        child: Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.bloodtype_outlined,
                value: _n(data['requests_total']),
                label: 'Permintaan',
                color: AppColors.primary,
                background: AppColors.primarySoft,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                icon: Icons.favorite_border,
                value: _n(data['donations_completed']),
                label: 'Donor selesai',
                color: AppColors.primary,
                background: AppColors.primarySoft,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      FadeIn(
        index: 2,
        child: _BarsCard(
          title: 'Status permintaan',
          rows: statusRows,
          emptyText: 'Belum ada permintaan.',
        ),
      ),
      const SizedBox(height: 12),
      FadeIn(
        index: 3,
        child: _BarsCard(
          title: 'Golongan darah yang diminta',
          rows: typeRows,
          emptyText: 'Belum ada data golongan darah.',
        ),
      ),
      const SizedBox(height: 12),
      FadeIn(
        index: 4,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.tealSoft,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              const Icon(Icons.water_drop, color: AppColors.teal),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${_n(data['units_fulfilled'])} kantong darah sudah terpenuhi lewat DonorKu.',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0B5A4D),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ];
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final int value;
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 12),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.toDouble()),
            duration: const Duration(milliseconds: 700),
            builder: (context, v, _) => Text(
              '${v.round()}',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _BarRow {
  const _BarRow(this.label, this.total, this.color);

  final String label;
  final int total;
  final Color color;
}

class _BarsCard extends StatelessWidget {
  const _BarsCard({
    required this.title,
    required this.rows,
    required this.emptyText,
  });

  final String title;
  final List<_BarRow> rows;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final max = rows.fold<int>(0, (m, r) => r.total > m ? r.total : m);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          if (max == 0)
            Text(
              emptyText,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            )
          else
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            row.label,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '${row.total}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        height: 8,
                        color: const Color(0xFFF0E6E3),
                        alignment: Alignment.centerLeft,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: row.total / max),
                          duration: const Duration(milliseconds: 700),
                          curve: Curves.easeOutCubic,
                          builder: (context, v, _) => FractionallySizedBox(
                            widthFactor: v,
                            child: Container(color: row.color),
                          ),
                        ),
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
