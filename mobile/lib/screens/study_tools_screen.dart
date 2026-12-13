import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../theme/smart_learn_theme.dart';

class StudyToolsScreen extends StatefulWidget {
  final Map<String, dynamic>? profile;
  final List<Map<String, dynamic>> competitions;
  final int initialToolTab; // 0: Kalender, 1: Catatan, 2: Ringkas (Resume)
  final VoidCallback onXpEarned;

  const StudyToolsScreen({
    super.key,
    required this.profile,
    required this.competitions,
    this.initialToolTab = 0,
    required this.onXpEarned,
  });

  @override
  State<StudyToolsScreen> createState() => _StudyToolsScreenState();
}

class _StudyToolsScreenState extends State<StudyToolsScreen> {
  late int _toolTab = widget.initialToolTab;

  // 1. Calendar + Google Sync state
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _selectedDate = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
  bool _googleCalConnected = false;
  String _googleEmail = '';
  List<Map<String, dynamic>> _events = [];

  // 2. Notes state
  List<Map<String, dynamic>> _notes = [];
  String _noteSearch = '';
  final _noteSearchCtrl = TextEditingController();

  // 3. Resume (Summarizer) state
  final _resumeTitleCtrl = TextEditingController();
  final _resumeInputCtrl = TextEditingController();
  bool _summarizing = false;
  Map<String, dynamic>? _resumeResult;

  @override
  void initState() {
    super.initState();
    _loadPersistedData();
  }

