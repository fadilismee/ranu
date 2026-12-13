import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../data/curriculum_bank.dart';
import '../services/api_service.dart';
import '../theme/smart_learn_theme.dart';

class SafeSpaceScreen extends StatefulWidget {
  final Map<String, dynamic>? profile;
  final VoidCallback onQuickExitToStudy;

  const SafeSpaceScreen({
    super.key,
    required this.profile,
    required this.onQuickExitToStudy,
  });

  @override
  State<SafeSpaceScreen> createState() => _SafeSpaceScreenState();
}

class _SafeSpaceScreenState extends State<SafeSpaceScreen> {
  String _subType = 'DOMESTIC_VIOLENCE';
  String _role = 'korban';
  late String _selectedBem;
  bool _escalatePolice = false;
  bool _sending = false;
  String? _savedCode;
  String? _savedStatus;
  String? _savedBem;

  final _locCtrl = TextEditingController();
  final _chronoCtrl = TextEditingController();
  final _lookupCtrl = TextEditingController();
  Map<String, dynamic>? _lookupResult;
  Map<String, dynamic>? _stats;

  @override
  void initState() {
    super.initState();
    final nearestBem = widget.profile?['nearestBem']?.toString();
    _selectedBem = CurriculumBank.campusPartners.any((c) => c.bem == nearestBem)
        ? nearestBem!
        : CurriculumBank.campusPartners.first.bem;
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final s = await OpenSipilApi.getChildStats();
      if (mounted) setState(() => _stats = s);
    } catch (_) {}
  }

  Future<void> _submit() async {
    if (_chronoCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tuliskan kronologi singkat sebelum mengirim laporan.')),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      final res = await OpenSipilApi.submitChildReport(
      regionName: widget.profile?['city']?.toString() ?? 'Indonesia',
      subType: _subType,
      reporterRole: _role,
      locationArea: _locCtrl.text.trim().isEmpty
          ? (_subType == 'DOMESTIC_VIOLENCE' ? 'Lingkungan Rumah' : 'Lingkungan Sekolah')
          : _locCtrl.text.trim(),
      chronology: _chronoCtrl.text.trim(),
      nearestBem: _selectedBem,
      escalatePolice: _escalatePolice,
    );
      if (!mounted) return;
      _locCtrl.clear();
      _chronoCtrl.clear();
      _lookupCtrl.text = res.referenceCode;
      setState(() {
        _savedCode = res.referenceCode;
        _savedStatus = res.handlingStatus;
        _savedBem = res.nearestBem;
      });
      _loadStats();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan belum terkirim. Periksa koneksi lalu coba lagi.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _checkStatus() async {
    if (_lookupCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan kode referensi laporan (mis. PA-SAFE-...).')),
      );
      return;
    }
    try {
      final found = await OpenSipilApi.lookupChildReport(_lookupCtrl.text);
      if (!mounted) return;
      setState(() => _lookupResult = found);
      if (found == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kode referensi tidak ditemukan. Periksa kembali kode Anda.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Status belum dapat diperiksa. Coba lagi nanti.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
      children: [
        // Header + Quick Exit to English Learning
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ruang Aman',
                  style: TextStyle(
                    color: SLColors.navy,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  'Lapor privat dan cek status dengan kode',
                  style: TextStyle(color: SLColors.textMuted, fontSize: 12),
                ),
              ],
            ),
            SpringBounce(
              onTap: widget.onQuickExitToStudy,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                decoration: BoxDecoration(
                  color: SLColors.navy,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Keluar Cepat',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(width: 5),
                    Icon(Icons.directions_run_rounded, size: 15, color: Colors.white),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Advocacy Pipeline Explanation Card (Independent from Corrupt School Cover-ups!)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: SLColors.blush,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CharacterArt(
                    assetPath: 'assets/images/garda.png',
                    size: 54,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Simpan laporan dan pilih BEM',
                          style: TextStyle(
                            color: SLColors.navy,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Laporanmu disimpan untuk ditinjau pengelola. Memilih BEM tidak mengirim pemberitahuan langsung. Jika butuh bantuan segera, hubungi SAPA 129 atau polisi.',
                          style: TextStyle(color: SLColors.textMuted, fontSize: 11.5, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            backgroundColor: Colors.white,
                            surfaceTintColor: Colors.transparent,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                            title: const Text(
                              'Kontak Darurat Anak',
                              style: TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800),
                            ),
                            content: const Text(
                              '• SAPA 129 (KemenPPPA): Hubungi 129 atau WhatsApp 08111-129-129.\n• Polisi: Hubungi 110 jika butuh perlindungan segera.\n• Formulir di bawah menyimpan laporan untuk ditinjau; tidak menghubungi layanan darurat secara otomatis.',
                              style: TextStyle(color: SLColors.navy, fontSize: 13, height: 1.45),
                            ),
                            actions: [
                              ElevatedButton(
                                onPressed: () => Navigator.pop(ctx),
                                style: ElevatedButton.styleFrom(backgroundColor: SLColors.navy, foregroundColor: Colors.white),
                                child: const Text('Mengerti'),
                              ),
                            ],
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE11D48),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.phone_in_talk_rounded, size: 15, color: Colors.white),
                            SizedBox(width: 6),
                            Text(
                              'SAPA 129 / Polisi Unit PPA',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _stats == null ? 'Memuat data' : '${_stats?['handledCount'] ?? 0} Laporan',
                      style: const TextStyle(
                        color: SLColors.navy,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4 Clear Case Types
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ('DOMESTIC_VIOLENCE', 'Kekerasan di Rumah'),
              ('BULLYING', 'Bullying Sekolah'),
              ('SCHOOL_COVERUP', 'Oknum / Cover-up Sekolah'),
              ('YOUTH_PUBLIC_ORDER', 'Ketertiban Remaja'),
            ].map((item) {
              final active = _subType == item.$1;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: SpringBounce(
                  onTap: () => setState(() {
                    _subType = item.$1;
                    _savedCode = null;
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                    decoration: BoxDecoration(
                      color: active ? SLColors.navy : Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: active ? SLColors.navy : SLColors.border,
                      ),
                    ),
                    child: Text(
                      item.$2,
                      style: TextStyle(
                        color: active ? Colors.white : SLColors.navy,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),

        // Report Form + Nearest BEM Kampus Selector
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: SLColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                switch (_subType) {
                  'DOMESTIC_VIOLENCE' => 'Laporan Kekerasan di Rumah',
                  'BULLYING' => 'Laporan Perundungan (Bullying)',
                  'SCHOOL_COVERUP' => 'Oknum Sekolah Bermasalah / Menutupi Kasus',
                  _ => 'Ketertiban Remaja (Anti-Viral)',
                },
                style: const TextStyle(
                  color: SLColors.navy,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),

              // Choose Nearest BEM Kampus Partner
              const Text(
                'Pilih BEM Kampus Pendamping Terdekat',
                style: TextStyle(
                  color: SLColors.navy,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: SLColors.iceBlue,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedBem,
                    isExpanded: true,
                    dropdownColor: Colors.white,
                    style: const TextStyle(
                      color: SLColors.navy,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                    items: CurriculumBank.campusPartners
                        .map((cp) => DropdownMenuItem(
                              value: cp.bem,
                              child: Text('${cp.city} — ${cp.bem}'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedBem = v);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Role chips
              Row(
                children: [
                  ('korban', 'Saya Mengalami'),
                  ('saksi', 'Teman / Saksi'),
                  ('warga', 'Warga / Orang Tua'),
                ].map((r) {
                  final active = _role == r.$1;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: SpringBounce(
                        onTap: () => setState(() => _role = r.$1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: active ? SLColors.lime : SLColors.canvas,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: active ? SLColors.navy : SLColors.border,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            r.$2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: SLColors.navy,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),

              if (_savedCode != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: SLColors.mintSoft,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.verified_user_rounded, size: 18, color: SLColors.mint),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Laporan diterima. Simpan kode berikut untuk mengecek status.\nKode: $_savedCode\nBEM terpilih: $_savedBem\nStatus: $_savedStatus',
                          style: const TextStyle(
                            color: SLColors.mint,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              _input(
                _locCtrl,
                _subType == 'DOMESTIC_VIOLENCE'
                    ? 'Kecamatan / alamat umum (opsional)'
                    : 'Nama sekolah & lokasi kejadian...',
              ),
              const SizedBox(height: 10),
              _input(
                _chronoCtrl,
                _subType == 'SCHOOL_COVERUP'
                    ? 'Ceritakan dugaan oknum sekolah yang menutupi kasus / pungli / intimidasi...'
                    : 'Ceritakan kejadiannya secara singkat...',
                maxLines: 4,
              ),
              const SizedBox(height: 10),

              // Escalation Switch: BEM -> Polisi / Dinas PPA
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: SLColors.cream,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(CupertinoIcons.exclamationmark_shield_fill,
                        color: SLColors.flame, size: 20),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Saya setuju laporan ini ditandai untuk eskalasi ke PPA / polisi',
                        style: TextStyle(
                          color: SLColors.navy,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    CupertinoSwitch(
                      value: _escalatePolice,
                      activeTrackColor: SLColors.navy,
                      onChanged: (v) => setState(() => _escalatePolice = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // The form accepts text only; describe its actual privacy behavior.
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: SLColors.iceBlue,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lock_outline_rounded, color: SLColors.skyBlueDeep, size: 25),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Laporan berbentuk teks. Hindari menulis nama lengkap atau identitas yang tidak perlu.',
                        style: TextStyle(
                          color: SLColors.navy,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              SpringBounce(
                onTap: _sending ? () {} : _submit,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    color: SLColors.navy,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Center(
                    child: Text(
                      _sending ? 'Mengirim...' : 'Kirim Laporan',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Check Status via Code
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: SLColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cek status laporan',
                style: TextStyle(
                  color: SLColors.navy,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _input(_lookupCtrl, 'PA-SAFE-XXXX-2026')),
                  const SizedBox(width: 8),
                  SpringBounce(
                    onTap: _checkStatus,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: SLColors.navy,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Cek',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_lookupResult != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: SLColors.iceBlue,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'Kode ${_lookupResult!['referenceCode']}\nPendamping: ${_lookupResult!['nearestBem']}\nStatus: ${_lookupResult!['handlingStatus']}',
                    style: const TextStyle(
                      color: SLColors.navy,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _input(TextEditingController c, String hint, {int maxLines = 1}) => TextField(
        controller: c,
        maxLines: maxLines,
        style: const TextStyle(color: SLColors.navy, fontSize: 13),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: SLColors.textMuted, fontSize: 12.5),
          filled: true,
          fillColor: SLColors.canvas,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: SLColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: SLColors.border),
          ),
        ),
      );
}
