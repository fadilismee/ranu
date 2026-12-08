import React, { useCallback, useEffect, useState } from 'react';
import { apiGet, NATIONAL_SCOPE, SelectedDjpkScope } from './lib/api';
import { ActiveTab, NavbarAndDock } from './components/NavbarAndDock';
import { ApiCivicReport, FeedAndDetailView } from './components/FeedAndDetailView';
import { ApbdView } from './components/ApbdView';
import { AiTransparencyView } from './components/WhistleblowerAndAiLogView';
import { DisclaimerModal } from './components/CreateReportModal';
import { AppHandoffModal } from './components/AppHandoffModal';

export function App() {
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

  return (
    <div className="liquid-ambient-stage pb-28">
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
