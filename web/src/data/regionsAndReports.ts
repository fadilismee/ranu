export type RegionId = 'all' | 'jkt-sel' | 'bdg' | 'sby' | 'mdn' | 'mks' | 'smg';

export interface RegionInfo {
  id: RegionId;
  bpsCode: string;
  name: string;
  province: string;
  civicScore: number;
  responseRate: number;
  avgResponseDays: number;
  activeReports: number;
  resolvedReports: number;
  totalApbdTrillion: number;
  publicSpendingRatio: number; // % belanja publik langsung vs birokrasi
  mapCoords: { x: number; y: number }; // % coords on Indonesia SVG map
  aiWeeklySummary: string;
  topIssues: string[];
  kecamatanList: string[];
  childStats: {
    bullyingMonthly: number;
    bullyingHandled: number;
    youthOrderMonthly: number;
    safeHotspots: string[];
  };
}

export type ReportCategory =
  | 'Infrastruktur'
  | 'Pungli & Layanan'
  | 'Proyek & APBD'
  | 'Lingkungan'
  | 'Pendidikan & Kesehatan';

export type ReportStatus =
  | 'Tervalidasi AI'
  | 'Terverifikasi Warga'
  | 'Ada Hak Jawab'
  | 'Selesai Terverifikasi';

export interface ReportComment {
  id: string;
  author: string;
  type: 'Tambahan Bukti' | 'Konteks APBD' | 'Kritik Sipil';
  text: string;
  timeAgo: string;
  aiVerified: boolean;
}

export interface CivicReport {
  id: string;
  regionId: Exclude<RegionId, 'all'>;
  regionName: string;
  kecamatan: string;
  kelurahan: string;
  category: ReportCategory;
  status: ReportStatus;
  title: string;
  chronology: string;
  targetInstitution: string;
  authorDisplay: string;
  isAnonymous: boolean;
  timeAgo: string;
  confirmCount: number;
  userConfirmed?: boolean;
  aiPassCount: number;
  aiScore: number;
  exifStripped: boolean;
  locationLabel: string;
  linkedApbd?: {
    programName: string;
    budgetFormatted: string;
    realizationPercent: number;
  };
  officialResponse?: {
    agencyName: string;
    verifiedDomain: string;
    respondedAt: string;
    statement: string;
  };
  evidenceVisual: {
    gradient: string;
    caption: string;
    tag: string;
  };
  comments: ReportComment[];
}

export interface ApbdSectorItem {
  id: string;
  regionId: Exclude<RegionId, 'all'>;
  sector: 'Infrastruktur Publik' | 'Pendidikan' | 'Kesehatan' | 'Belanja Pegawai & Birokrasi' | 'Lingkungan & Sosial';
  programName: string;
  budgetBillion: number;
  realizedBillion: number;
  linkedReportCount: number;
  anomalyNote?: string;
}

export interface AiTransparencyLog {
  id: string;
  timestamp: string;
  regionName: string;
  action: 'LOLOS_VALIDASI_ULANG' | 'DITAHAN_DOXING' | 'DIBLOKIR_BUZZER' | 'DIALIHKAN_PRIVAT_ANAK';
  summary: string;
  detailReason: string;
  iteration: number;
}

