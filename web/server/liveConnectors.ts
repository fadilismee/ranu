export interface ApbdRowItem {
  account: string;
  level: 'header' | 'group' | 'detail';
  budgetIdr: number;
  realizedIdr: number;
  percentage: number;
}

export interface TkddRowItem {
  account: string;
  level: 'header' | 'group' | 'detail';
  budgetIdr: number;
  realizedIdr: number;
  percentage: number;
  rawBudgetText: string;
  rawRealizedText: string;
}

interface CacheEntry<T> {
  data: T;
  fetchedAt: string;
  expiresAt: number;
}

const cache = new Map<string, CacheEntry<unknown>>();
const DEFAULT_TTL_MS = 10 * 60 * 1000; // 10 minutes

async function withCache<T>(
  key: string,
  fetcher: () => Promise<T>,
  forceRefresh = false,
  ttlMs = DEFAULT_TTL_MS
): Promise<{ data: T; fetchedAt: string; fromCache: boolean }> {
  const existing = cache.get(key) as CacheEntry<T> | undefined;
  if (!forceRefresh && existing && existing.expiresAt > Date.now()) {
    return { data: existing.data, fetchedAt: existing.fetchedAt, fromCache: true };
  }
  try {
    const data = await fetcher();
    const fetchedAt = new Date().toISOString();
    cache.set(key, { data, fetchedAt, expiresAt: Date.now() + ttlMs });
    return { data, fetchedAt, fromCache: false };
  } catch (err) {
    if (existing) {
      return { data: existing.data, fetchedAt: existing.fetchedAt, fromCache: true };
    }
    throw err;
  }
}

async function fetchWithTimeout(url: string, timeoutMs = 12000): Promise<Response> {
  const ctrl = new AbortController();
  const timer = setTimeout(() => ctrl.abort(), timeoutMs);
  try {
    return await fetch(url, {
      signal: ctrl.signal,
      headers: {
        'User-Agent': 'OpenSipil-CivicTransparency/1.0 (+http://localhost:5173)',
        Accept: 'application/json, text/xml, text/plain, */*',
      },
    });
  } finally {
    clearTimeout(timer);
  }
}

function parseSpreadsheetXmlRows(xml: string): string[][] {
  const rows: string[][] = [];
  const rowMatches = xml.matchAll(/<Row>([\s\S]*?)<\/Row>/g);
  for (const rm of rowMatches) {
    const cells = [...rm[1].matchAll(/<Data[^>]*>([\s\S]*?)<\/Data>/g)].map((cm) =>
      cm[1].replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>')
    );
    if (cells.length > 0) rows.push(cells);
  }
  return rows;
}

/* Parse Indonesian formatted Miliar string like "661.665,87 M" -> exact Rupiah number */
function parseIndonesianMiliarToIdr(text: string): number {
  if (!text) return 0;
  const cleaned = text
    .replace(/M/gi, '')
    .replace(/\s+/g, '')
    .replace(/\./g, '')
    .replace(',', '.');
  const val = parseFloat(cleaned);
  return Number.isFinite(val) ? val * 1_000_000_000 : 0;
}

/* 1. DJPK Kemenkeu Live Provinces & Pemda */
export async function getDjpkProvinces(year = '2026') {
  return withCache(`djpk:prov:${year}`, async () => {
    const res = await fetchWithTimeout(`https://djpk.kemenkeu.go.id/portal/provinsi/${year}`);
    if (!res.ok) throw new Error(`DJPK provinsi HTTP ${res.status}`);
    const obj = (await res.json()) as Record<string, string>;
    return Object.entries(obj)
      .filter(([code]) => code !== '--')
      .map(([code, name]) => ({ code, name: name.trim() }))
      .sort((a, b) => a.name.localeCompare(b.name, 'id'));
  });
}

