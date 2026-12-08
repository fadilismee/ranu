export interface SelectedDjpkScope {
  provCode: string; // '--' for Nasional, '01'..'38' for Provinsi
  pemdaCode: string; // '--' for Semua Pemda in Prov, '00' for Pemprov, '01'..'NN' for Kab/Kota
  provinceName: string;
  regionName: string; // Display title e.g. 'Seluruh Indonesia (38 Provinsi)' or 'Kota Bandung'
  lat: number;
  lon: number;
}

export const NATIONAL_SCOPE: SelectedDjpkScope = {
  provCode: '--',
  pemdaCode: '--',
  provinceName: 'Nasional',
  regionName: 'Seluruh Indonesia (38 Provinsi)',
  lat: -2.5,
  lon: 118.0,
};

/* Approximate capital coordinates for all 38 DJPK Kemenkeu province codes (for live Open-Meteo regional weather) */
export const DJPK_PROVINCE_COORDS: Record<string, { lat: number; lon: number }> = {
  '01': { lat: 5.5483, lon: 95.3238 }, // Aceh
  '02': { lat: 3.5952, lon: 98.6722 }, // Sumut
  '03': { lat: -0.9471, lon: 100.4172 }, // Sumbar
  '04': { lat: 0.5071, lon: 101.4478 }, // Riau
  '05': { lat: -1.6101, lon: 103.6131 }, // Jambi
  '06': { lat: -2.9761, lon: 104.7754 }, // Sumsel
  '07': { lat: -3.7928, lon: 102.2608 }, // Bengkulu
  '08': { lat: -5.3971, lon: 105.2668 }, // Lampung
  '09': { lat: -6.2088, lon: 106.8456 }, // DKI Jakarta
  '10': { lat: -6.9175, lon: 107.6191 }, // Jawa Barat
  '11': { lat: -6.9667, lon: 110.4167 }, // Jawa Tengah
  '12': { lat: -7.7956, lon: 110.3695 }, // DI Yogyakarta
  '13': { lat: -7.2575, lon: 112.7521 }, // Jawa Timur
  '14': { lat: -0.0263, lon: 109.3425 }, // Kalbar
  '15': { lat: -2.2161, lon: 113.9135 }, // Kalteng
  '16': { lat: -3.3186, lon: 114.5944 }, // Kalsel
  '17': { lat: -0.5022, lon: 117.1536 }, // Kaltim
  '18': { lat: 1.4748, lon: 124.8421 }, // Sulut
  '19': { lat: -0.9003, lon: 119.878 }, // Sulteng
  '20': { lat: -5.1477, lon: 119.4327 }, // Sulsel
  '21': { lat: -3.9985, lon: 122.513 }, // Sultra
  '22': { lat: -8.6705, lon: 115.2126 }, // Bali
  '23': { lat: -8.5833, lon: 116.1167 }, // NTB
  '24': { lat: -10.1772, lon: 123.607 }, // NTT
  '25': { lat: -3.6954, lon: 128.1814 }, // Maluku
  '26': { lat: -2.5337, lon: 140.7181 }, // Papua
  '27': { lat: 0.7893, lon: 127.3777 }, // Malut
  '28': { lat: -6.12, lon: 106.1503 }, // Banten
  '29': { lat: -2.1316, lon: 106.1169 }, // Babel
  '30': { lat: 0.5435, lon: 123.0568 }, // Gorontalo
  '31': { lat: 0.9186, lon: 104.4467 }, // Kepri
  '32': { lat: -0.8615, lon: 134.062 }, // Papua Barat
  '33': { lat: -2.6748, lon: 118.8885 }, // Sulbar
  '34': { lat: 2.8375, lon: 117.3653 }, // Kaltara
  '35': { lat: -8.4932, lon: 140.4018 }, // Papua Selatan
  '36': { lat: -3.3636, lon: 135.5021 }, // Papua Tengah
  '37': { lat: -4.0931, lon: 138.9525 }, // Papua Pegunungan
  '38': { lat: -0.8762, lon: 131.2558 }, // Papua Barat Daya
};