export const REGIONS: RegionInfo[] = [
  {
    id: 'all',
    bpsCode: '00.00',
    name: 'Seluruh Indonesia (38 Provinsi)',
    province: 'Nasional',
    civicScore: 71,
    responseRate: 64,
    avgResponseDays: 4.2,
    activeReports: 14820,
    resolvedReports: 9410,
    totalApbdTrillion: 1284.5,
    publicSpendingRatio: 58,
    mapCoords: { x: 50, y: 55 },
    aiWeeklySummary:
      'Analisis AI Nasional (7 hari terakhir): Keluhan tertinggi terpusat pada kerusakan jalan kabupaten pasca-hujan (38%), keterlambatan layanan administrasi & dugaan pungli loket (24%), serta ketidaksesuaian fisik drainase dengan pagu APBD daerah (19%).',
    topIssues: ['Jalan & Drainase Rusak', 'Transparansi Proyek APBD', 'Pungli Layanan Loket'],
    kecamatanList: ['Semua Kecamatan'],
    childStats: {
      bullyingMonthly: 312,
      bullyingHandled: 268,
      youthOrderMonthly: 149,
      safeHotspots: ['Taman Kota Terbuka', 'Area Sekitar Halte Pelajar', 'Lingkungan SMP/SMA Negeri'],
    },
  },
  {
    id: 'bdg',
    bpsCode: '32.73',
    name: 'Kota Bandung',
    province: 'Jawa Barat',
    civicScore: 76,
    responseRate: 72,
    avgResponseDays: 3.1,
    activeReports: 1240,
    resolvedReports: 892,
    totalApbdTrillion: 7.82,
    publicSpendingRatio: 62,
    mapCoords: { x: 31, y: 80 },
    aiWeeklySummary:
      'AI Regional Bandung: 61% laporan warga minggu ini menyoroti jalan berlubang & lampu PJU mati di Kec. Coblong dan Gedebage, serta penumpukan sampah TPS yang meluber ke bahu jalan.',
    topIssues: ['PJU Mati & Jalan Berlubang', 'Banjir Cileuncang Gedebage', 'Penumpukan TPS'],
    kecamatanList: ['Coblong', 'Gedebage', 'Cicendo', 'Buahbatu', 'Sukasari'],
    childStats: {
      bullyingMonthly: 28,
      bullyingHandled: 24,
      youthOrderMonthly: 17,
      safeHotspots: ['Area Taman Terbuka Pusat Kota', 'Koridor Halte Pulang Sekolah', 'Zona Sekolah Menengah'],
    },
  },
  {
    id: 'jkt-sel',
    bpsCode: '31.74',
    name: 'Jakarta Selatan',
    province: 'DKI Jakarta',
    civicScore: 81,
    responseRate: 79,
    avgResponseDays: 2.4,
    activeReports: 1590,
    resolvedReports: 1255,
    totalApbdTrillion: 19.4,
    publicSpendingRatio: 67,
    mapCoords: { x: 23, y: 66 },
    aiWeeklySummary:
      'AI Regional Jaksel: Sorotan warga terfokus pada galian utilitas kabel yang tidak dirapikan kembali sesuai standar kontrak, parkir liar yang memakan trotoar ramah pejalan kaki, dan antrean rujukan faskes.',
    topIssues: ['Bekas Galian Utilitas Rusak', 'Okupasi Trotoar & Parkir Liar', 'Drainase Kemang-Tebet'],
    kecamatanList: ['Tebet', 'Kebayoran Baru', 'Cilandak', 'Pasar Minggu', 'Setiabudi'],
    childStats: {
      bullyingMonthly: 34,
      bullyingHandled: 31,
      youthOrderMonthly: 21,
      safeHotspots: ['Taman Lingkungan Sore Hari', 'Area Transit Transportasi Pelajar'],
    },
  },
  {
    id: 'sby',
    bpsCode: '35.78',
    name: 'Kota Surabaya',
    province: 'Jawa Timur',
    civicScore: 84,
    responseRate: 83,
    avgResponseDays: 2.1,
    activeReports: 980,
    resolvedReports: 814,
    totalApbdTrillion: 11.2,
    publicSpendingRatio: 69,
    mapCoords: { x: 51, y: 79 },
    aiWeeklySummary:
      'AI Regional Surabaya: Respons dinas tergolong cepat, namun warga melaporkan sejumlah proyek box culvert yang menghambat akses UMKM terlalu lama serta keluhan pungutan parkir non-karcis.',
    topIssues: ['Pengerjaan Box Culvert Lama', 'Parkir Tanpa Karcis Resmi', 'Penerangan Gang Permukiman'],
    kecamatanList: ['Gubeng', 'Wonokromo', 'Rungkut', 'Tambaksari', 'Sukolilo'],
    childStats: {
      bullyingMonthly: 22,
      bullyingHandled: 20,
      youthOrderMonthly: 14,
      safeHotspots: ['Taman Kota Malam Hari', 'Kawasan Warung/Tongkrongan Jam Sekolah'],
    },
  },
  {
    id: 'mdn',
    bpsCode: '12.71',
    name: 'Kota Medan',
    province: 'Sumatera Utara',
    civicScore: 63,
    responseRate: 54,
    avgResponseDays: 5.8,
    activeReports: 1430,
    resolvedReports: 772,
    totalApbdTrillion: 8.15,
    publicSpendingRatio: 54,
    mapCoords: { x: 14, y: 32 },
    aiWeeklySummary:
      'AI Regional Medan: Lonjakan laporan warga terkait aspal jalan mengelupas padahal baru selesai pengaspalan < 6 bulan, banjir drainase tersumbat, serta keluhan biaya tambahan tidak resmi saat urus dokumen.',
    topIssues: ['Kualitas Aspal Proyek Baru', 'Banjir Drainase Tersumbat', 'Pungli Pengurusan Berkas'],
    kecamatanList: ['Medan Baru', 'Medan Johor', 'Medan Sunggal', 'Medan Timur'],
    childStats: {
      bullyingMonthly: 31,
      bullyingHandled: 22,
      youthOrderMonthly: 19,
      safeHotspots: ['Area Lapangan Terbuka', 'Sekitar Sekolah Menengah Pertama'],
    },
  },
  {
    id: 'mks',
    bpsCode: '73.71',
    name: 'Kota Makassar',
    province: 'Sulawesi Selatan',
    civicScore: 70,
    responseRate: 65,
    avgResponseDays: 4.0,
    activeReports: 890,
    resolvedReports: 578,
    totalApbdTrillion: 5.64,
    publicSpendingRatio: 59,
    mapCoords: { x: 66, y: 58 },
    aiWeeklySummary:
      'AI Regional Makassar: Warga banyak mengadukan krisis air bersih musiman di beberapa kelurahan utara, kemacetan akibat bahu jalan dipakai bongkar muat liar, dan transparansi dana perawatan taman.',
    topIssues: ['Distribusi Air Bersih', 'Genangan Jalan Protokol', 'Pemeliharaan Fasilitas Publik'],
    kecamatanList: ['Panakkukang', 'Rappocini', 'Tamalanrea', 'Biringkanaya'],
    childStats: {
      bullyingMonthly: 19,
      bullyingHandled: 16,
      youthOrderMonthly: 11,
      safeHotspots: ['Anjungan & Taman Publik', 'Lingkungan Sekolah'],
    },
  },
  {
    id: 'smg',
    bpsCode: '33.74',
    name: 'Kota Semarang',
    province: 'Jawa Tengah',
    civicScore: 77,
    responseRate: 73,
    avgResponseDays: 3.3,
    activeReports: 860,
    resolvedReports: 628,
    totalApbdTrillion: 6.1,
    publicSpendingRatio: 63,
    mapCoords: { x: 41, y: 67 },
    aiWeeklySummary:
      'AI Regional Semarang: Fokus utama aduan sipil meliputi pompa banjir rob pesisir utara, kerusakan jalan jalur truk berat, serta pengawasan pungutan komite sekolah.',
    topIssues: ['Pompa Rob & Tanggap Banjir', 'Jalan Rusak Jalur Logistik', 'Pungutan Komite Sekolah'],
    kecamatanList: ['Tembalang', 'Banyumanik', 'Semarang Utara', 'Pedurungan'],
    childStats: {
      bullyingMonthly: 21,
      bullyingHandled: 19,
      youthOrderMonthly: 12,
      safeHotspots: ['Taman Kecamatan', 'Area Sekitar Kampus & SMP/SMA'],
    },
  },
];