export async function getDjpkPemda(provCode: string, year = '2026') {
  return withCache(`djpk:pemda:${provCode}:${year}`, async () => {
    const res = await fetchWithTimeout(
      `https://djpk.kemenkeu.go.id/portal/pemda/${provCode}/${year}`
    );
    if (!res.ok) throw new Error(`DJPK pemda HTTP ${res.status}`);
    const obj = (await res.json()) as Record<string, string>;
    return Object.entries(obj)
      .map(([code, name]) => ({ code, name: name.trim() }))
      .sort((a, b) => {
        if (a.code === '--') return -1;
        if (b.code === '--') return 1;
        if (a.code === '00') return -1;
        if (b.code === '00') return 1;
        return a.name.localeCompare(b.name, 'id');
      });
  });
}

/* 2. DJPK Kemenkeu Live Postur APBD & Realisasi */
export async function getLiveApbd(
  provCode = '--',
  pemdaCode = '--',
  year = '2026',
  forceRefresh = false
) {
  const sourceUrl = `https://djpk.kemenkeu.go.id/portal/csv_apbd?type=apbd&periode=12&tahun=${year}&provinsi=${provCode}&pemda=${pemdaCode}`;
  const res = await withCache(
    `djpk:apbd:${year}:${provCode}:${pemdaCode}`,
    async () => {
      const resp = await fetchWithTimeout(sourceUrl);
      if (!resp.ok) throw new Error(`DJPK APBD HTTP ${resp.status}`);
      const xml = await resp.text();
      const rawRows = parseSpreadsheetXmlRows(xml);

      const topHeaders = new Set([
        'Pendapatan Daerah',
        'Belanja Daerah',
        'Pembiayaan Daerah',
      ]);
      const groupHeaders = new Set([
        'PAD',
        'TKDD',
        'Pendapatan Lainnya',
        'Belanja Pegawai',
        'Belanja Barang dan Jasa',
        'Belanja Modal',
        'Belanja Lainnya',
        'Penerimaan Pembiayaan Daerah',
        'Pengeluaran Pembiayaan Daerah',
      ]);

      const parsed: ApbdRowItem[] = [];
      let prevKey = '';

      for (let i = 1; i < rawRows.length; i++) {
        const [rawAcc, rawAngg, rawReal, rawPct] = rawRows[i];
        if (!rawAcc) continue;
        const account = rawAcc.trim();
        const budgetIdr = parseFloat(rawAngg || '0') || 0;
        const realizedIdr = parseFloat(rawReal || '0') || 0;
        const percentage = parseFloat(rawPct || '0') || 0;

        // Deduplicate consecutive identical group+sub-item rows in DJPK XML (e.g., Belanja Pegawai, Belanja Modal)
        const dedupKey = `${account}|${budgetIdr}|${realizedIdr}`;
        if (dedupKey === prevKey) continue;
        prevKey = dedupKey;

        const level: ApbdRowItem['level'] = topHeaders.has(account)
          ? 'header'
          : groupHeaders.has(account)
          ? 'group'
          : 'detail';

        parsed.push({ account, level, budgetIdr, realizedIdr, percentage });
      }

      const findAcc = (name: string) => parsed.find((r) => r.account === name);
      const pendapatan = findAcc('Pendapatan Daerah');
      const pad = findAcc('PAD');
      const pajakDaerah = findAcc('Pajak Daerah');
      const retribusi = findAcc('Retribusi Daerah');
      const tkddInApbd = findAcc('TKDD');
      const belanjaDaerah = findAcc('Belanja Daerah');
      const belanjaPegawai = findAcc('Belanja Pegawai');
      const belanjaBarangJasa = findAcc('Belanja Barang dan Jasa');
      const belanjaModal = findAcc('Belanja Modal');
      const belanjaBansos = findAcc('Belanja Bantuan Sosial');
      const belanjaHibah = findAcc('Belanja Hibah');

      const totalBelanja = belanjaDaerah?.budgetIdr || 1;
      const pegawaiSharePct = Number(
        (((belanjaPegawai?.budgetIdr || 0) / totalBelanja) * 100).toFixed(1)
      );
      const modalSharePct = Number(
        (((belanjaModal?.budgetIdr || 0) / totalBelanja) * 100).toFixed(1)
      );
      const nonPegawaiPublicPct = Number((100 - pegawaiSharePct).toFixed(1));

      return {
        year,
        provCode,
        pemdaCode,
        portalUrl: 'https://djpk.kemenkeu.go.id/portal/data/apbd',
        downloadXmlUrl: sourceUrl,
        summary: {
          pendapatanIdr: pendapatan?.budgetIdr || 0,
          pendapatanRealizedIdr: pendapatan?.realizedIdr || 0,
          pendapatanPct: pendapatan?.percentage || 0,
          padIdr: pad?.budgetIdr || 0,
          padPct: pad?.percentage || 0,
          pajakDaerahIdr: pajakDaerah?.budgetIdr || 0,
          pajakDaerahRealizedIdr: pajakDaerah?.realizedIdr || 0,
          pajakDaerahPct: pajakDaerah?.percentage || 0,
          retribusiIdr: retribusi?.budgetIdr || 0,
          tkddIdr: tkddInApbd?.budgetIdr || 0,
          tkddPct: tkddInApbd?.percentage || 0,
          belanjaIdr: belanjaDaerah?.budgetIdr || 0,
          belanjaRealizedIdr: belanjaDaerah?.realizedIdr || 0,
          belanjaPct: belanjaDaerah?.percentage || 0,
          belanjaPegawaiIdr: belanjaPegawai?.budgetIdr || 0,
          belanjaPegawaiRealizedIdr: belanjaPegawai?.realizedIdr || 0,
          belanjaPegawaiPct: belanjaPegawai?.percentage || 0,
          belanjaBarangJasaIdr: belanjaBarangJasa?.budgetIdr || 0,
          belanjaBarangJasaRealizedIdr: belanjaBarangJasa?.realizedIdr || 0,
          belanjaBarangJasaPct: belanjaBarangJasa?.percentage || 0,
          belanjaModalIdr: belanjaModal?.budgetIdr || 0,
          belanjaModalRealizedIdr: belanjaModal?.realizedIdr || 0,
          belanjaModalPct: belanjaModal?.percentage || 0,
          belanjaBansosIdr: belanjaBansos?.budgetIdr || 0,
          belanjaHibahIdr: belanjaHibah?.budgetIdr || 0,
          pegawaiSharePct,
          modalSharePct,
          nonPegawaiPublicPct,
        },
        rows: parsed,
      };
    },
    forceRefresh
  );

  return res;
}

