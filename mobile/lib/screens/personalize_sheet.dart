import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../data/curriculum_bank.dart';
import '../services/api_service.dart';
import '../theme/smart_learn_theme.dart';

class PersonalizeSheet extends StatefulWidget {
  final Map<String, dynamic>? profile;
  final VoidCallback onSaved;
  final VoidCallback? onLogout;

  const PersonalizeSheet({
    super.key,
    required this.profile,
    required this.onSaved,
    this.onLogout,
  });

  @override
  State<PersonalizeSheet> createState() => _PersonalizeSheetState();
}

class _PersonalizeSheetState extends State<PersonalizeSheet> {
  late final TextEditingController _nameCtrl;
  late String _level;
  late String _major;
  late String _city;
  late String _bem;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(
      text: widget.profile?['displayName']?.toString() ?? 'Pelajar Nusantara',
    );
    _level = widget.profile?['educationLevel']?.toString() ?? 'SMP';
    _major = widget.profile?['majorTrack']?.toString() ?? 'Umum';
    _city = widget.profile?['city']?.toString() ?? 'Kota Bandung';
    _bem = widget.profile?['nearestBem']?.toString() ?? 'BEM KM ITB / Unpad (Bandung)';
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await OpenSipilApi.updateYouthProfile(
      displayName: _nameCtrl.text.trim(),
      educationLevel: _level,
      majorTrack: _major,
      city: _city,
      nearestBem: _bem,
    );
    widget.onSaved();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final majors = CurriculumBank.majorsForLevel(_level);
    if (!majors.contains(_major)) _major = majors.first;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 428,
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: Container(
          margin: EdgeInsets.fromLTRB(
            12,
            24,
            12,
            MediaQuery.of(context).viewInsets.bottom + 12,
          ),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Personalisasi Belajarmu',
                    style: TextStyle(
                      color: SLColors.navy,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Tutup personalisasi',
                    child: InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(999),
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          CupertinoIcons.xmark_circle_fill,
                          color: SLColors.textMuted,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
              const SizedBox(height: 4),
              const Text(
                'Soal Test Skill, Persiapan Ujian, Info Lomba, dan BEM Kampus Mitra akan menyesuaikan pilihanmu.',
                style: TextStyle(color: SLColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 14),

              const Text('Nama Panggilan',
                  style: TextStyle(color: SLColors.navy, fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              TextField(
                controller: _nameCtrl,
                style: const TextStyle(color: SLColors.navy, fontSize: 13.5, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: SLColors.canvas,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: SLColors.border),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              const Text('Jenjang Pendidikan',
                  style: TextStyle(color: SLColors.navy, fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Row(
                children: ['SD', 'SMP', 'SMA', 'Kuliah'].map((lvl) {
                  final active = _level == lvl;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: SpringBounce(
                        onTap: () => setState(() {
                          _level = lvl;
                          _major = CurriculumBank.majorsForLevel(lvl).first;
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: active ? SLColors.navy : SLColors.iceBlue,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            lvl,
                            style: TextStyle(
                              color: active ? Colors.white : SLColors.navy,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              const Text('Jurusan / Peminatan',
                  style: TextStyle(color: SLColors.navy, fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: majors.map((m) {
                  final active = _major == m;
                  return SpringBounce(
                    onTap: () => setState(() => _major = m),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                      decoration: BoxDecoration(
                        color: active ? SLColors.lime : SLColors.canvas,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: active ? SLColors.navy : SLColors.border,
                        ),
                      ),
                      child: Text(
                        m,
                        style: const TextStyle(
                          color: SLColors.navy,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              const Text('Kota & BEM Kampus Advokasi Terdekat',
                  style: TextStyle(color: SLColors.navy, fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...CurriculumBank.campusPartners.map((cp) {
                final active = _city == cp.city;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: SpringBounce(
                    onTap: () => setState(() {
                      _city = cp.city;
                      _bem = cp.bem;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: active ? SLColors.iceBlue : SLColors.canvas,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: active ? SLColors.navy : SLColors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            active
                                ? CupertinoIcons.checkmark_circle_fill
                                : CupertinoIcons.circle,
                            size: 16,
                            color: active ? SLColors.navy : SLColors.textMuted,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              cp.bem,
                              style: const TextStyle(
                                color: SLColors.navy,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SpringBounce(
                onTap: _saving ? () {} : _save,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: SLColors.navy,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Center(
                    child: Text(
                      _saving ? 'Menyimpan...' : 'Simpan Profil Belajar',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.onLogout != null) ...[
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onLogout!();
                    },
                    icon: const Icon(Icons.logout_rounded, size: 17, color: SLColors.danger),
                    label: const Text(
                      'Keluar Akun / Ganti Pengguna',
                      style: TextStyle(color: SLColors.danger, fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
