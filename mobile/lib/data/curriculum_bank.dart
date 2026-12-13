import '../services/api_service.dart';

class SkillQuestion {
  final String prompt;
  final String hint;
  final List<String> options;
  final int correctIndex;

  const SkillQuestion({
    required this.prompt,
    required this.hint,
    required this.options,
    required this.correctIndex,
  });
}

class CurriculumBank {
  static List<String> majorsForLevel(String level) {
    switch (level) {
      case 'SMA':
        return ['IPA (Sains)', 'IPS (Sosial)', 'Bahasa & Sastra'];
      case 'Kuliah':
        return ['Informatika & AI', 'Ekonomi & Bisnis', 'Hukum & Sosial', 'Kedokteran / Biologi'];
      default:
        return ['Umum'];
    }
  }

  static List<String> gradeClassesForLevel(String level) {
    switch (level) {
      case 'SD':
        return ['Kelas 1', 'Kelas 2', 'Kelas 3', 'Kelas 4', 'Kelas 5', 'Kelas 6'];
      case 'SMP':
        return ['Kelas 7', 'Kelas 8', 'Kelas 9'];
      case 'SMA':
        return ['Kelas 10', 'Kelas 11', 'Kelas 12'];
      case 'Kuliah':
        return ['Semester 1–2', 'Semester 3–4', 'Semester 5–6', 'Semester 7–8+'];
      default:
        return ['Kelas 7'];
    }
  }

  static const List<String> learningFocuses = [
    'Test Skill & Bahasa Inggris',
    'Persiapan UTS & UAS',
    'Persiapan UTBK & Olimpiade',
    'Mind Map & Ringkasan PDF',
    'Belajar Bersama Komunitas',
  ];

  static const List<({String prov, String city, String bem})> indonesiaRegions = [
    (prov: 'Jawa Barat', city: 'Kota Bandung', bem: 'BEM KM ITB / Unpad (Bandung)'),
    (prov: 'DKI Jakarta', city: 'Jakarta / Depok', bem: 'BEM UI / UNJ (Jabodetabek)'),
    (prov: 'Jawa Timur', city: 'Kota Surabaya', bem: 'BEM ITS / Unair (Surabaya)'),
    (prov: 'Jawa Timur', city: 'Kota Malang', bem: 'BEM EM UB / UM (Malang)'),
    (prov: 'DI Yogyakarta', city: 'DI Yogyakarta', bem: 'BEM KM UGM / UNY (Yogyakarta)'),
    (prov: 'Jawa Tengah', city: 'Kota Semarang', bem: 'BEM Undip / Unnes (Semarang)'),
    (prov: 'Jawa Tengah', city: 'Kota Surakarta', bem: 'BEM UNS (Solo)'),
    (prov: 'Sumatera Utara', city: 'Kota Medan', bem: 'BEM USU / Unimed (Medan)'),
    (prov: 'Sumatera Barat', city: 'Kota Padang', bem: 'BEM KM Unand / UNP (Padang)'),
    (prov: 'Sumatera Selatan', city: 'Kota Palembang', bem: 'BEM KM Unsri (Palembang)'),
    (prov: 'Aceh', city: 'Banda Aceh', bem: 'BEM USK (Banda Aceh)'),
    (prov: 'Bali', city: 'Kota Denpasar', bem: 'BEM PM Unud (Bali)'),
    (prov: 'Kalimantan Barat', city: 'Kota Pontianak', bem: 'BEM Untan (Pontianak)'),
    (prov: 'Kalimantan Selatan', city: 'Kota Banjarmasin', bem: 'BEM ULM (Banjarmasin)'),
    (prov: 'Sulawesi Selatan', city: 'Kota Makassar', bem: 'BEM Unhas / UNM (Makassar)'),
    (prov: 'Papua', city: 'Kota Jayapura', bem: 'BEM Uncen (Jayapura)'),
  ];