/* 3. DJPK Kemenkeu Live Aliran APBN ke Daerah (TKDD & Dana Desa) */
export async function getLiveTkddApbn(
  provCode = '--',
  pemdaCode = '--',
  year = '2026',
  forceRefresh = false
) {
  const sourceUrl = `https://djpk.kemenkeu.go.id/portal/csv?type=tkdd&tahun=${year}&provinsi=${provCode}&pemda=${pemdaCode}`;
  return withCache(
    `djpk:tkdd:${year}:${provCode}:${pemdaCode}`,
    async () => {
      const resp = await fetchWithTimeout(sourceUrl);
      if (!resp.ok) throw new Error(`DJPK TKDD HTTP ${resp.status}`);
      const xml = await resp.text();
      const rawRows = parseSpreadsheetXmlRows(xml);

      const items: TkddRowItem[] = [];
      for (let i = 1; i < rawRows.length; i++) {
        const [rawAcc, rawAngg, rawReal, rawPct] = rawRows[i];
        if (!rawAcc) continue;
        const leadingSpaces = (rawAcc.match(/^\s*/) || [''])[0].length;
        const account = rawAcc.trim();
        const level: TkddRowItem['level'] =
          leadingSpaces === 0 ? 'header' : leadingSpaces <= 6 ? 'group' : 'detail';

        const budgetIdr = parseIndonesianMiliarToIdr(rawAngg || '0');
        const realizedIdr = parseIndonesianMiliarToIdr(rawReal || '0');
        let percentage = parseFloat(rawPct || '0') || 0;
        if (account === 'TOTAL TKDD' && budgetIdr > 0) {
          percentage = Number(((realizedIdr / budgetIdr) * 100).toFixed(2));
        }

        items.push({
          account,
          level,
          budgetIdr,
          realizedIdr,
          percentage,
          rawBudgetText: (rawAngg || '').trim(),
          rawRealizedText: (rawReal || '').trim(),
        });
      }

      const findItem = (substr: string) =>
        items.find((x) => x.account.toLowerCase() === substr.toLowerCase()) ||
        items.find((x) => x.account.toLowerCase().includes(substr.toLowerCase()));

      return {
        year,
        provCode,
        pemdaCode,
        portalUrl: 'https://djpk.kemenkeu.go.id/portal/data/tkdd',
        downloadXmlUrl: sourceUrl,
        highlights: {
          totalTkdd: findItem('TOTAL TKDD') || findItem('TRANSFER KE DAERAH') || null,
          danaDesa: findItem('DANA DESA') || null,
          dau: findItem('Dana Alokasi Umum') || null,
          dbh: findItem('Dana Bagi Hasil') || null,
          dakFisik: findItem('Dana Alokasi Khusus Fisik') || null,
          dakNonFisik: findItem('Dana Alokasi Khusus Nonfisik') || null,
          bosSekolah: findItem('Dana Bantuan Operasional Sekolah') || null,
          bokKesehatan: findItem('Dana Bantuan Operasional Kesehatan') || null,
          perlindunganAnak: findItem('Dana Pelayanan Perlindungan Perempuan dan Anak') || null,
        },
        rows: items,
      };
    },
    forceRefresh
  );
}