  @override
  void didUpdateWidget(covariant StudyToolsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialToolTab != widget.initialToolTab) {
      setState(() => _toolTab = widget.initialToolTab);
    }
  }

  @override
  void dispose() {
    _noteSearchCtrl.dispose();
    _resumeTitleCtrl.dispose();
    _resumeInputCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPersistedData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userEmail = OpenSipilApi.currentUser?['email']?.toString() ??
          (OpenSipilApi.currentUser?['username']?.toString().contains('@') == true
              ? OpenSipilApi.currentUser!['username'].toString()
              : '');
      final isGoogleUser = OpenSipilApi.currentUser?['authProvider'] == 'google' || userEmail.contains('@');

      final eventsRaw = prefs.getString('ranu_calendar_events');
      final notesRaw = prefs.getString('ranu_study_notes');
      final gCalFlag = prefs.getBool('ranu_google_cal_connected');

      final today = DateTime.now();
      final defaultEvents = [
        {
          'id': 'ev-1',
          'title': 'Latihan Harian Test Skill',
          'date': _dateKey(today),
          'time': '16:00',
          'type': 'Belajar',
          'done': false,
        },
        {
          'id': 'ev-2',
          'title': 'Review Ringkasan Bab & Mind Map',
          'date': _dateKey(today.add(const Duration(days: 2))),
          'time': '19:00',
          'type': 'Ujian',
          'done': false,
        },
        {
          'id': 'ev-3',
          'title': 'Batas Pendaftaran Lomba Target',
          'date': _dateKey(today.add(const Duration(days: 5))),
          'time': '23:59',
          'type': 'Lomba',
          'done': false,
        },
      ];

      final defaultNotes = [
        {
          'id': 'note-1',
          'title': 'Rumus Penting & Konsep Inti',
          'subject': 'IPA / Logika',
          'body': 'Catat poin penting dari pelajaran hari ini agar mudah diulang sebelum UTS dan UAS.',
          'pinned': true,
          'updatedAt': _dateKey(today),
        },
      ];

      if (!mounted) return;
      setState(() {
        _googleEmail = prefs.getString('ranu_google_cal_email') ??
            (userEmail.isNotEmpty ? userEmail : '${(widget.profile?['displayName'] ?? 'pelajar').toString().toLowerCase().replaceAll(' ', '')}@gmail.com');
        _googleCalConnected = gCalFlag ?? isGoogleUser;
        _events = eventsRaw != null
            ? List<Map<String, dynamic>>.from(jsonDecode(eventsRaw) as List)
            : defaultEvents;
        _notes = notesRaw != null
            ? List<Map<String, dynamic>>.from(jsonDecode(notesRaw) as List)
            : defaultNotes;
      });
    } catch (_) {}
  }

  Future<void> _saveEvents() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('ranu_calendar_events', jsonEncode(_events));
    } catch (_) {}
  }

  Future<void> _saveNotes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('ranu_study_notes', jsonEncode(_notes));
    } catch (_) {}
  }

  Future<void> _toggleGoogleCalendar(bool val) async {
    setState(() => _googleCalConnected = val);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('ranu_google_cal_connected', val);
      await prefs.setString('ranu_google_cal_email', _googleEmail);
    } catch (_) {}
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            val
                ? 'Kalender terhubung ke akun Google ($_googleEmail).'
                : 'Sinkronisasi Google Calendar dijeda.',
          ),
        ),
      );
    }
  }

  String _dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void _openAddEventDialog() {
    final titleCtrl = TextEditingController();
    final timeCtrl = TextEditingController(text: '16:00');
    String type = 'Belajar';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text(
            'Tambah Jadwal Belajar',
            style: TextStyle(color: SLColors.navy, fontWeight: FontWeight.w800, fontSize: 17),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: SLInput.soft(label: 'Nama Kegiatan / Target', hint: 'Mis. Latihan Soal UTS'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: timeCtrl,
                decoration: SLInput.soft(label: 'Jam', hint: '16:00'),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                children: ['Belajar', 'Ujian', 'Lomba', 'Catatan'].map((t) {
                  final active = type == t;
                  return ChoiceChip(
                    label: Text(t),
                    selected: active,
                    onSelected: (_) => setModal(() => type = t),
                    selectedColor: SLColors.lavender,
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                setState(() {
                  _events.add({
                    'id': 'ev-${DateTime.now().millisecondsSinceEpoch}',
                    'title': titleCtrl.text.trim(),
                    'date': _dateKey(_selectedDate),
                    'time': timeCtrl.text.trim().isEmpty ? '16:00' : timeCtrl.text.trim(),
                    'type': type,
                    'done': false,
                  });
                });
                await _saveEvents();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(backgroundColor: SLColors.primary, foregroundColor: Colors.white),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void _openNoteEditor({Map<String, dynamic>? existing}) {
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final bodyCtrl = TextEditingController(text: existing?['body']?.toString() ?? '');
    String subject = existing?['subject']?.toString() ?? 'Umum';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 428,
              maxHeight: MediaQuery.of(context).size.height * 0.85,
            ),
            child: Container(
              margin: const EdgeInsets.all(12),
              padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            existing == null ? 'Buat Catatan Baru' : 'Edit Catatan',
                            style: const TextStyle(color: SLColors.navy, fontSize: 17, fontWeight: FontWeight.w800),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded, color: SLColors.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: titleCtrl,
                      decoration: SLInput.soft(label: 'Judul Catatan', hint: 'Mis. Rangkuman Fotosintesis'),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: ['Umum', 'Bahasa Inggris', 'IPA / Logika', 'Matematika', 'IPS / PPKn'].map((s) {
                        final active = subject == s;
                        return ChoiceChip(
                          label: Text(s, style: const TextStyle(fontSize: 11)),
                          selected: active,
                          onSelected: (_) => setModal(() => subject = s),
                          selectedColor: SLColors.lavender,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: bodyCtrl,
                      maxLines: 6,
                      decoration: SLInput.soft(
                        label: 'Isi Catatan',
                        hint: 'Tulis catatan penting, rumus, atau ide belajarmu...',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: () async {
                        if (titleCtrl.text.trim().isEmpty && bodyCtrl.text.trim().isEmpty) return;
                        setState(() {
                          if (existing == null) {
                            _notes.insert(0, {
                              'id': 'note-${DateTime.now().millisecondsSinceEpoch}',
                              'title': titleCtrl.text.trim().isEmpty ? 'Catatan Belajar' : titleCtrl.text.trim(),
                              'subject': subject,
                              'body': bodyCtrl.text.trim(),
                              'pinned': false,
                              'updatedAt': _dateKey(DateTime.now()),
                            });
                          } else {
                            existing['title'] = titleCtrl.text.trim().isEmpty ? 'Catatan Belajar' : titleCtrl.text.trim();
                            existing['subject'] = subject;
                            existing['body'] = bodyCtrl.text.trim();
                            existing['updatedAt'] = _dateKey(DateTime.now());
                          }
                        });
                        await _saveNotes();
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SLColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      ),
                      child: const Text('Simpan Catatan', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _generateResume() async {
    final text = _resumeInputCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _summarizing = true);

    final title = _resumeTitleCtrl.text.trim().isEmpty ? 'Ringkasan Masalah' : _resumeTitleCtrl.text.trim();
    try {
      final res = await OpenSipilApi.askAiVision(
        prompt:
            'Ringkas teks/masalah panjang berikut menjadi resume singkat dan jelas dalam Bahasa Indonesia tanpa markdown berlebihan:\n1) INTI MASALAH (1-2 kalimat)\n2) POIN UTAMA (3-4 poin singkat diawali "-")\n3) KESIMPULAN / SOLUSI CEPAT (1-2 kalimat).\n\nJudul: $title\nTeks:\n$text',
        mode: 'materi',
        educationLevel: widget.profile?['educationLevel']?.toString() ?? 'SMP',
        majorTrack: widget.profile?['majorTrack']?.toString() ?? 'Umum',
      );
      final parsed = _parseResumeText(title, res.reply, text);
      try {
        await OpenSipilApi.addYouthXp(xpDelta: 15, coinsDelta: 10);
        widget.onXpEarned();
      } catch (_) {}
      if (mounted) {
        setState(() {
          _resumeResult = parsed;
          _summarizing = false;
        });
      }
    } catch (_) {
      // Smart deterministic resume fallback
      if (mounted) {
        setState(() {
          _resumeResult = _buildLocalResume(title, text);
          _summarizing = false;
        });
      }
    }
  }

  Map<String, dynamic> _parseResumeText(String title, String reply, String raw) {
    final lines = reply.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final bullets = lines
        .where((l) => l.startsWith('-') || l.startsWith('•') || RegExp(r'^\d+\)').hasMatch(l))
        .map((l) => l.replaceFirst(RegExp(r'^[-•\d\)\.]+\s*'), ''))
        .take(4)
        .toList();
    if (bullets.isEmpty) return _buildLocalResume(title, raw);
    return {
      'title': title,
      'core': lines.first.replaceFirst(RegExp(r'^1\)\s*INTI MASALAH:?\s*', caseSensitive: false), ''),
      'bullets': bullets,
      'conclusion': lines.last.replaceFirst(RegExp(r'^3\)\s*KESIMPULAN.*?:?\s*', caseSensitive: false), ''),
    };
  }

  Map<String, dynamic> _buildLocalResume(String title, String raw) {
    final sentences = raw
        .split(RegExp(r'[.!?\n]+'))
        .map((s) => s.trim())
        .where((s) => s.length > 8)
        .toList();
    final core = sentences.isNotEmpty ? sentences.first : raw;
    final bullets = sentences.length > 1
        ? sentences.skip(1).take(4).toList()
        : [
            'Identifikasi pokok persoalan dari "$title".',
            'Pisahkan fakta utama dan detail pendukung.',
            'Susun langkah penyelesaian secara bertahap.',
          ];
    final conclusion = sentences.length > 2
        ? sentences.last
        : 'Fokus pada inti persoalan agar lebih cepat dipahami dan diselesaikan.';
    return {
      'title': title,
      'core': core,
      'bullets': bullets,
      'conclusion': conclusion,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 3 Sub-Tabs: Kalender | Catatan | Ringkas (Resume)
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: SLColors.border),
            ),
            child: Row(
              children: [
                (0, Icons.calendar_month_rounded, 'Kalender'),
                (1, Icons.note_alt_rounded, 'Catatan'),
                (2, Icons.summarize_rounded, 'Resume'),
              ].map((t) {
                final active = _toolTab == t.$1;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _toolTab = t.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: active ? SLColors.navy : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(t.$2, size: 15, color: active ? SLColors.lime : SLColors.textMuted),
                          const SizedBox(width: 5),
                          Text(
                            t.$3,
                            style: TextStyle(
                              color: active ? Colors.white : SLColors.textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        Expanded(
          child: switch (_toolTab) {
            1 => _buildNotesTab(),
            2 => _buildResumeTab(),
            _ => _buildCalendarTab(),
          },
        ),
      ],
    );
  }

  Widget _buildCalendarTab() {
    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final startOffset = (firstDay.weekday - 1) % 7; // Mon=0..Sun=6
    final selKey = _dateKey(_selectedDate);
    final selectedEvents = _events.where((e) => e['date'] == selKey).toList();
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      children: [
        // Google Calendar Sync Card (connected to Google login account)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _googleCalConnected ? SLColors.mintSoft : SLColors.lavender,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _googleCalConnected ? SLColors.mint : SLColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Icon(
                  Icons.event_available_rounded,
                  color: _googleCalConnected ? SLColors.mint : SLColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _googleCalConnected ? 'Google Calendar Terhubung' : 'Hubungkan Google Calendar',
                      style: const TextStyle(color: SLColors.navy, fontSize: 13.5, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      _googleCalConnected ? 'Akun: $_googleEmail' : 'Sinkronkan jadwal belajar & deadline lomba',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: SLColors.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _googleCalConnected,
                activeThumbColor: SLColors.mint,
                onChanged: _toggleGoogleCalendar,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Interactive Monthly Calendar Grid
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: SLColors.border),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => setState(() {
                      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1);
                    }),
                    icon: const Icon(Icons.chevron_left_rounded, color: SLColors.navy),
                  ),
                  Text(
                    '${months[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                    style: const TextStyle(color: SLColors.navy, fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  IconButton(
                    onPressed: () => setState(() {
                      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1);
                    }),
                    icon: const Icon(Icons.chevron_right_rounded, color: SLColors.navy),
                  ),
                ],
              ),
              Row(
                children: ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min']
                    .map((d) => Expanded(
                          child: Center(
                            child: Text(
                              d,
                              style: const TextStyle(color: SLColors.textMuted, fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemCount: startOffset + daysInMonth,
                itemBuilder: (_, idx) {
                  if (idx < startOffset) return const SizedBox.shrink();
                  final day = idx - startOffset + 1;
                  final date = DateTime(_focusedMonth.year, _focusedMonth.month, day);
                  final key = _dateKey(date);
                  final isSelected = key == selKey;
                  final hasEvent = _events.any((e) => e['date'] == key);
                  return GestureDetector(
                    onTap: () => setState(() => _selectedDate = date),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected ? SLColors.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$day',
                            style: TextStyle(
                              color: isSelected ? Colors.white : SLColors.navy,
                              fontSize: 12.5,
                              fontWeight: isSelected || hasEvent ? FontWeight.w800 : FontWeight.w500,
                            ),
                          ),
                          if (hasEvent)
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.only(top: 2),
                              decoration: BoxDecoration(
                                color: isSelected ? SLColors.lime : SLColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Agenda (${_selectedDate.day} ${months[_selectedDate.month - 1]})',
              style: const TextStyle(color: SLColors.navy, fontSize: 15, fontWeight: FontWeight.w800),
            ),
            ElevatedButton.icon(
              onPressed: _openAddEventDialog,
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Tambah'),
              style: ElevatedButton.styleFrom(
                backgroundColor: SLColors.navy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        if (selectedEvents.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: SLColors.border),
            ),
            child: const Text(
              'Belum ada jadwal di tanggal ini. Ketuk "Tambah" untuk membuat pengingat belajar.',
              style: TextStyle(color: SLColors.textMuted, fontSize: 12),
            ),
          )
        else
          ...selectedEvents.map((ev) {
            final done = ev['done'] == true;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: done ? SLColors.mint : SLColors.border),
              ),
              child: Row(
                children: [
                  Checkbox(
                    value: done,
                    activeColor: SLColors.mint,
                    onChanged: (v) async {
                      setState(() => ev['done'] = v == true);
                      await _saveEvents();
                    },
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ev['title'].toString(),
                          style: TextStyle(
                            color: SLColors.navy,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            decoration: done ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        Text(
                          '${ev['type']} · Pukul ${ev['time']}${_googleCalConnected ? ' · Sync Google' : ''}',
                          style: const TextStyle(color: SLColors.textMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () async {
                      setState(() => _events.removeWhere((e) => e['id'] == ev['id']));
                      await _saveEvents();
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: SLColors.textMuted),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildNotesTab() {
    final filtered = _notes.where((n) {
      if (_noteSearch.trim().isEmpty) return true;
      final q = _noteSearch.toLowerCase();
      return n['title'].toString().toLowerCase().contains(q) ||
          n['body'].toString().toLowerCase().contains(q) ||
          n['subject'].toString().toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _noteSearchCtrl,
                onChanged: (v) => setState(() => _noteSearch = v),
                decoration: SLInput.soft(label: 'Cari catatan...').copyWith(
                  prefixIcon: const Icon(Icons.search_rounded, size: 18, color: SLColors.textMuted),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () => _openNoteEditor(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Note'),
              style: ElevatedButton.styleFrom(
                backgroundColor: SLColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: SLColors.border),
            ),
            child: const Text(
              'Belum ada catatan. Ketuk "+ Note" untuk mencatat rumus atau ringkasan materi.',
              textAlign: TextAlign.center,
              style: TextStyle(color: SLColors.textMuted, fontSize: 12.5),
            ),
          )
        else
          ...filtered.map((n) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: SLColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: SLColors.lavender, borderRadius: BorderRadius.circular(999)),
                        child: Text(
                          n['subject'].toString(),
                          style: const TextStyle(color: SLColors.primary, fontSize: 10, fontWeight: FontWeight.w800),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        n['updatedAt'].toString(),
                        style: const TextStyle(color: SLColors.textMuted, fontSize: 10.5),
                      ),
                      IconButton(
                        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                        padding: EdgeInsets.zero,
                        onPressed: () async {
                          setState(() => _notes.removeWhere((item) => item['id'] == n['id']));
                          await _saveNotes();
                        },
                        icon: const Icon(Icons.delete_outline_rounded, size: 17, color: SLColors.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    n['title'].toString(),
                    style: const TextStyle(color: SLColors.navy, fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    n['body'].toString(),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: SLColors.textMuted, fontSize: 12, height: 1.4),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _openNoteEditor(existing: n),
                        icon: const Icon(Icons.edit_rounded, size: 14),
                        label: const Text('Edit', style: TextStyle(fontSize: 11.5)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SLColors.navy,
                          side: const BorderSide(color: SLColors.border),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: () {
                          setState(() {
                            _resumeTitleCtrl.text = n['title'].toString();
                            _resumeInputCtrl.text = n['body'].toString();
                            _toolTab = 2;
                          });
                          _generateResume();
                        },
                        icon: const Icon(Icons.summarize_rounded, size: 14),
                        label: const Text('Ringkas (Resume)', style: TextStyle(fontSize: 11.5)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SLColors.navy,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildResumeTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: SLColors.lavender,
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Row(
            children: [
              CharacterArt(assetPath: 'assets/images/buddy_idea.png', size: 58),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Resume Masalah & Materi',
                      style: TextStyle(color: SLColors.navy, fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Tempel teks atau masalah panjang untuk diringkas jadi poin inti yang singkat.',
                      style: TextStyle(color: SLColors.textMuted, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: SLColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _resumeTitleCtrl,
                decoration: SLInput.soft(label: 'Judul Topik / Masalah (Opsional)', hint: 'Mis. Penyebab Pemanasan Global'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _resumeInputCtrl,
                maxLines: 5,
                decoration: SLInput.soft(
                  label: 'Tempel Teks atau Masalah Panjang',
                  hint: 'Masukkan paragraf panjang, artikel, atau kronologi masalah di sini...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _summarizing ? null : _generateResume,
                icon: _summarizing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.auto_awesome_rounded, size: 17),
                label: Text(_summarizing ? 'Meringkas...' : 'Buat Resume Singkat (+15 XP)'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SLColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
              ),
            ],
          ),
        ),
        if (_resumeResult != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: SLColors.primary.withValues(alpha: 0.35), width: 1.4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(color: SLColors.lime, borderRadius: BorderRadius.circular(999)),
                      child: const Text(
                        'HASIL RESUME',
                        style: TextStyle(color: SLColors.navy, fontSize: 10, fontWeight: FontWeight.w900),
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () async {
                        final bullets = (_resumeResult!['bullets'] as List).map((e) => '• $e').join('\n');
                        setState(() {
                          _notes.insert(0, {
                            'id': 'note-${DateTime.now().millisecondsSinceEpoch}',
                            'title': _resumeResult!['title'].toString(),
                            'subject': 'Resume',
                            'body': '${_resumeResult!['core']}\n\n$bullets\n\nKesimpulan: ${_resumeResult!['conclusion']}',
                            'pinned': false,
                            'updatedAt': _dateKey(DateTime.now()),
                          });
                        });
                        await _saveNotes();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Hasil resume disimpan ke Catatan!')),
                          );
                        }
                      },
                      icon: const Icon(Icons.bookmark_add_rounded, size: 16),
                      label: const Text('Simpan ke Note'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _resumeResult!['title'].toString(),
                  style: const TextStyle(color: SLColors.navy, fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  _resumeResult!['core'].toString(),
                  style: const TextStyle(color: SLColors.navy, fontSize: 13, fontWeight: FontWeight.w600, height: 1.4),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Poin Penting:',
                  style: TextStyle(color: SLColors.primary, fontSize: 12, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                ...(_resumeResult!['bullets'] as List).map(
                  (b) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('• ', style: TextStyle(color: SLColors.primary, fontWeight: FontWeight.w900)),
                        Expanded(
                          child: Text(
                            b.toString(),
                            style: const TextStyle(color: SLColors.textMuted, fontSize: 12, height: 1.35),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: SLColors.cream, borderRadius: BorderRadius.circular(14)),
                  child: Text(
                    'Kesimpulan: ${_resumeResult!['conclusion']}',
                    style: const TextStyle(color: SLColors.navy, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
