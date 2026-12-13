import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/smart_learn_theme.dart';

class CampusMarketplaceScreen extends StatefulWidget {
  final Map<String, dynamic>? profile;
  final VoidCallback onRefresh;

  const CampusMarketplaceScreen({
    super.key,
    required this.profile,
    required this.onRefresh,
  });

  @override
  State<CampusMarketplaceScreen> createState() => _CampusMarketplaceScreenState();
}

class _CampusMarketplaceScreenState extends State<CampusMarketplaceScreen> {
  int _segment = 0; // 0: Kelas & Seminar, 1: Open Donasi
  String _filter = 'Semua';
  bool _busy = false;

  String _formatIdr(num val) {
    final s = val.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return 'Rp $buf';
  }

  Future<void> _enroll(Map<String, dynamic> prog) async {
    setState(() => _busy = true);
    try {
      await OpenSipilApi.enrollCampusProgram(prog['id'].toString());
      widget.onRefresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Berhasil mendaftar: ${prog['title']}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openDonateModal(Map<String, dynamic> don) async {
    int selectedAmount = 25000;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Salurkan Donasi Mahasiswa',
                style: const TextStyle(
                  color: SLColors.navy,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                don['title']?.toString() ?? '',
                style: const TextStyle(color: SLColors.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [10000, 25000, 50000, 100000].map((amt) {
                  final active = selectedAmount == amt;
                  return ChoiceChip(
                    label: Text(_formatIdr(amt)),
                    selected: active,
                    selectedColor: SLColors.primary,
                    labelStyle: TextStyle(
                      color: active ? Colors.white : SLColors.navy,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setModalState(() => selectedAmount = amt),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SLColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await OpenSipilApi.contributeCampusDonation(
                      id: don['id'].toString(),
                      amountIdr: selectedAmount,
                      donorName: widget.profile?['displayName']?.toString() ?? 'Pelajar Ranu',
                    );
                    widget.onRefresh();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Terima kasih! Donasi ${_formatIdr(selectedAmount)} tercatat.')),
                      );
                    }
                  },
                  child: Text('Kirim Donasi ${_formatIdr(selectedAmount)}'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final programs = OpenSipilApi.campusPrograms.where((p) {
      if (_filter == 'Gratis') return p['isFree'] == true;
      if (_filter == 'Berbayar') return p['isFree'] != true;
      return true;
    }).toList();
    final donations = OpenSipilApi.campusDonations;

    return RefreshIndicator(
      onRefresh: () async {
        await OpenSipilApi.fetchPublicFeed();
        widget.onRefresh();
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: SLColors.lavender,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _segment = 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _segment == 0 ? SLColors.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Kelas & Seminar (${OpenSipilApi.campusPrograms.length})',
                        style: TextStyle(
                          color: _segment == 0 ? Colors.white : SLColors.navy,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _segment = 1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _segment == 1 ? SLColors.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Open Donasi (${donations.length})',
                        style: TextStyle(
                          color: _segment == 1 ? Colors.white : SLColors.navy,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_segment == 0) ...[
            Row(
              children: ['Semua', 'Gratis', 'Berbayar'].map((f) {
                final active = _filter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f),
                    selected: active,
                    selectedColor: SLColors.navy,
                    labelStyle: TextStyle(
                      color: active ? Colors.white : SLColors.navy,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            if (programs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('Belum ada kelas atau seminar tersedia.')),
              )
            else
              ...programs.map((p) {
                final isFree = p['isFree'] == true;
                final enrolled = int.tryParse('${p['enrolledCount'] ?? 0}') ?? 0;
                final quota = int.tryParse('${p['quota'] ?? 100}') ?? 100;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: SLColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: SLColors.lavender,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              (p['kind'] ?? 'kelas').toString().toUpperCase(),
                              style: const TextStyle(
                                color: SLColors.primary,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: isFree ? const Color(0xFFDCFCE7) : SLColors.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              isFree ? 'GRATIS' : _formatIdr(num.tryParse('${p['priceIdr'] ?? 0}') ?? 0),
                              style: TextStyle(
                                color: isFree ? const Color(0xFF15803D) : Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        p['title']?.toString() ?? '',
                        style: const TextStyle(
                          color: SLColors.navy,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${p['creatorName']} · ${p['university']}',
                        style: const TextStyle(color: SLColors.textMuted, fontSize: 12),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${p['scheduleLabel']} · ${p['format']} · $enrolled/$quota peserta',
                        style: const TextStyle(color: SLColors.primary, fontSize: 11.5, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: SLColors.navy,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _busy ? null : () => _enroll(p),
                          child: Text(isFree ? 'Daftar Gratis Sekarang' : 'Daftar Kelas / Seminar'),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ] else ...[
            if (donations.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('Belum ada kampanye donasi aktif.')),
              )
            else
              ...donations.map((d) {
                final collected = num.tryParse('${d['collectedIdr'] ?? 0}') ?? 0;
                final target = (num.tryParse('${d['targetIdr'] ?? 1}') ?? 1).clamp(1, 999999999999);
                final progress = (collected / target).clamp(0.0, 1.0).toDouble();
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: SLColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: SLColors.cream,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              d['category']?.toString() ?? 'Donasi',
                              style: const TextStyle(
                                color: SLColors.navy,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            d['deadlineLabel']?.toString() ?? '',
                            style: const TextStyle(color: SLColors.textMuted, fontSize: 11),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        d['title']?.toString() ?? '',
                        style: const TextStyle(
                          color: SLColors.navy,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        d['organizer']?.toString() ?? '',
                        style: const TextStyle(color: SLColors.textMuted, fontSize: 12),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor: SLColors.lavender,
                          color: const Color(0xFF16A34A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatIdr(collected),
                            style: const TextStyle(
                              color: Color(0xFF15803D),
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Target ${_formatIdr(target)} · ${d['donorCount']} donatur',
                            style: const TextStyle(color: SLColors.textMuted, fontSize: 11),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: SLColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => _openDonateModal(d),
                          child: const Text('Ikut Berdonasi'),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ],
      ),
    );
  }
}
