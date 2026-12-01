import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../core/dialogs.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_provider.dart';
import 'donor_models.dart';
import 'donor_provider.dart';

class DonorProfileScreen extends StatelessWidget {
  const DonorProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final donor = context.watch<DonorProvider>();
    final user = context.watch<AuthProvider>().user;
    final p = donor.profile;
    final name = user?.name ?? '';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        const Text(
          'Profil donor',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 16),
        FadeIn(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.primarySoft,
                  child: Text(
                    name.isEmpty ? '?' : name[0].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        user?.email ?? '',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (p != null)
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      p.label,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        if (!donor.initialized)
          const Center(child: CircularProgressIndicator())
        else
          _ProfileForm(
            key: ValueKey(
              '${p?.label}-${p?.latitude}-${p?.longitude}-${p?.lastDonationDate}-${p?.isAvailable}',
            ),
            profile: p,
          ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
          ),
          onPressed: () async {
            final auth = context.read<AuthProvider>();
            final ok = await confirmDialog(
              context,
              title: 'Keluar dari akun?',
              message: 'Kamu perlu masuk lagi untuk melanjutkan.',
              confirmLabel: 'Keluar',
            );
            if (ok) auth.logout();
          },
          icon: const Icon(Icons.logout),
          label: const Text('Keluar'),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: AppColors.muted,
        ),
      ),
    );
  }
}

class _ProfileForm extends StatefulWidget {
  const _ProfileForm({super.key, required this.profile});

  final DonorProfileData? profile;

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  final _lat = TextEditingController();
  final _lng = TextEditingController();

  late String _bloodType;
  late String _rhesus;
  late bool _available;
  DateTime? _lastDonation;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _bloodType = p?.bloodType ?? 'O';
    _rhesus = p?.rhesus ?? '+';
    _available = p?.isAvailable ?? true;
    _lastDonation = p?.lastDonationDate;
    _lat.text = p?.latitude?.toString() ?? '';
    _lng.text = p?.longitude?.toString() ?? '';
  }

  @override
  void dispose() {
    _lat.dispose();
    _lng.dispose();
    super.dispose();
  }

  String? _coord(String? v, double min, double max) {
    final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
    if (n == null) return 'Isi angka yang valid';
    if (n < min || n > max) return 'Harus antara $min dan $max';
    return null;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = (_lastDonation != null && !_lastDonation!.isAfter(now))
        ? _lastDonation!
        : now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked != null) setState(() => _lastDonation = picked);
  }

  Future<void> _useMyLocation() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _locating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Izin lokasi ditolak. Isi manual.')),
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      _lat.text = pos.latitude.toStringAsFixed(6);
      _lng.text = pos.longitude.toStringAsFixed(6);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat mengambil lokasi. Isi manual.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final messenger = ScaffoldMessenger.of(context);
    final data = DonorProfileData(
      bloodType: _bloodType,
      rhesus: _rhesus,
      latitude: double.parse(_lat.text.trim().replaceAll(',', '.')),
      longitude: double.parse(_lng.text.trim().replaceAll(',', '.')),
      lastDonationDate: _lastDonation,
      isAvailable: _available,
    );

    final error = await context.read<DonorProvider>().saveProfile(data);
    messenger.showSnackBar(
      SnackBar(content: Text(error ?? 'Profil tersimpan.')),
    );
  }

  String? get _eligibilityHint {
    final last = _lastDonation;
    if (last == null) return null;
    final next = last.add(const Duration(days: 90));
    if (next.isAfter(DateTime.now())) {
      return 'Kamu layak mendonor lagi pada ${formatDate(next)} (jeda 90 hari).';
    }
    return 'Jeda 90 hari sejak donor terakhir sudah terpenuhi.';
  }

  @override
  Widget build(BuildContext context) {
    final saving = context.watch<DonorProvider>().saving;
    final hint = _eligibilityHint;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle('Golongan darah'),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'A', label: Text('A')),
              ButtonSegment(value: 'B', label: Text('B')),
              ButtonSegment(value: 'AB', label: Text('AB')),
              ButtonSegment(value: 'O', label: Text('O')),
            ],
            selected: {_bloodType},
            onSelectionChanged: (s) => setState(() => _bloodType = s.first),
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: '+', label: Text('Rhesus positif (+)')),
              ButtonSegment(value: '-', label: Text('Rhesus negatif (-)')),
            ],
            selected: {_rhesus},
            onSelectionChanged: (s) => setState(() => _rhesus = s.first),
          ),
          const _SectionTitle('Donor terakhir'),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    alignment: Alignment.centerLeft,
                    backgroundColor: Colors.white,
                    foregroundColor: _lastDonation == null
                        ? AppColors.muted
                        : AppColors.text,
                  ),
                  onPressed: _pickDate,
                  icon: const Icon(Icons.event),
                  label: Text(
                    _lastDonation == null
                        ? 'Belum pernah mendonor'
                        : formatDate(_lastDonation!),
                  ),
                ),
              ),
              if (_lastDonation != null)
                IconButton(
                  tooltip: 'Hapus tanggal',
                  onPressed: () => setState(() => _lastDonation = null),
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
          if (hint != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                hint,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.muted,
                ),
              ),
            ),
          const _SectionTitle('Lokasi'),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _lat,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Latitude'),
                  validator: (v) => _coord(v, -90, 90),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _lng,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Longitude'),
                  validator: (v) => _coord(v, -180, 180),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: _locating ? null : _useMyLocation,
            icon: _locating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
            label: Text(
              _locating ? 'Mencari lokasi...' : 'Gunakan lokasi saya',
            ),
          ),
          const Text(
            'Lokasi dipakai untuk mencari permintaan di dekatmu. Pemohon hanya melihat jarak, bukan koordinatmu.',
            style: TextStyle(fontSize: 13, height: 1.4, color: AppColors.muted),
          ),
          const _SectionTitle('Ketersediaan'),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFD9CCC8)),
            ),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Bersedia dihubungi',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text('Matikan jika sedang tidak bisa mendonor.'),
              value: _available,
              onChanged: (v) => setState(() => _available = v),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: saving ? null : _save,
            child: saving
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Text('Simpan profil'),
          ),
        ],
      ),
    );
  }
}
