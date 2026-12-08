import React, { useEffect, useState } from 'react';
import {
  apiGet,
  DJPK_TO_WILAYAH_PROV,
  SelectedDjpkScope,
} from '../lib/api';
import { ReportCategory } from '../data/regionsAndReports';
import { LiquidToggle } from './LiquidUI';
import {
  X,
  ShieldAlert,
  Sparkles,
  Lock,
  CheckCircle2,
  UploadCloud,
  ChevronLeft,
  AlertTriangle,
  HeartHandshake,
  KeyRound,
  Search,
} from 'lucide-react';

interface CreateReportModalProps {
  isOpen: boolean;
  onClose: () => void;
  defaultScope: SelectedDjpkScope;
  onReportCreated: () => void;
  onSwitchToSensitiveChannel: (tab: 'anak' | 'whistleblower') => void;
}

export const CreateReportModal: React.FC<CreateReportModalProps> = ({
  isOpen,
  onClose,
  defaultScope,
  onReportCreated,
  onSwitchToSensitiveChannel,
}) => {
  const [step, setStep] = useState<1 | 2 | 3>(1);
  const [agreedDisclaimer, setAgreedDisclaimer] = useState(true);

  const [provinces, setProvinces] = useState<{ code: string; name: string }[]>([]);
  const [pemdaList, setPemdaList] = useState<{ code: string; name: string }[]>([]);
  const [provCode, setProvCode] = useState<string>(
    defaultScope.provCode === '--' ? '10' : defaultScope.provCode
  );
  const [pemdaCode, setPemdaCode] = useState<string>(
    defaultScope.pemdaCode === '--' || defaultScope.pemdaCode === '00'
      ? '17'
      : defaultScope.pemdaCode
  );

  // Real Kemendagri Kecamatan & Kelurahan/Desa from wilayah.id
  const [districts, setDistricts] = useState<{ code: string; name: string }[]>([]);
  const [villages, setVillages] = useState<{ code: string; name: string }[]>([]);
  const [selectedDistrictCode, setSelectedDistrictCode] = useState('');
  const [kecamatanName, setKecamatanName] = useState('');
  const [kelurahanName, setKelurahanName] = useState('');

  // Live OpenStreetMap Nominatim Geocoding Search
  const [osmQuery, setOsmQuery] = useState('');
  const [osmResults, setOsmResults] = useState<{ placeId: number; displayName: string }[]>([]);

  const [category, setCategory] = useState<ReportCategory>('Infrastruktur');
  const [linkedAccount, setLinkedAccount] = useState('Belanja Modal');
  const [targetInstitution, setTargetInstitution] = useState('');
  const [title, setTitle] = useState('');
  const [chronology, setChronology] = useState('');
  const [evidenceLabel, setEvidenceLabel] = useState('Foto_Kondisi_Lapangan_2026.jpg');
  const [isAnonymous, setIsAnonymous] = useState(true);

  const [aiChecking, setAiChecking] = useState(false);
  const [aiWarning, setAiWarning] = useState<string | null>(null);

  useEffect(() => {
    if (!isOpen) return;
    apiGet<{ data: { code: string; name: string }[] }>('/api/live/djpk-provinces?year=2026')
      .then((r) => setProvinces(r.data))
      .catch(() => {});
  }, [isOpen]);

  useEffect(() => {
    if (defaultScope.provCode !== '--') {
      setProvCode(defaultScope.provCode);
      if (defaultScope.pemdaCode !== '--') {
        setPemdaCode(defaultScope.pemdaCode);
      }
    }
  }, [defaultScope.provCode, defaultScope.pemdaCode]);

  // Fetch DJPK Pemda for chosen province
  useEffect(() => {
    if (!isOpen || !provCode) return;
    apiGet<{ data: { code: string; name: string }[] }>(
      `/api/live/djpk-pemda?prov=${provCode}&year=2026`
    )
      .then((r) => {
        const valid = r.data.filter((x) => x.code !== '--');
        setPemdaList(valid);
        if (!valid.some((x) => x.code === pemdaCode) && valid[0]) {
          setPemdaCode(valid[0].code);
        }
      })
      .catch(() => {});
  }, [isOpen, provCode]);

  // Fetch Real Kecamatan from Kemendagri wilayah.id matching chosen Pemda
  useEffect(() => {
    if (!isOpen || !provCode || !pemdaList.length) return;
    const wilProv = DJPK_TO_WILAYAH_PROV[provCode];
    const currentPemda = pemdaList.find((p) => p.code === pemdaCode);
    if (!wilProv || !currentPemda) return;

    const cleanName = currentPemda.name
      .toLowerCase()
      .replace(/^kab\.\s*/, 'kabupaten ')
      .replace(/^provinsi\s*/, '')
      .trim();

    apiGet<{ data: { code: string; name: string }[] }>(
      `/api/live/wilayah?level=regencies&parent=${wilProv}`
    )
      .then((regs) => {
        const hit =
          regs.data.find((r) => r.name.toLowerCase() === cleanName) ||
          regs.data.find((r) =>
            r.name
              .toLowerCase()
              .includes(currentPemda.name.toLowerCase().replace(/^kab\.\s*|^kota\s*/i, ''))
          ) ||
          regs.data[0];
        if (!hit) return;
        return apiGet<{ data: { code: string; name: string }[] }>(
          `/api/live/wilayah?level=districts&parent=${hit.code}`
        );
      })
      .then((dists) => {
        if (dists?.data && dists.data.length > 0) {
          setDistricts(dists.data);
          setSelectedDistrictCode(dists.data[0].code);
          setKecamatanName(dists.data[0].name);
        } else {
          setDistricts([]);
        }
      })
      .catch(() => {});
  }, [isOpen, provCode, pemdaCode, pemdaList]);

  // Fetch Real Kelurahan / Desa when Kecamatan changes
  useEffect(() => {
    if (!isOpen || !selectedDistrictCode) {
      setVillages([]);
      return;
    }
    apiGet<{ data: { code: string; name: string }[] }>(
      `/api/live/wilayah?level=villages&parent=${selectedDistrictCode}`
    )
      .then((v) => {
        setVillages(v.data);
        if (v.data[0]) setKelurahanName(v.data[0].name);
      })
      .catch(() => {});
  }, [isOpen, selectedDistrictCode]);

  if (!isOpen) return null;

  const provObj = provinces.find((p) => p.code === provCode);
  const pemdaObj = pemdaList.find((p) => p.code === pemdaCode);

  const searchOsm = async () => {
    if (!osmQuery.trim()) return;
    try {
      const r = await apiGet<{ data: { placeId: number; displayName: string }[] }>(
        `/api/live/geocode?q=${encodeURIComponent(osmQuery + ' ' + (pemdaObj?.name || ''))}`
      );
      setOsmResults(r.data);
    } catch {
      setOsmResults([]);
    }
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setAiWarning(null);
    setAiChecking(true);

    try {
      const resp = await fetch('/api/reports', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          djpkProvCode: provCode,
          djpkPemdaCode: pemdaCode,
          wilayahCode: selectedDistrictCode,
          provinceName: provObj?.name || 'Indonesia',
          regionName: pemdaObj?.name || 'Daerah',
          kecamatan: kecamatanName || 'Pusat',
          kelurahan: kelurahanName || '-',
          category,
          linkedApbdAccount: linkedAccount,
          targetInstitution,
          title,
          chronology,
          isAnonymous,
          evidenceLabel,
        }),
      });

      const json = (await resp.json()) as { ok?: boolean; error?: string; code?: string };
      if (!resp.ok) {
        setAiWarning(json.error || 'Laporan ditahan oleh validasi AI.');
        setAiChecking(false);
        return;
      }

      setAiChecking(false);
      onReportCreated();
      setStep(1);
      setTitle('');
      setChronology('');
      setTargetInstitution('');
      setOsmQuery('');
      setOsmResults([]);
      onClose();
    } catch {
      setAiChecking(false);
      setAiWarning('Gagal menghubungi server lokal.');
    }
  };

  return (
    <div
      role="dialog"
      aria-modal="true"
      className="fixed inset-0 z-50 bg-black/70 backdrop-blur-md flex items-center justify-center p-3 sm:p-6 overflow-y-auto"
      onClick={onClose}
    >
      <div
        className="lg-surface rounded-[32px] max-w-xl w-full p-5 sm:p-7 space-y-5 my-auto"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-center justify-between">
          <div className="flex items-center gap-2">
            {step > 1 && (
              <button
                type="button"
                onClick={() => setStep((step - 1) as 1 | 2)}
                className="lg-circle-btn w-9 h-9 flex items-center justify-center text-slate-200 cursor-pointer"
              >
                <ChevronLeft className="w-4 h-4" />
              </button>
            )}
            <div>
              <div className="text-[11px] font-mono-code text-sky-400">LANGKAH {step} DARI 3</div>
              <h2 className="text-lg font-bold text-white">
                {step === 1 && 'Maklumat Open Sipil & Pilih Jalur'}
                {step === 2 && 'Wilayah Resmi 4-Tingkat & Akun SIKD'}
                {step === 3 && 'Kronologi, Bukti EXIF & Validasi AI Server'}
              </h2>
            </div>
          </div>

          <button
            type="button"
            onClick={onClose}
            className="lg-circle-btn w-9 h-9 flex items-center justify-center text-slate-300 hover:text-white cursor-pointer"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        {step === 1 && (
          <div className="space-y-4">
            <div className="lg-recessed rounded-3xl p-4 sm:p-5 space-y-3 border border-white/10">
              <div className="flex items-center gap-2 text-amber-300 font-bold text-sm">
                <ShieldAlert className="w-4 h-4 shrink-0" />
                <span>Peringatan & Hak Konstitusional Open Sipil</span>
              </div>
              <p className="text-xs sm:text-sm text-slate-300 leading-relaxed">
                Platform ini adalah <strong className="text-white">ruang terbuka milik sipil pembayar pajak</strong>. Setiap laporan akan ditautkan ke postur anggaran <strong>SIKD Kemenkeu</strong> daerah terkait dan divalidasi oleh mesin <strong>AI Anti-Buzzer & Anti-Doxing</strong>.
              </p>
              <LiquidToggle
                checked={agreedDisclaimer}
                onChange={setAgreedDisclaimer}
                label="Saya paham & melapor secara independen sebagai warga sipil"
              />
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              <button
                type="button"
                onClick={() => {
                  onClose();
                  onSwitchToSensitiveChannel('anak');
                }}
                className="lg-recessed rounded-2xl p-3.5 text-left hover:border-rose-400/40 transition cursor-pointer"
              >
                <div className="flex items-center gap-1.5 text-xs font-bold text-rose-300">
                  <HeartHandshake className="w-4 h-4" />
                  <span>Kasus Anak / Perundungan?</span>
                </div>
                <p className="text-[11px] text-slate-400 mt-1">
                  Gunakan Brankas Privat (Auto-Blur wajah & seragam SMP/SMA).
                </p>
              </button>

              <button
                type="button"
                onClick={() => {
                  onClose();
                  onSwitchToSensitiveChannel('whistleblower');
                }}
                className="lg-recessed rounded-2xl p-3.5 text-left hover:border-emerald-400/40 transition cursor-pointer"
              >
                <div className="flex items-center gap-1.5 text-xs font-bold text-emerald-300">
                  <KeyRound className="w-4 h-4" />
                  <span>Kasus Korupsi Berat?</span>
                </div>
                <p className="text-[11px] text-slate-400 mt-1">
                  Gunakan jalur Whistleblower Tanpa Akun dengan token SHA-256.
                </p>
              </button>
            </div>

            <div className="grid grid-cols-2 gap-3 pt-2">
              <button
                type="button"
                onClick={onClose}
                className="lg-btn-neutral py-2.5 text-sm font-semibold cursor-pointer"
              >
                Batal
              </button>
              <button
                type="button"
                disabled={!agreedDisclaimer}
                onClick={() => setStep(2)}
                className="lg-btn-blue py-2.5 text-sm font-bold cursor-pointer disabled:opacity-40"
              >
                Lanjut Lapor Publik
              </button>
            </div>
          </div>
        )}

        {step === 2 && (
          <div className="space-y-3.5">
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              <div className="space-y-1">
                <label className="text-xs font-medium text-slate-300">1. Provinsi (Live SIKD)</label>
                <select
                  value={provCode}
                  onChange={(e) => setProvCode(e.target.value)}
                  className="w-full lg-recessed rounded-2xl px-3 py-2 text-xs sm:text-sm text-white focus:outline-none"
                >
                  {provinces.map((p) => (
                    <option key={p.code} value={p.code} className="bg-[#181b23]">
                      {p.name}
                    </option>
                  ))}
                </select>
              </div>

              <div className="space-y-1">
                <label className="text-xs font-medium text-slate-300">2. Kab / Kota (Live SIKD)</label>
                <select
                  value={pemdaCode}
                  onChange={(e) => setPemdaCode(e.target.value)}
                  className="w-full lg-recessed rounded-2xl px-3 py-2 text-xs sm:text-sm text-white focus:outline-none"
                >
                  {pemdaList.map((pm) => (
                    <option key={pm.code} value={pm.code} className="bg-[#181b23]">
                      {pm.name}
                    </option>
                  ))}
                </select>
              </div>

              <div className="space-y-1">
                <label className="text-xs font-medium text-slate-300">
                  3. Kecamatan (Live Kemendagri)
                </label>
                {districts.length > 0 ? (
                  <select
                    value={selectedDistrictCode}
                    onChange={(e) => {
                      setSelectedDistrictCode(e.target.value);
                      const d = districts.find((x) => x.code === e.target.value);
                      if (d) setKecamatanName(d.name);
                    }}
                    className="w-full lg-recessed rounded-2xl px-3 py-2 text-xs sm:text-sm text-white focus:outline-none"
                  >
                    {districts.map((d) => (
                      <option key={d.code} value={d.code} className="bg-[#181b23]">
                        {d.name}
                      </option>
                    ))}
                  </select>
                ) : (
                  <input
                    type="text"
                    value={kecamatanName}
                    onChange={(e) => setKecamatanName(e.target.value)}
                    placeholder="Nama Kecamatan"
                    className="w-full lg-recessed rounded-2xl px-3 py-2 text-xs sm:text-sm text-white"
                  />
                )}
              </div>

              <div className="space-y-1">
                <label className="text-xs font-medium text-slate-300">
                  4. Desa / Kelurahan (Live Kemendagri)
                </label>
                {villages.length > 0 ? (
                  <select
                    value={kelurahanName}
                    onChange={(e) => setKelurahanName(e.target.value)}
                    className="w-full lg-recessed rounded-2xl px-3 py-2 text-xs sm:text-sm text-white focus:outline-none"
                  >
                    {villages.map((v) => (
                      <option key={v.code} value={v.name} className="bg-[#181b23]">
                        {v.name}
                      </option>
                    ))}
                  </select>
                ) : (
                  <input
                    type="text"
                    value={kelurahanName}
                    onChange={(e) => setKelurahanName(e.target.value)}
                    placeholder="Nama Kelurahan/Desa"
                    className="w-full lg-recessed rounded-2xl px-3 py-2 text-xs sm:text-sm text-white"
                  />
                )}
              </div>
            </div>

            {/* Optional Live OpenStreetMap Nominatim Pin Search */}
            <div className="space-y-1.5">
              <label className="text-xs font-medium text-slate-300">
                Verifikasi Titik Jalan / Gedung (Live OpenStreetMap)
              </label>
              <div className="flex items-center gap-2">
                <input
                  type="text"
                  value={osmQuery}
                  onChange={(e) => setOsmQuery(e.target.value)}
                  placeholder="Ketik nama jalan / puskesmas / taman..."
                  className="flex-1 lg-recessed rounded-2xl px-3.5 py-2 text-xs text-white"
                />
                <button
                  type="button"
                  onClick={searchOsm}
                  className="lg-btn-neutral px-3.5 py-2 text-xs font-semibold inline-flex items-center gap-1 cursor-pointer"
                >
                  <Search className="w-3.5 h-3.5" />
                  <span>Cek Peta</span>
                </button>
              </div>
              {osmResults.length > 0 && (
                <div className="lg-recessed rounded-2xl p-2 max-h-24 overflow-y-auto space-y-1">
                  {osmResults.map((o) => (
                    <button
                      key={o.placeId}
                      type="button"
                      onClick={() => {
                        setOsmQuery(o.displayName.split(',').slice(0, 2).join(','));
                        setOsmResults([]);
                      }}
                      className="w-full text-left text-[11px] text-sky-300 hover:bg-white/8 px-2 py-1 rounded-lg truncate cursor-pointer"
                    >
                      📍 {o.displayName}
                    </button>
                  ))}
                </div>
              )}
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              <div className="space-y-1">
                <label className="text-xs font-medium text-slate-300">Kategori Masalah</label>
                <select
                  value={category}
                  onChange={(e) => {
                    const c = e.target.value as ReportCategory;
                    setCategory(c);
                    setLinkedAccount(
                      c === 'Pungli & Layanan'
                        ? 'Belanja Pegawai'
                        : c === 'Lingkungan'
                        ? 'Belanja Barang dan Jasa'
                        : 'Belanja Modal'
                    );
                  }}
                  className="w-full lg-recessed rounded-2xl px-3 py-2 text-xs sm:text-sm text-white"
                >
                  {(
                    [
                      'Infrastruktur',
                      'Pungli & Layanan',
                      'Proyek & APBD',
                      'Lingkungan',
                      'Pendidikan & Kesehatan',
                    ] as ReportCategory[]
                  ).map((cat) => (
                    <option key={cat} value={cat} className="bg-[#181b23]">
                      {cat}
                    </option>
                  ))}
                </select>
              </div>

              <div className="space-y-1">
                <label className="text-xs font-medium text-slate-300">Tautkan Pos Akun SIKD</label>
                <select
                  value={linkedAccount}
                  onChange={(e) => setLinkedAccount(e.target.value)}
                  className="w-full lg-recessed rounded-2xl px-3 py-2 text-xs sm:text-sm text-amber-300"
                >
                  <option value="Belanja Modal" className="bg-[#181b23]">
                    Belanja Modal (Infrastruktur)
                  </option>
                  <option value="Belanja Barang dan Jasa" className="bg-[#181b23]">
                    Belanja Barang dan Jasa
                  </option>
                  <option value="Belanja Pegawai" className="bg-[#181b23]">
                    Belanja Pegawai (Layanan ASN)
                  </option>
                  <option value="Belanja Bantuan Sosial" className="bg-[#181b23]">
                    Belanja Bantuan Sosial
                  </option>
                </select>
              </div>
            </div>

            <div className="space-y-1">
              <label className="text-xs font-medium text-slate-300">
                Instansi / Dinas / Fasilitas Terkait
              </label>
              <input
                type="text"
                value={targetInstitution}
                onChange={(e) => setTargetInstitution(e.target.value)}
                placeholder={`Contoh: Dinas PU / Loket Layanan ${pemdaObj?.name || 'Daerah'}`}
                className="w-full lg-recessed rounded-2xl px-3.5 py-2 text-xs sm:text-sm text-white placeholder:text-slate-500"
              />
            </div>

            <div className="flex justify-end pt-1">
              <button
                type="button"
                onClick={() => setStep(3)}
                className="lg-btn-blue px-6 py-2.5 text-sm font-bold cursor-pointer"
              >
                Lanjut Isi Bukti
              </button>
            </div>
          </div>
        )}

        {step === 3 && (
          <form onSubmit={handleSubmit} className="space-y-4">
            <div className="space-y-1.5">
              <label className="text-xs font-medium text-slate-300">Judul Laporan</label>
              <input
                type="text"
                required
                value={title}
                onChange={(e) => setTitle(e.target.value)}
                placeholder="Tulis inti masalah di lokasi tersebut secara lugas..."
                className="w-full lg-recessed rounded-2xl px-3.5 py-2.5 text-sm text-white placeholder:text-slate-500 focus:outline-none"
              />
            </div>

            <div className="space-y-1.5">
              <label className="text-xs font-medium text-slate-300">Kronologi Fakta & Evaluasi Sipil</label>
              <textarea
                rows={3}
                required
                value={chronology}
                onChange={(e) => setChronology(e.target.value)}
                placeholder="Jelaskan kondisi lapangan, kapan terjadi, dan dampaknya bagi warga..."
                className="w-full lg-recessed rounded-2xl p-3.5 text-sm text-white placeholder:text-slate-500 focus:outline-none"
              />
            </div>

            <div className="lg-recessed rounded-2xl p-3.5 flex items-center justify-between gap-2">
              <div className="flex items-center gap-2.5 flex-1 min-w-0">
                <UploadCloud className="w-5 h-5 text-sky-400 shrink-0" />
                <div className="flex-1 min-w-0">
                  <input
                    type="text"
                    value={evidenceLabel}
                    onChange={(e) => setEvidenceLabel(e.target.value)}
                    className="w-full bg-transparent text-xs font-medium text-white truncate focus:outline-none"
                  />
                  <div className="text-[11px] text-emerald-300 flex items-center gap-1">
                    <Lock className="w-3 h-3 shrink-0" />
                    <span className="truncate">Metadata GPS & Seri HP dihapus otomatis oleh server</span>
                  </div>
                </div>
              </div>
              <span className="text-[10px] font-mono-code px-2.5 py-1 rounded-full bg-emerald-500/15 text-emerald-300 shrink-0">
                EXIF CLEAN
              </span>
            </div>

            {aiWarning && (
              <div className="rounded-2xl p-3.5 bg-amber-500/15 border border-amber-400/35 flex items-start gap-2.5 text-xs text-amber-200">
                <AlertTriangle className="w-4 h-4 text-amber-400 shrink-0 mt-0.5" />
                <div className="space-y-2">
                  <p>{aiWarning}</p>
                  {aiWarning.includes('Ruang Anak') && (
                    <button
                      type="button"
                      onClick={() => {
                        onClose();
                        onSwitchToSensitiveChannel('anak');
                      }}
                      className="lg-btn-blue px-3.5 py-1 text-xs font-bold cursor-pointer"
                    >
                      Pindah ke Ruang Anak Privat
                    </button>
                  )}
                </div>
              </div>
            )}

            <div className="flex flex-wrap items-center justify-between gap-3 pt-1">
              <LiquidToggle
                checked={isAnonymous}
                onChange={setIsAnonymous}
                label={isAnonymous ? 'Tampil Anonim di Publik' : 'Tampilkan Nama Saya'}
              />

              <button
                type="submit"
                disabled={aiChecking}
                className="lg-btn-blue px-6 py-2.5 text-sm font-bold inline-flex items-center gap-2 cursor-pointer disabled:opacity-60"
              >
                {aiChecking ? (
                  <>
                    <Sparkles className="w-4 h-4 animate-spin" />
                    <span>Validasi AI & Simpan SQLite...</span>
                  </>
                ) : (
                  <>
                    <CheckCircle2 className="w-4 h-4" />
                    <span>Tayangkan Laporan</span>
                  </>
                )}
              </button>
            </div>
          </form>
        )}
      </div>
    </div>
  );
};

