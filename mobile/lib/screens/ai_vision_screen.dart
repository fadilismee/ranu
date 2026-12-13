import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../theme/smart_learn_theme.dart';

class AiVisionScreen extends StatefulWidget {
  final Map<String, dynamic>? profile;
  final VoidCallback onXpEarned;

  const AiVisionScreen({
    super.key,
    required this.profile,
    required this.onXpEarned,
  });

  @override
  State<AiVisionScreen> createState() => _AiVisionScreenState();
}

class _AiVisionScreenState extends State<AiVisionScreen> {
  final _promptCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _picker = ImagePicker();

  String _mode = 'tanya_pr';
  bool _sending = false;
  Uint8List? _pendingImageBytes;
  String? _pendingImageBase64;
  String _pendingMime = 'image/jpeg';

  final List<_AiMsg> _messages = [];

  @override
  void initState() {
    super.initState();
    final name = widget.profile?['displayName']?.toString() ?? 'Pelajar';
    final edu = widget.profile?['educationLevel']?.toString() ?? 'SMP';
    _messages.add(
      _AiMsg(
        isUser: false,
        text:
            'Halo $name! Aku Buddy AI Vision (jenjang $edu). Kamu bisa tanya PR, latihan Bahasa Inggris, bedah kisi-kisi ujian, atau kirim foto catatan/soal untuk aku jelaskan langkah demi langkah.',
        modelTag: 'nemotron-3.5-super-vl',
      ),
    );
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 82,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final lower = file.name.toLowerCase();
      setState(() {
        _pendingImageBytes = bytes;
        _pendingImageBase64 = base64Encode(bytes);
        _pendingMime = lower.endsWith('.png') ? 'image/png' : 'image/jpeg';
        _mode = 'bedah_foto';
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tidak dapat mengambil gambar: $e')),
        );
      }
    }
  }

  Future<void> _send([String? presetPrompt]) async {
    final text = (presetPrompt ?? _promptCtrl.text).trim();
    if (text.isEmpty && _pendingImageBase64 == null) return;
    if (_sending) return;

    final userPrompt = text.isEmpty ? 'Tolong jelaskan isi gambar soal ini langkah demi langkah.' : text;
    final imgBytes = _pendingImageBytes;
    final imgB64 = _pendingImageBase64;
    final mime = _pendingMime;

    setState(() {
      _sending = true;
      _promptCtrl.clear();
      _pendingImageBytes = null;
      _pendingImageBase64 = null;
      _messages.add(_AiMsg(isUser: true, text: userPrompt, imageBytes: imgBytes));
    });
    _scrollToBottom();

    try {
      final history = _messages
          .where((m) => m.text.isNotEmpty)
          .take(_messages.length > 1 ? _messages.length - 1 : 0)
          .map((m) => {'role': m.isUser ? 'user' : 'assistant', 'text': m.text})
          .toList();

      final res = await OpenSipilApi.askAiVision(
        prompt: userPrompt,
        mode: _mode,
        educationLevel: widget.profile?['educationLevel']?.toString() ?? 'SMP',
        majorTrack: widget.profile?['majorTrack']?.toString() ?? 'Umum',
        imageBase64: imgB64,
        imageMime: mime,
        history: history,
      );

      if (mounted) {
        setState(() {
          _messages.add(_AiMsg(
            isUser: false,
            text: res.reply,
            modelTag: res.model,
            canClaimXp: true,
          ));
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add(_AiMsg(
            isUser: false,
            text: 'Koneksi Buddy AI terganggu: ${e.toString().replaceFirst('Exception: ', '')}',
            isError: true,
          ));
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _claimStudyXp(int index) async {
    try {
      await OpenSipilApi.addYouthXp(xpDelta: 10, coinsDelta: 8);
      widget.onXpEarned();
      if (mounted) {
        setState(() => _messages[index].claimed = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('+10 XP & +8 Koin belajar bersama Buddy AI!')),
        );
      }
    } catch (_) {}
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final edu = widget.profile?['educationLevel']?.toString() ?? 'SMP';
    final major = widget.profile?['majorTrack']?.toString() ?? 'Umum';
    final trackLabel = formatEduTrack(edu, major);

    final modes = [
      ('tanya_pr', Icons.menu_book_rounded, 'Tanya PR'),
      ('bedah_foto', Icons.document_scanner_rounded, 'Scan Foto'),
      ('english_coach', Icons.translate_rounded, 'English'),
      ('persiapan_ujian', Icons.timer_rounded, 'Ujian'),
    ];

    final quickPrompts = switch (_mode) {
      'bedah_foto' => [
          'Unggah foto catatan atau soal lewat tombol kamera/galeri di bawah',
          'Bantu cek langkah penyelesaian soal Matematika dari catatan',
          'Ubah ringkasan catatan foto menjadi poin hafalan cepat',
        ],
      'english_coach' => [
          'Koreksi kalimat: "She go to school yesterday with I"',
          'Ajari 5 kosakata akademik Bahasa Inggris untuk $edu',
          'Latih percakapan Bahasa Inggris singkat tentang hobi',
        ],
      'persiapan_ujian' => [
          'Beri aku 2 latihan soal UTS $trackLabel + pembahasannya',
          'Buat kisi-kisi ringkas materi paling sering keluar di UAS',
          'Tips cepat mengerjakan soal hitungan ujian dalam 60 detik',
        ],
      _ => [
          'Jelaskan konsep inti $trackLabel dalam 3 poin mudah',
          'Bantu pahami materi yang paling sulit di jenjang $edu',
          'Beri 1 contoh soal cerita + langkah mengerjakannya',
        ],
    };

    return Container(
      color: SLColors.canvas,
      child: Column(
      children: [
        // Character Header Card
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            decoration: BoxDecoration(
              color: SLColors.iceBlue,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                const CharacterArt(assetPath: 'assets/images/buddy.png', size: 68),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Buddy AI Vision',
                            style: TextStyle(
                              color: SLColors.navy,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: SLColors.lime,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Vision',
                              style: TextStyle(
                                color: SLColors.navy,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Tutor adaptif $trackLabel · Foto soal & catatan',
                        style: const TextStyle(color: SLColors.textMuted, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Interactive Mode Pills
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            itemCount: modes.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final m = modes[i];
              final active = _mode == m.$1;
              return SpringBounce(
                onTap: () => setState(() => _mode = m.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: active ? SLColors.navy : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: active ? SLColors.navy : SLColors.border),
                  ),
                  child: Row(
                    children: [
                      Icon(m.$2, size: 15, color: active ? SLColors.lime : SLColors.navy),
                      const SizedBox(width: 6),
                      Text(
                        m.$3,
                        style: TextStyle(
                          color: active ? Colors.white : SLColors.navy,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),

        // Chat Feed
        Expanded(
          child: ListView.builder(
            controller: _scrollCtrl,
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
            itemCount: _messages.length + (_messages.length == 1 ? 1 : 0) + (_sending ? 1 : 0),
            itemBuilder: (_, i) {
              if (_messages.length == 1 && i == 1) {
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Coba mulai cepat:',
                        style: TextStyle(
                          color: SLColors.textMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...quickPrompts.map(
                        (qp) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: SpringBounce(
                            onTap: () => _send(qp),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: SLColors.border),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.auto_awesome_rounded, size: 15, color: SLColors.skyBlueDeep),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      qp,
                                      style: const TextStyle(
                                        color: SLColors.navy,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const Icon(Icons.send_rounded, size: 14, color: SLColors.textMuted),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              final typingIdx = _messages.length + (_messages.length == 1 ? 1 : 0);
              if (_sending && i == typingIdx) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      const CharacterArt(assetPath: 'assets/images/buddy.png', size: 32),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: SLColors.iceBlue,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2, color: SLColors.navy),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Buddy AI sedang menganalisis...',
                              style: TextStyle(
                                color: SLColors.navy,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }

              final msg = _messages[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  mainAxisAlignment: msg.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!msg.isUser) ...[
                      const CharacterArt(assetPath: 'assets/images/buddy.png', size: 32),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: msg.isUser
                              ? SLColors.navy
                              : (msg.isError ? SLColors.blush : Colors.white),
                          borderRadius: BorderRadius.circular(20),
                          border: msg.isUser ? null : Border.all(color: SLColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (msg.imageBytes != null) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(
                                  msg.imageBytes!,
                                  height: 140,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            Text(
                              msg.text,
                              style: TextStyle(
                                color: msg.isUser
                                    ? Colors.white
                                    : (msg.isError ? SLColors.danger : SLColors.navy),
                                fontSize: 12.8,
                                height: 1.45,
                              ),
                            ),
                            if (!msg.isUser && msg.canClaimXp) ...[
                              const SizedBox(height: 8),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SpringBounce(
                                    onTap: msg.claimed ? () {} : () => _claimStudyXp(i),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: msg.claimed ? SLColors.mintSoft : SLColors.lime,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            msg.claimed
                                                ? Icons.check_circle_rounded
                                                : Icons.bolt_rounded,
                                            size: 13,
                                            color: msg.claimed ? SLColors.mint : SLColors.navy,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            msg.claimed ? 'XP Diklaim' : 'Klaim +10 XP',
                                            style: TextStyle(
                                              color: msg.claimed ? SLColors.mint : SLColors.navy,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),

        // Pending image preview + Composer
        Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: SLColors.border),
            boxShadow: [
              BoxShadow(
                color: SLColors.navy.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_pendingImageBytes != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(_pendingImageBytes!, width: 46, height: 46, fit: BoxFit.cover),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Foto soal siap dianalisis Buddy AI Vision',
                          style: TextStyle(color: SLColors.navy, fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      IconButton(
                        onPressed: () => setState(() {
                          _pendingImageBytes = null;
                          _pendingImageBase64 = null;
                        }),
                        icon: const Icon(Icons.close_rounded, size: 18, color: SLColors.textMuted),
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  IconButton(
                    onPressed: _sending ? null : () => _pickImage(ImageSource.gallery),
                    tooltip: 'Upload Foto Soal',
                    icon: const Icon(Icons.add_photo_alternate_rounded, color: SLColors.skyBlueDeep, size: 22),
                  ),
                  IconButton(
                    onPressed: _sending ? null : () => _pickImage(ImageSource.camera),
                    tooltip: 'Kamera Foto Soal',
                    icon: const Icon(Icons.photo_camera_rounded, color: SLColors.navy, size: 20),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _promptCtrl,
                      onSubmitted: (_) => _send(),
                      style: const TextStyle(color: SLColors.navy, fontSize: 13),
                      decoration: const InputDecoration(
                        hintText: 'Tanya PR atau unggah foto soal...',
                        hintStyle: TextStyle(color: SLColors.textMuted, fontSize: 12.5),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Kirim pertanyaan',
                    child: SpringBounce(
                      onTap: _sending ? () {} : () => _send(),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(color: SLColors.navy, shape: BoxShape.circle),
                        child: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
      ),
    );
  }
}

class _AiMsg {
  final bool isUser;
  final String text;
  final Uint8List? imageBytes;
  final String? modelTag;
  final bool canClaimXp;
  final bool isError;
  bool claimed = false;

  _AiMsg({
    required this.isUser,
    required this.text,
    this.imageBytes,
    this.modelTag,
    this.canClaimXp = false,
    this.isError = false,
  });
}
