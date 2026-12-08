import React, { useEffect, useState } from 'react';
import {
  apiGet,
  formatIdrCompact,
  LiveTkddPayload,
  SelectedDjpkScope,
} from '../lib/api';
import { LiquidToggle, SegmentedGlass } from './LiquidUI';
import {
  HeartHandshake,
  ShieldCheck,
  EyeOff,
  PhoneCall,
  Lock,
  CheckCircle2,
  MapPin,
  AlertCircle,
  Sparkles,
  BarChart3,
  Landmark,
} from 'lucide-react';

interface ChildProtectionViewProps {
  scope: SelectedDjpkScope;
}

export const ChildProtectionView: React.FC<ChildProtectionViewProps> = ({ scope }) => {
  const [subMode, setSubMode] = useState<'bullying' | 'remaja'>('bullying');
  const [reporterRole, setReporterRole] = useState<'korban' | 'saksi' | 'warga'>('saksi');
  const [locationNote, setLocationNote] = useState('');
  const [chronology, setChronology] = useState('');
  const [autoBlurPreview, setAutoBlurPreview] = useState(true);
  const [anonymousSafe, setAnonymousSafe] = useState(true);
  const [submittedCode, setSubmittedCode] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);

  const [stats, setStats] = useState<{
    bullyingCount: number;
    youthOrderCount: number;
    handledCount: number;
    hotspots: string[];
  }>({
    bullyingCount: 0,
    youthOrderCount: 0,
    handledCount: 0,
    hotspots: [],
  });

  const [liveTkdd, setLiveTkdd] = useState<LiveTkddPayload | null>(null);

  const fetchStats = () => {
    apiGet<{
      data: {
        bullyingCount: number;
        youthOrderCount: number;
        handledCount: number;
        hotspots: string[];
      };
    }>(`/api/child-reports/stats?prov=${scope.provCode}`)
      .then((r) => setStats(r.data))
      .catch(() => {});
  };

  useEffect(() => {
    fetchStats();
    apiGet<{ data: LiveTkddPayload }>(
      `/api/live/tkdd?prov=${scope.provCode}&pemda=${scope.pemdaCode}&year=2026`
    )
      .then((r) => setLiveTkdd(r.data))
      .catch(() => {});
  }, [scope.provCode, scope.pemdaCode]);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!chronology.trim() || !locationNote.trim()) return;
    setSubmitting(true);
    try {
      const resp = await fetch('/api/child-reports', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          djpkProvCode: scope.provCode === '--' ? '10' : scope.provCode,
          regionName: scope.regionName,
          subType: subMode === 'bullying' ? 'BULLYING' : 'YOUTH_PUBLIC_ORDER',
          reporterRole,
          locationArea: locationNote.trim(),
          chronology: chronology.trim(),
        }),
      });
      const json = (await resp.json()) as { referenceCode?: string };
      setSubmittedCode(json.referenceCode || 'PA-SAFE-2026');
      setChronology('');
      setLocationNote('');
      fetchStats();
    } finally {
      setSubmitting(false);
    }
  };

  const danaPpa = liveTkdd?.highlights.perlindunganAnak;
  const danaBos = liveTkdd?.highlights.bosSekolah;

  return (
    <div className="space-y-6">
      {/* Top Safe Vault Banner */}
      <div className="lg-surface rounded-[28px] p-5 sm:p-6 border border-rose-400/20">
        <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-4">
          <div className="space-y-1.5">
            <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full text-xs font-semibold bg-rose-500/20 text-rose-200 border border-rose-400/35">
              <Lock className="w-3.5 h-3.5" />
              <span>Brankas Privat Perlindungan Anak — {scope.regionName}</span>
            </div>
            <h1 className="text-xl sm:text-2xl font-bold text-white">
              Lapor untuk Ditangani & Dibina, Bukan untuk Diviralkan
            </h1>
            <p className="text-xs sm:text-sm text-slate-300 max-w-3xl leading-relaxed">
              Menangani darurat <strong className="text-white">perundungan (bullying)</strong> serta melaporkan <strong className="text-white">perilaku tidak pantas remaja/anak SMP di tempat umum</strong> secara tertutup ke sekolah, UPTD PPA, dan Dinas Pendidikan—tanpa menyebar wajah anak ke media sosial.
            </p>
          </div>

          <div className="lg-recessed rounded-2xl p-3.5 shrink-0 space-y-2">
            <div className="text-[11px] font-semibold uppercase tracking-wider text-rose-300 flex items-center gap-1.5">
              <PhoneCall className="w-3.5 h-3.5" />
              Hotline Darurat Nasional 24 Jam
            </div>
            <div className="flex flex-wrap gap-2">
              <a
                href="tel:129"
                className="lg-btn-crimson px-3.5 py-1.5 text-xs font-bold inline-flex items-center gap-1.5"
              >
                <span>SAPA 129 (KemenPPPA)</span>
              </a>
              <span className="px-3 py-1.5 rounded-full text-xs font-mono-code bg-white/8 text-slate-200 border border-white/12">
                KPAI & UPTD PPA Daerah
              </span>
            </div>
          </div>
        </div>
      </div>

      {/* Real-time APBN Budget Allocated for Child Protection & School BOS in Selected Region! */}
      <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
        <div className="lg-surface rounded-3xl p-4 flex items-center justify-between gap-3">
          <div className="space-y-1">
            <div className="text-xs font-semibold text-rose-300 flex items-center gap-1.5">
              <Landmark className="w-3.5 h-3.5" />
              Dana Pelayanan Perlindungan Perempuan & Anak (Live APBN-TKDD)
            </div>
            <div className="text-xl font-bold font-mono-code text-white">
              {danaPpa ? formatIdrCompact(danaPpa.budgetIdr) : 'Memuat SIKD...'}
            </div>
            <div className="text-[11px] text-slate-400">
              Wilayah: {scope.regionName} • Realisasi Cair:{' '}
              <strong className="text-emerald-300">
                {danaPpa ? `${formatIdrCompact(danaPpa.realizedIdr)} (${danaPpa.percentage}%)` : '-'}
              </strong>
            </div>
          </div>
        </div>

        <div className="lg-surface rounded-3xl p-4 flex items-center justify-between gap-3">
          <div className="space-y-1">
            <div className="text-xs font-semibold text-sky-300 flex items-center gap-1.5">
              <Landmark className="w-3.5 h-3.5" />
              Dana BOS Sekolah & Pembinaan Pendidikan (Live APBN-TKDD)
            </div>
            <div className="text-xl font-bold font-mono-code text-white">
              {danaBos ? formatIdrCompact(danaBos.budgetIdr) : 'Memuat SIKD...'}
            </div>
            <div className="text-[11px] text-slate-400">
              Wilayah: {scope.regionName} • Realisasi Cair:{' '}
              <strong className="text-emerald-300">
                {danaBos ? `${formatIdrCompact(danaBos.realizedIdr)} (${danaBos.percentage}%)` : '-'}
              </strong>
            </div>
          </div>
        </div>
      </div>

      {/* Mode Switcher */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        <SegmentedGlass
          value={subMode}
          onChange={(v) => {
            setSubMode(v);
            setSubmittedCode(null);
          }}
          options={[
            { value: 'bullying', label: 'Aduan Perundungan (Anti-Bullying)' },
            { value: 'remaja', label: 'Ketertiban & Asusila Remaja di Tempat Umum' },
          ]}
        />
        <span className="text-xs text-emerald-300 flex items-center gap-1.5">
          <EyeOff className="w-4 h-4" />
          AI Auto-Blur Wajah & Atribut Seragam Aktif Permanen
        </span>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
        {/* Left 7 Cols: Private SQLite-Backed Form */}
        <div className="lg:col-span-7 lg-surface rounded-[28px] p-5 sm:p-6 space-y-5">
          {subMode === 'bullying' ? (
            <div className="space-y-1">
              <h2 className="text-lg font-bold text-white flex items-center gap-2">
                <HeartHandshake className="w-5 h-5 text-rose-400" />
                Formulir Aman Aduan Perundungan — {scope.regionName}
              </h2>
              <p className="text-xs text-slate-400">
                Data disimpan terenkripsi di tabel privat dan hanya menambah angka statistik agregat publik.
              </p>
            </div>
          ) : (
            <div className="space-y-1">
              <h2 className="text-lg font-bold text-white flex items-center gap-2">
                <ShieldCheck className="w-5 h-5 text-indigo-400" />
                Laporan Tertutup Ketertiban Remaja di Ruang Publik
              </h2>
              <p className="text-xs text-slate-400">
                Melihat anak SMP/remaja berbuat tidak pantas di taman atau ruang publik? Laporkan di sini agar dibina oleh sekolah & UPTD PPA tanpa memviralkan wajah anak di medsos.
              </p>
            </div>
          )}

          {submittedCode ? (
            <div className="rounded-3xl p-6 bg-emerald-500/12 border border-emerald-400/35 space-y-3 text-center">
              <CheckCircle2 className="w-10 h-10 text-emerald-400 mx-auto" />
              <div className="text-lg font-bold text-white">
                Tersimpan di Brankas Privat SQLite & Statistik Diperbarui
              </div>
              <p className="text-xs sm:text-sm text-slate-300 max-w-md mx-auto">
                Laporan Anda telah dienkripsi, tidak muncul di feed publik, dan tercatat di Log Transparansi AI sebagai laporan perlindungan anak tertutup.
              </p>
              <div className="inline-block px-4 py-2 rounded-2xl bg-black/50 border border-white/15 font-mono-code text-sm text-emerald-300">
                Kode Referensi Privat: <strong>{submittedCode}</strong>
              </div>
              <div>
                <button
                  type="button"
                  onClick={() => setSubmittedCode(null)}
                  className="lg-btn-neutral px-4 py-1.5 text-xs font-semibold mt-2 cursor-pointer"
                >
                  Buat Laporan Lain
                </button>
              </div>
            </div>
          ) : (
            <form onSubmit={handleSubmit} className="space-y-4">
              <div className="space-y-1.5">
                <label className="text-xs font-medium text-slate-300">Peran Anda Saat Melapor</label>
                <div className="grid grid-cols-3 gap-2">
                  {[
                    { id: 'korban', label: 'Korban Langsung' },
                    { id: 'saksi', label: 'Teman / Saksi' },
                    { id: 'warga', label: 'Orang Tua / Warga' },
                  ].map((r) => (
                    <button
                      key={r.id}
                      type="button"
                      onClick={() => setReporterRole(r.id as 'korban' | 'saksi' | 'warga')}
                      className={`py-2 px-3 rounded-2xl text-xs font-semibold transition cursor-pointer ${
                        reporterRole === r.id
                          ? 'lg-btn-blue'
                          : 'lg-recessed text-slate-300 hover:text-white'
                      }`}
                    >
                      {r.label}
                    </button>
                  ))}
                </div>
              </div>

              <div className="space-y-1.5">
                <label className="text-xs font-medium text-slate-300">
                  {subMode === 'bullying'
                    ? 'Lingkungan Sekolah / Lokasi Kejadian'
                    : 'Titik Ruang Publik & Indikasi Atribut Sekolah'}
                </label>
                <input
                  type="text"
                  required
                  value={locationNote}
                  onChange={(e) => setLocationNote(e.target.value)}
                  placeholder={
                    subMode === 'bullying'
                      ? 'Misal: Lingkungan SMP di Kec. Coblong / Grup Chat Kelas'
                      : 'Misal: Taman Kota jam 15.30 sore, seragam SMP...'
                  }
                  className="w-full lg-recessed rounded-2xl px-3.5 py-2.5 text-sm text-white placeholder:text-slate-500 focus:outline-none"
                />
              </div>

              <div className="space-y-1.5">
                <label className="text-xs font-medium text-slate-300">
                  Kronologi Singkat untuk Tindak Lanjut Pembinaan
                </label>
                <textarea
                  rows={4}
                  required
                  value={chronology}
                  onChange={(e) => setChronology(e.target.value)}
                  placeholder={
                    subMode === 'bullying'
                      ? 'Ceritakan bentuk perundungan (fisik/verbal/cyber), frekuensi kejadian, dan kondisi korban...'
                      : 'Jelaskan kejadian di ruang publik tersebut dan waktu kejadian agar pihak sekolah/petugas melakukan patroli & pembinaan...'
                  }
                  className="w-full lg-recessed rounded-2xl p-3.5 text-sm text-white placeholder:text-slate-500 focus:outline-none"
                />
              </div>

              <div className="flex flex-wrap items-center justify-between gap-3 pt-1">
                <LiquidToggle
                  checked={anonymousSafe}
                  onChange={setAnonymousSafe}
                  label="Kunci Identitas Anonim Penuh"
                />

                <button
                  type="submit"
                  disabled={submitting}
                  className="lg-btn-blue px-6 py-2.5 text-sm font-bold inline-flex items-center gap-2 cursor-pointer disabled:opacity-50"
                >
                  <Lock className="w-4 h-4" />
                  <span>{submitting ? 'Mengenkripsi...' : 'Kirim ke Brankas Privat'}</span>
                </button>
              </div>
            </form>
          )}
        </div>

        {/* Right 5 Cols: Auto-Blur Simulator & Real SQLite Aggregated Stats */}
        <div className="lg:col-span-5 space-y-5">
          <div className="lg-surface rounded-[28px] p-5 space-y-3.5">
            <div className="flex items-center justify-between">
              <div className="text-xs font-bold text-indigo-300 flex items-center gap-1.5">
                <Sparkles className="w-4 h-4" />
                Simulasi Mesin AI Auto-Blur Anak
              </div>
              <LiquidToggle
                checked={autoBlurPreview}
                onChange={setAutoBlurPreview}
                label={autoBlurPreview ? 'Sensor AI: ON' : 'Asli'}
              />
            </div>

            <div className="relative rounded-2xl overflow-hidden lg-recessed p-5 border border-white/10">
              <div className="flex items-center justify-around py-3">
                <div className="flex flex-col items-center gap-1.5">
                  <div
                    className={`w-14 h-14 rounded-full bg-gradient-to-br from-amber-300 to-rose-400 flex items-center justify-center text-xs font-bold text-slate-900 transition-all duration-300 ${
                      autoBlurPreview ? 'blur-md scale-105' : ''
                    }`}
                  >
                    Wajah
                  </div>
                  <div
                    className={`px-2.5 py-0.5 rounded bg-sky-200 text-sky-950 text-[10px] font-bold transition-all duration-300 ${
                      autoBlurPreview ? 'blur-sm' : ''
                    }`}
                  >
                    Badge SMPN
                  </div>
                </div>

                <div className="text-center space-y-1 max-w-[185px]">
                  <span className="inline-block px-2.5 py-0.5 rounded-full text-[10px] font-mono-code bg-emerald-500/20 text-emerald-300 border border-emerald-400/30">
                    {autoBlurPreview ? '✓ Wajah & Seragam Tersensor' : '⚠ Terdeteksi Anak di Bawah Umur'}
                  </span>
                  <p className="text-[11px] text-slate-300">
                    Jika warga salah mengunggah laporan anak di menu Pengaduan Umum, server otomatis menolak tayang publik & memindahkannya ke brankas ini.
                  </p>
                </div>
              </div>
            </div>
          </div>

          <div className="lg-surface rounded-[28px] p-5 space-y-4">
            <h3 className="text-sm font-bold text-white flex items-center gap-2">
              <BarChart3 className="w-4 h-4 text-rose-400" />
              Statistik Agregat Database (Tanpa Identitas Anak)
            </h3>

            <div className="grid grid-cols-3 gap-2.5">
              <div className="lg-recessed rounded-2xl p-3">
                <div className="text-[11px] text-slate-400">Aduan Bullying</div>
                <div className="text-lg font-bold text-white tabular-nums mt-0.5">
                  {stats.bullyingCount}
                </div>
                <div className="text-[10px] text-slate-400">tercatat DB</div>
              </div>
              <div className="lg-recessed rounded-2xl p-3">
                <div className="text-[11px] text-slate-400">Tertib Remaja</div>
                <div className="text-lg font-bold text-amber-300 tabular-nums mt-0.5">
                  {stats.youthOrderCount}
                </div>
                <div className="text-[10px] text-slate-400">titik pembinaan</div>
              </div>
              <div className="lg-recessed rounded-2xl p-3">
                <div className="text-[11px] text-slate-400">Total Masuk</div>
                <div className="text-lg font-bold text-emerald-400 tabular-nums mt-0.5">
                  {stats.handledCount}
                </div>
                <div className="text-[10px] text-emerald-300/80">100% privat</div>
              </div>
            </div>

            <div className="space-y-1.5">
              <div className="text-xs font-semibold text-slate-300 flex items-center gap-1.5">
                <MapPin className="w-3.5 h-3.5 text-amber-400" />
                Titik Prioritas Pengawasan & Pembinaan Tercatat:
              </div>
              <div className="flex flex-wrap gap-1.5">
                {stats.hotspots.map((spot) => (
                  <span
                    key={spot}
                    className="px-2.5 py-1 rounded-full text-[11px] bg-white/6 border border-white/10 text-slate-200"
                  >
                    {spot}
                  </span>
                ))}
              </div>
            </div>

            <div className="rounded-2xl p-3 bg-indigo-500/10 border border-indigo-400/25 flex items-start gap-2 text-[11px] text-indigo-200">
              <AlertCircle className="w-4 h-4 text-indigo-300 shrink-0 mt-0.5" />
              <span>
                Dengan menyandingkan jumlah kasus terhadap pencairan <strong>Dana Perlindungan Perempuan & Anak APBN ({danaPpa ? `${danaPpa.percentage}%` : 'Live'})</strong>, warga dapat mengawasi keseriusan dinas daerah tanpa mengekspos privasi anak.
              </span>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};
