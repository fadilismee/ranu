import React, { useEffect, useState } from 'react';
import { apiGet, SelectedDjpkScope } from '../lib/api';
import { AiTransparencyLog } from '../data/regionsAndReports';
import {
  KeyRound,
  ShieldCheck,
  Copy,
  Check,
  Search,
  Lock,
  FileWarning,
  Cpu,
  RefreshCw,
  BotOff,
  EyeOff,
  CheckCircle2,
} from 'lucide-react';

interface WbCaseRecord {
  code: string;
  region: string;
  title: string;
  createdAt: string;
  status: string;
  verifierMessages: { sender: 'Verifikator' | 'Pelapor'; text: string; time: string }[];
}

export const WhistleblowerView: React.FC<{ scope: SelectedDjpkScope }> = ({ scope }) => {
  const [regionName, setRegionName] = useState(
    scope.provCode === '--' ? 'Kota Bandung' : scope.regionName
  );
  const [title, setTitle] = useState('');
  const [secretDetail, setSecretDetail] = useState('');
  const [generatedCode, setGeneratedCode] = useState<string | null>(null);
  const [copied, setCopied] = useState(false);
  const [submitting, setSubmitting] = useState(false);

  const [lookupInput, setLookupInput] = useState('OS-WB-7K9P-44MX');
  const [matchedCase, setMatchedCase] = useState<WbCaseRecord | null>(null);
  const [lookupError, setLookupError] = useState(false);
  const [replyText, setReplyText] = useState('');

  useEffect(() => {
    if (scope.provCode !== '--') {
      setRegionName(scope.regionName);
    }
  }, [scope.provCode, scope.regionName]);

  const lookupCode = async (codeToQuery: string) => {
    const clean = codeToQuery.trim().toUpperCase();
    if (!clean) {
      setMatchedCase(null);
      return;
    }
    try {
      const res = await apiGet<{ data: WbCaseRecord }>(
        `/api/whistleblower/${encodeURIComponent(clean)}`
      );
      setMatchedCase(res.data);
      setLookupError(false);
    } catch {
      setMatchedCase(null);
      setLookupError(true);
    }
  };

  useEffect(() => {
    lookupCode(lookupInput);
  }, []);

  const handleCreateWb = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!title.trim() || !secretDetail.trim()) return;
    setSubmitting(true);
    try {
      const resp = await fetch('/api/whistleblower', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          regionName: regionName.trim() || 'Nasional',
          title: title.trim(),
          secretDetail: secretDetail.trim(),
        }),
      });
      const json = (await resp.json()) as { code: string };
      if (json.code) {
        setGeneratedCode(json.code);
        setLookupInput(json.code);
        await lookupCode(json.code);
        setTitle('');
        setSecretDetail('');
      }
    } finally {
      setSubmitting(false);
    }
  };

  const handleCopy = (code: string) => {
    navigator.clipboard?.writeText(code);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  };

  const handleSendReply = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!matchedCase || !replyText.trim()) return;
    await fetch(`/api/whistleblower/${encodeURIComponent(matchedCase.code)}/reply`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ text: replyText.trim() }),
    });
    setReplyText('');
    await lookupCode(matchedCase.code);
  };

  return (
    <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
      <div className="lg:col-span-7 lg-surface rounded-[28px] p-5 sm:p-6 space-y-5">
        <div className="space-y-1.5">
          <div className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-xs font-semibold bg-emerald-500/20 text-emerald-300 border border-emerald-400/35">
            <KeyRound className="w-3.5 h-3.5" />
            <span>Zero-Trace Whistleblower (SHA-256 SQLite Vault)</span>
          </div>
          <h1 className="text-xl sm:text-2xl font-bold text-white">
            Bongkar Penyelewengan Daerah Tanpa Akun & Tanpa Jejak
          </h1>
          <p className="text-xs sm:text-sm text-slate-300 leading-relaxed">
            Database hanya menyimpan <strong>hash SHA-256</strong> satu arah dari kode rahasia Anda—bahkan administrator database tidak dapat mengetahui kode asli Anda tanpa token yang Anda pegang.
          </p>
        </div>

        {generatedCode && (
          <div className="rounded-3xl p-5 bg-emerald-500/14 border border-emerald-400/40 space-y-3">
            <div className="text-sm font-bold text-emerald-300 flex items-center gap-2">
              <CheckCircle2 className="w-4 h-4" />
              Tersimpan Terenkripsi di SQLite! Simpan Kode Rahasia Anda:
            </div>
            <div className="flex flex-wrap items-center justify-between gap-2 p-3.5 rounded-2xl bg-black/55 border border-white/15">
              <span className="font-mono-code text-base sm:text-lg font-bold text-white tracking-wider">
                {generatedCode}
              </span>
              <button
                type="button"
                onClick={() => handleCopy(generatedCode)}
                className="lg-btn-emerald px-4 py-1.5 text-xs font-bold inline-flex items-center gap-1.5 cursor-pointer"
              >
                {copied ? <Check className="w-3.5 h-3.5" /> : <Copy className="w-3.5 h-3.5" />}
                <span>{copied ? 'Tersalin' : 'Salin Kode'}</span>
              </button>
            </div>
          </div>
        )}

        <form onSubmit={handleCreateWb} className="space-y-4">
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
            <div className="space-y-1.5">
              <label className="text-xs font-medium text-slate-300">Wilayah / Instansi Terkait</label>
              <input
                type="text"
                required
                value={regionName}
                onChange={(e) => setRegionName(e.target.value)}
                placeholder="Contoh: Kota Bandung / Dinas PU..."
                className="w-full lg-recessed rounded-2xl px-3.5 py-2.5 text-sm text-white focus:outline-none"
              />
            </div>

            <div className="space-y-1.5">
              <label className="text-xs font-medium text-slate-300">Proteksi Metadata</label>
              <div className="lg-recessed rounded-2xl px-3.5 py-2.5 text-xs text-emerald-300 flex items-center gap-2">
                <Lock className="w-3.5 h-3.5 shrink-0" />
                <span>SHA-256 Hash + Auto-Strip EXIF Aktif</span>
              </div>
            </div>
          </div>

          <div className="space-y-1.5">
            <label className="text-xs font-medium text-slate-300">Subjek Temuan Penyimpangan</label>
            <input
              type="text"
              required
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="Contoh: Dugaan pemotongan dana proyek drainase / pengadaan sekolah..."
              className="w-full lg-recessed rounded-2xl px-3.5 py-2.5 text-sm text-white placeholder:text-slate-500 focus:outline-none"
            />
          </div>

          <div className="space-y-1.5">
            <label className="text-xs font-medium text-slate-300">Rincian Bukti & Kronologi</label>
            <textarea
              rows={4}
              required
              value={secretDetail}
              onChange={(e) => setSecretDetail(e.target.value)}
              placeholder="Uraikan fakta, nomor paket anggaran/dokumen bila ada, serta pola penyimpangannya..."
              className="w-full lg-recessed rounded-2xl p-3.5 text-sm text-white placeholder:text-slate-500 focus:outline-none"
            />
          </div>

          <button
            type="submit"
            disabled={submitting}
            className="lg-btn-emerald px-6 py-2.5 text-sm font-bold inline-flex items-center gap-2 cursor-pointer disabled:opacity-50"
          >
            <ShieldCheck className="w-4 h-4" />
            <span>{submitting ? 'Mengenkripsi...' : 'Enkripsi & Buat Kode Rahasia'}</span>
          </button>
        </form>
      </div>

      {/* Right 5 Cols: Real SQLite SHA-256 Token Lookup */}
      <div className="lg:col-span-5 lg-surface rounded-[28px] p-5 sm:p-6 space-y-4">
        <div>
          <h2 className="text-lg font-bold text-white flex items-center gap-2">
            <Search className="w-5 h-5 text-emerald-400" />
            Buka Kotak Pesan via Kode Rahasia
          </h2>
          <p className="text-xs text-slate-400 mt-0.5">
            Coba kode sampel database: <code className="text-emerald-300">OS-WB-7K9P-44MX</code> atau kode yang baru Anda buat.
          </p>
        </div>

        <form
          onSubmit={(e) => {
            e.preventDefault();
            lookupCode(lookupInput);
          }}
          className="flex items-center gap-2"
        >
          <input
            type="text"
            value={lookupInput}
            onChange={(e) => setLookupInput(e.target.value)}
            placeholder="OS-WB-XXXX-XXXX"
            className="flex-1 lg-recessed rounded-full px-4 py-2 font-mono-code text-sm text-white tracking-wider uppercase focus:outline-none focus:ring-1 focus:ring-emerald-400"
          />
          <button
            type="submit"
            className="lg-btn-neutral px-4 py-2 text-xs font-semibold cursor-pointer"
          >
            Buka
          </button>
        </form>

        {matchedCase ? (
          <div className="lg-recessed rounded-3xl p-4 space-y-3.5">
            <div className="flex items-center justify-between text-xs">
              <span className="font-mono-code text-emerald-300 font-semibold">{matchedCase.code}</span>
              <span className="text-slate-400">
                {matchedCase.region} • {matchedCase.createdAt}
              </span>
            </div>
            <div className="text-sm font-bold text-white">{matchedCase.title}</div>
            <div className="text-xs px-3 py-1.5 rounded-xl bg-emerald-500/15 text-emerald-200 border border-emerald-400/25">
              Status: {matchedCase.status}
            </div>

            <div className="space-y-2 max-h-52 overflow-y-auto pr-1">
              {matchedCase.verifierMessages.map((m, idx) => (
                <div
                  key={idx}
                  className={`rounded-2xl p-3 text-xs space-y-1 ${
                    m.sender === 'Pelapor'
                      ? 'bg-sky-500/15 border border-sky-400/25 ml-4'
                      : 'bg-white/6 border border-white/10 mr-4'
                  }`}
                >
                  <div className="flex items-center justify-between font-semibold text-slate-200">
                    <span>{m.sender === 'Pelapor' ? 'Anda (Anonim)' : 'Tim Verifikator Sipil'}</span>
                    <span className="text-[10px] text-slate-400">{m.time}</span>
                  </div>
                  <p className="text-slate-200 leading-relaxed">{m.text}</p>
                </div>
              ))}
            </div>

            <form onSubmit={handleSendReply} className="flex items-center gap-2 pt-1">
              <input
                type="text"
                value={replyText}
                onChange={(e) => setReplyText(e.target.value)}
                placeholder="Tulis balasan anonim ke database..."
                className="flex-1 bg-black/40 border border-white/12 rounded-full px-3.5 py-1.5 text-xs text-white placeholder:text-slate-500 focus:outline-none"
              />
              <button
                type="submit"
                className="lg-btn-blue px-3.5 py-1.5 text-xs font-semibold cursor-pointer"
              >
                Kirim
              </button>
            </form>
          </div>
        ) : (
          <div className="lg-recessed rounded-3xl p-6 text-center text-xs text-slate-400 space-y-2">
            <FileWarning className="w-7 h-7 text-slate-500 mx-auto" />
            <div>
              {lookupError
                ? 'Hash SHA-256 kode tersebut tidak ditemukan di database.'
                : 'Masukkan kode rahasia lalu klik Buka.'}
            </div>
          </div>
        )}
      </div>
    </div>
  );
};

