import React from 'react';
import {
  Smartphone,
  ShieldCheck,
  X,
  Camera,
  Fingerprint,
  ExternalLink,
  QrCode,
  Lock,
} from 'lucide-react';

interface AppHandoffModalProps {
  isOpen: boolean;
  onClose: () => void;
  contextTitle?: string;
  reportId?: string | null;
}

export const AppHandoffModal: React.FC<AppHandoffModalProps> = ({
  isOpen,
  onClose,
  contextTitle,
  reportId,
}) => {
  if (!isOpen) return null;

  const deepLink = reportId
    ? `opensipil://report/${reportId}`
    : 'opensipil://create-report';

  return (
    <div
      role="dialog"
      aria-modal="true"
      className="fixed inset-0 z-50 bg-black/75 backdrop-blur-md flex items-center justify-center p-4 overflow-y-auto"
      onClick={onClose}
    >
      <div
        className="lg-surface rounded-[34px] max-w-2xl w-full p-6 sm:p-8 space-y-6 my-auto"
        onClick={(e) => e.stopPropagation()}
      >
        {/* Header */}
        <div className="flex items-start justify-between gap-4">
          <div className="space-y-1.5">
            <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-xs font-semibold bg-emerald-500/20 text-emerald-300 border border-emerald-400/35">
              <ShieldCheck className="w-3.5 h-3.5" />
              Proteksi Anti-Bot & Buzzer Tingkat Perangkat
            </span>
            <h2 className="text-xl sm:text-2xl font-bold text-white leading-snug">
              {reportId
                ? `Buka Detail Bukti #${reportId} di Open Sipil App`
                : 'Pelaporan & Bukti Detail Hanya Melalui Aplikasi Mobile'}
            </h2>
            {contextTitle && (
              <p className="text-xs sm:text-sm text-sky-300 font-medium line-clamp-1">
                “{contextTitle}”
              </p>
            )}
          </div>

          <button
            type="button"
            onClick={onClose}
            className="lg-circle-btn w-9 h-9 flex items-center justify-center text-slate-300 hover:text-white shrink-0 cursor-pointer"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        {/* Explanation + QR Card Grid */}
        <div className="grid grid-cols-1 md:grid-cols-12 gap-5 items-center">
          <div className="md:col-span-7 space-y-3.5">
            <p className="text-xs sm:text-sm text-slate-300 leading-relaxed">
              Untuk mencegah serbuan <strong className="text-white">bot otomatis, akun kloningan buzzer, dan scraping bukti sensitif</strong>, website ini sengaja dikunci sebagai <strong className="text-emerald-300">Etalase Publik Read-Only</strong>.
            </p>

            <div className="space-y-2.5 text-xs">
              <div className="lg-recessed rounded-2xl p-3 flex items-start gap-3">
                <Fingerprint className="w-4 h-4 text-sky-400 shrink-0 mt-0.5" />
                <div>
                  <strong className="text-white">Hardware Attestation (Android & iOS)</strong>
                  <p className="text-slate-400 mt-0.5">
                    Diverifikasi dengan Google Play Integrity & Apple App Attest—emulator dan script bot otomatis ditolak server.
                  </p>
                </div>
              </div>

              <div className="lg-recessed rounded-2xl p-3 flex items-start gap-3">
                <Camera className="w-4 h-4 text-emerald-400 shrink-0 mt-0.5" />
                <div>
                  <strong className="text-white">Kamera Langsung & On-Device AI Auto-Blur</strong>
                  <p className="text-slate-400 mt-0.5">
                    Bukti dipotret langsung dari sensor kamera asli, GPS dihapus dari tampilan publik, dan wajah anak otomatis disensor di HP.
                  </p>
                </div>
              </div>

              <div className="lg-recessed rounded-2xl p-3 flex items-start gap-3">
                <Lock className="w-4 h-4 text-rose-400 shrink-0 mt-0.5" />
                <div>
                  <strong className="text-white">Brankas Ruang Anak & Whistleblower</strong>
                  <p className="text-slate-400 mt-0.5">
                    Tersedia eksklusif di dalam aplikasi Flutter resmi dengan enkripsi lokal.
                  </p>
                </div>
              </div>
            </div>
          </div>

          {/* Right 5 cols: Tactile Glass QR & Live Flutter App Launcher */}
          <div className="md:col-span-5 lg-recessed rounded-3xl p-5 text-center space-y-3.5 border border-white/10">
            <div className="w-28 h-28 mx-auto rounded-2xl bg-gradient-to-br from-white/15 to-white/5 border border-white/20 flex flex-col items-center justify-center gap-1 shadow-inner">
              <QrCode className="w-16 h-16 text-white/90" />
            </div>
            <div>
              <div className="text-xs font-bold text-white">Scan Deep-Link Aplikasi</div>
              <div className="text-[11px] font-mono-code text-sky-300 mt-0.5 break-all">
                {deepLink}
              </div>
            </div>

            <div className="grid grid-cols-2 gap-2 text-[11px] font-semibold">
              <span className="py-2 px-2.5 rounded-xl bg-white/8 border border-white/12 text-slate-200">
                 iOS App Store
              </span>
              <span className="py-2 px-2.5 rounded-xl bg-white/8 border border-white/12 text-slate-200">
                ▶ Google Play
              </span>
            </div>
          </div>
        </div>

        {/* Footer Actions: Test Live Compiled Flutter App directly! */}
        <div className="pt-2 border-t border-white/10 flex flex-col sm:flex-row items-center justify-between gap-3">
          <span className="text-xs text-slate-400 flex items-center gap-1.5">
            <Smartphone className="w-4 h-4 text-sky-400" />
            Dibangun dengan <strong>Flutter (Android & iOS)</strong> di <code className="text-slate-200">D:\open-sipil\mobile</code>
          </span>

          <div className="flex items-center gap-2.5 w-full sm:w-auto justify-end">
            <button
              type="button"
              onClick={onClose}
              className="lg-btn-neutral px-4 py-2 text-xs sm:text-sm font-semibold cursor-pointer"
            >
              Tutup
            </button>
            <a
              href="http://localhost:5174"
              target="_blank"
              rel="noreferrer"
              className="lg-btn-blue px-5 py-2 text-xs sm:text-sm font-bold inline-flex items-center gap-1.5"
            >
              <span>Buka Simulator Flutter App</span>
              <ExternalLink className="w-3.5 h-3.5" />
            </a>
          </div>
        </div>
      </div>
    </div>
  );
};