/* Map DJPK Province Code -> Kemendagri Wilayah.id 2-digit code so real Kecamatan & Desa load seamlessly! */
export const DJPK_TO_WILAYAH_PROV: Record<string, string> = {
  '01': '11',
  '02': '12',
  '03': '13',
  '04': '14',
  '05': '15',
  '06': '16',
  '07': '17',
  '08': '18',
  '29': '19',
  '31': '21',
  '09': '31',
  '10': '32',
  '11': '33',
  '12': '34',
  '13': '35',
  '28': '36',
  '22': '51',
  '23': '52',
  '24': '53',
  '14': '61',
  '15': '62',
  '16': '63',
  '17': '64',
  '34': '65',
  '18': '71',
  '19': '72',
  '20': '73',
  '21': '74',
  '30': '75',
  '33': '76',
  '25': '81',
  '27': '82',
  '26': '91',
  '32': '92',
  '35': '93',
  '36': '94',
  '37': '95',
  '38': '96',
};

/* Spotlight pins on the Archipelago SVG Map */
export const MAP_SPOTLIGHT_SCOPES: (SelectedDjpkScope & {
  shortName: string;
  mapCoords: { x: number; y: number };
})[] = [
  {
    provCode: '02',
    pemdaCode: '15',
    provinceName: 'Provinsi Sumatera Utara',
    regionName: 'Kota Medan',
    shortName: 'Medan',
    lat: 3.5952,
    lon: 98.6722,
    mapCoords: { x: 14, y: 32 },
  },
  {
    provCode: '09',
    pemdaCode: '00',
    provinceName: 'Provinsi DKI Jakarta',
    regionName: 'Provinsi DKI Jakarta',
    shortName: 'DKI Jakarta',
    lat: -6.2088,
    lon: 106.8456,
    mapCoords: { x: 23, y: 66 },
  },
  {
    provCode: '10',
    pemdaCode: '17',
    provinceName: 'Provinsi Jawa Barat',
    regionName: 'Kota Bandung',
    shortName: 'Bandung',
    lat: -6.9175,
    lon: 107.6191,
    mapCoords: { x: 31, y: 80 },
  },
  {
    provCode: '11',
    pemdaCode: '33',
    provinceName: 'Provinsi Jawa Tengah',
    regionName: 'Kota Semarang',
    shortName: 'Semarang',
    lat: -6.9667,
    lon: 110.4167,
    mapCoords: { x: 41, y: 67 },
  },
  {
    provCode: '13',
    pemdaCode: '37',
    provinceName: 'Provinsi Jawa Timur',
    regionName: 'Kota Surabaya',
    shortName: 'Surabaya',
    lat: -7.2575,
    lon: 112.7521,
    mapCoords: { x: 51, y: 79 },
  },
  {
    provCode: '20',
    pemdaCode: '24',
    provinceName: 'Provinsi Sulawesi Selatan',
    regionName: 'Kota Makassar',
    shortName: 'Makassar',
    lat: -5.1477,
    lon: 119.4327,
    mapCoords: { x: 66, y: 58 },
  },
  {
    provCode: '17',
    pemdaCode: '--',
    provinceName: 'Provinsi Kalimantan Timur',
    regionName: 'Kalimantan Timur (IKN & Daerah)',
    shortName: 'Kaltim',
    lat: -0.5022,
    lon: 117.1536,
    mapCoords: { x: 47, y: 43 },
  },
  {
    provCode: '26',
    pemdaCode: '--',
    provinceName: 'Provinsi Papua',
    regionName: 'Provinsi Papua',
    shortName: 'Papua',
    lat: -2.5337,
    lon: 140.7181,
    mapCoords: { x: 87, y: 53 },
  },
];

export function formatIdrCompact(idr: number): string {
  if (!idr || !Number.isFinite(idr)) return 'Rp 0';
  const abs = Math.abs(idr);
  const sign = idr < 0 ? '-' : '';
  if (abs >= 1_000_000_000_000) {
    return `${sign}Rp ${(abs / 1_000_000_000_000).toLocaleString('id-ID', {
      minimumFractionDigits: 2,
      maximumFractionDigits: 2,
    })} T`;
  }
  if (abs >= 1_000_000_000) {
    return `${sign}Rp ${(abs / 1_000_000_000).toLocaleString('id-ID', {
      minimumFractionDigits: 2,
      maximumFractionDigits: 2,
    })} M`;
  }
  if (abs >= 1_000_000) {
    return `${sign}Rp ${(abs / 1_000_000).toLocaleString('id-ID', {
      minimumFractionDigits: 1,
      maximumFractionDigits: 1,
    })} Jt`;
  }
  return `${sign}Rp ${Math.round(abs).toLocaleString('id-ID')}`;
}

