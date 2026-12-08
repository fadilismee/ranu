import React, { useState, useRef, useEffect } from 'react';
import {
  apiGet,
  DJPK_PROVINCE_COORDS,
  NATIONAL_SCOPE,
  SelectedDjpkScope,
} from '../lib/api';
import {
  Home,
  PieChart,
  HeartHandshake,
  KeyRound,
  Cpu,
  MapPin,
  Search,
  Plus,
  ShieldAlert,
  ChevronDown,
  Check,
  X,
  Radio,
} from 'lucide-react';

export type ActiveTab = 'feed' | 'apbd' | 'ailog';

interface NavbarAndDockProps {
  activeTab: ActiveTab;
  onTabChange: (tab: ActiveTab) => void;
  scope: SelectedDjpkScope;
  onSelectScope: (scope: SelectedDjpkScope) => void;
  searchQuery: string;
  onSearchChange: (q: string) => void;
  onOpenReportModal: () => void;
  onOpenDisclaimer: () => void;
}

export const NavbarAndDock: React.FC<NavbarAndDockProps> = ({
  activeTab,
  onTabChange,
  scope,
  onSelectScope,
  searchQuery,
  onSearchChange,
  onOpenReportModal,
  onOpenDisclaimer,
}) => {
  const [regionMenuOpen, setRegionMenuOpen] = useState(false);
  const [provinces, setProvinces] = useState<{ code: string; name: string }[]>([]);
  const [pemdaList, setPemdaList] = useState<{ code: string; name: string }[]>([]);
  const [activeProvCode, setActiveProvCode] = useState<string>(scope.provCode);
  const [regionFilterText, setRegionFilterText] = useState('');
  const regionMenuRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    setActiveProvCode(scope.provCode);
  }, [scope.provCode]);

  useEffect(() => {
    apiGet<{ data: { code: string; name: string }[] }>('/api/live/djpk-provinces?year=2026')
      .then((r) => setProvinces(r.data))
      .catch(() => {});
  }, []);

  useEffect(() => {
    if (!activeProvCode || activeProvCode === '--') {
      setPemdaList([]);
      return;
    }
    apiGet<{ data: { code: string; name: string }[] }>(
      `/api/live/djpk-pemda?prov=${activeProvCode}&year=2026`
    )
      .then((r) => setPemdaList(r.data))
      .catch(() => {});
  }, [activeProvCode]);

  useEffect(() => {
    const onClickOutside = (e: MouseEvent) => {
      if (regionMenuRef.current && !regionMenuRef.current.contains(e.target as Node)) {
        setRegionMenuOpen(false);
      }
    };
    document.addEventListener('mousedown', onClickOutside);
    return () => document.removeEventListener('mousedown', onClickOutside);
  }, []);

  const handleChooseProvince = (prov: { code: string; name: string }) => {
    setActiveProvCode(prov.code);
    const coords = DJPK_PROVINCE_COORDS[prov.code] || { lat: -6.2, lon: 106.8 };
    onSelectScope({
      provCode: prov.code,
      pemdaCode: '--',
      provinceName: prov.name,
      regionName: `${prov.name} (Semua Pemda)`,
      lat: coords.lat,
      lon: coords.lon,
    });
  };

  const handleChoosePemda = (pemda: { code: string; name: string }) => {
    const provObj = provinces.find((p) => p.code === activeProvCode);
    const provName = provObj?.name || scope.provinceName;
    const coords = DJPK_PROVINCE_COORDS[activeProvCode] || { lat: -6.2, lon: 106.8 };
    onSelectScope({
      provCode: activeProvCode,
      pemdaCode: pemda.code,
      provinceName: provName,
      regionName: pemda.code === '--' ? `${provName} (Semua Pemda)` : pemda.name,
      lat: coords.lat,
      lon: coords.lon,
    });
    setRegionMenuOpen(false);
  };

  const filteredProvinces = provinces.filter((p) =>
    p.name.toLowerCase().includes(regionFilterText.toLowerCase())
  );

  const navItems: {
    id: ActiveTab;
    label: string;
    shortLabel: string;
    icon: React.ReactNode;
    accent: string;
  }[] = [
    {
      id: 'feed',
      label: 'Pantau Laporan',
      shortLabel: 'Laporan',
      icon: <Home className="w-4 h-4 sm:w-[18px] sm:h-[18px]" />,
      accent: 'text-[#3898FF]',
    },
    {
      id: 'apbd',
      label: 'APBD & APBN Live',
      shortLabel: 'Anggaran',
      icon: <PieChart className="w-4 h-4 sm:w-[18px] sm:h-[18px]" />,
      accent: 'text-amber-400',
    },
    {
      id: 'ailog',
      label: 'Log Anti-Bot & AI',
      shortLabel: 'Anti-Bot',
      icon: <Cpu className="w-4 h-4 sm:w-[18px] sm:h-[18px]" />,
      accent: 'text-purple-400',
    },
  ];

  return (
    <>
      {/* Top Floating Liquid Glass Header */}
      <header className="sticky top-0 z-40 px-3 sm:px-6 pt-3 pb-2">
        <div className="max-w-7xl mx-auto flex flex-col gap-2.5">
          {/* Open Sipil Neutrality + Live Feed Micro-Banner */}
          <div className="flex flex-wrap items-center justify-between gap-2 px-4 py-1.5 rounded-full bg-black/45 border border-white/10 backdrop-blur-xl text-[11px] sm:text-xs text-slate-300">
            <div className="flex items-center gap-2">
              <span className="inline-block w-2 h-2 rounded-full bg-[#34D964] shadow-[0_0_8px_#34D964]" />
              <span>
                <strong className="text-white font-semibold">Etalase Publik Read-Only (Anti-Bot)</strong> — Pelaporan & detail bukti dikunci khusus di{' '}
                <span className="text-sky-300 font-semibold">Open Sipil Mobile App (Android & iOS)</span>.
              </span>
            </div>
            <div className="flex items-center gap-3">
              <span className="hidden xl:inline-flex items-center gap-1 text-[11px] font-mono-code text-emerald-300">
                <Radio className="w-3 h-3 animate-pulse" />
                LIVE REAL-TIME
              </span>
              <button
                type="button"
                onClick={onOpenDisclaimer}
                className="inline-flex items-center gap-1 text-sky-300 hover:text-sky-200 font-medium underline underline-offset-4 cursor-pointer"
              >
                <ShieldAlert className="w-3.5 h-3.5" />
                Maklumat Open Sipil
              </button>
            </div>
          </div>

          {/* Main Floating Capsule Toolbar */}
          <div className="lg-capsule px-3 sm:px-4 py-2 flex items-center justify-between gap-2.5 flex-nowrap">
            {/* Brand + 38 Prov / 514 Pemda Live Selector */}
            <div className="flex items-center gap-2 sm:gap-3 min-w-0">
              <button
                type="button"
                onClick={() => onTabChange('feed')}
                className="flex items-center gap-2.5 pr-1 shrink-0 cursor-pointer group"
              >
                <div className="w-9 h-9 rounded-full bg-gradient-to-br from-[#338BFF] via-[#1D6BF3] to-[#6366F1] flex items-center justify-center shadow-[inset_0_1.5px_1px_rgba(255,255,255,0.5),0_6px_16px_rgba(29,107,243,0.5)]">
                  <span className="font-display font-extrabold text-sm tracking-tight text-white">OS</span>
                </div>
                <div className="text-left hidden sm:block">
                  <div className="font-display font-bold text-sm sm:text-base leading-none text-white tracking-tight">
                    Open Sipil
                  </div>
                  <div className="text-[10px] text-slate-400 mt-0.5">Live Audit & Suara Daerah</div>
                </div>
              </button>

              {/* Apple Liquid Glass 2-Column 38 Prov + 514 Kab/Kota Popover */}
              <div ref={regionMenuRef} className="relative">
                <button
                  type="button"
                  onClick={() => setRegionMenuOpen((o) => !o)}
                  className="lg-recessed inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full text-xs sm:text-sm font-medium text-slate-100 hover:border-white/25 transition cursor-pointer max-w-[200px] sm:max-w-[260px]"
                >
                  <MapPin className="w-3.5 h-3.5 text-[#3898FF] shrink-0" />
                  <span className="truncate">
                    {scope.provCode === '--' ? 'Seluruh Indonesia (38 Prov)' : scope.regionName}
                  </span>
                  <ChevronDown
                    className={`w-3.5 h-3.5 text-slate-400 shrink-0 transition-transform ${
                      regionMenuOpen ? 'rotate-180' : ''
                    }`}
                  />
                </button>

                {regionMenuOpen && (
                  <div className="absolute left-0 top-full mt-2.5 z-50">
                    <div className="w-[330px] sm:w-[540px] lg-surface rounded-3xl p-3 space-y-2.5">
                    <div className="flex items-center justify-between gap-2 px-1">
                      <span className="text-[11px] font-semibold uppercase tracking-wider text-sky-300">
                        Live Direktori 38 Provinsi & 514 Pemda (SIKD Kemenkeu)
                      </span>
                      <button
                        type="button"
                        onClick={() => {
                          onSelectScope(NATIONAL_SCOPE);
                          setRegionMenuOpen(false);
                        }}
                        className="text-[11px] px-2.5 py-0.5 rounded-full bg-white/10 hover:bg-white/20 text-white cursor-pointer"
                      >
                        Reset Nasional
                      </button>
                    </div>

                    <input
                      type="text"
                      value={regionFilterText}
                      onChange={(e) => setRegionFilterText(e.target.value)}
                      placeholder="Ketik nama provinsi..."
                      className="w-full lg-recessed rounded-full px-3.5 py-1.5 text-xs text-white placeholder:text-slate-400 focus:outline-none"
                    />

                    <div className="grid grid-cols-1 sm:grid-cols-2 gap-2 max-h-72">
                      {/* Column 1: 38 Provinces */}
                      <div className="overflow-y-auto max-h-64 pr-1 space-y-0.5 border-b sm:border-b-0 sm:border-r border-white/10 pb-2 sm:pb-0">
                        <div className="px-2 py-1 text-[10px] font-mono-code text-slate-400">
                          1. PILIH PROVINSI ({provinces.length || 38})
                        </div>
                        {filteredProvinces.map((p) => {
                          const active = p.code === activeProvCode;
                          return (
                            <button
                              key={p.code}
                              type="button"
                              onClick={() => handleChooseProvince(p)}
                              className={`w-full flex items-center justify-between px-2.5 py-1.5 rounded-xl text-xs text-left transition cursor-pointer ${
                                active
                                  ? 'lg-thumb-active text-white font-semibold'
                                  : 'text-slate-300 hover:bg-white/8 hover:text-white'
                              }`}
                            >
                              <span className="truncate">{p.name.replace('Provinsi ', '')}</span>
                              {active && <Check className="w-3.5 h-3.5 text-[#3898FF] shrink-0" />}
                            </button>
                          );
                        })}
                      </div>

                      {/* Column 2: Kab/Kota in chosen Province */}
                      <div className="overflow-y-auto max-h-64 pl-0.5 space-y-0.5">
                        <div className="px-2 py-1 text-[10px] font-mono-code text-slate-400">
                          2. PILIH KAB / KOTA PEMDA
                        </div>
                        {activeProvCode === '--' ? (
                          <div className="p-4 text-xs text-slate-400">
                            Pilih salah satu provinsi di kolom kiri untuk memuat seluruh Kabupaten & Kota secara live.
                          </div>
                        ) : (
                          pemdaList.map((pm) => {
                            const active =
                              scope.provCode === activeProvCode && scope.pemdaCode === pm.code;
                            return (
                              <button
                                key={pm.code}
                                type="button"
                                onClick={() => handleChoosePemda(pm)}
                                className={`w-full flex items-center justify-between px-2.5 py-1.5 rounded-xl text-xs text-left transition cursor-pointer ${
                                  active
                                    ? 'lg-thumb-active text-white font-semibold'
                                    : 'text-slate-300 hover:bg-white/8 hover:text-white'
                                }`}
                              >
                                <span className="truncate">
                                  {pm.code === '--' ? 'Semua Pemda se-Provinsi' : pm.name}
                                </span>
                                {active && <Check className="w-3.5 h-3.5 text-emerald-400 shrink-0" />}
                              </button>
                            );
                          })
                        )}
                      </div>
                    </div>
                    </div>
                  </div>
                )}
              </div>
            </div>

            {/* Search Input Capsule */}
            <div className="flex-1 min-w-[150px] max-w-sm hidden lg:flex items-center relative">
              <Search className="w-4 h-4 text-slate-400 absolute left-3.5 pointer-events-none" />
              <input
                type="text"
                value={searchQuery}
                onChange={(e) => onSearchChange(e.target.value)}
                placeholder="Cari masalah, dinas, atau APBD..."
                className="w-full lg-recessed rounded-full pl-9 pr-8 py-1.5 text-sm text-white placeholder:text-slate-400 focus:outline-none focus:ring-1 focus:ring-white/30"
              />
              {searchQuery && (
                <button
                  type="button"
                  onClick={() => onSearchChange('')}
                  className="absolute right-2.5 text-slate-400 hover:text-white cursor-pointer"
                >
                  <X className="w-3.5 h-3.5" />
                </button>
              )}
            </div>

            {/* Right Action Cluster */}
            <div className="flex items-center gap-2 shrink-0">
              <button
                type="button"
                onClick={onOpenReportModal}
                className="lg-btn-blue px-3.5 sm:px-5 py-2 text-xs sm:text-sm font-semibold inline-flex items-center gap-1.5 whitespace-nowrap cursor-pointer"
              >
                <Plus className="w-4 h-4 stroke-[2.5]" />
                <span>Lapor di App</span>
              </button>
            </div>
          </div>
        </div>
      </header>

      {/* Signature Apple iOS 26 Floating Liquid Glass Capsule Dock (Bottom Center) */}
      <nav
        aria-label="Navigasi Utama Open Sipil"
        className="fixed bottom-4 left-1/2 -translate-x-1/2 z-40 px-3 w-full max-w-xl pointer-events-none"
      >
        <div className="flex items-center justify-center gap-2.5 pointer-events-auto">
          <div className="lg-capsule p-1.5 flex items-center justify-between gap-1 w-full sm:w-auto">
            {navItems.map((item) => {
              const isActive = activeTab === item.id;
              return (
                <button
                  key={item.id}
                  type="button"
                  onClick={() => onTabChange(item.id)}
                  className={`relative flex flex-col items-center justify-center px-3.5 sm:px-5 py-1.5 rounded-full transition-all duration-250 cursor-pointer flex-1 sm:flex-initial ${
                    isActive
                      ? 'lg-thumb-active text-white scale-[1.02]'
                      : 'text-slate-400 hover:text-slate-200'
                  }`}
                >
                  <span className={isActive ? item.accent : 'text-slate-300'}>{item.icon}</span>
                  <span
                    className={`text-[10px] sm:text-[11px] font-medium mt-0.5 whitespace-nowrap ${
                      isActive ? 'text-white' : 'text-slate-400'
                    }`}
                  >
                    <span className="hidden sm:inline">{item.label}</span>
                    <span className="sm:hidden">{item.shortLabel}</span>
                  </span>
                </button>
              );
            })}
          </div>

          <button
            type="button"
            onClick={onOpenReportModal}
            title="Buat Laporan Baru"
            className="hidden sm:flex w-12 h-12 shrink-0 items-center justify-center lg-btn-blue cursor-pointer"
          >
            <Plus className="w-5 h-5 stroke-[2.5]" />
          </button>
        </div>
      </nav>
    </>
  );
};