export const INITIAL_REPORTS: CivicReport[] = [
  {
    id: 'OS-2026-8841',
    regionId: 'bdg',
    regionName: 'Kota Bandung',
    kecamatan: 'Gedebage',
    kelurahan: 'Rancabolang',
    category: 'Proyek & APBD',
    status: 'Terverifikasi Warga',
    title: 'Drainase Baru Selesai 3 Bulan Sudah Ambrol & Banjir Saat Hujan Deras',
    chronology:
      'Sebagai warga pembayar pajak di Gedebage, kami mencatat proyek perbaikan saluran drainase di ruas jalan penghubung ini baru selesai akhir kuartal lalu. Namun dinding beton penahan sudah retak dan ambrol sepanjang ±18 meter sehingga air kembali meluap ke jalan raya. Mohon audit kualitas spesifikasi material terhadap pagu APBD-nya.',
    targetInstitution: 'Dinas Sumber Daya Air & Bina Marga Kota Bandung',
    authorDisplay: 'Warga Kec. Gedebage (Anonim)',
    isAnonymous: true,
    timeAgo: '2 jam lalu',
    confirmCount: 164,
    userConfirmed: false,
    aiPassCount: 4,
    aiScore: 97,
    exifStripped: true,
    locationLabel: 'Koridor Jalan Rancabolang, Kec. Gedebage',
    linkedApbd: {
      programName: 'Rehabilitasi Saluran Drainase Wilayah Timur',
      budgetFormatted: 'Rp 14,8 Miliar',
      realizationPercent: 92,
    },
    evidenceVisual: {
      gradient: 'from-blue-600/35 via-cyan-500/20 to-slate-900/80',
      caption: 'Foto Bukti Lapangan: Dinding drainase retak & papan proyek terverifikasi pHash asli',
      tag: 'EXIF GPS Dihapus • 3 Foto Lapangan',
    },
    comments: [
      {
        id: 'c1',
        author: 'Warga Rancabolang #12',
        type: 'Tambahan Bukti',
        text: 'Betul, tadi sore hujan 40 menit langsung menggenang setinggi betis karena pecahan betonnya menyumbat aliran.',
        timeAgo: '1 jam lalu',
        aiVerified: true,
      },
      {
        id: 'c2',
        author: 'Raka Pratama',
        type: 'Konteks APBD',
        text: 'Di dokumen ringkasan APBD pos pemeliharaan drainase timur serapannya sudah 92%, artinya masih dalam masa pemeliharaan kontraktor—wajib diperbaiki tanpa anggaran baru.',
        timeAgo: '42 menit lalu',
        aiVerified: true,
      },
    ],
  },
  {
    id: 'OS-2026-8836',
    regionId: 'jkt-sel',
    regionName: 'Jakarta Selatan',
    kecamatan: 'Tebet',
    kelurahan: 'Tebet Timur',
    category: 'Infrastruktur',
    status: 'Ada Hak Jawab',
    title: 'Bekas Galian Utilitas Kabel Dibiarkan Bergelombang & Membahayakan Pemotor',
    chronology:
      'Sudah lebih dari 3 minggu penutupan bekas galian utilitas di sepanjang ruas Tebet Timur hanya ditambal tanah dan aspal tipis seadanya. Permukaan jalan ambles sekitar 7-10 cm dan sudah menyebabkan 2 pengendara motor tergelincir saat malam hari.',
    targetInstitution: 'Dinas Bina Marga & Penyelenggara Jaringan Utilitas',
    authorDisplay: 'Dimas Wahyudi',
    isAnonymous: false,
    timeAgo: '5 jam lalu',
    confirmCount: 231,
    userConfirmed: true,
    aiPassCount: 5,
    aiScore: 99,
    exifStripped: true,
    locationLabel: 'Jl. Tebet Timur Dalam Raya, Jakarta Selatan',
    linkedApbd: {
      programName: 'Pengawasan & Pemeliharaan Jalan/Trotoar Kota Administrasi',
      budgetFormatted: 'Rp 42,5 Miliar',
      realizationPercent: 68,
    },
    officialResponse: {
      agencyName: 'Suku Dinas Bina Marga Jakarta Selatan',
      verifiedDomain: 'jakarta.go.id',
      respondedAt: '1 jam lalu',
      statement:
        'Terima kasih atas laporan warga. Kami telah melayangkan teguran resmi kepada vendor utilitas terkait untuk melakukan pengaspalan ulang (reinstatement) sesuai standar kemiringan jalan maksimal hari Jumat minggu ini. Status laporan akan tetap terbuka sampai warga mengonfirmasi hasil perbaikannya.',
    },
    evidenceVisual: {
      gradient: 'from-amber-500/30 via-orange-600/20 to-slate-900/80',
      caption: 'Foto Bukti Lapangan: Tambalan aspal ambles 9 cm di lajur kiri jalan',
      tag: 'EXIF GPS Dihapus • Terverifikasi Lokasi',
    },
    comments: [
      {
        id: 'c3',
        author: 'Nadia Putri',
        type: 'Kritik Sipil',
        text: 'Kita kawal hari Jumat ini. Jangan sampai cuma ditambal kerikil lagi yang seminggu kemudian mengelupas.',
        timeAgo: '35 menit lalu',
        aiVerified: true,
      },
    ],
  },
  {
    id: 'OS-2026-8820',
    regionId: 'mdn',
    regionName: 'Kota Medan',
    kecamatan: 'Medan Johor',
    kelurahan: 'Pangkalan Masyhur',
    category: 'Pungli & Layanan',
    status: 'Terverifikasi Warga',
    title: 'Dugaan Permintaan "Uang Percepatan" Pengurusan Surat Pengantar di Loket Layanan',
    chronology:
      'Saat mengurus berkas administrasi surat keterangan pada hari Selasa pagi, oknum petugas pelayanan menyampaikan berkas baru bisa selesai 2 minggu kecuali dibantu "biaya administrasi percepatan" Rp 150.000 tanpa tanda terima resmi. Padahal sesuai standar pelayanan publik pengurusannya gratis (Rp 0).',
    targetInstitution: 'Unit Pelayanan Administrasi Kewilayahan Kec. Medan Johor',
    authorDisplay: 'Warga Kec. Medan Johor (Anonim)',
    isAnonymous: true,
    timeAgo: '9 jam lalu',
    confirmCount: 198,
    userConfirmed: false,
    aiPassCount: 6,
    aiScore: 95,
    exifStripped: true,
    locationLabel: 'Area Pelayanan Publik Kec. Medan Johor',
    evidenceVisual: {
      gradient: 'from-rose-600/35 via-purple-600/20 to-slate-900/80',
      caption: 'Dokumen Bukti: Foto papan maklumat layanan gratis Rp 0 vs catatan tanggal antrean',
      tag: 'Identitas Pelapor Dienkripsi • Anti-Doxing Aktif',
    },
    comments: [
      {
        id: 'c4',
        author: 'Warga Medan Johor #44',
        type: 'Tambahan Bukti',
        text: 'Bulan lalu saya mengalami pola serupa, dibilang sistem sedang offline terus ditawari jalur titip berkas.',
        timeAgo: '4 jam lalu',
        aiVerified: true,
      },
    ],
  },
  {
    id: 'OS-2026-8809',
    regionId: 'sby',
    regionName: 'Kota Surabaya',
    kecamatan: 'Gubeng',
    kelurahan: 'Airlangga',
    category: 'Lingkungan',
    status: 'Selesai Terverifikasi',
    title: 'Lampu Penerangan Taman & Jalur Pejalan Kaki Padam Total Sepanjang 400 Meter',
    chronology:
      'Sebanyak 9 titik lampu penerangan jalan dan jalur pedestrian padam total selama 6 hari sehingga area sangat gelap dan rawan kejahatan maupun tindakan tidak tertib pada malam hari.',
    targetInstitution: 'Dinas Perhubungan / Unit PJU Kota Surabaya',
    authorDisplay: 'Hendrik Kusuma',
    isAnonymous: false,
    timeAgo: '2 hari lalu',
    confirmCount: 89,
    userConfirmed: false,
    aiPassCount: 3,
    aiScore: 98,
    exifStripped: true,
    locationLabel: 'Koridor Pedestrian Airlangga, Kec. Gubeng',
    linkedApbd: {
      programName: 'Pemeliharaan Penerangan Jalan Umum & Ruang Terbuka',
      budgetFormatted: 'Rp 29,1 Miliar',
      realizationPercent: 74,
    },
    officialResponse: {
      agencyName: 'Unit PJU Dinas Perhubungan Kota Surabaya',
      verifiedDomain: 'surabaya.go.id',
      respondedAt: '1 hari lalu',
      statement:
        'Tim teknis telah mengganti jaringan kabel panel yang putus akibat korosi dan seluruh 9 titik lampu telah menyala kembali. Terima kasih atas partisipasi warga.',
    },
    evidenceVisual: {
      gradient: 'from-emerald-500/35 via-teal-600/20 to-slate-900/80',
      caption: 'Bukti Before-After: 14 warga sekitar telah memvalidasi lampu kembali menyala normal',
      tag: 'Ditutup Berdasarkan Verifikasi Warga',
    },
    comments: [],
  },
];