export interface LiveApbdPayload {
  year: string;
  provCode: string;
  pemdaCode: string;
  portalUrl: string;
  downloadXmlUrl: string;
  summary: {
    pendapatanIdr: number;
    pendapatanRealizedIdr: number;
    pendapatanPct: number;
    padIdr: number;
    padPct: number;
    pajakDaerahIdr: number;
    pajakDaerahRealizedIdr: number;
    pajakDaerahPct: number;
    retribusiIdr: number;
    tkddIdr: number;
    tkddPct: number;
    belanjaIdr: number;
    belanjaRealizedIdr: number;
    belanjaPct: number;
    belanjaPegawaiIdr: number;
    belanjaPegawaiRealizedIdr: number;
    belanjaPegawaiPct: number;
    belanjaBarangJasaIdr: number;
    belanjaBarangJasaRealizedIdr: number;
    belanjaBarangJasaPct: number;
    belanjaModalIdr: number;
    belanjaModalRealizedIdr: number;
    belanjaModalPct: number;
    belanjaBansosIdr: number;
    belanjaHibahIdr: number;
    pegawaiSharePct: number;
    modalSharePct: number;
    nonPegawaiPublicPct: number;
  };
  rows: {
    account: string;
    level: 'header' | 'group' | 'detail';
    budgetIdr: number;
    realizedIdr: number;
    percentage: number;
  }[];
}

export interface LiveTkddItem {
  account: string;
  level: 'header' | 'group' | 'detail';
  budgetIdr: number;
  realizedIdr: number;
  percentage: number;
  rawBudgetText: string;
  rawRealizedText: string;
}

export interface LiveTkddPayload {
  year: string;
  provCode: string;
  pemdaCode: string;
  portalUrl: string;
  downloadXmlUrl: string;
  highlights: {
    totalTkdd: LiveTkddItem | null;
    danaDesa: LiveTkddItem | null;
    dau: LiveTkddItem | null;
    dbh: LiveTkddItem | null;
    dakFisik: LiveTkddItem | null;
    dakNonFisik: LiveTkddItem | null;
    bosSekolah: LiveTkddItem | null;
    bokKesehatan: LiveTkddItem | null;
    perlindunganAnak: LiveTkddItem | null;
  };
  rows: LiveTkddItem[];
}

export interface LiveApbnMacroPayload {
  uuApbn2026: {
    source: string;
    pendapatanNegaraTrillion: number;
    penerimaanPerpajakanTrillion: number;
    pajakTrillion: number;
    kepabeananCukaiTrillion: number;
    pnbpTrillion: number;
    belanjaNegaraTrillion: number;
    belanjaPemerintahPusatTrillion: number;
    belanjaKLTrillion: number;
    belanjaNonKLTrillion: number;
    tkddLivePaguIdr: number;
    tkddLiveRealizedIdr: number;
    tkddLivePct: number;
    danaDesaLivePaguIdr: number;
    danaDesaLiveRealizedIdr: number;
    danaDesaLivePct: number;
    defisitTrillion: number;
    defisitPdbPct: number;
  };
  worldBankIndicators: {
    source: string;
    gdpUsd: { year: string; value: number } | null;
    educationShareOfGovExpPct: { year: string; value: number } | null;
    inflationCpiPct: { year: string; value: number } | null;
  };
}

export interface LiveContextPayload {
  bmkgLatestQuake: {
    tanggal: string;
    jam: string;
    magnitude: string;
    kedalaman: string;
    wilayah: string;
    potensi: string;
    dirasakan: string | null;
    source: string;
  } | null;
  regionalWeather: {
    temperatureC: number;
    precipitationMm: number;
    rainMm: number;
    windKmh: number;
    weatherCode: number;
    source: string;
  } | null;
}

export async function apiGet<T>(url: string): Promise<T> {
  const res = await fetch(url);
  if (!res.ok) {
    const err = await res.json().catch(() => ({ error: `HTTP ${res.status}` }));
    throw new Error(err.error || `HTTP ${res.status}`);
  }
  return res.json() as Promise<T>;
}
