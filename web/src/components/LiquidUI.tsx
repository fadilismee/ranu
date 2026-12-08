import React from 'react';
import {
  MAP_SPOTLIGHT_SCOPES,
  NATIONAL_SCOPE,
  SelectedDjpkScope,
} from '../lib/api';
import { ReportStatus } from '../data/regionsAndReports';
import { MapPin, Sparkles, ShieldCheck, CheckCircle2, Building2 } from 'lucide-react';

/* Apple iOS 26 Liquid Glass Toggle Switch */
export const LiquidToggle: React.FC<{
  checked: boolean;
  onChange: (val: boolean) => void;
  label?: string;
}> = ({ checked, onChange, label }) => (
  <button
    type="button"
    role="switch"
    aria-checked={checked}
    onClick={() => onChange(!checked)}
    className="inline-flex items-center gap-3 group cursor-pointer select-none text-left"
  >
    <span
      className={`relative inline-flex h-7 w-12 shrink-0 items-center rounded-full p-0.5 transition-all duration-300 ${
        checked
          ? 'bg-gradient-to-r from-[#34D964] to-[#22C55E] shadow-[0_0_18px_rgba(52,217,100,0.45),inset_0_1px_1px_rgba(255,255,255,0.45)]'
          : 'bg-black/50 border border-white/15 shadow-[inset_0_2px_5px_rgba(0,0,0,0.6)]'
      }`}
    >
      <span
        className={`h-6 w-6 rounded-full transition-all duration-300 ${
          checked ? 'translate-x-5' : 'translate-x-0'
        } bg-gradient-to-b from-white to-slate-200 shadow-[0_2px_8px_rgba(0,0,0,0.45),inset_0_1px_1px_rgba(255,255,255,0.9)]`}
      />
    </span>
    {label && <span className="text-sm text-slate-200 group-hover:text-white transition-colors">{label}</span>}
  </button>
);

/* Apple Liquid Glass Recessed Segmented Control */
export function SegmentedGlass<T extends string>({
  options,
  value,
  onChange,
}: {
  options: { value: T; label: string; count?: number }[];
  value: T;
  onChange: (val: T) => void;
}) {
  return (
    <div className="lg-recessed inline-flex flex-nowrap items-center gap-1 rounded-full p-1 max-w-full overflow-x-auto no-scrollbar">
      {options.map((opt) => {
        const active = opt.value === value;
        return (
          <button
            key={opt.value}
            type="button"
            onClick={() => onChange(opt.value)}
            className={`px-3.5 sm:px-4 py-1.5 rounded-full text-xs sm:text-sm font-medium whitespace-nowrap shrink-0 transition-all duration-200 cursor-pointer flex items-center gap-1.5 ${
              active
                ? 'lg-thumb-active text-white'
                : 'text-slate-400 hover:text-slate-200'
            }`}
          >
            <span>{opt.label}</span>
            {typeof opt.count === 'number' && (
              <span
                className={`text-[11px] px-1.5 py-0.2 rounded-full tabular-nums ${
                  active ? 'bg-white/15 text-white' : 'bg-white/5 text-slate-400'
                }`}
              >
                {opt.count}
              </span>
            )}
          </button>
        );
      })}
    </div>
  );
}

/* Status Pill Badge */
export const StatusBadge: React.FC<{ status: ReportStatus | string }> = ({ status }) => {
  const styles: Record<string, { cls: string; icon: React.ReactNode }> = {
    'Tervalidasi AI': {
      cls: 'bg-sky-500/15 text-sky-300 border-sky-400/30',
      icon: <Sparkles className="w-3.5 h-3.5" />,
    },
    'Terverifikasi Warga': {
      cls: 'bg-amber-500/15 text-amber-300 border-amber-400/30',
      icon: <ShieldCheck className="w-3.5 h-3.5" />,
    },
    'Ada Hak Jawab': {
      cls: 'bg-blue-500/20 text-blue-300 border-blue-400/35',
      icon: <Building2 className="w-3.5 h-3.5" />,
    },
    'Selesai Terverifikasi': {
      cls: 'bg-emerald-500/18 text-emerald-300 border-emerald-400/35',
      icon: <CheckCircle2 className="w-3.5 h-3.5" />,
    },
  };

  const s = styles[status] || styles['Tervalidasi AI'];
  return (
    <span
      className={`inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-xs font-medium border backdrop-blur-md ${s.cls}`}
    >
      {s.icon}
      {status}
    </span>
  );
};

