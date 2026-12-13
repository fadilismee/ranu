import 'package:flutter/material.dart';
import '../data/curriculum_bank.dart';
import '../services/api_service.dart';
import '../theme/smart_learn_theme.dart';

class OnboardingSetupScreen extends StatefulWidget {
  final VoidCallback onCompleted;

  const OnboardingSetupScreen({super.key, required this.onCompleted});

  @override
  State<OnboardingSetupScreen> createState() => _OnboardingSetupScreenState();
}

class _OnboardingSetupScreenState extends State<OnboardingSetupScreen> {
  int _step = 0; // 0: Personalia & Karakter, 1: Kelas & Pembelajaran, 2: Wilayah & BEM
  bool _saving = false;

  final _nameCtrl = TextEditingController(
    text: OpenSipilApi.currentUser?['displayName']?.toString() ?? '',
  );
  String _avatarKey = 'ranu';
  String _eduLevel = 'SMP';
  String _gradeClass = 'Kelas 8';
  String _majorTrack = 'Umum';
  String _learningFocus = CurriculumBank.learningFocuses.first;
  String _province = CurriculumBank.indonesiaRegions.first.prov;
  String _city = CurriculumBank.indonesiaRegions.first.city;
  String _nearestBem = CurriculumBank.indonesiaRegions.first.bem;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    setState(() => _saving = true);
    try {
      await OpenSipilApi.updateYouthProfile(
        displayName: _nameCtrl.text.trim().isEmpty ? 'Pelajar Ranu' : _nameCtrl.text.trim(),
        educationLevel: _eduLevel,
        majorTrack: _majorTrack,
        city: _city,
        nearestBem: _nearestBem,
        gradeClass: _gradeClass,
        learningFocus: _learningFocus,
        avatarKey: _avatarKey,
        province: _province,
        onboardingDone: true,
      );
      widget.onCompleted();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan profil: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final classes = CurriculumBank.gradeClassesForLevel(_eduLevel);
    if (!classes.contains(_gradeClass)) _gradeClass = classes.first;
    final majors = CurriculumBank.majorsForLevel(_eduLevel);
    if (!majors.contains(_majorTrack)) _majorTrack = majors.first;

    return SmartLearnStage(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header & Step Indicator
            Row(
              children: [
                if (_step > 0)
                  IconButton(
                    onPressed: () => setState(() => _step--),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: SLColors.navy, size: 19),
                  )
                else
                  const RanuLogoMark(size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Atur Profil Belajarmu (${_step + 1}/3)',
                        style: const TextStyle(color: SLColors.navy, fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: (_step + 1) / 3,
                          minHeight: 7,
                          backgroundColor: SLColors.iceBlue,
                          valueColor: const AlwaysStoppedAnimation<Color>(SLColors.skyBlueDeep),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _saving ? null : _finish,
                  child: const Text(
                    'Lewati',
                    style: TextStyle(color: SLColors.textMuted, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            Expanded(
              child: SingleChildScrollView(
                child: switch (_step) {
                  0 => _buildStepPersonalia(),
                  1 => _buildStepClassAndLearning(classes, majors),
                  _ => _buildStepRegionAndBem(),
                },
              ),
            ),

            const SizedBox(height: 14),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _saving
                    ? null
                    : () {
                        if (_step < 2) {
                          setState(() => _step++);
                        } else {
                          _finish();
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: SLColors.skyBlueDeep,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                      )
                    : Text(
                        _step < 2 ? 'Lanjutkan' : 'Selesai & Mulai Belajar',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepPersonalia() {
    final characters = [
      ('ranu', 'Ranu', 'Sahabat belajar utama', 'assets/images/ranu.png'),
      ('naya', 'Naya', 'Teman kolaborasi & komunitas', 'assets/images/naya.png'),
      ('safa', 'Safa', 'Suara aman & empati', 'assets/images/safa.png'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kenalan Yuk!',
          style: TextStyle(color: SLColors.navy, fontSize: 22, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        const Text(
          'Masukkan nama panggilan dan pilih karakter pendamping belajarmu.',
          style: TextStyle(color: SLColors.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _nameCtrl,
          decoration: SLInput.soft(
            label: 'Nama Panggilan',
            hint: 'Misal: Raka, Naya, atau Budi',
            icon: Icons.badge_rounded,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Pilih Karakter Pendamping',
          style: TextStyle(color: SLColors.navy, fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        ...characters.map((c) {
          final selected = _avatarKey == c.$1;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SpringBounce(
              onTap: () => setState(() => _avatarKey = c.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: selected ? SLColors.iceBlue : Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: selected ? SLColors.skyBlueDeep : SLColors.border,
                    width: selected ? 1.8 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    CharacterArt(assetPath: c.$4, size: 58),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.$2, style: const TextStyle(color: SLColors.navy, fontSize: 15, fontWeight: FontWeight.w800)),
                          Text(c.$3, style: const TextStyle(color: SLColors.textMuted, fontSize: 12)),
                        ],
                      ),
                    ),
                    Icon(
                      selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                      color: selected ? SLColors.skyBlueDeep : SLColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildStepClassAndLearning(List<String> classes, List<String> majors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pilih Jenjang & Kelas',
          style: TextStyle(color: SLColors.navy, fontSize: 22, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        const Text(
          'Soal latihan, simulasi UTS/UAS, hingga info lomba akan menyesuaikan pilihanmu.',
          style: TextStyle(color: SLColors.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 16),
        const Text('Jenjang Pendidikan', style: TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800, fontSize: 13)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ['SD', 'SMP', 'SMA', 'Kuliah'].map((lvl) {
            final active = _eduLevel == lvl;
            return ChoiceChip(
              label: Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), child: Text(lvl)),
              selected: active,
              onSelected: (_) => setState(() {
                _eduLevel = lvl;
                _gradeClass = CurriculumBank.gradeClassesForLevel(lvl).first;
                _majorTrack = CurriculumBank.majorsForLevel(lvl).first;
              }),
              selectedColor: SLColors.skyBlueDeep,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(color: active ? Colors.white : SLColors.navy, fontWeight: FontWeight.w800),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: _gradeClass,
          decoration: SLInput.soft(label: 'Kelas / Semester'),
          items: classes.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (v) {
            if (v != null) setState(() => _gradeClass = v);
          },
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          initialValue: _majorTrack,
          decoration: SLInput.soft(label: 'Jurusan / Peminatan'),
          items: majors.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
          onChanged: (v) {
            if (v != null) setState(() => _majorTrack = v);
          },
        ),
        const SizedBox(height: 16),
        const Text('Fokus Pembelajaran Utama', style: TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800, fontSize: 13)),
        const SizedBox(height: 8),
        ...CurriculumBank.learningFocuses.map((f) {
          final active = _learningFocus == f;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SpringBounce(
              onTap: () => setState(() => _learningFocus = f),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: active ? SLColors.lime.withValues(alpha: 0.65) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: active ? SLColors.navy : SLColors.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      active ? Icons.check_circle_rounded : Icons.circle_outlined,
                      size: 18,
                      color: SLColors.navy,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(f, style: const TextStyle(color: SLColors.navy, fontSize: 13, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildStepRegionAndBem() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Wilayah & Mitra BEM',
          style: TextStyle(color: SLColors.navy, fontSize: 22, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        const Text(
          'Untuk mencocokkan radar teman belajar sekitar, komunitas daerah, dan tim advokasi BEM kampus.',
          style: TextStyle(color: SLColors.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 14),
        ...CurriculumBank.indonesiaRegions.map((reg) {
          final active = _city == reg.city;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SpringBounce(
              onTap: () => setState(() {
                _province = reg.prov;
                _city = reg.city;
                _nearestBem = reg.bem;
              }),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: active ? SLColors.iceBlue : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: active ? SLColors.skyBlueDeep : SLColors.border,
                    width: active ? 1.6 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      active ? Icons.location_on_rounded : Icons.location_on_outlined,
                      color: active ? SLColors.skyBlueDeep : SLColors.textMuted,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${reg.city} (${reg.prov})',
                            style: const TextStyle(color: SLColors.navy, fontSize: 13, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'Mitra: ${reg.bem}',
                            style: const TextStyle(color: SLColors.textMuted, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    if (active) const Icon(Icons.check_circle_rounded, color: SLColors.skyBlueDeep, size: 18),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
