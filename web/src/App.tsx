import React, { useCallback, useEffect, useState } from 'react';
import { apiGet, NATIONAL_SCOPE, SelectedDjpkScope } from './lib/api';
import { ActiveTab, NavbarAndDock } from './components/NavbarAndDock';
import { ApiCivicReport, FeedAndDetailView } from './components/FeedAndDetailView';
import { ApbdView } from './components/ApbdView';
import { AiTransparencyView } from './components/WhistleblowerAndAiLogView';
import { DisclaimerModal } from './components/CreateReportModal';
import { AppHandoffModal } from './components/AppHandoffModal';

export function App() {
  const [showCivicArchive, setShowCivicArchive] = useState(false);
  const [activeTab, setActiveTab] = useState<ActiveTab>('feed');
  const [scope, setScope] = useState<SelectedDjpkScope>(NATIONAL_SCOPE);
  const [searchQuery, setSearchQuery] = useState('');
  const [reports, setReports] = useState<ApiCivicReport[]>([]);

  const [handoffState, setHandoffState] = useState<{
    open: boolean;
    reportId?: string | null;
    title?: string;
  }>({ open: false });
  const [isDisclaimerOpen, setIsDisclaimerOpen] = useState(false);

  const loadReports = useCallback(() => {
    apiGet<{ data: ApiCivicReport[] }>(
      `/api/reports?prov=${scope.provCode}&pemda=${scope.pemdaCode}`
    )
      .then((res) => setReports(res.data))
      .catch(() => {});
  }, [scope.provCode, scope.pemdaCode]);

  useEffect(() => {
    loadReports();
  }, [loadReports]);

  if (!showCivicArchive) {
    return <main className="min-h-screen bg-[#FAF8FF] px-6 py-12 flex items-center justify-center">
      <div className="w-full max-w-xl rounded-3xl border border-[#E6DFF7] bg-white p-8 shadow-xl">
        <div className="mb-5 inline-flex rounded-full bg-[#EDE6FF] px-3 py-1 text-xs font-bold text-[#5B3BFF]">RANU</div>
        <h1 className="text-3xl font-extrabold text-[#1E164B]">Portal Ranu</h1>
        <p className="mt-3 text-[#645E82]">Dashboard admin dan BEM memakai akun Better Auth. Masuk melalui portal dashboard untuk mengelola konten, program, dan Ruang Aman.</p>
        <div className="mt-7 flex flex-col gap-3 sm:flex-row">
          <a className="rounded-xl bg-[#5B3BFF] px-5 py-3 text-center font-bold text-white" href="http://localhost:5176/auth/sign-in">Masuk Dashboard</a>
          <button className="rounded-xl border border-[#E6DFF7] px-5 py-3 font-bold text-[#1E164B]" onClick={() => setShowCivicArchive(true)}>Lihat Arsip Web Sipil &amp; APBD</button>
        </div>
      </div>
    </main>;
  }

  return (
    <div className="liquid-ambient-stage pb-28">
      <div className="bg-[#1E164B] text-white px-4 py-2 text-xs font-bold flex items-center justify-between">
        <span>Arsip Web Sipil &amp; APBD</span>
        <button
          onClick={() => setShowCivicArchive(false)}
          className="px-3 py-1 rounded-full bg-[#C8FF4D] text-[#1E164B] font-extrabold"
        >
          Kembali ke Portal Admin &amp; BEM Ranu
        </button>
      </div>
      <NavbarAndDock
        activeTab={activeTab}
        onTabChange={setActiveTab}
        scope={scope}
        onSelectScope={setScope}
        searchQuery={searchQuery}
        onSearchChange={setSearchQuery}
        onOpenReportModal={() =>
          setHandoffState({ open: true, reportId: null, title: 'Kirim Laporan Baru via Kamera App' })
        }
        onOpenDisclaimer={() => setIsDisclaimerOpen(true)}
      />

      <main className="max-w-7xl mx-auto px-3 sm:px-6 pt-3">
        {activeTab === 'feed' && (
          <FeedAndDetailView
            scope={scope}
            onSelectScope={setScope}
            reports={reports}
            searchQuery={searchQuery}
            onNavigateTab={(t) => setActiveTab(t)}
            onRequireApp={(opts) =>
              setHandoffState({
                open: true,
                reportId: opts?.reportId || null,
                title: opts?.title,
              })
            }
          />
        )}

        {activeTab === 'apbd' && (
          <ApbdView
            scope={scope}
            onSelectScope={setScope}
            reports={reports}
            onSwitchToFeed={() => setActiveTab('feed')}
          />
        )}

        {activeTab === 'ailog' && <AiTransparencyView onAfterRevalidate={loadReports} />}
      </main>

      <AppHandoffModal
        isOpen={handoffState.open}
        onClose={() => setHandoffState({ open: false })}
        reportId={handoffState.reportId}
        contextTitle={handoffState.title}
      />

      <DisclaimerModal
        isOpen={isDisclaimerOpen}
        onClose={() => setIsDisclaimerOpen(false)}
      />
    </div>
  );
}

export default App;