/* Interactive Stylized Archipelago Map of Indonesia connected to Live DJPK Scopes */
export const IndonesiaGlassMap: React.FC<{
  scope: SelectedDjpkScope;
  onSelectScope: (next: SelectedDjpkScope) => void;
}> = ({ scope, onSelectScope }) => {
  return (
    <div className="relative w-full flex-1 min-h-[245px] sm:min-h-[285px] rounded-2xl overflow-hidden lg-recessed p-4 flex flex-col justify-between">
      {/* Subtle coordinate grid */}
      <div
        className="absolute inset-0 opacity-20 pointer-events-none"
        style={{
          backgroundImage:
            'radial-gradient(circle at 1px 1px, rgba(255,255,255,0.22) 1px, transparent 0)',
          backgroundSize: '22px 22px',
        }}
      />

      {/* Stylized SVG Archipelago Silhouette */}
      <svg
        viewBox="0 0 1000 420"
        className="absolute inset-0 w-full h-full object-cover pointer-events-none opacity-80"
        preserveAspectRatio="xMidYMid slice"
      >
        <defs>
          <linearGradient id="islandGrad" x1="0%" y1="0%" x2="100%" y2="100%">
            <stop offset="0%" stopColor="rgba(56, 189, 248, 0.24)" />
            <stop offset="50%" stopColor="rgba(99, 102, 241, 0.18)" />
            <stop offset="100%" stopColor="rgba(16, 185, 129, 0.20)" />
          </linearGradient>
        </defs>
        {/* Sumatera */}
        <path
          d="M85,85 L145,105 L215,185 L250,245 L220,270 L165,220 L105,145 Z"
          fill="url(#islandGrad)"
          stroke="rgba(255,255,255,0.22)"
          strokeWidth="1.5"
        />
        {/* Jawa */}
        <path
          d="M270,290 L355,294 L445,304 L485,314 L470,332 L365,325 L272,312 Z"
          fill="url(#islandGrad)"
          stroke="rgba(255,255,255,0.26)"
          strokeWidth="1.5"
        />
        {/* Kalimantan */}
        <path
          d="M345,125 L435,105 L488,150 L470,225 L385,235 L335,190 Z"
          fill="url(#islandGrad)"
          stroke="rgba(255,255,255,0.22)"
          strokeWidth="1.5"
        />
        {/* Sulawesi */}
        <path
          d="M555,145 L625,135 L600,185 L635,215 L595,265 L565,240 L570,195 Z"
          fill="url(#islandGrad)"
          stroke="rgba(255,255,255,0.22)"
          strokeWidth="1.5"
        />
        {/* Bali & Nusa Tenggara */}
        <path
          d="M505,316 L555,318 L625,324 L675,330 L668,342 L510,330 Z"
          fill="url(#islandGrad)"
          stroke="rgba(255,255,255,0.2)"
          strokeWidth="1.3"
        />
        {/* Maluku & Papua */}
        <path
          d="M705,185 L745,175 L755,215 L715,225 Z M790,175 L885,165 L955,210 L945,275 L865,255 L805,215 Z"
          fill="url(#islandGrad)"
          stroke="rgba(255,255,255,0.22)"
          strokeWidth="1.5"
        />
      </svg>

      {/* Top Bar inside Map */}
      <div className="relative z-10 flex items-center justify-between gap-2">
        <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-xs font-medium bg-black/45 border border-white/12 text-slate-200 backdrop-blur-md">
          <span className="w-2 h-2 rounded-full bg-emerald-400 animate-pulse" />
          Live Radar SIKD Kemenkeu • Wilayah • BMKG
        </span>
        {scope.provCode !== '--' && (
          <button
            type="button"
            onClick={() => onSelectScope(NATIONAL_SCOPE)}
            className="px-3 py-1 rounded-full text-xs font-medium bg-white/10 hover:bg-white/20 border border-white/15 text-white transition cursor-pointer"
          >
            Reset ke Nasional
          </button>
        )}
      </div>

      {/* Interactive Spotlight Pins */}
      <div className="absolute inset-0 z-10">
        {MAP_SPOTLIGHT_SCOPES.map((pin) => {
          const isSelected =
            scope.provCode === pin.provCode && scope.pemdaCode === pin.pemdaCode;
          return (
            <button
              key={`${pin.provCode}-${pin.pemdaCode}`}
              type="button"
              onClick={() => onSelectScope(isSelected ? NATIONAL_SCOPE : pin)}
              style={{ left: `${pin.mapCoords.x}%`, top: `${pin.mapCoords.y}%` }}
              className="absolute -translate-x-1/2 -translate-y-1/2 group cursor-pointer focus:outline-none"
              title={`Filter ke ${pin.regionName}`}
            >
              <span
                className={`absolute -inset-2.5 rounded-full transition-all ${
                  isSelected
                    ? 'bg-[#2E8BFF]/45 animate-ping'
                    : 'bg-sky-400/20 group-hover:bg-sky-400/35'
                }`}
              />
              <span
                className={`relative flex items-center gap-1 px-2.5 py-1 rounded-full text-[11px] font-semibold transition-all border backdrop-blur-xl ${
                  isSelected
                    ? 'bg-gradient-to-b from-[#338BFF] to-[#1368F6] text-white border-white/50 scale-110 shadow-[0_0_20px_rgba(26,115,255,0.7)]'
                    : 'bg-[#1b1f2a]/85 text-slate-200 border-white/20 hover:border-white/45 hover:scale-105'
                }`}
              >
                <MapPin className="w-3 h-3 shrink-0 text-sky-300" />
                <span className="whitespace-nowrap">{pin.shortName}</span>
              </span>
            </button>
          );
        })}
      </div>

      {/* Bottom Legend */}
      <div className="relative z-10 flex flex-wrap items-center justify-between gap-2 text-[11px] text-slate-400">
        <span>Pilih pin cepat atau klik menu Wilayah di atas untuk semua 38 Prov & 514 Kab/Kota</span>
        <span className="font-mono-code text-emerald-300">REAL-TIME SYNC</span>
      </div>
    </div>
  );
};
