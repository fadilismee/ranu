import React, { useEffect, useState } from 'react';
import {
  apiGet,
  DJPK_TO_WILAYAH_PROV,
  formatIdrCompact,
  LiveApbdPayload,
  LiveContextPayload,
  SelectedDjpkScope,
} from '../lib/api';
import { ReportCategory } from '../data/regionsAndReports';
import { IndonesiaGlassMap, SegmentedGlass, StatusBadge } from './LiquidUI';
import {
  Hand,
  MessageSquare,
  Sparkles,
  ShieldCheck,
  MapPin,
  Building2,
  Landmark,
  Check,
  ChevronRight,
  X,
  Send,
  Lock,
  TrendingUp,
  Clock,
  FileCheck2,
  CloudRain,
  Activity,
  ExternalLink,
} from 'lucide-react';

export interface ApiCivicReport {
  id: string;
  djpkProvCode: string;
  djpkPemdaCode: string;
  wilayahCode: string;
  provinceName: string;
  regionName: string;
  kecamatan: string;
  kelurahan: string;
  category: ReportCategory;
  status: string;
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
  linkedApbdAccount?: string;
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
  comments: {
    id: string;
    author: string;
    type: 'Tambahan Bukti' | 'Konteks APBD' | 'Kritik Sipil';
    text: string;
    timeAgo: string;
    aiVerified: boolean;
  }[];
}

interface FeedAndDetailViewProps {
  scope: SelectedDjpkScope;
  onSelectScope: (next: SelectedDjpkScope) => void;
  reports: ApiCivicReport[];
  searchQuery: string;
  onNavigateTab: (tab: 'apbd' | 'ailog') => void;
  onRequireApp: (opts?: { reportId?: string; title?: string }) => void;
}

const CATEGORIES: ('Semua' | ReportCategory)[] = [
  'Semua',
  'Infrastruktur',
  'Pungli & Layanan',
  'Proyek & APBD',
  'Lingkungan',
  'Pendidikan & Kesehatan',
];