/* 4. Postur Nasional UU APBN Kemenkeu + Live World Bank Macro Indicators */
export async function getLiveApbnMacro(forceRefresh = false) {
  return withCache(
    'macro:apbn:idn',
    async () => {
      const [tkdd2026, wbGdp, wbEdu, wbInf] = await Promise.allSettled([
        getLiveTkddApbn('--', '--', '2026', forceRefresh),
        fetchWithTimeout(
          'https://api.worldbank.org/v2/country/IDN/indicator/NY.GDP.MKTP.CD?format=json&per_page=6'
        ).then((r) => r.json()),
        fetchWithTimeout(
          'https://api.worldbank.org/v2/country/IDN/indicator/SE.XPD.TOTL.GB.ZS?format=json&per_page=8'
        ).then((r) => r.json()),
        fetchWithTimeout(
          'https://api.worldbank.org/v2/country/IDN/indicator/FP.CPI.TOTL.ZG?format=json&per_page=6'
        ).then((r) => r.json()),
      ]);

      const pickWbLatest = (settled: PromiseSettledResult<unknown>) => {
        if (settled.status !== 'fulfilled' || !Array.isArray(settled.value)) return null;
        const arr = settled.value[1] as { date: string; value: number | null }[] | undefined;
        const hit = arr?.find((x) => x.value !== null);
        return hit ? { year: hit.date, value: hit.value! } : null;
      };

      const liveTkdd = tkdd2026.status === 'fulfilled' ? tkdd2026.value.data : null;

      return {
        uuApbn2026: {
          source: 'UU APBN 2026 Kemenkeu RI & Live SIKD DJPK',
          pendapatanNegaraTrillion: 3153.6,
          penerimaanPerpajakanTrillion: 2693.7,
          pajakTrillion: 2357.7,
          kepabeananCukaiTrillion: 336.0,
          pnbpTrillion: 459.2,
          belanjaNegaraTrillion: 3842.7,
          belanjaPemerintahPusatTrillion: 3116.5,
          belanjaKLTrillion: 1510.5,
          belanjaNonKLTrillion: 1606.0,
          tkddLivePaguIdr: liveTkdd?.highlights.totalTkdd?.budgetIdr || 725_393_760_000_000,
          tkddLiveRealizedIdr: liveTkdd?.highlights.totalTkdd?.realizedIdr || 672_700_990_000_000,
          tkddLivePct: liveTkdd?.highlights.totalTkdd?.percentage || 92.74,
          danaDesaLivePaguIdr: liveTkdd?.highlights.danaDesa?.budgetIdr || 63_727_890_000_000,
          danaDesaLiveRealizedIdr: liveTkdd?.highlights.danaDesa?.realizedIdr || 23_226_920_000_000,
          danaDesaLivePct: liveTkdd?.highlights.danaDesa?.percentage || 36.45,
          defisitTrillion: 689.1,
          defisitPdbPct: 2.68,
        },
        worldBankIndicators: {
          source: 'World Bank Open Data API (Country: IDN)',
          gdpUsd: pickWbLatest(wbGdp),
          educationShareOfGovExpPct: pickWbLatest(wbEdu),
          inflationCpiPct: pickWbLatest(wbInf),
        },
      };
    },
    forceRefresh
  );
}