export const APBD_ITEMS: ApbdSectorItem[] = [
  {
    id: 'apbd-1',
    regionId: 'bdg',
    sector: 'Infrastruktur Publik',
    programName: 'Rehabilitasi Jalan & Saluran Drainase Perkotaan',
    budgetBillion: 412,
    realizedBillion: 345,
    linkedReportCount: 87,
    anomalyNote: 'Sorotan Sipil: Serapan tinggi (83%), namun masih ada 87 titik keluhan drainase & jalan berlubang aktif.',
  },
  {
    id: 'apbd-2',
    regionId: 'bdg',
    sector: 'Pendidikan',
    programName: 'Pemerataan Sarana Sekolah & Pencegahan Kekerasan/Bullying',
    budgetBillion: 1680,
    realizedBillion: 1290,
    linkedReportCount: 19,
  },
  {
    id: 'apbd-3',
    regionId: 'bdg',
    sector: 'Belanja Pegawai & Birokrasi',
    programName: 'Gaji, Tunjangan, Perjalanan Dinas & Rapat Koordinasi',
    budgetBillion: 2890,
    realizedBillion: 2640,
    linkedReportCount: 34,
    anomalyNote: 'Catatan Pembayar Pajak: Porsi perjalanan dinas & rapat hotel dikritisi warga agar dialihkan ke perbaikan PJU.',
  },
  {
    id: 'apbd-4',
    regionId: 'bdg',
    sector: 'Kesehatan',
    programName: 'Layanan Puskesmas 24 Jam & Jaminan Kesehatan Warga',
    budgetBillion: 1140,
    realizedBillion: 930,
    linkedReportCount: 23,
  },
  {
    id: 'apbd-5',
    regionId: 'jkt-sel',
    sector: 'Infrastruktur Publik',
    programName: 'Penataan Trotoar, Utilitas Terpadu & Pengendalian Banjir',
    budgetBillion: 1850,
    realizedBillion: 1260,
    linkedReportCount: 112,
    anomalyNote: 'Sorotan Sipil: Banyak galian utilitas pihak ketiga merusak kembali aspal yang baru dibiayai pajak daerah.',
  },
  {
    id: 'apbd-6',
    regionId: 'mdn',
    sector: 'Infrastruktur Publik',
    programName: 'Pengaspalan Berkala Jalan Lingkungan & Drainase Primer',
    budgetBillion: 690,
    realizedBillion: 540,
    linkedReportCount: 146,
    anomalyNote: 'Peringatan Sipil: Rasio keluhan kerusakan dini (< 6 bulan pasca proyek) tertinggi dibanding kota lain.',
  },
];

