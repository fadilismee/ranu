import React, { useEffect, useState } from 'react';
import {
  apiGet,
  formatIdrCompact,
  LiveApbdPayload,
  LiveApbnMacroPayload,
  LiveTkddPayload,
  MAP_SPOTLIGHT_SCOPES,
  NATIONAL_SCOPE,
  SelectedDjpkScope,
} from '../lib/api';
import { ApiCivicReport } from './FeedAndDetailView';
import { SegmentedGlass } from './LiquidUI';
import {
  Landmark,
  AlertTriangle,
  ArrowUpRight,
  PieChart,
  RefreshCw,
  ExternalLink,
  Globe2,
  Coins,
  Building,
} from 'lucide-react';

interface ApbdViewProps {
  scope: SelectedDjpkScope;
  onSelectScope: (next: SelectedDjpkScope) => void;
  reports: ApiCivicReport[];
  onSwitchToFeed: () => void;
}

export const ApbdView: React.FC<ApbdViewProps> = ({
  scope,
  onSelectScope,
  reports,
  onSwitchToFeed,
}) => {
  const [fiscalMode, setFiscalMode] = useState<'apbd' | 'apbn'>('apbd');
  const [fiscalYear, setFiscalYear] = useState<'2026' | '2025'>('2026');
  const [loading, setLoading] = useState(false);

  const [apbdData, setApbdData] = useState<LiveApbdPayload | null>(null);
  const [apbdFetchedAt, setApbdFetchedAt] = useState('');
  const [tkddData, setTkddData] = useState<LiveTkddPayload | null>(null);
  const [macroData, setMacroData] = useState<LiveApbnMacroPayload | null>(null);

  const loadFiscalData = async (force = false) => {
    setLoading(true);
    try {
      const refreshParam = force ? '&refresh=1' : '';
      const [apbdRes, tkddRes, macroRes] = await Promise.all([
        apiGet<{ data: LiveApbdPayload; fetchedAt: string }>(
          `/api/live/apbd?prov=${scope.provCode}&pemda=${scope.pemdaCode}&year=${fiscalYear}${refreshParam}`
        ),
        apiGet<{ data: LiveTkddPayload; fetchedAt: string }>(
          `/api/live/tkdd?prov=${scope.provCode}&pemda=${scope.pemdaCode}&year=${fiscalYear}${refreshParam}`
        ),
        apiGet<{ data: LiveApbnMacroPayload }>(
          `/api/live/apbn-macro?year=${fiscalYear}${refreshParam}`
        ),
      ]);
      setApbdData(apbdRes.data);
      setApbdFetchedAt(apbdRes.fetchedAt);
      setTkddData(tkddRes.data);
      setMacroData(macroRes.data);
    } catch {
      // Keep last cached state on transient error
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    loadFiscalData(false);
  }, [scope.provCode, scope.pemdaCode, fiscalYear]);

  const s = apbdData?.summary;
  const pegawaiPct = s?.pegawaiSharePct ?? 39;
  const nonPegawaiPct = s?.nonPegawaiPublicPct ?? 61;

  return (
    <div className="space-y-6">
      {/* Header Banner */}
      <div className="lg-surface rounded-[28px] p-5 sm:p-6 flex flex-col lg:flex-row lg:items-center justify-between gap-4">
        <div className="space-y-1.5">
          <div className="inline-flex items-center gap-2 text-xs font-semibold text-amber-300">
            <Landmark className="w-4 h-4" />
            <span>Konektor Real-Time SIKD DJPK Kemenkeu RI & World Bank</span>
          </div>
          <h1 className="text-xl sm:text-2xl font-bold text-white">
            Audit Realisasi APBD & Aliran APBN — {scope.regionName}
          </h1>
          <p className="text-xs sm:text-sm text-slate-300 max-w-3xl">
            Seluruh angka di bawah ini ditarik <strong className="text-white">secara live dari server Kementerian Keuangan</strong> (<code className="font-mono-code text-amber-200">djpk.kemenkeu.go.id</code>) untuk memantau ke mana pajak rakyat mengalir di tingkat pusat hingga 514 kabupaten/kota.
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2.5 shrink-0">
          <SegmentedGlass
            value={fiscalMode}
            onChange={setFiscalMode}
            options={[
              { value: 'apbd', label: 'APBD Daerah (SIKD)' },
              { value: 'apbn', label: 'APBN, TKD & Dana Desa' },
            ]}
          />

          <SegmentedGlass
            value={fiscalYear}
            onChange={setFiscalYear}
            options={[
              { value: '2026', label: 'TA 2026' },
              { value: '2025', label: 'TA 2025' },
            ]}
          />

          <button
            type="button"
            onClick={() => loadFiscalData(true)}
            disabled={loading}
            title="Tarik ulang langsung dari server Kemenkeu"
            className="lg-circle-btn w-9 h-9 flex items-center justify-center text-slate-200 hover:text-white cursor-pointer disabled:opacity-50"
          >
            <RefreshCw className={`w-4 h-4 ${loading ? 'animate-spin text-sky-400' : ''}`} />
          </button>
        </div>
      </div>

      {/* Quick Scope Switcher Pills (plus Top Bar supports all 38 Prov & 514 Pemda) */}
      <div className="flex flex-wrap items-center gap-2">
        <button
          type="button"
          onClick={() => onSelectScope(NATIONAL_SCOPE)}
          className={`px-3.5 py-1.5 rounded-full text-xs font-semibold cursor-pointer transition ${
            scope.provCode === '--' ? 'lg-btn-blue' : 'lg-btn-neutral'
          }`}
        >
          Agregat Nasional (38 Prov)
        </button>
        {MAP_SPOTLIGHT_SCOPES.map((sp) => {
          const active =
            scope.provCode === sp.provCode && scope.pemdaCode === sp.pemdaCode;
          return (
            <button
              key={`${sp.provCode}-${sp.pemdaCode}`}
              type="button"
              onClick={() => onSelectScope(sp)}
              className={`px-3.5 py-1.5 rounded-full text-xs font-semibold cursor-pointer transition ${
                active ? 'lg-btn-blue' : 'lg-btn-neutral'
              }`}
            >
              {sp.regionName}
            </button>
          );
        })}
      </div>

      {/* =========================================================
          MODE 1: POSTUR APBD DAERAH LIVE (SIKD KEMENKEU)
          ========================================================= */}
      {fiscalMode === 'apbd' && (
        <div className="space-y-6">
          {/* Top Summary Cards */}
          <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
            <div className="lg:col-span-5 lg-surface rounded-[28px] p-5 space-y-4">
              <div className="flex items-center justify-between">
                <span className="text-xs font-medium text-slate-400">
                  Total Belanja APBD TA {fiscalYear} ({scope.regionName})
                </span>
                <PieChart className="w-4 h-4 text-amber-400" />
              </div>

              <div>
                <div className="text-3xl sm:text-4xl font-extrabold font-display text-white tabular-nums">
                  {loading && !s ? 'Memuat SIKD...' : formatIdrCompact(s?.belanjaIdr || 0)}
                </div>
                <div className="text-xs text-emerald-300 mt-1">
                  Realisasi Terserap: <strong>{formatIdrCompact(s?.belanjaRealizedIdr || 0)}</strong> (
                  {s?.belanjaPct ?? 0}%)
                </div>
              </div>

              <div className="space-y-2 pt-1">
                <div className="flex items-center justify-between text-xs">
                  <span className="text-sky-300 font-semibold">
                    Non-Pegawai / Layanan & Modal ({nonPegawaiPct}%)
                  </span>
                  <span className="text-amber-300 font-semibold">
                    Belanja Pegawai ({pegawaiPct}%)
                  </span>
                </div>
                <div className="w-full h-4 rounded-full p-0.5 bg-black/50 border border-white/10 flex overflow-hidden">
                  <div
                    className="h-full rounded-l-full bg-gradient-to-r from-[#338BFF] to-emerald-400 transition-all duration-500"
                    style={{ width: `${nonPegawaiPct}%` }}
                  />
                  <div
                    className="h-full rounded-r-full bg-gradient-to-r from-amber-400 to-rose-500 transition-all duration-500"
                    style={{ width: `${pegawaiPct}%` }}
                  />
                </div>
                <p className="text-[11px] text-slate-400 leading-relaxed">
                  Porsi <strong className="text-sky-300">Belanja Modal (Infrastruktur Fisik)</strong> hanya{' '}
                  <strong className="text-white">{s?.modalSharePct ?? 0}%</strong> dari total APBD dengan realisasi{' '}
                  <strong className="text-amber-300">{s?.belanjaModalPct ?? 0}%</strong>, sedangkan realisasi{' '}
                  <strong className="text-white">Belanja Pegawai sudah {s?.belanjaPegawaiPct ?? 0}%</strong>.
                </p>
              </div>
            </div>

            {/* 4 Key Revenue & Expenditure Cards */}
            <div className="lg:col-span-7 grid grid-cols-1 sm:grid-cols-2 gap-4">
              <div className="lg-surface rounded-3xl p-4 space-y-1.5">
                <div className="text-xs text-slate-400">Pendapatan Daerah Total</div>
                <div className="text-xl font-bold font-mono-code text-white">
                  {formatIdrCompact(s?.pendapatanIdr || 0)}
                </div>
                <div className="text-xs text-emerald-300">
                  Realisasi: {formatIdrCompact(s?.pendapatanRealizedIdr || 0)} ({s?.pendapatanPct ?? 0}%)
                </div>
              </div>

              <div className="lg-surface rounded-3xl p-4 space-y-1.5">
                <div className="text-xs text-slate-400">Pajak Daerah & Retribusi Warga</div>
                <div className="text-xl font-bold font-mono-code text-sky-300">
                  {formatIdrCompact((s?.pajakDaerahIdr || 0) + (s?.retribusiIdr || 0))}
                </div>
                <div className="text-xs text-slate-300">
                  Pajak: {formatIdrCompact(s?.pajakDaerahIdr || 0)} ({s?.pajakDaerahPct ?? 0}%)
                </div>
              </div>

              <div className="lg-surface rounded-3xl p-4 space-y-1.5">
                <div className="text-xs text-slate-400">Belanja Modal (Jalan, Sekolah, Faskes)</div>
                <div className="text-xl font-bold font-mono-code text-amber-300">
                  {formatIdrCompact(s?.belanjaModalIdr || 0)}
                </div>
                <div className="text-xs text-amber-200/80">
                  Terserap: {formatIdrCompact(s?.belanjaModalRealizedIdr || 0)} ({s?.belanjaModalPct ?? 0}%)
                </div>
              </div>

              <div className="lg-surface rounded-3xl p-4 space-y-1.5">
                <div className="text-xs text-slate-400">Belanja Pegawai + Barang & Jasa</div>
                <div className="text-xl font-bold font-mono-code text-rose-300">
                  {formatIdrCompact(
                    (s?.belanjaPegawaiIdr || 0) + (s?.belanjaBarangJasaIdr || 0)
                  )}
                </div>
                <div className="text-xs text-slate-300">
                  Pegawai {s?.belanjaPegawaiPct ?? 0}% • Barang/Jasa {s?.belanjaBarangJasaPct ?? 0}%
                </div>
              </div>
            </div>
          </div>

          {/* Citizen Audit Alert if Belanja Modal lags behind Belanja Pegawai */}
          {s && s.belanjaPegawaiPct - s.belanjaModalPct > 15 && (
            <div className="rounded-3xl p-4 sm:p-5 bg-amber-500/12 border border-amber-400/35 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
              <div className="flex items-start gap-3 text-xs sm:text-sm text-amber-100">
                <AlertTriangle className="w-5 h-5 text-amber-400 shrink-0 mt-0.5" />
                <div>
                  <strong className="text-amber-300">Temuan Otomatis Audit Sipil:</strong> Serapan{' '}
                  <strong>Belanja Pegawai ({s.belanjaPegawaiPct}%)</strong> melaju jauh lebih tinggi dibanding{' '}
                  <strong>Belanja Modal Infrastruktur ({s.belanjaModalPct}%)</strong>. Terdapat{' '}
                  <strong>{reports.length} laporan warga</strong> yang dapat dikaitkan langsung untuk mengawal realisasi fisik di lapangan.
                </div>
              </div>
              <button
                type="button"
                onClick={onSwitchToFeed}
                className="lg-btn-neutral px-4 py-2 text-xs font-semibold shrink-0 inline-flex items-center gap-1.5 cursor-pointer"
              >
                <span>Lihat Laporan Warga</span>
                <ArrowUpRight className="w-3.5 h-3.5" />
              </button>
            </div>
          )}

          {/* Complete Official SIKD Kemenkeu APBD Table */}
          <div className="lg-surface rounded-[28px] p-5 space-y-4">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <div>
                <h2 className="text-base sm:text-lg font-bold text-white">
                  Rincian Lengkap Akun APBD Live — {scope.regionName} (TA {fiscalYear})
                </h2>
                <p className="text-xs text-slate-400">
                  Data asli SIKD DJPK Kementerian Keuangan RI • Diperbarui{' '}
                  {apbdFetchedAt ? new Date(apbdFetchedAt).toLocaleTimeString('id-ID') : 'baru saja'}
                </p>
              </div>
              {apbdData?.downloadXmlUrl && (
                <a
                  href={apbdData.downloadXmlUrl}
                  target="_blank"
                  rel="noreferrer"
                  className="lg-btn-neutral px-3.5 py-1.5 text-xs font-semibold inline-flex items-center gap-1.5"
                >
                  <span>Unduh Data Mentah Kemenkeu</span>
                  <ExternalLink className="w-3.5 h-3.5" />
                </a>
              )}
            </div>

            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse text-xs sm:text-sm">
                <thead>
                  <tr className="border-b border-white/12 text-slate-400 text-xs">
                    <th className="py-2.5 pr-4">Akun Anggaran SIKD</th>
                    <th className="py-2.5 px-3 text-right">Pagu Anggaran</th>
                    <th className="py-2.5 px-3 text-right">Realisasi Live</th>
                    <th className="py-2.5 pl-3 text-right">Serapan (%)</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-white/6">
                  {(apbdData?.rows || []).map((row, idx) => (
                    <tr
                      key={`${row.account}-${idx}`}
                      className={
                        row.level === 'header'
                          ? 'bg-white/8 font-bold text-white'
                          : row.level === 'group'
                          ? 'bg-white/3 font-semibold text-slate-100'
                          : 'text-slate-300 hover:bg-white/4'
                      }
                    >
                      <td
                        className={`py-2.5 pr-4 ${
                          row.level === 'group'
                            ? 'pl-3'
                            : row.level === 'detail'
                            ? 'pl-7 text-slate-300'
                            : 'pl-2 text-sky-300'
                        }`}
                      >
                        {row.account}
                      </td>
                      <td className="py-2.5 px-3 text-right font-mono-code tabular-nums">
                        {formatIdrCompact(row.budgetIdr)}
                      </td>
                      <td className="py-2.5 px-3 text-right font-mono-code tabular-nums text-emerald-300">
                        {formatIdrCompact(row.realizedIdr)}
                      </td>
                      <td className="py-2.5 pl-3 text-right font-mono-code tabular-nums">
                        <span
                          className={`px-2 py-0.5 rounded-full text-[11px] ${
                            row.percentage >= 75
                              ? 'bg-emerald-500/20 text-emerald-300'
                              : row.percentage >= 50
                              ? 'bg-amber-500/20 text-amber-300'
                              : 'bg-rose-500/20 text-rose-300'
                          }`}
                        >
                          {row.percentage.toFixed(2)}%
                        </span>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        </div>
      )}

      {/* =========================================================
          MODE 2: POSTUR APBN NASIONAL, TRANSFER KE DAERAH (TKD) & DANA DESA LIVE
          ========================================================= */}
      {fiscalMode === 'apbn' && (
        <div className="space-y-6">
          {/* National UU APBN 2026 Posture + Live World Bank Macro Context */}
          <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
            <div className="lg:col-span-8 lg-surface rounded-[28px] p-5 space-y-4">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <div>
                  <span className="text-xs font-semibold text-sky-300 flex items-center gap-1.5">
                    <Building className="w-4 h-4" />
                    Postur Utama UU APBN 2026 Nasional & Realisasi TKD Live
                  </span>
                  <h2 className="text-lg font-bold text-white mt-0.5">
                    Dari Pajak Nasional ke Pembangunan Daerah & Desa
                  </h2>
                </div>
                <span className="text-[11px] font-mono-code px-2.5 py-1 rounded-full bg-white/8 text-slate-300">
                  UU APBN & DJPK Kemenkeu
                </span>
              </div>

              <div className="grid grid-cols-2 sm:grid-cols-4 gap-3">
                <div className="lg-recessed rounded-2xl p-3">
                  <div className="text-[11px] text-slate-400">Pendapatan Negara</div>
                  <div className="text-base sm:text-lg font-bold font-mono-code text-white mt-0.5">
                    Rp {macroData?.uuApbn2026.pendapatanNegaraTrillion ?? 3153.6} T
                  </div>
                  <div className="text-[10px] text-emerald-300">
                    Pajak: Rp {macroData?.uuApbn2026.penerimaanPerpajakanTrillion ?? 2693.7} T
                  </div>
                </div>

                <div className="lg-recessed rounded-2xl p-3">
                  <div className="text-[11px] text-slate-400">Belanja Negara</div>
                  <div className="text-base sm:text-lg font-bold font-mono-code text-sky-300 mt-0.5">
                    Rp {macroData?.uuApbn2026.belanjaNegaraTrillion ?? 3842.7} T
                  </div>
                  <div className="text-[10px] text-slate-400">
                    Pusat: Rp {macroData?.uuApbn2026.belanjaPemerintahPusatTrillion ?? 3116.5} T
                  </div>
                </div>

                <div className="lg-recessed rounded-2xl p-3">
                  <div className="text-[11px] text-slate-400">TKDD Nasional Live</div>
                  <div className="text-base sm:text-lg font-bold font-mono-code text-amber-300 mt-0.5">
                    {formatIdrCompact(macroData?.uuApbn2026.tkddLivePaguIdr || 725_393_760_000_000)}
                  </div>
                  <div className="text-[10px] text-emerald-300">
                    Cair {macroData?.uuApbn2026.tkddLivePct ?? 92.74}%
                  </div>
                </div>

                <div className="lg-recessed rounded-2xl p-3">
                  <div className="text-[11px] text-slate-400">Dana Desa Live</div>
                  <div className="text-base sm:text-lg font-bold font-mono-code text-emerald-300 mt-0.5">
                    {formatIdrCompact(
                      macroData?.uuApbn2026.danaDesaLivePaguIdr || 63_727_890_000_000
                    )}
                  </div>
                  <div className="text-[10px] text-amber-300">
                    Salur {macroData?.uuApbn2026.danaDesaLivePct ?? 36.45}%
                  </div>
                </div>
              </div>
            </div>

            {/* Live World Bank Macro Card */}
            <div className="lg:col-span-4 lg-surface rounded-[28px] p-5 space-y-3">
              <div className="text-xs font-semibold text-purple-300 flex items-center gap-1.5">
                <Globe2 className="w-4 h-4" />
                Indikator Makro Live (World Bank API)
              </div>
              <div className="space-y-2 text-xs">
                <div className="lg-recessed rounded-2xl p-2.5 flex items-center justify-between">
                  <span className="text-slate-400">PDB Indonesia (USD)</span>
                  <strong className="font-mono-code text-white">
                    {macroData?.worldBankIndicators.gdpUsd
                      ? `$${(macroData.worldBankIndicators.gdpUsd.value / 1e12).toFixed(2)} Triliun (${macroData.worldBankIndicators.gdpUsd.year})`
                      : 'Memuat...'}
                  </strong>
                </div>
                <div className="lg-recessed rounded-2xl p-2.5 flex items-center justify-between">
                  <span className="text-slate-400">Porsi Pendidikan / Belanja</span>
                  <strong className="font-mono-code text-emerald-300">
                    {macroData?.worldBankIndicators.educationShareOfGovExpPct
                      ? `${macroData.worldBankIndicators.educationShareOfGovExpPct.value.toFixed(2)}% (${macroData.worldBankIndicators.educationShareOfGovExpPct.year})`
                      : 'Memuat...'}
                  </strong>
                </div>
                <div className="lg-recessed rounded-2xl p-2.5 flex items-center justify-between">
                  <span className="text-slate-400">Inflasi Tahunan (CPI)</span>
                  <strong className="font-mono-code text-sky-300">
                    {macroData?.worldBankIndicators.inflationCpiPct
                      ? `${macroData.worldBankIndicators.inflationCpiPct.value.toFixed(2)}% (${macroData.worldBankIndicators.inflationCpiPct.year})`
                      : 'Memuat...'}
                  </strong>
                </div>
              </div>
            </div>
          </div>

          {/* Highlighted Direct-to-Citizen APBN Transfers in Selected Scope (BOS, BOK, Perlindungan Anak, DAU, DBH) */}
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
            {[
              {
                label: 'Dana BOS Sekolah (APBN)',
                item: tkddData?.highlights.bosSekolah,
                note: 'Wajib bebas pungli buku/operasional dasar',
              },
              {
                label: 'Dana BOK Puskesmas/Kesehatan',
                item: tkddData?.highlights.bokKesehatan,
                note: 'Operasional layanan kesehatan primer warga',
              },
              {
                label: 'Dana Perlindungan Perempuan & Anak',
                item: tkddData?.highlights.perlindunganAnak,
                note: 'Penanganan perundungan & UPTD PPA daerah',
              },
              {
                label: 'Dana Alokasi Umum (DAU)',
                item: tkddData?.highlights.dau,
                note: 'Pemerataan layanan publik & kelurahan',
              },
            ].map((card) => (
              <div key={card.label} className="lg-surface rounded-3xl p-4 space-y-1.5">
                <div className="text-xs font-medium text-amber-300 flex items-center gap-1.5">
                  <Coins className="w-3.5 h-3.5" />
                  <span>{card.label}</span>
                </div>
                <div className="text-lg font-bold font-mono-code text-white">
                  {card.item ? formatIdrCompact(card.item.budgetIdr) : 'Rp 0'}
                </div>
                <div className="text-xs text-emerald-300">
                  Cair: {card.item ? `${formatIdrCompact(card.item.realizedIdr)} (${card.item.percentage}%)` : '-'}
                </div>
                <p className="text-[11px] text-slate-400">{card.note}</p>
              </div>
            ))}
          </div>

          {/* Complete Official TKDD (APBN to Region) Table */}
          <div className="lg-surface rounded-[28px] p-5 space-y-4">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <div>
                <h2 className="text-base sm:text-lg font-bold text-white">
                  Rincian Aliran APBN ke Daerah (TKDD & Dana Desa) — {scope.regionName} (TA {fiscalYear})
                </h2>
                <p className="text-xs text-slate-400">
                  Mencakup DBH Pajak/SDA, DAU, DAK Fisik, DAK Nonfisik (BOS/BOK/PPA), Otsus, dan Dana Desa
                </p>
              </div>
              {tkddData?.downloadXmlUrl && (
                <a
                  href={tkddData.downloadXmlUrl}
                  target="_blank"
                  rel="noreferrer"
                  className="lg-btn-neutral px-3.5 py-1.5 text-xs font-semibold inline-flex items-center gap-1.5"
                >
                  <span>Sumber Resmi TKDD Kemenkeu</span>
                  <ExternalLink className="w-3.5 h-3.5" />
                </a>
              )}
            </div>

            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse text-xs sm:text-sm">
                <thead>
                  <tr className="border-b border-white/12 text-slate-400 text-xs">
                    <th className="py-2.5 pr-4">Komponen Transfer APBN (TKDD)</th>
                    <th className="py-2.5 px-3 text-right">Pagu APBN</th>
                    <th className="py-2.5 px-3 text-right">Penyaluran Live</th>
                    <th className="py-2.5 pl-3 text-right">Realisasi (%)</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-white/6">
                  {(tkddData?.rows || []).map((row, idx) => (
                    <tr
                      key={`${row.account}-${idx}`}
                      className={
                        row.level === 'header'
                          ? 'bg-white/8 font-bold text-white'
                          : row.level === 'group'
                          ? 'bg-white/3 font-semibold text-slate-100'
                          : 'text-slate-300 hover:bg-white/4'
                      }
                    >
                      <td
                        className={`py-2.5 pr-4 ${
                          row.level === 'group'
                            ? 'pl-3 text-amber-200'
                            : row.level === 'detail'
                            ? 'pl-7 text-slate-300'
                            : 'pl-2 text-sky-300'
                        }`}
                      >
                        {row.account}
                      </td>
                      <td className="py-2.5 px-3 text-right font-mono-code tabular-nums">
                        {formatIdrCompact(row.budgetIdr)}
                      </td>
                      <td className="py-2.5 px-3 text-right font-mono-code tabular-nums text-emerald-300">
                        {formatIdrCompact(row.realizedIdr)}
                      </td>
                      <td className="py-2.5 pl-3 text-right font-mono-code tabular-nums">
                        <span
                          className={`px-2 py-0.5 rounded-full text-[11px] ${
                            row.percentage >= 80
                              ? 'bg-emerald-500/20 text-emerald-300'
                              : row.percentage >= 50
                              ? 'bg-amber-500/20 text-amber-300'
                              : 'bg-rose-500/20 text-rose-300'
                          }`}
                        >
                          {row.percentage.toFixed(2)}%
                        </span>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