export const DisclaimerModal: React.FC<{ isOpen: boolean; onClose: () => void }> = ({
  isOpen,
  onClose,
}) => {
  if (!isOpen) return null;

  return (
    <div
      role="dialog"
      aria-modal="true"
      className="fixed inset-0 z-50 bg-black/65 backdrop-blur-md flex items-center justify-center p-4"
      onClick={onClose}
    >
      <div
        className="lg-surface rounded-[30px] max-w-md w-full p-6 space-y-4"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="space-y-1.5">
          <h3 className="text-lg font-bold text-white">Maklumat & Sumber Data Open Sipil</h3>
          <p className="text-xs sm:text-sm text-slate-300 leading-relaxed">
            Open Sipil adalah platform partisipasi warga independen (<strong>oleh sipil, untuk sipil</strong>) yang menggabungkan suara warga dengan sumber data publik resmi secara real-time:
          </p>
          <ul className="text-xs text-slate-300 space-y-1.5 pt-2 list-disc pl-4">
            <li><strong>SIKD DJPK Kemenkeu RI:</strong> Postur & realisasi APBD serta Transfer ke Daerah (TKDD/APBN & Dana Desa) live untuk 38 Provinsi & 514 Kab/Kota.</li>
            <li><strong>World Bank Open Data API:</strong> Indikator makro fiskal & pendidikan Indonesia.</li>
            <li><strong>Kemendagri Wilayah & OpenStreetMap:</strong> Direktori resmi Kecamatan/Desa & titik koordinat jalan.</li>
            <li><strong>BMKG TEWS & Open-Meteo:</strong> Telemetri gempa & curah hujan wilayah real-time.</li>
          </ul>
        </div>

        <div className="grid grid-cols-2 gap-3 pt-2">
          <button
            type="button"
            onClick={onClose}
            className="lg-btn-neutral py-2.5 text-sm font-semibold cursor-pointer"
          >
            Tutup
          </button>
          <button
            type="button"
            onClick={onClose}
            className="lg-btn-blue py-2.5 text-sm font-bold cursor-pointer"
          >
            Setuju & Lanjutkan
          </button>
        </div>
      </div>
    </div>
  );
};