/* 5. Master Wilayah Resmi Kemendagri 4-Tingkat (wilayah.id) */
export async function getWilayahChildren(
  level: 'provinces' | 'regencies' | 'districts' | 'villages',
  parentCode?: string
) {
  const url =
    level === 'provinces'
      ? 'https://wilayah.id/api/provinces.json'
      : `https://wilayah.id/api/${level}/${parentCode}.json`;

  return withCache(
    `wilayah:${level}:${parentCode || 'root'}`,
    async () => {
      const resp = await fetchWithTimeout(url);
      if (!resp.ok) throw new Error(`wilayah.id HTTP ${resp.status}`);
      const json = (await resp.json()) as { data: { code: string; name: string }[] };
      return json.data || [];
    },
    false,
    60 * 60 * 1000
  );
}

/* 6. Live BMKG Gempa/Bencana + Open-Meteo Cuaca & Curah Hujan Daerah */
export async function getLiveCivicContext(lat = -6.9175, lon = 107.6191, forceRefresh = false) {
  const coordKey = `${lat.toFixed(2)},${lon.toFixed(2)}`;
  return withCache(
    `context:${coordKey}`,
    async () => {
      const [bmkgAuto, openMeteo] = await Promise.allSettled([
        fetchWithTimeout('https://data.bmkg.go.id/DataMKG/TEWS/autogempa.json').then((r) =>
          r.json()
        ),
        fetchWithTimeout(
          `https://api.open-meteo.com/v1/forecast?latitude=${lat}&longitude=${lon}&current=temperature_2m,precipitation,rain,weather_code,wind_speed_10m&timezone=auto`
        ).then((r) => r.json()),
      ]);

      const gempa =
        bmkgAuto.status === 'fulfilled' ? bmkgAuto.value?.Infogempa?.gempa || null : null;
      const weather =
        openMeteo.status === 'fulfilled' ? openMeteo.value?.current || null : null;

      return {
        bmkgLatestQuake: gempa
          ? {
              tanggal: gempa.Tanggal,
              jam: gempa.Jam,
              magnitude: gempa.Magnitude,
              kedalaman: gempa.Kedalaman,
              wilayah: gempa.Wilayah,
              potensi: gempa.Potensi,
              dirasakan: gempa.Dirasakan || null,
              source: 'BMKG TEWS Live (data.bmkg.go.id)',
            }
          : null,
        regionalWeather: weather
          ? {
              temperatureC: weather.temperature_2m,
              precipitationMm: weather.precipitation,
              rainMm: weather.rain,
              windKmh: weather.wind_speed_10m,
              weatherCode: weather.weather_code,
              source: 'Open-Meteo Weather Telemetry',
            }
          : null,
      };
    },
    forceRefresh,
    5 * 60 * 1000
  );
}

/* 7. Live OpenStreetMap Nominatim Geocoding in Indonesia */
export async function searchIndonesiaLocation(query: string) {
  const q = encodeURIComponent(`${query}, Indonesia`);
  return withCache(`osm:${q}`, async () => {
    const resp = await fetchWithTimeout(
      `https://nominatim.openstreetmap.org/search?q=${q}&countrycodes=id&format=jsonv2&limit=5`
    );
    if (!resp.ok) throw new Error(`Nominatim HTTP ${resp.status}`);
    const items = (await resp.json()) as {
      place_id: number;
      display_name: string;
      lat: string;
      lon: string;
      type: string;
    }[];
    return items.map((i) => ({
      placeId: i.place_id,
      displayName: i.display_name,
      lat: parseFloat(i.lat),
      lon: parseFloat(i.lon),
      type: i.type,
    }));
  });
}
