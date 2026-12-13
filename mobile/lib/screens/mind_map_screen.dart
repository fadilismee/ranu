import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../theme/smart_learn_theme.dart';

class MindMapScreen extends StatefulWidget {
  final VoidCallback onXpEarned;

  const MindMapScreen({super.key, required this.onXpEarned});

  @override
  State<MindMapScreen> createState() => _MindMapScreenState();
}

class _MindMapScreenState extends State<MindMapScreen> {
  final _titleCtrl = TextEditingController();
  final _textCtrl = TextEditingController();
  final _imagePicker = ImagePicker();

  String? _pdfName;
  String? _pdfBase64;
  Uint8List? _imageBytes;
  String? _imageBase64;
  String _imageMime = 'image/jpeg';

  int _inputTab = 0; // 0: Teks, 1: PDF/TXT, 2: Foto
  int _diagramView = 0; // 0: Grafis Terhubung, 1: Ringkasan
  Map<String, dynamic>? _selectedNode;

  bool _loading = false;
  String? _error;
  Map<String, dynamic>? _mindmap;

  static const _sampleTopics = [
    (
      title: 'Fotosintesis Tumbuhan',
      text: 'Fotosintesis terjadi di kloroplas daun dengan bantuan cahaya matahari, air (H2O), dan karbon dioksida (CO2). Menghasilkan glukosa dan oksigen (O2). Terdiri dari reaksi terang di tilakoid dan siklus Calvin (reaksi gelap) di stroma.',
    ),
    (
      title: 'Hukum Newton Gerak',
      text: 'Hukum I Newton (Kelembaman): benda diam tetap diam jika resultan gaya nol. Hukum II Newton: F = m x a, percepatan berbanding lurus dengan gaya. Hukum III Newton: aksi = -reaksi.',
    ),
    (
      title: 'Teks Eksposisi Bahasa Indonesia',
      text: 'Struktur teks eksposisi terdiri dari Tesis (pendapat awal), Rangkaian Argumen (fakta dan data pendukung), serta Penegasan Ulang. Kaidah kebahasaan memakai kata teknis, konjungsi kausalitas, dan kalimat persuasif.',
    ),
  ];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPdf() async {
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'txt', 'md'],
        withData: true,
      );
      if (res == null || res.files.isEmpty) return;
      final file = res.files.first;
      if (file.bytes == null) return;
      final ext = (file.extension ?? '').toLowerCase();
      setState(() {
        _error = null;
        if (ext == 'txt' || ext == 'md') {
          _textCtrl.text = utf8.decode(file.bytes!, allowMalformed: true);
          _pdfName = file.name;
          _pdfBase64 = null;
        } else {
          _pdfName = file.name;
          _pdfBase64 = base64Encode(file.bytes!);
        }
      });
    } catch (e) {
      setState(() => _error = 'Gagal memilih file: $e');
    }
  }

  Future<void> _pickHandwrittenImage(ImageSource source) async {
    try {
      final f = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1400,
        maxHeight: 1400,
        imageQuality: 85,
      );
      if (f == null) return;
      final bytes = await f.readAsBytes();
      setState(() {
        _error = null;
        _imageBytes = bytes;
        _imageBase64 = base64Encode(bytes);
        _imageMime = f.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
      });
    } catch (e) {
      setState(() => _error = 'Gagal mengambil foto catatan: $e');
    }
  }

  Future<void> _generate() async {
    final hasInput = _titleCtrl.text.trim().isNotEmpty ||
        _textCtrl.text.trim().isNotEmpty ||
        _pdfBase64 != null ||
        _imageBase64 != null;
    if (!hasInput) {
      setState(() {
        _error = 'Isi materi teks, pilih file PDF, atau unggah foto catatan terlebih dahulu.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final map = await OpenSipilApi.generateMindMap(
        title: _titleCtrl.text.trim(),
        rawText: _textCtrl.text.trim(),
        pdfBase64: _pdfBase64,
        imageBase64: _imageBase64,
        imageMime: _imageMime,
      );
      try {
        await OpenSipilApi.addYouthXp(xpDelta: 20, coinsDelta: 15);
        widget.onXpEarned();
      } catch (_) {}
      if (mounted) {
        setState(() {
          _mindmap = map;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_mindmap != null) {
      return _buildMindMapDiagramView();
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      children: [
        // Hero Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFEDE6FF), Color(0xFFF6F2FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: Colors.white, width: 1.5),
          ),
          child: Row(
            children: [
              const CharacterArt(assetPath: 'assets/images/buddy.png', size: 68),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: SLColors.lime,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'AI VISUAL MAP',
                        style: TextStyle(color: SLColors.navy, fontSize: 9.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Mind Map Materi AI',
                      style: TextStyle(color: SLColors.navy, fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Ubah catatan, PDF, atau foto tulisan tangan jadi bagan konsep bercabang yang saling terhubung.',
                      style: TextStyle(color: SLColors.textMuted, fontSize: 11.5, height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Segmented Source Switcher
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: SLColors.border),
          ),
          child: Row(
            children: [
              _sourceSegment(0, Icons.edit_note_rounded, 'Teks / Catatan'),
              _sourceSegment(1, Icons.picture_as_pdf_rounded, 'PDF / TXT'),
              _sourceSegment(2, Icons.document_scanner_rounded, 'Foto Catatan'),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Input Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: SLColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _titleCtrl,
                decoration: SLInput.soft(
                  label: 'Judul Topik Utama',
                  hint: 'Mis. Sistem Pencernaan Manusia',
                ),
              ),
              const SizedBox(height: 12),
              if (_inputTab == 0) ...[
                TextField(
                  controller: _textCtrl,
                  maxLines: 5,
                  decoration: SLInput.soft(
                    label: 'Materi atau Catatan Pelajaran',
                    hint: 'Tempel ringkasan, poin bab, atau materi belajarmu di sini...',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Coba cepat contoh materi:',
                  style: TextStyle(color: SLColors.textMuted, fontSize: 11, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _sampleTopics.map((sample) {
                    return GestureDetector(
                      onTap: () => setState(() {
                        _titleCtrl.text = sample.title;
                        _textCtrl.text = sample.text;
                        _error = null;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: SLColors.lavender,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          sample.title,
                          style: const TextStyle(color: SLColors.primary, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ] else if (_inputTab == 1) ...[
                _uploadDropZone(
                  icon: Icons.picture_as_pdf_rounded,
                  title: _pdfName ?? 'Pilih File PDF, TXT, atau Markdown',
                  subtitle: _pdfName != null ? 'File siap dipetakan menjadi Mind Map' : 'Ketuk untuk memilih dokumen materi',
                  color: SLColors.blush,
                  hasFile: _pdfName != null,
                  onTap: _pickPdf,
                  onClear: _pdfName == null
                      ? null
                      : () => setState(() {
                            _pdfName = null;
                            _pdfBase64 = null;
                          }),
                ),
              ] else ...[
                if (_imageBytes != null)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: SLColors.canvas,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: SLColors.border),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(_imageBytes!, width: 64, height: 64, fit: BoxFit.cover),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Foto catatan siap dibaca',
                                style: TextStyle(color: SLColors.navy, fontSize: 13, fontWeight: FontWeight.w800),
                              ),
                              Text(
                                'AI Vision akan mengekstrak poin penting jadi cabang mind map.',
                                style: TextStyle(color: SLColors.textMuted, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => setState(() {
                            _imageBytes = null;
                            _imageBase64 = null;
                          }),
                          icon: const Icon(Icons.close_rounded, color: SLColors.textMuted),
                        ),
                      ],
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: _uploadDropZone(
                          icon: Icons.photo_library_rounded,
                          title: 'Pilih dari Galeri',
                          subtitle: 'Foto buku / catatan',
                          color: SLColors.iceBlue,
                          hasFile: false,
                          onTap: () => _pickHandwrittenImage(ImageSource.gallery),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _uploadDropZone(
                          icon: Icons.camera_alt_rounded,
                          title: 'Ambil Foto',
                          subtitle: 'Kamera langsung',
                          color: SLColors.lavender,
                          hasFile: false,
                          onTap: () => _pickHandwrittenImage(ImageSource.camera),
                        ),
                      ),
                    ],
                  ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: SLColors.blush,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: SLColors.danger, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _loading ? null : _generate,
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.account_tree_rounded, size: 19),
                  label: Text(
                    _loading ? 'Menyusun Peta Konsep...' : 'Buat Mind Map Terhubung (+20 XP)',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SLColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sourceSegment(int idx, IconData icon, String label) {
    final active = _inputTab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _inputTab = idx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? SLColors.navy : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: active ? SLColors.lime : SLColors.textMuted),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: active ? Colors.white : SLColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _uploadDropZone({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required bool hasFile,
    required VoidCallback onTap,
    VoidCallback? onClear,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: hasFile ? SLColors.primary : SLColors.border,
            width: hasFile ? 1.8 : 1.2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: Icon(icon, color: SLColors.navy, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: SLColors.navy, fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: SLColors.textMuted, fontSize: 11),
                  ),
                ],
              ),
            ),
            if (onClear != null)
              IconButton(
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded, color: SLColors.textMuted, size: 18),
              ),
          ],
        ),
      ),
    );
  }

  /// True Connected Node-and-Bezier-Line Mind Map Diagram (Mapify-style)
  Widget _buildMindMapDiagramView() {
    final title = _mindmap!['title']?.toString() ?? 'Peta Konsep';
    final summary = _mindmap!['summary']?.toString() ?? '';
    final branches = List<Map<String, dynamic>>.from(_mindmap!['branches'] as List? ?? []);
    const branchColors = [
      Color(0xFF5B3BFF),
      Color(0xFF0284C7),
      Color(0xFF16A34A),
      Color(0xFFD97706),
      Color(0xFFDB2777),
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: SLColors.navy, fontSize: 17.5, fontWeight: FontWeight.w800),
                    ),
                    const Text(
                      'Cubitan untuk zoom, geser peta, atau ketuk simpul',
                      style: TextStyle(color: SLColors.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() {
                  _mindmap = null;
                  _selectedNode = null;
                }),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 16),
                label: const Text('Baru'),
              ),
            ],
          ),
        ),
        // Toggle Peta Grafis vs Ringkasan
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: SLColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _diagramView = 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      decoration: BoxDecoration(
                        color: _diagramView == 0 ? SLColors.navy : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Center(
                        child: Text(
                          'Peta Grafis Terhubung',
                          style: TextStyle(
                            color: _diagramView == 0 ? Colors.white : SLColors.textMuted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _diagramView = 1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      decoration: BoxDecoration(
                        color: _diagramView == 1 ? SLColors.navy : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Center(
                        child: Text(
                          'Daftar Ringkasan',
                          style: TextStyle(
                            color: _diagramView == 1 ? Colors.white : SLColors.textMuted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _diagramView == 0
              ? _ConnectedMindMapCanvas(
                  rootTitle: title,
                  rootSummary: summary,
                  branches: branches,
                  branchColors: branchColors,
                  onSelectNode: (node) => setState(() => _selectedNode = node),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                  children: [
                    if (summary.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: SLColors.navy,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          summary,
                          style: const TextStyle(color: Colors.white, fontSize: 12.5, height: 1.4),
                        ),
                      ),
                    ...List.generate(branches.length, (i) {
                      final b = branches[i];
                      final color = branchColors[i % branchColors.length];
                      final children = List<Map<String, dynamic>>.from(b['children'] as List? ?? []);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: color.withValues(alpha: 0.35), width: 1.4),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    b['title']?.toString() ?? 'Cabang ${i + 1}',
                                    style: const TextStyle(color: SLColors.navy, fontSize: 14, fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ...children.map(
                              (ch) => Padding(
                                padding: const EdgeInsets.only(left: 16, bottom: 6),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '• ${ch['title'] ?? ''}',
                                      style: const TextStyle(color: SLColors.navy, fontSize: 12.5, fontWeight: FontWeight.w700),
                                    ),
                                    if ((ch['detail']?.toString() ?? '').isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(left: 10, top: 2),
                                        child: Text(
                                          ch['detail'].toString(),
                                          style: const TextStyle(color: SLColors.textMuted, fontSize: 11.5),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
        ),
        if (_selectedNode != null)
          Container(
            margin: const EdgeInsets.fromLTRB(18, 8, 18, 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: SLColors.primary.withValues(alpha: 0.35)),
              boxShadow: [
                BoxShadow(
                  color: SLColors.navy.withValues(alpha: 0.10),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _selectedNode!['title']?.toString() ?? '',
                        style: const TextStyle(color: SLColors.navy, fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                      if ((_selectedNode!['detail']?.toString() ?? '').isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          _selectedNode!['detail'].toString(),
                          style: const TextStyle(color: SLColors.textMuted, fontSize: 12, height: 1.35),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _selectedNode = null),
                  icon: const Icon(Icons.close_rounded, size: 18, color: SLColors.textMuted),
                ),
              ],
            ),
          )
        else
          const SizedBox(height: 16),
      ],
    );
  }
}

class _ConnectedMindMapCanvas extends StatefulWidget {
  final String rootTitle;
  final String rootSummary;
  final List<Map<String, dynamic>> branches;
  final List<Color> branchColors;
  final void Function(Map<String, dynamic> node) onSelectNode;

  const _ConnectedMindMapCanvas({
    required this.rootTitle,
    required this.rootSummary,
    required this.branches,
    required this.branchColors,
    required this.onSelectNode,
  });

  @override
  State<_ConnectedMindMapCanvas> createState() => _ConnectedMindMapCanvasState();
}

class _ConnectedMindMapCanvasState extends State<_ConnectedMindMapCanvas> {
  final TransformationController _txCtrl = TransformationController();
  bool _didAutoFit = false;

  @override
  void dispose() {
    _txCtrl.dispose();
    super.dispose();
  }

  void _fitToViewport(double viewW, double viewH, double canvasW, double canvasH) {
    final scaleX = (viewW - 12) / canvasW;
    final scaleY = (viewH - 12) / canvasH;
    final scale = (scaleX < scaleY ? scaleX : scaleY).clamp(0.45, 1.0);
    final dx = ((viewW - canvasW * scale) / 2).clamp(0.0, 200.0);
    final dy = ((viewH - canvasH * scale) / 2).clamp(0.0, 200.0);
    _txCtrl.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0.0, 1.0)
      ..scaleByDouble(scale, scale, 1.0, 1.0);
  }

  void _zoomBy(double factor) {
    final current = _txCtrl.value.getMaxScaleOnAxis();
    final next = (current * factor).clamp(0.4, 2.2);
    final ratio = next / current;
    _txCtrl.value = _txCtrl.value.clone()..scaleByDouble(ratio, ratio, 1.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    // Compute deterministic 2D horizontal tree coordinates
    const rootW = 166.0;
    const rootH = 74.0;
    const branchW = 156.0;
    const branchH = 54.0;
    const leafW = 186.0;
    const leafH = 62.0;
    const col1X = 24.0;
    const col2X = 250.0;
    const col3X = 468.0;
    const leafGapY = 14.0;
    const branchGapY = 26.0;

    final branchLayouts = <({
      int index,
      Color color,
      Map<String, dynamic> branch,
      Rect rect,
      List<({Map<String, dynamic> leaf, Rect rect})> leaves,
    })>[];

    double curY = 28.0;
    for (int i = 0; i < widget.branches.length; i++) {
      final b = widget.branches[i];
      final color = widget.branchColors[i % widget.branchColors.length];
      final children = List<Map<String, dynamic>>.from(b['children'] as List? ?? []);
      final count = children.isEmpty ? 1 : children.length;
      final groupHeight = count * leafH + (count - 1) * leafGapY;
      final branchY = curY + (groupHeight - branchH) / 2;
      final branchRect = Rect.fromLTWH(col2X, branchY, branchW, branchH);

      final leaves = <({Map<String, dynamic> leaf, Rect rect})>[];
      for (int j = 0; j < children.length; j++) {
        final ly = curY + j * (leafH + leafGapY);
        leaves.add((
          leaf: children[j],
          rect: Rect.fromLTWH(col3X, ly, leafW, leafH),
        ));
      }

      branchLayouts.add((
        index: i,
        color: color,
        branch: b,
        rect: branchRect,
        leaves: leaves,
      ));
      curY += groupHeight + branchGapY;
    }

    final totalHeight = (curY + 32.0).clamp(360.0, 2400.0);
    const totalWidth = col3X + leafW + 36.0;
    final rootRect = Rect.fromLTWH(col1X, (totalHeight - rootH) / 2, rootW, rootH);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFDFDFF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SLColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (!_didAutoFit && constraints.maxWidth > 0 && constraints.maxHeight > 0) {
            _didAutoFit = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _fitToViewport(constraints.maxWidth, constraints.maxHeight, totalWidth, totalHeight);
              }
            });
          }

          return Stack(
            children: [
              InteractiveViewer(
                transformationController: _txCtrl,
                constrained: false,
                minScale: 0.35,
                maxScale: 2.2,
                boundaryMargin: const EdgeInsets.all(140),
                child: SizedBox(
                  width: totalWidth,
                  height: totalHeight,
                  child: Stack(
                    children: [
                      // Dotted subtle grid + Curved Bezier Connectors
                      CustomPaint(
                        size: Size(totalWidth, totalHeight),
                        painter: _MindMapGraphPainter(
                          rootRect: rootRect,
                          branches: branchLayouts,
                        ),
                      ),
                      // Root Node
                      Positioned.fromRect(
                        rect: rootRect,
                        child: GestureDetector(
                          onTap: () => widget.onSelectNode({'title': widget.rootTitle, 'detail': widget.rootSummary}),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [SLColors.navy, SLColors.primary],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: SLColors.primary.withValues(alpha: 0.28),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'TOPIK UTAMA',
                                  style: TextStyle(color: SLColors.lime, fontSize: 9, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.rootTitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Branch & Leaf Nodes
                      for (final bl in branchLayouts) ...[
                        Positioned.fromRect(
                          rect: bl.rect,
                          child: GestureDetector(
                            onTap: () => widget.onSelectNode({
                              'title': bl.branch['title']?.toString() ?? 'Cabang',
                              'detail': 'Memiliki ${bl.leaves.length} sub-konsep terhubung.',
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: bl.color.withValues(alpha: 0.13),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: bl.color, width: 1.8),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(color: bl.color, shape: BoxShape.circle),
                                  ),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Text(
                                      bl.branch['title']?.toString() ?? 'Cabang',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: SLColors.navy,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        for (final lf in bl.leaves)
                          Positioned.fromRect(
                            rect: lf.rect,
                            child: GestureDetector(
                              onTap: () => widget.onSelectNode(lf.leaf),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: bl.color.withValues(alpha: 0.45), width: 1.3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lf.leaf['title']?.toString() ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: SLColors.navy,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if ((lf.leaf['detail']?.toString() ?? '').isNotEmpty)
                              Text(
                                lf.leaf['detail'].toString(),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: SLColors.textMuted,
                                  fontSize: 10,
                                  height: 1.2,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
              // Floating Zoom Controls (+ / - / Fit)
              Positioned(
                right: 10,
                bottom: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: SLColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: SLColors.navy.withValues(alpha: 0.08),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                        padding: EdgeInsets.zero,
                        onPressed: () => _zoomBy(0.82),
                        icon: const Icon(Icons.remove_rounded, size: 17, color: SLColors.navy),
                      ),
                      IconButton(
                        constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                        padding: EdgeInsets.zero,
                        onPressed: () => _fitToViewport(
                          constraints.maxWidth,
                          constraints.maxHeight,
                          totalWidth,
                          totalHeight,
                        ),
                        icon: const Icon(Icons.fit_screen_rounded, size: 16, color: SLColors.primary),
                      ),
                      IconButton(
                        constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                        padding: EdgeInsets.zero,
                        onPressed: () => _zoomBy(1.22),
                        icon: const Icon(Icons.add_rounded, size: 17, color: SLColors.navy),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MindMapGraphPainter extends CustomPainter {
  final Rect rootRect;
  final List<({
    int index,
    Color color,
    Map<String, dynamic> branch,
    Rect rect,
    List<({Map<String, dynamic> leaf, Rect rect})> leaves,
  })> branches;

  _MindMapGraphPainter({required this.rootRect, required this.branches});

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle dot grid background
    final dotPaint = Paint()..color = const Color(0xFFE2E8F0);
    for (double x = 16; x < size.width; x += 26) {
      for (double y = 16; y < size.height; y += 26) {
        canvas.drawCircle(Offset(x, y), 1.1, dotPaint);
      }
    }

    final rootOut = Offset(rootRect.right, rootRect.center.dy);
    for (final b in branches) {
      final linePaint = Paint()
        ..color = b.color.withValues(alpha: 0.72)
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      final bIn = Offset(b.rect.left, b.rect.center.dy);
      final dx = (bIn.dx - rootOut.dx) * 0.5;
      final rootToBranch = Path()
        ..moveTo(rootOut.dx, rootOut.dy)
        ..cubicTo(rootOut.dx + dx, rootOut.dy, bIn.dx - dx, bIn.dy, bIn.dx, bIn.dy);
      canvas.drawPath(rootToBranch, linePaint);

      final bOut = Offset(b.rect.right, b.rect.center.dy);
      final leafPaint = Paint()
        ..color = b.color.withValues(alpha: 0.55)
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      for (final lf in b.leaves) {
        final lIn = Offset(lf.rect.left, lf.rect.center.dy);
        final ldx = (lIn.dx - bOut.dx) * 0.5;
        final branchToLeaf = Path()
          ..moveTo(bOut.dx, bOut.dy)
          ..cubicTo(bOut.dx + ldx, bOut.dy, lIn.dx - ldx, lIn.dy, lIn.dx, lIn.dy);
        canvas.drawPath(branchToLeaf, leafPaint);
        canvas.drawCircle(lIn, 3.2, Paint()..color = b.color);
      }

      canvas.drawCircle(bIn, 3.8, Paint()..color = b.color);
    }
    canvas.drawCircle(rootOut, 4.2, Paint()..color = SLColors.primary);
  }

  @override
  bool shouldRepaint(covariant _MindMapGraphPainter oldDelegate) => true;
}