/* =========================================================
   LOG TRANSPARANSI AI ANTI-BUZZER (TERHUBUNG SQLITE)
   ========================================================= */
export const AiTransparencyView: React.FC<{
  onAfterRevalidate: () => void;
}> = ({ onAfterRevalidate }) => {
  const [logs, setLogs] = useState<AiTransparencyLog[]>([]);
  const [isScanning, setIsScanning] = useState(false);

  const fetchLogs = () => {
    apiGet<{ data: AiTransparencyLog[] }>('/api/ai-logs')
      .then((r) => setLogs(r.data))
      .catch(() => {});
  };

  useEffect(() => {
    fetchLogs();
  }, []);

  const triggerLiveScan = async () => {
    setIsScanning(true);
    try {
      await fetch('/api/ai-logs/revalidate', { method: 'POST' });
      fetchLogs();
      onAfterRevalidate();
    } finally {
      setTimeout(() => setIsScanning(false), 400);
    }
  };

  const badgeStyle = (action: AiTransparencyLog['action']) => {
    switch (action) {
      case 'DIBLOKIR_BUZZER':
        return {
          cls: 'bg-rose-500/20 text-rose-300 border-rose-400/35',
          icon: <BotOff className="w-3.5 h-3.5" />,
          label: 'Diblokir Anti-Buzzer',
        };
      case 'DIALIHKAN_PRIVAT_ANAK':
        return {
          cls: 'bg-indigo-500/20 text-indigo-200 border-indigo-400/35',
          icon: <EyeOff className="w-3.5 h-3.5" />,
          label: 'Auto-Blur & Privat Anak',
        };
      case 'DITAHAN_DOXING':
        return {
          cls: 'bg-amber-500/20 text-amber-200 border-amber-400/35',
          icon: <Lock className="w-3.5 h-3.5" />,
          label: 'Filter Anti-Doxing PII',
        };
      default:
        return {
          cls: 'bg-emerald-500/20 text-emerald-300 border-emerald-400/35',
          icon: <CheckCircle2 className="w-3.5 h-3.5" />,
          label: 'Lolos Validasi AI',
        };
    }
  };

  return (
    <div className="space-y-6">
      <div className="lg-surface rounded-[28px] p-5 sm:p-6 flex flex-col md:flex-row md:items-center justify-between gap-4">
        <div className="space-y-1">
          <div className="inline-flex items-center gap-1.5 text-xs font-semibold text-purple-300">
            <Cpu className="w-4 h-4" />
            <span>Audit Algoritma Terbuka (SQLite Live Audit Trail)</span>
          </div>
          <h1 className="text-xl sm:text-2xl font-bold text-white">
            Log Transparansi AI Anti-Buzzer & Moderasi
          </h1>
          <p className="text-xs sm:text-sm text-slate-300 max-w-2xl">
            Setiap laporan baru yang lolos, ditahan karena NIK/doxing, dialihkan ke Ruang Anak, maupun siklus validasi ulang tercatat permanen secara terbuka di sini.
          </p>
        </div>

        <button
          type="button"
          onClick={triggerLiveScan}
          disabled={isScanning}
          className="lg-btn-blue px-5 py-2.5 text-xs sm:text-sm font-bold inline-flex items-center gap-2 shrink-0 cursor-pointer disabled:opacity-60"
        >
          <RefreshCw className={`w-4 h-4 ${isScanning ? 'animate-spin' : ''}`} />
          <span>{isScanning ? 'Memindai Database...' : 'Jalankan Validasi Ulang AI'}</span>
        </button>
      </div>

      <div className="space-y-3.5">
        {logs.map((log) => {
          const b = badgeStyle(log.action);
          return (
            <div key={log.id} className="lg-surface rounded-3xl p-5 space-y-2">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <div className="flex flex-wrap items-center gap-2">
                  <span className="font-mono-code text-xs text-slate-400">#{log.id}</span>
                  <span
                    className={`inline-flex items-center gap-1.5 px-3 py-0.5 rounded-full text-xs font-semibold border ${b.cls}`}
                  >
                    {b.icon}
                    {b.label}
                  </span>
                  <span className="text-xs text-slate-300 font-medium">{log.regionName}</span>
                </div>
                <span className="text-xs font-mono-code text-slate-400">
                  Iterasi Cek #{log.iteration} • {log.timestamp}
                </span>
              </div>
              <h3 className="text-sm sm:text-base font-bold text-white">{log.summary}</h3>
              <p className="text-xs sm:text-sm text-slate-300 leading-relaxed">{log.detailReason}</p>
            </div>
          );
        })}
      </div>
    </div>
  );
};
