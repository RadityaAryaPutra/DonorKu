import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/dialogs.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'donor_models.dart';
import 'donor_provider.dart';

class DonorHistoryScreen extends StatelessWidget {
  const DonorHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final donor = context.watch<DonorProvider>();
    final items = donor.history;

    return RefreshIndicator(
      onRefresh: () => context.read<DonorProvider>().load(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          const Text(
            'Riwayat donor',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Semua permintaan yang pernah kamu tanggapi.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          if (!donor.initialized)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (donor.error != null)
            ErrorBanner(donor.error!)
          else if (items.isEmpty)
            const EmptyState(
              icon: Icons.volunteer_activism_outlined,
              title: 'Belum ada riwayat',
              message: 'Saat kamu menyatakan bersedia pada sebuah permintaan, tanggapanmu akan tercatat di sini.',
            )
          else
            for (final (i, item) in items.indexed)
              FadeIn(
                index: i,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _HistoryCard(item: item),
                ),
              ),
        ],
      ),
    );
  }
}

(String, String, Color, Color) _statusInfo(String status) => switch (status) {
  'bersedia' => (
    'Menunggu persetujuan',
    'Pemohon akan memeriksa kesediaanmu.',
    AppColors.amberSoft,
    AppColors.amber,
  ),
  'disetujui' => (
    'Disetujui',
    'Silakan berkoordinasi dengan pemohon.',
    AppColors.tealSoft,
    AppColors.teal,
  ),
  'selesai' => (
    'Selesai',
    'Terima kasih sudah mendonor.',
    AppColors.tealSoft,
    AppColors.teal,
  ),
  'ditolak' => (
    'Ditolak pemohon',
    'Pemohon tidak memilih kesediaanmu kali ini.',
    Color(0xFFF0E6E3),
    AppColors.muted,
  ),
  'dibatalkan' => (
    'Dibatalkan',
    'Kamu membatalkan tanggapan ini.',
    Color(0xFFF0E6E3),
    AppColors.muted,
  ),
  _ => (status, '', Color(0xFFF0E6E3), AppColors.muted),
};

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.item});

  final MyResponse item;

  Future<void> _cancel(BuildContext context) async {
    final donor = context.read<DonorProvider>();
    final messenger = ScaffoldMessenger.of(context);

    final ok = await confirmDialog(
      context,
      title: 'Batalkan tanggapan?',
      message: 'Pemohon tidak lagi melihatmu sebagai pendonor untuk permintaan ini. Kamu masih bisa menanggapi lagi selama permintaannya aktif.',
      confirmLabel: 'Ya, batalkan',
      cancelLabel: 'Tidak',
    );
    if (!ok) return;

    final error = await donor.cancelResponse(item.id);
    messenger.showSnackBar(
      SnackBar(content: Text(error ?? 'Tanggapan dibatalkan.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (title, note, background, foreground) = _statusInfo(item.status);
    final phone = item.contactPhone ?? '';
    final canCall = item.status == 'bersedia' || item.status == 'disetujui';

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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.hospitalName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: background,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: foreground,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (note.isNotEmpty)
            Text(
              note,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          if (item.createdAt != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                'Ditanggapi ${formatDate(item.createdAt!)}',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ),
          if (item.hasContact && item.contactName != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.tealSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'KONTAK PEMOHON',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: Color(0xFF0B5A4D),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.contactName!,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    phone.isEmpty ? 'Nomor telepon tidak tersedia' : phone,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  if (canCall && phone.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.teal,
                              minimumSize: const Size(0, 44),
                            ),
                            onPressed: () =>
                                launchUrl(Uri(scheme: 'tel', path: phone)),
                            icon: const Icon(Icons.call),
                            label: const Text('Hubungi'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                          ),
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            await Clipboard.setData(ClipboardData(text: phone));
                            messenger.showSnackBar(
                              const SnackBar(content: Text('Nomor disalin.')),
                            );
                          },
                          child: const Text('Salin'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (item.canCancel) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => _cancel(context),
                child: const Text('Batalkan tanggapan'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