  static const List<({String city, String bem})> campusPartners = [
    (city: 'Kota Bandung', bem: 'BEM KM ITB / Unpad (Bandung)'),
    (city: 'Jakarta / Depok', bem: 'BEM UI / UNJ (Jabodetabek)'),
    (city: 'Kota Surabaya', bem: 'BEM ITS / Unair (Surabaya)'),
    (city: 'Kota Malang', bem: 'BEM EM UB / UM (Malang)'),
    (city: 'DI Yogyakarta', bem: 'BEM KM UGM / UNY (Yogyakarta)'),
    (city: 'Kota Semarang', bem: 'BEM Undip / Unnes (Semarang)'),
    (city: 'Kota Surakarta', bem: 'BEM UNS (Solo)'),
    (city: 'Kota Medan', bem: 'BEM USU / Unimed (Medan)'),
    (city: 'Kota Padang', bem: 'BEM KM Unand / UNP (Padang)'),
    (city: 'Kota Palembang', bem: 'BEM KM Unsri (Palembang)'),
    (city: 'Banda Aceh', bem: 'BEM USK (Banda Aceh)'),
    (city: 'Kota Denpasar', bem: 'BEM PM Unud (Bali)'),
    (city: 'Kota Makassar', bem: 'BEM Unhas / UNM (Makassar)'),
    (city: 'Kota Jayapura', bem: 'BEM Uncen (Jayapura)'),
  ];

  static List<({String title, String tag, String level, String desc})> comingSoonCourses(
    String level,
    String major,
  ) {
    final dynamicMats = OpenSipilApi.appMaterials
        .where((m) => (m['educationLevel']?.toString() ?? level) == level)
        .map((m) => (
              title: m['title']?.toString() ?? '',
              tag: m['tag']?.toString() ?? 'Materi',
              level: m['educationLevel']?.toString() ?? level,
              desc: m['description']?.toString() ?? '',
            ))
        .where((m) => m.title.isNotEmpty)
        .toList();
    if (dynamicMats.isNotEmpty) return dynamicMats;
    if (level == 'Kuliah') {
      return [
        (
          title: 'Video Course: $major Mastery',
          tag: 'Video & Modul',
          level: 'Kuliah',
          desc: 'Kelas terstruktur persiapan riset, magang, & karier.'
        ),
        (
          title: 'English Academic & IELTS Prep',
          tag: 'Bahasa Inggris',
          level: 'Kuliah',
          desc: 'Latihan speaking & writing esai beasiswa LPDP/IISMA.'
        ),
      ];
    }
    if (level == 'SMA') {
      return [
        (
          title: 'Course Intensif UTBK-SNBT ($major)',
          tag: 'Video Belajar',
          level: 'SMA',
          desc: 'Pembahasan konsep mendalam persiapan masuk PTN.'
        ),
        (
          title: 'English Speaking & TOEFL Junior',
          tag: 'Bahasa Inggris',
          level: 'SMA',
          desc: 'Kelas percakapan & grammar untuk lomba debat.'
        ),
      ];
    }
    if (level == 'SD') {
      return [
        (
          title: 'Kelas Cerita & Kosakata Inggris Anak',
          tag: 'Animasi Interaktif',
          level: 'SD',
          desc: 'Belajar English dasar lewat cerita bergambar & audio.'
        ),
        (
          title: 'Matematika Gasing & Logika Dasar',
          tag: 'Berhitung Seru',
          level: 'SD',
          desc: 'Belajar perkalian dan pecahan tanpa hafalan kaku.'
        ),
      ];
    }
    return [
      (
        title: 'Course Bahasa Inggris SMP (Speaking)',
        tag: 'Video Belajar',
        level: 'SMP',
        desc: 'Percakapan sehari-hari & storytelling percaya diri.'
      ),
      (
        title: 'Kelas Persiapan Olimpiade Sains (OSN)',
        tag: 'Sains & Logika',
        level: 'SMP',
        desc: 'Pembahasan soal HOTS Matematika & IPA tingkat kota/nasional.'
      ),
    ];
  }