export const AI_LOGS: AiTransparencyLog[] = [
  {
    id: 'AI-LOG-9942',
    timestamp: '4 menit lalu',
    regionName: 'Kota Medan',
    action: 'DIBLOKIR_BUZZER',
    summary: 'Menolak 23 unggahan identik berantai dalam 90 detik',
    detailReason:
      'Mesin AI mendeteksi kesamaan semantik 98,4% dari 23 akun baru dengan fingerprint jaringan identik yang menyerang personal tanpa bukti foto lapangan (pola kampanye buzzer terkoordinasi).',
    iteration: 2,
  },
  {
    id: 'AI-LOG-9938',
    timestamp: '11 menit lalu',
    regionName: 'Kota Bandung',
    action: 'DIALIHKAN_PRIVAT_ANAK',
    summary: 'Mengunci & mem-blur otomatis unggahan video pelajar SMP di taman kota',
    detailReason:
      'Computer Vision mendeteksi atribut seragam SMP dan wajah anak di bawah umur pada laporan ketertiban umum. Konten otomatis di-blur, dibatalkan dari feed publik, dan dipindahkan ke brankas privat Perlindungan Anak untuk pembinaan sekolah/dinas.',
    iteration: 1,
  },
  {
    id: 'AI-LOG-9931',
    timestamp: '27 menit lalu',
    regionName: 'Jakarta Selatan',
    action: 'DITAHAN_DOXING',
    summary: 'Menahan sementara laporan yang mencantumkan nomor HP & alamat rumah pribadi',
    detailReason:
      'OCR & NLP menemukan nomor WhatsApp pribadi dan foto KTP pada lampiran. Pelapor diminta menyensor bagian PII tersebut; setelah disensor, laporan langsung tayang normal.',
    iteration: 1,
  },
  {
    id: 'AI-LOG-9925',
    timestamp: '49 menit lalu',
    regionName: 'Kota Surabaya',
    action: 'LOLOS_VALIDASI_ULANG',
    summary: 'Validasi ulang ke-4 pada laporan #OS-2026-8809 (89 konfirmasi warga organik)',
    detailReason:
      'Sebaran waktu dan lokasi konfirmasi "Saya Juga Mengalami" terbukti organik dari warga Kecamatan Gubeng, bebas dari anomali bot.',
    iteration: 4,
  },
];