export const FeedAndDetailView: React.FC<FeedAndDetailViewProps> = ({
  scope,
  onSelectScope,
  reports,
  searchQuery,
  onNavigateTab,
  onRequireApp,
}) => {
  const [selectedCategory, setSelectedCategory] = useState<'Semua' | ReportCategory>('Semua');
  const [sortBy, setSortBy] = useState<'terbaru' | 'terverifikasi' | 'hakjawab'>('terbaru');
  const [selectedKecamatan, setSelectedKecamatan] = useState<string>('Semua Kecamatan');
  const [liveKecamatanList, setLiveKecamatanList] = useState<string[]>([]);

  const [liveApbd, setLiveApbd] = useState<LiveApbdPayload | null>(null);
  const [apbdFetchedAt, setApbdFetchedAt] = useState<string>('');
  const [apbdLoading, setApbdLoading] = useState<boolean>(false);
  const [liveContext, setLiveContext] = useState<LiveContextPayload | null>(null);

  // Load real live SIKD Kemenkeu APBD for selected scope
  useEffect(() => {
    let cancelled = false;
    setApbdLoading(true);
    apiGet<{ data: LiveApbdPayload; fetchedAt: string }>(
      `/api/live/apbd?prov=${scope.provCode}&pemda=${scope.pemdaCode}&year=2026`
    )
      .then((res) => {
        if (cancelled) return;
        setLiveApbd(res.data);
        setApbdFetchedAt(res.fetchedAt);
      })
      .catch(() => {})
      .finally(() => {
        if (!cancelled) setApbdLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, [scope.provCode, scope.pemdaCode]);

  // Load real live BMKG + Open-Meteo regional weather telemetry
  useEffect(() => {
    apiGet<{ data: LiveContextPayload }>(
      `/api/live/context?lat=${scope.lat}&lon=${scope.lon}`
    )
      .then((res) => setLiveContext(res.data))
      .catch(() => {});
  }, [scope.lat, scope.lon]);

  // Load real Kecamatan list from wilayah.id when a specific Kab/Kota is selected
  useEffect(() => {
    setSelectedKecamatan('Semua Kecamatan');
    if (scope.provCode === '--' || scope.pemdaCode === '--' || scope.pemdaCode === '00') {
      setLiveKecamatanList([]);
      return;
    }
    const wilProv = DJPK_TO_WILAYAH_PROV[scope.provCode];
    if (!wilProv) return;

    const cleanTarget = scope.regionName
      .toLowerCase()
      .replace(/^kab\.\s*/, 'kabupaten ')
      .trim();

    apiGet<{ data: { code: string; name: string }[] }>(
      `/api/live/wilayah?level=regencies&parent=${wilProv}`
    )
      .then((regs) => {
        const match =
          regs.data.find((r) => r.name.toLowerCase() === cleanTarget) ||
          regs.data.find((r) =>
            r.name.toLowerCase().includes(scope.regionName.toLowerCase().replace(/^kab\.\s*|^kota\s*/i, ''))
          );
        if (!match) return;
        return apiGet<{ data: { code: string; name: string }[] }>(
          `/api/live/wilayah?level=districts&parent=${match.code}`
        );
      })
      .then((dists) => {
        if (dists?.data) {
          setLiveKecamatanList(dists.data.map((d) => d.name));
        }
      })
      .catch(() => {});
  }, [scope.provCode, scope.pemdaCode, scope.regionName]);

  // Filter & Sort reports
  const filteredReports = reports
    .filter((r) =>
      selectedKecamatan !== 'Semua Kecamatan'
        ? r.kecamatan.toLowerCase() === selectedKecamatan.toLowerCase()
        : true
    )
    .filter((r) => (selectedCategory === 'Semua' ? true : r.category === selectedCategory))
    .filter((r) => {
      if (!searchQuery.trim()) return true;
      const q = searchQuery.toLowerCase();
      return (
        r.title.toLowerCase().includes(q) ||
        r.chronology.toLowerCase().includes(q) ||
        r.regionName.toLowerCase().includes(q) ||
        r.kecamatan.toLowerCase().includes(q) ||
        r.targetInstitution.toLowerCase().includes(q)
      );
    })
    .sort((a, b) => {
      if (sortBy === 'terverifikasi') return b.confirmCount - a.confirmCount;
      if (sortBy === 'hakjawab') {
        return (b.officialResponse ? 1 : 0) - (a.officialResponse ? 1 : 0);
      }
      return 0;
    });

  // Helper to match a report's linkedApbdAccount to REAL live Kemenkeu SIKD numbers!
  const getLinkedLiveBudget = (accountName?: string) => {
    if (!accountName || !liveApbd) return null;
    const hit = liveApbd.rows.find(
      (r) => r.account.toLowerCase() === accountName.toLowerCase()
    );
    return hit || null;
  };

  const summary = liveApbd?.summary;

  return (
    <div className="space-y-6">
      {/* Top Hero Grid: Interactive Live Map + Real-time SIKD Kemenkeu & BMKG/Weather Card */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
        {/* Left 7 cols: Map + Live Weather/BMKG Strip + Real Kemendagri Kecamatan Pills */}
        <div className="lg:col-span-7 lg-surface rounded-[28px] p-5 flex flex-col justify-between gap-4">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div>
              <div className="text-xs font-medium uppercase tracking-wider text-sky-400">
                Pemantauan Wilayah & Fiskal Real-Time
              </div>
              <h1 className="text-xl sm:text-2xl font-bold text-white mt-0.5">
                {scope.regionName}
              </h1>
            </div>
            <div className="flex items-center gap-2">
              <span className="px-3 py-1 rounded-full text-xs font-mono-code bg-white/8 border border-white/12 text-slate-300">
                SIKD: {scope.provCode}.{scope.pemdaCode}
              </span>
            </div>
          </div>

          <IndonesiaGlassMap scope={scope} onSelectScope={onSelectScope} />

          {/* Live BMKG TEWS + Regional Open-Meteo Weather Telemetry Bar */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
            <div className="lg-recessed rounded-2xl px-3.5 py-2.5 flex items-start gap-2.5 text-xs">
              <CloudRain className="w-4 h-4 text-sky-400 shrink-0 mt-0.5" />
              <div className="leading-snug">
                <div className="text-[11px] text-slate-400">Cuaca Wilayah Live (Open-Meteo)</div>
                {liveContext?.regionalWeather ? (
                  <strong className="text-white">
                    {liveContext.regionalWeather.temperatureC}°C • Hujan{' '}
                    {liveContext.regionalWeather.precipitationMm} mm • Angin{' '}
                    {liveContext.regionalWeather.windKmh} km/j
                  </strong>
                ) : (
                  <span className="text-slate-400">Memuat Open-Meteo...</span>
                )}
              </div>
            </div>

            <div className="lg-recessed rounded-2xl px-3.5 py-2.5 flex items-start gap-2.5 text-xs">
              <Activity className="w-4 h-4 text-amber-400 shrink-0 mt-0.5" />
              <div className="leading-snug">
                <div className="text-[11px] text-slate-400">BMKG Gempa Terkini Live</div>
                {liveContext?.bmkgLatestQuake ? (
                  <strong className="text-amber-200 line-clamp-2">
                    M{liveContext.bmkgLatestQuake.magnitude} ({liveContext.bmkgLatestQuake.jam}) —{' '}
                    {liveContext.bmkgLatestQuake.wilayah}
                  </strong>
                ) : (
                  <span className="text-slate-400">Memuat BMKG TEWS...</span>
                )}
              </div>
            </div>
          </div>

          {/* Real Kemendagri Kecamatan Filter Pills */}
          {liveKecamatanList.length > 0 && (
            <div className="flex items-center gap-1.5 overflow-x-auto no-scrollbar pb-0.5">
              <span className="text-xs text-slate-400 shrink-0 mr-1">
                Kecamatan ({liveKecamatanList.length} resmi):
              </span>
              {['Semua Kecamatan', ...liveKecamatanList].map((kec) => (
                <button
                  key={kec}
                  type="button"
                  onClick={() => setSelectedKecamatan(kec)}
                  className={`px-3 py-1 rounded-full text-xs font-medium transition shrink-0 cursor-pointer ${
                    selectedKecamatan === kec
                      ? 'lg-btn-blue'
                      : 'bg-white/6 hover:bg-white/12 text-slate-300 border border-white/10'
                  }`}
                >
                  {kec}
                </button>
              ))}
            </div>
          )}
        </div>

        {/* Right 5 cols: Live SIKD Kemenkeu Fiscal Audit Card + Sensitive Channels */}
        <div className="lg:col-span-5 flex flex-col gap-5">
          <div className="lg-surface rounded-[28px] p-5 space-y-4">
            <div className="flex items-start justify-between gap-3">
              <div>
                <span className="text-xs font-medium text-emerald-300 flex items-center gap-1.5">
                  <span className="w-2 h-2 rounded-full bg-emerald-400 animate-pulse" />
                  Live Postur APBD 2026 (SIKD Kemenkeu RI)
                </span>
                <div className="text-2xl sm:text-3xl font-extrabold font-display text-white tabular-nums mt-1">
                  {apbdLoading && !summary
                    ? 'Memuat SIKD...'
                    : formatIdrCompact(summary?.belanjaIdr || 0)}
                </div>
                <div className="text-[11px] text-slate-400 mt-0.5">
                  Total Pagu Belanja Daerah • Realisasi Live:{' '}
                  <strong className="text-emerald-300">{summary?.belanjaPct ?? 0}%</strong>
                </div>
              </div>
              <button
                type="button"
                onClick={() => onNavigateTab('apbd')}
                className="lg-btn-neutral px-3.5 py-1.5 text-xs font-medium inline-flex items-center gap-1 shrink-0 cursor-pointer"
              >
                <Landmark className="w-3.5 h-3.5 text-amber-400" />
                <span>Rincian APBD & APBN</span>
                <ChevronRight className="w-3.5 h-3.5" />
              </button>
            </div>

            {/* 3 Real Kemenkeu Fiscal Tiles */}
            <div className="grid grid-cols-3 gap-2.5">
              <div className="lg-recessed rounded-2xl p-3">
                <div className="text-[11px] text-slate-400">Pajak Daerah</div>
                <div className="text-sm sm:text-base font-bold text-white tabular-nums mt-0.5">
                  {formatIdrCompact(summary?.pajakDaerahIdr || 0)}
                </div>
                <div className="text-[10px] text-emerald-300">
                  Terkumpul {summary?.pajakDaerahPct ?? 0}%
                </div>
              </div>
              <div className="lg-recessed rounded-2xl p-3">
                <div className="text-[11px] text-slate-400">Belanja Pegawai</div>
                <div className="text-sm sm:text-base font-bold text-amber-300 tabular-nums mt-0.5">
                  {summary?.belanjaPegawaiPct ?? 0}%
                </div>
                <div className="text-[10px] text-slate-400 truncate">
                  {formatIdrCompact(summary?.belanjaPegawaiIdr || 0)}
                </div>
              </div>
              <div className="lg-recessed rounded-2xl p-3">
                <div className="text-[11px] text-slate-400">Belanja Modal</div>
                <div className="text-sm sm:text-base font-bold text-sky-300 tabular-nums mt-0.5">
                  {summary?.belanjaModalPct ?? 0}%
                </div>
                <div className="text-[10px] text-slate-400 truncate">
                  {formatIdrCompact(summary?.belanjaModalIdr || 0)}
                </div>
              </div>
            </div>

            {/* Automated AI Fiscal & Civic Insight from Real Numbers */}
            <div className="rounded-2xl p-3.5 bg-gradient-to-br from-[#2E8BFF]/14 via-indigo-500/10 to-purple-500/10 border border-sky-400/25 space-y-2">
              <div className="flex flex-wrap items-center justify-between gap-3 text-xs font-semibold text-sky-300">
                <span className="flex items-center gap-1.5">
                  <Sparkles className="w-3.5 h-3.5 shrink-0" />
                  <span>Analisis Otomatis Data Real SIKD vs Suara Warga</span>
                </span>
                {liveApbd?.portalUrl && (
                  <a
                    href={liveApbd.portalUrl}
                    target="_blank"
                    rel="noreferrer"
                    className="inline-flex items-center gap-1 text-[11px] text-slate-300 hover:text-white underline shrink-0"
                  >
                    <span>Sumber DJPK</span>
                    <ExternalLink className="w-3 h-3" />
                  </a>
                )}
              </div>
              <p className="text-xs sm:text-[13px] text-slate-200 leading-relaxed">
                {summary ? (
                  <>
                    Di <strong>{scope.regionName}</strong>, serapan{' '}
                    <strong>Belanja Pegawai mencapai {summary.belanjaPegawaiPct}%</strong> (
                    {summary.pegawaiSharePct}% dari total APBD), sedangkan serapan{' '}
                    <strong>
                      Belanja Modal (infrastruktur fisik jalan/sekolah/faskes) baru{' '}
                      {summary.belanjaModalPct}%
                    </strong>{' '}
                    ({formatIdrCompact(summary.belanjaModalRealizedIdr)} dari pagu{' '}
                    {formatIdrCompact(summary.belanjaModalIdr)}). Warga pembayar pajak berhak mengawal percepatan dan mutu belanja modal di lapangan.
                  </>
                ) : (
                  'Menarik postur anggaran real-time dari portal SIKD Kementerian Keuangan...'
                )}
              </p>
              {apbdFetchedAt && (
                <div className="text-[10px] font-mono-code text-slate-400">
                  Sinkronisasi Kemenkeu: {new Date(apbdFetchedAt).toLocaleTimeString('id-ID')} WIB • Database Laporan Aktif: {reports.length}
                </div>
              )}
            </div>
          </div>

          {/* App-Only Protected Channels Info Strip */}
          <div className="grid grid-cols-2 gap-3">
            <button
              type="button"
              onClick={() =>
                onRequireApp({ title: 'Brankas Privat Ruang Anak & Anti-Bullying' })
              }
              className="lg-surface rounded-3xl p-4 text-left hover:brightness-110 transition cursor-pointer group"
            >
              <div className="flex items-center justify-between">
                <span className="px-2.5 py-0.5 rounded-full text-[10px] font-semibold bg-rose-500/20 text-rose-300 border border-rose-400/30">
                  Khusus di Mobile App
                </span>
                <ChevronRight className="w-4 h-4 text-slate-400 group-hover:translate-x-0.5 transition" />
              </div>
              <div className="font-display font-bold text-sm text-white mt-2">
                Ruang Anak & Anti-Bullying
              </div>
              <p className="text-[11px] text-slate-400 mt-0.5 line-clamp-2">
                Dikunci eksklusif di App dengan AI Auto-Blur kamera untuk cegah viralisasi.
              </p>
            </button>

            <button
              type="button"
              onClick={() =>
                onRequireApp({ title: 'Brankas Kriptografi Whistleblower Tanpa Akun' })
              }
              className="lg-surface rounded-3xl p-4 text-left hover:brightness-110 transition cursor-pointer group"
            >
              <div className="flex items-center justify-between">
                <span className="px-2.5 py-0.5 rounded-full text-[10px] font-semibold bg-emerald-500/20 text-emerald-300 border border-emerald-400/30">
                  Khusus di Mobile App
                </span>
                <ChevronRight className="w-4 h-4 text-slate-400 group-hover:translate-x-0.5 transition" />
              </div>
              <div className="font-display font-bold text-sm text-white mt-2">
                Whistleblower Terenkripsi
              </div>
              <p className="text-[11px] text-slate-400 mt-0.5 line-clamp-2">
                Dilindungi App Attest / Play Integrity agar bebas sadap & bot.
              </p>
            </button>
          </div>
        </div>
      </div>

      {/* Filter & Segmented Control Bar */}
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-3 pt-1">
        <div className="flex flex-wrap items-center gap-1.5">
          {CATEGORIES.map((cat) => {
            const active = selectedCategory === cat;
            return (
              <button
                key={cat}
                type="button"
                onClick={() => setSelectedCategory(cat)}
                className={`px-3.5 py-1.5 rounded-full text-xs font-medium shrink-0 transition cursor-pointer ${
                  active ? 'lg-btn-blue' : 'lg-btn-neutral'
                }`}
              >
                {cat}
              </button>
            );
          })}
        </div>

        <SegmentedGlass
          value={sortBy}
          onChange={setSortBy}
          options={[
            { value: 'terbaru', label: 'Terbaru', count: filteredReports.length },
            { value: 'terverifikasi', label: 'Terbanyak Dialami' },
            { value: 'hakjawab', label: 'Ada Hak Jawab' },
          ]}
        />
      </div>

      {/* Civic Reports Feed Grid */}
      {filteredReports.length === 0 ? (
        <div className="lg-surface rounded-[28px] p-10 text-center space-y-3">
          <div className="text-lg font-bold text-white">
            Belum ada laporan warga tersimpan untuk filter {scope.regionName}
          </div>
          <p className="text-sm text-slate-400 max-w-lg mx-auto">
            Data APBD & APBN wilayah ini sudah terhubung secara live dari Kemenkeu. Jadilah warga pertama yang mengirim laporan lapangan di wilayah ini!
          </p>
          <button
            type="button"
            onClick={() => onRequireApp({ title: `Lapor Masalah di ${scope.regionName}` })}
            className="lg-btn-blue px-5 py-2.5 text-sm font-semibold cursor-pointer"
          >
            Buka App untuk Melapor di {scope.regionName}
          </button>
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 gap-5">
          {filteredReports.map((report) => {
            const liveLinkedRow = getLinkedLiveBudget(report.linkedApbdAccount);

            return (
              <article
                key={report.id}
                className="lg-surface rounded-[28px] p-5 flex flex-col justify-between gap-4 hover:translate-y-[-2px] transition-all duration-200"
              >
                <div className="space-y-3">
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div className="flex items-center gap-2 text-xs text-slate-300">
                      <span className="px-2.5 py-0.5 rounded-full bg-white/10 text-white font-medium">
                        {report.category}
                      </span>
                      <span className="flex items-center gap-1 text-slate-400">
                        <MapPin className="w-3.5 h-3.5 text-sky-400" />
                        {report.kecamatan}, {report.regionName}
                      </span>
                    </div>
                    <StatusBadge status={report.status} />
                  </div>

                  <div>
                    <button
                      type="button"
                      onClick={() =>
                        onRequireApp({ reportId: report.id, title: report.title })
                      }
                      className="text-left group cursor-pointer"
                    >
                      <h2 className="text-base sm:text-lg font-bold text-white group-hover:text-sky-300 transition leading-snug">
                        {report.title}
                      </h2>
                    </button>
                    <p className="text-xs sm:text-sm text-slate-300/85 mt-1.5 line-clamp-2 leading-relaxed">
                      {report.chronology}
                    </p>
                  </div>

                  <div className="flex items-center justify-between gap-2 text-xs px-3 py-2 rounded-2xl bg-black/30 border border-white/8">
                    <div className="flex items-center gap-2 text-slate-300 truncate">
                      <Building2 className="w-3.5 h-3.5 text-slate-400 shrink-0" />
                      <span className="truncate">
                        Instansi: <strong className="text-white">{report.targetInstitution}</strong>
                      </span>
                    </div>
                    <span className="text-[11px] font-mono-code text-emerald-300 shrink-0">
                      #{report.id}
                    </span>
                  </div>

                  {report.linkedApbdAccount && (
                    <div className="rounded-2xl px-3.5 py-2.5 bg-amber-500/10 border border-amber-400/25 flex items-center justify-between gap-2 text-xs">
                      <div className="flex items-center gap-2 min-w-0">
                        <Landmark className="w-4 h-4 text-amber-400 shrink-0" />
                        <div className="truncate">
                          <span className="text-amber-200/80">Akun SIKD: </span>
                          <strong className="text-amber-200">{report.linkedApbdAccount}</strong>
                          {liveLinkedRow && (
                            <span className="text-amber-300/80">
                              {' '}
                              (Serapan {liveLinkedRow.percentage}%)
                            </span>
                          )}
                        </div>
                      </div>
                      {liveLinkedRow && (
                        <span className="font-mono-code font-semibold text-amber-300 shrink-0">
                          {formatIdrCompact(liveLinkedRow.budgetIdr)}
                        </span>
                      )}
                    </div>
                  )}
                </div>

                {/* Read-Only Web Footer -> Directs Detail & Validation to Mobile App */}
                <div className="pt-3 border-t border-white/10 flex flex-wrap items-center justify-between gap-2">
                  <div className="flex items-center gap-3 text-xs text-slate-400">
                    <span className="inline-flex items-center gap-1 text-slate-200 font-medium">
                      <Hand className="w-3.5 h-3.5 text-sky-400" />
                      {report.confirmCount} Warga
                    </span>
                    <span className="inline-flex items-center gap-1">
                      <MessageSquare className="w-3.5 h-3.5 text-slate-400" />
                      {report.comments.length} Bukti
                    </span>
                    <span>• {report.timeAgo}</span>
                  </div>

                  <button
                    type="button"
                    onClick={() =>
                      onRequireApp({ reportId: report.id, title: report.title })
                    }
                    className="lg-btn-neutral px-3.5 py-1.5 text-xs font-semibold inline-flex items-center gap-1.5 cursor-pointer"
                  >
                    <Lock className="w-3 h-3 text-sky-400" />
                    <span>Detail & Validasi di App</span>
                  </button>
                </div>
              </article>
            );
          })}
        </div>
      )}
    </div>
  );
};