  static List<SkillQuestion> getQuestions({
    required String level,
    required String major,
    required String mode, // 'skill_english' | 'skill_major' | 'exam_uts' | 'exam_uas' | 'exam_final'
  }) {
    final remote = OpenSipilApi.appQuestions
        .where((q) =>
            (q['educationLevel']?.toString() ?? level) == level &&
            (q['mode']?.toString() ?? mode) == mode)
        .map((q) {
          final opts = (q['options'] is List)
              ? (q['options'] as List).map((e) => e.toString()).toList()
              : <String>[];
          return SkillQuestion(
            prompt: q['prompt']?.toString() ?? '',
            hint: q['hint']?.toString() ?? '',
            options: opts,
            correctIndex: int.tryParse('${q['correctIndex'] ?? 0}') ?? 0,
          );
        })
        .where((q) => q.prompt.isNotEmpty && q.options.length >= 2)
        .toList();
    final builtin = _getBuiltinQuestions(level: level, major: major, mode: mode);
    if (remote.isNotEmpty) return [...remote, ...builtin];
    return builtin;
  }

  static List<SkillQuestion> _getBuiltinQuestions({
    required String level,
    required String major,
    required String mode,
  }) {
    if (mode == 'skill_english') {
      if (level == 'SD') {
        return const [
          SkillQuestion(
            prompt: 'What is the English word for "Perpustakaan"?',
            hint: 'Tempat membaca dan meminjam buku di sekolah.',
            options: ['Library', 'Kitchen', 'Hospital', 'Garden'],
            correctIndex: 0,
          ),
          SkillQuestion(
            prompt: '"I ___ to school every morning."',
            hint: 'Kata kerja untuk subjek "I" di Present Simple.',
            options: ['goes', 'go', 'going', 'went'],
            correctIndex: 1,
          ),
          SkillQuestion(
            prompt: 'Which animal says "Meow" and likes fish?',
            hint: 'Hewan peliharaan berbulu.',
            options: ['Dog', 'Bird', 'Cat', 'Rabbit'],
            correctIndex: 2,
          ),
        ];
      }
      if (level == 'Kuliah' || level == 'SMA') {
        return const [
          SkillQuestion(
            prompt: 'Choose the best synonym for "Ubiquitous" in academic writing:',
            hint: 'Sering dipakai dalam esai teknologi & sosial.',
            options: ['Rare', 'Omnipresent / Found everywhere', 'Temporary', 'Ambiguous'],
            correctIndex: 1,
          ),
          SkillQuestion(
            prompt: '"Had I known about the scholarship deadline, I ___ earlier."',
            hint: 'Third Conditional (pengandaian masa lampau).',
            options: ['will apply', 'would apply', 'would have applied', 'applied'],
            correctIndex: 2,
          ),
          SkillQuestion(
            prompt: 'What does "Mitigate" mean in "mitigate the risk"?',
            hint: 'Sering muncul di soal TOEFL / UTBK Literasi Inggris.',
            options: ['Memperparah', 'Mengurangi / Meredakan dampak', 'Mengabaikan', 'Menunda'],
            correctIndex: 1,
          ),
        ];
      }
      return const [
        SkillQuestion(
          prompt: 'What is the Indonesian meaning of "Resilient"?',
          hint: 'Contoh: "She is a resilient student."',
          options: ['Tangguh / Cepat pulih', 'Pemalu', 'Tergesa-gesa', 'Ceroboh'],
          correctIndex: 0,
        ),
        SkillQuestion(
          prompt: '"Neither Rani nor her friends ___ coming today."',
          hint: 'Kata kerja mengikuti subjek terdekat ("her friends" = jamak).',
          options: ['is', 'are', 'was', 'be'],
          correctIndex: 1,
        ),
        SkillQuestion(
          prompt: 'How do you politely ask for help in English?',
          hint: 'Kalimat sopan saat bertanya kepada guru/teman.',
          options: [
            'Give me help now!',
            'Could you please help me with this?',
            'You must helping me.',
            'Help me or else.',
          ],
          correctIndex: 1,
        ),
      ];
    }

    // Exam Prep or Major-specific Skill Test
    if (level == 'Kuliah') {
      if (major.contains('Informatika')) {
        return const [
          SkillQuestion(
            prompt: 'Berapa kompleksitas waktu Binary Search pada array terurut berukuran n?',
            hint: 'Setiap langkah membagi ruang pencarian menjadi dua.',
            options: ['O(n)', 'O(log n)', 'O(n log n)', 'O(n²)'],
            correctIndex: 1,
          ),
          SkillQuestion(
            prompt: 'Struktur data mana yang bekerja dengan prinsip FIFO (First In, First Out)?',
            hint: 'Analogi antrean loket.',
            options: ['Stack', 'Queue', 'Binary Tree', 'Hash Set'],
            correctIndex: 1,
          ),
          SkillQuestion(
            prompt: 'Dalam keamanan web, serangan menyuntikkan query berbahaya lewat input form disebut?',
            hint: 'Dapat dicegah dengan Prepared Statement.',
            options: ['SQL Injection', 'DDoS', 'Phishing', 'ARP Spoofing'],
            correctIndex: 0,
          ),
        ];
      }
      if (major.contains('Hukum')) {
        return const [
          SkillQuestion(
            prompt: 'Asas hukum yang menyatakan peraturan khusus mengesampingkan peraturan umum adalah?',
            hint: 'Asas lex specialis...',
            options: [
              'Lex posterior derogat legi priori',
              'Lex specialis derogat legi generali',
              'Presumption of innocence',
              'Ne bis in idem',
            ],
            correctIndex: 1,
          ),
          SkillQuestion(
            prompt: 'Undang-Undang yang secara khusus mengatur Perlindungan Anak di Indonesia adalah?',
            hint: 'Nomor 35 Tahun 2014 (perubahan atas UU 23/2002).',
            options: ['UU No. 35 Tahun 2014', 'UU No. 11 Tahun 2020', 'UU No. 1 Tahun 1974', 'UU No. 28 Tahun 2014'],
            correctIndex: 0,
          ),
        ];
      }
      return const [
        SkillQuestion(
          prompt: 'Dalam riset kuantitatif, variabel yang memengaruhi variabel terikat disebut?',
          hint: 'Variabel bebas / X.',
          options: ['Variabel Dependen', 'Variabel Independen', 'Variabel Kontrol', 'Hipotesis Nol'],
          correctIndex: 1,
        ),
        SkillQuestion(
          prompt: 'Jika inflasi meningkat tajam, kebijakan moneter bank sentral untuk meredamnya adalah?',
          hint: 'Menarik uang beredar.',
          options: [
            'Menurunkan suku bunga acuan',
            'Menaikkan suku bunga acuan',
            'Mencetak uang baru',
            'Menghapus pajak ekspor',
          ],
          correctIndex: 1,
        ),
      ];
    }

    if (level == 'SMA') {
      if (major.contains('IPS')) {
        return const [
          SkillQuestion(
            prompt: '[Persiapan Ujian IPS] Hukum permintaan menyatakan bahwa jika harga barang naik (ceteris paribus), maka...',
            hint: 'Hubungan harga dan jumlah barang yang diminta berbanding terbalik.',
            options: [
              'Jumlah yang diminta bertambah',
              'Jumlah yang diminta berkurang',
              'Penawaran ikut turun',
              'Harga keseimbangan tetap',
            ],
            correctIndex: 1,
          ),
          SkillQuestion(
            prompt: 'Organisasi pergerakan nasional pertama yang bersifat modern di Indonesia (1908) adalah?',
            hint: 'Didirikan oleh Dr. Sutomo & pelajar STOVIA.',
            options: ['Sarekat Islam', 'Budi Utomo', 'Indische Partij', 'Perhimpunan Indonesia'],
            correctIndex: 1,
          ),
        ];
      }
      return const [
        SkillQuestion(
          prompt: '[Persiapan Ujian IPA] Turunan pertama dari f(x) = 3x² - 4x + 7 adalah?',
          hint: 'Gunakan aturan pangkat: d/dx (xⁿ) = n·xⁿ⁻¹.',
          options: ['6x - 4', '3x - 4', '6x + 7', 'x² - 4'],
          correctIndex: 0,
        ),
        SkillQuestion(
          prompt: 'Hukum II Newton menyatakan percepatan benda berbanding lurus dengan?',
          hint: 'Rumus: F = m · a.',
          options: ['Massa benda', 'Resultan gaya (F)', 'Kecepatan awal', 'Waktu tempuh'],
          correctIndex: 1,
        ),
        SkillQuestion(
          prompt: 'Organel sel yang berfungsi sebagai tempat respirasi seluler (penghasil ATP) adalah?',
          hint: 'Julukannya "Powerhouse of the cell".',
          options: ['Ribosom', 'Lisosom', 'Mitokondria', 'Badan Golgi'],
          correctIndex: 2,
        ),
      ];
    }

    if (level == 'SD') {
      return const [
        SkillQuestion(
          prompt: '[Latihan Ujian SD] Hasil dari 24 × 5 + 30 adalah?',
          hint: 'Kerjakan perkalian lebih dulu sebelum penjumlahan.',
          options: ['120', '140', '150', '180'],
          correctIndex: 2,
        ),
        SkillQuestion(
          prompt: 'Tumbuhan membuat makanannya sendiri melalui proses fotosintesis dengan bantuan?',
          hint: 'Energi dari langit pada siang hari.',
          options: ['Cahaya matahari & klorofil', 'Angin kencang', 'Batu kerikil', 'Suara petir'],
          correctIndex: 0,
        ),
      ];
    }

    // Default SMP (UTS / UAS / Ujian Akhir)
    return const [
      SkillQuestion(
        prompt: '[Persiapan Ujian SMP] Jika 3x + 7 = 22, berapakah nilai dari 2x + 1?',
        hint: 'Cari nilai x dulu (x = 5), lalu masukkan ke 2x + 1.',
        options: ['9', '10', '11', '12'],
        correctIndex: 2,
      ),
      SkillQuestion(
        prompt: 'Perubahan wujud zat dari padat langsung menjadi gas (seperti kapur barus) disebut?',
        hint: 'Bukan menguap atau mencair.',
        options: ['Membeku', 'Menyublim', 'Mengembun', 'Mengkristal'],
        correctIndex: 1,
      ),
      SkillQuestion(
        prompt: 'Pola bilangan: 2, 6, 12, 20, 30, ... Bilangan selanjutnya adalah?',
        hint: 'Selisihnya bertambah +4, +6, +8, +10, +12.',
        options: ['38', '40', '42', '44'],
        correctIndex: 2,
      ),
      SkillQuestion(
        prompt: '[UAS] Sebuah prisma segitiga memiliki alas 6 cm, tinggi segitiga 4 cm, dan tinggi prisma 10 cm. Volume prisma tersebut adalah?',
        hint: 'Volume = Luas Alas × Tinggi = (½ × 6 × 4) × 10.',
        options: ['100 cm³', '120 cm³', '140 cm³', '240 cm³'],
        correctIndex: 1,
      ),
      SkillQuestion(
        prompt: '[UAS] Kalimat manakah yang menggunakan ejaan baku PUEBI/EYD dengan tepat?',
        hint: 'Perhatikan penulisan kata depan "di" vs imbuhan.',
        options: [
          'Buku itu di simpan di dalam tas.',
          'Buku itu disimpan didalam tas.',
          'Buku itu disimpan di dalam tas.',
          'Buku itu di simpan didalam tas.',
        ],
        correctIndex: 2,
      ),
    ];
  }

  /// Word-Match Mini Game pairs tailored by level
  static List<({String en, String id})> getMiniGamePairs(String level) {
    if (level == 'Kuliah' || level == 'SMA') {
      return const [
        (en: 'Resilient', id: 'Tangguh'),
        (en: 'Integrity', id: 'Integritas'),
        (en: 'Advocate', id: 'Membela'),
        (en: 'Hypothesis', id: 'Dugaan Awal'),
        (en: 'Sustainable', id: 'Berkelanjutan'),
      ];
    }
    return const [
      (en: 'Brave', id: 'Berani'),
      (en: 'Library', id: 'Perpustakaan'),
      (en: 'Kindness', id: 'Kebaikan'),
      (en: 'Curious', id: 'Ingin Tahu'),
      (en: 'Achieve', id: 'Meraih'),
    ];
  }
}
