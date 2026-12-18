'use strict';

const express = require('express');
const cors = require('cors');
const spotifyUrlInfo = require('spotify-url-info');

const app = express();
const port = Number(process.env.PORT || 3000);
const { getTracks } = spotifyUrlInfo(fetch);

const PLAYLISTS = {
  turkey: 'https://open.spotify.com/playlist/37i9dQZEVXbIVYVBNw9D5K',
  global: 'https://open.spotify.com/playlist/37i9dQZEVXbMDoHDwVN2tF',
};

const DAILY_CHARTS = {
  turkey: 'https://kworb.net/spotify/country/tr_daily.html',
  global: 'https://kworb.net/spotify/country/global_daily.html',
};

const CACHE_MS = 30 * 60 * 1000;
let cache = null;
let cacheTime = 0;
let activeRequest = null;
const coverRequestCache = new Map();

app.disable('x-powered-by');
app.use(cors());
app.use(express.json());

function firstText(...values) {
  for (const value of values) {
    if (typeof value === 'string' && value.trim()) return value.trim();
  }
  return '';
}

function decodeHtml(value) {
  const named = {
    amp: '&',
    apos: "'",
    gt: '>',
    lt: '<',
    nbsp: ' ',
    quot: '"',
  };

  return String(value || '')
    .replace(/<[^>]*>/g, '')
    .replace(/&(#x[0-9a-f]+|#\d+|[a-z]+);/gi, (match, entity) => {
      if (entity[0] === '#') {
        const hex = entity[1]?.toLowerCase() === 'x';
        const number = Number.parseInt(entity.slice(hex ? 2 : 1), hex ? 16 : 10);
        return Number.isFinite(number) ? String.fromCodePoint(number) : match;
      }
      return named[entity.toLowerCase()] ?? match;
    })
    .replace(/\s+/g, ' ')
    .trim();
}

function parseNumber(value) {
  const normalized = decodeHtml(value).replace(/[^\d+-]/g, '');
  if (!normalized || normalized === '+' || normalized === '-') return null;
  const number = Number.parseInt(normalized, 10);
  return Number.isFinite(number) ? number : null;
}

function spotifyTrackId(url) {
  const match = String(url || '').match(/(?:track\/|spotify:track:)([A-Za-z0-9]+)/);
  return match?.[1] || '';
}

function fetchSpotifyCover(spotifyUrl) {
  const trackId = spotifyTrackId(spotifyUrl);
  if (!trackId) return Promise.resolve('');

  const cached = coverRequestCache.get(trackId);
  if (cached) return cached;

  const request = fetch(
    `https://open.spotify.com/oembed?url=${encodeURIComponent(spotifyUrl)}`,
    {
      headers: {
        'user-agent': 'Mozilla/5.0 (compatible; ManifyCharts/2.0)',
        accept: 'application/json',
      },
      signal: AbortSignal.timeout(10000),
    },
  )
    .then(async (response) => {
      if (!response.ok) return '';
      const data = await response.json();
      return firstText(data?.thumbnail_url);
    })
    .catch((error) => {
      console.warn(`Spotify kapağı alınamadı (${trackId}):`, error?.message || error);
      return '';
    });

  coverRequestCache.set(trackId, request);
  return request;
}

async function enrichTopCovers(tracks, count = 10) {
  const result = tracks.map((track) => ({ ...track }));
  const targets = result
    .slice(0, count)
    .filter((track) => !track.imageUrl && spotifyTrackId(track.spotifyUrl));

  // Spotify'a aynı anda çok fazla istek göndermemek için beşerli gruplar.
  for (let start = 0; start < targets.length; start += 5) {
    const batch = targets.slice(start, start + 5);
    await Promise.all(
      batch.map(async (track) => {
        track.imageUrl = await fetchSpotifyCover(track.spotifyUrl);
      }),
    );
  }

  return result;
}

function artistText(track) {
  if (Array.isArray(track.artists)) {
    const names = track.artists
      .map((artist) => typeof artist === 'string' ? artist : artist?.name)
      .filter(Boolean);
    if (names.length) return names.join(', ');
  }

  return firstText(
    track.artist,
    track.subtitle,
    track.show?.publisher,
    'Bilinmeyen sanatçı',
  );
}

function imageUrl(track) {
  const images = track.album?.images || track.images || track.coverArt?.sources;
  if (Array.isArray(images) && images.length) {
    const preferred = images.find((image) => (image?.width || 0) >= 300) || images[0];
    return firstText(preferred?.url, preferred?.src);
  }

  return firstText(
    track.image,
    track.imageUrl,
    track.cover,
    track.thumbnail,
  );
}

function spotifyUrl(track) {
  return firstText(
    track.external_urls?.spotify,
    track.externalUrl,
    track.uri?.startsWith('spotify:track:')
      ? `https://open.spotify.com/track/${track.uri.split(':').pop()}`
      : '',
    track.id ? `https://open.spotify.com/track/${track.id}` : '',
  );
}

function normalizeTrack(track, index) {
  return {
    rank: index + 1,
    title: firstText(track.name, track.title, track.track, 'Bilinmeyen şarkı'),
    artist: artistText(track),
    imageUrl: imageUrl(track),
    spotifyUrl: spotifyUrl(track),
    dailyStreams: null,
    dailyChange: null,
    totalStreams: null,
    chartDate: null,
  };
}

async function fetchPlaylist(url) {
  const tracks = await getTracks(url, {
    headers: {
      'user-agent': 'Mozilla/5.0 (compatible; ManifyCharts/1.0)',
      'accept-language': 'tr-TR,tr;q=0.9,en;q=0.8',
    },
  });

  if (!Array.isArray(tracks) || tracks.length === 0) {
    throw new Error(`Spotify listesi boş döndü: ${url}`);
  }

  return tracks.slice(0, 50).map(normalizeTrack);
}

function parseDailyChart(html, sourceUrl) {
  const titleMatch = html.match(
    /Spotify Daily Chart\s*-\s*[^<]+?\s*-\s*(\d{4})\/(\d{2})\/(\d{2})/i,
  );
  const chartDate = titleMatch
    ? `${titleMatch[1]}-${titleMatch[2]}-${titleMatch[3]}`
    : null;

  const tbody = html.match(/<tbody[^>]*>([\s\S]*?)<\/tbody>/i)?.[1];
  if (!tbody) {
    throw new Error(`Günlük chart tablosu bulunamadı: ${sourceUrl}`);
  }

  const rows = [...tbody.matchAll(/<tr[^>]*>([\s\S]*?)<\/tr>/gi)];
  const tracks = [];

  for (const row of rows) {
    const cells = [...row[1].matchAll(/<td[^>]*>([\s\S]*?)<\/td>/gi)]
      .map((match) => match[1]);

    if (cells.length < 11) continue;

    const links = [...cells[2].matchAll(
      /<a[^>]+href=["'][^"']*\/(artist|track)\/([A-Za-z0-9]+)\.html["'][^>]*>([\s\S]*?)<\/a>/gi,
    )].map((match) => ({
      type: match[1].toLowerCase(),
      id: match[2],
      text: decodeHtml(match[3]),
    }));

    const trackLink = links.find((link) => link.type === 'track');
    if (!trackLink) continue;

    const artists = links
      .filter((link) => link.type === 'artist')
      .map((link) => link.text)
      .filter(Boolean);

    const rank = parseNumber(cells[0]);
    const dailyStreams = parseNumber(cells[6]);
    if (rank == null || dailyStreams == null) continue;

    tracks.push({
      rank,
      title: trackLink.text || 'Bilinmeyen şarkı',
      artist: artists.length ? [...new Set(artists)].join(', ') : 'Bilinmeyen sanatçı',
      imageUrl: '',
      spotifyUrl: `https://open.spotify.com/track/${trackLink.id}`,
      dailyStreams,
      dailyChange: parseNumber(cells[7]),
      totalStreams: parseNumber(cells[10]),
      chartDate,
    });
  }

  if (tracks.length < 50) {
    throw new Error(`Günlük chart eksik döndü (${tracks.length} şarkı): ${sourceUrl}`);
  }

  return {
    chartDate,
    tracks: tracks.sort((a, b) => a.rank - b.rank).slice(0, 50),
  };
}

async function fetchDailyChart(url) {
  const response = await fetch(url, {
    headers: {
      'user-agent': 'Mozilla/5.0 (compatible; ManifyCharts/2.0)',
      'accept-language': 'en-US,en;q=0.9',
    },
    signal: AbortSignal.timeout(15000),
  });

  if (!response.ok) {
    throw new Error(`Günlük chart alınamadı (${response.status}): ${url}`);
  }

  return parseDailyChart(await response.text(), url);
}

function mergeChartWithPlaylist(chartResult, playlistResult) {
  const playlist = playlistResult.status === 'fulfilled'
    ? playlistResult.value
    : [];
  const playlistById = new Map(
    playlist
      .map((track) => [spotifyTrackId(track.spotifyUrl), track])
      .filter(([id]) => id),
  );

  if (chartResult.status === 'fulfilled') {
    return chartResult.value.tracks.map((track) => {
      const playlistTrack = playlistById.get(spotifyTrackId(track.spotifyUrl));
      return {
        ...track,
        title: playlistTrack?.title || track.title,
        artist: playlistTrack?.artist || track.artist,
        imageUrl: playlistTrack?.imageUrl || '',
      };
    });
  }

  if (playlist.length) {
    console.warn('Günlük dinlenme sayıları alınamadı:', chartResult.reason);
    return playlist;
  }

  throw chartResult.reason instanceof Error
    ? chartResult.reason
    : new Error('Spotify listesi ve günlük chart verisi alınamadı.');
}

async function buildCharts() {
  const [turkeyPlaylist, globalPlaylist, turkeyDaily, globalDaily] =
    await Promise.allSettled([
    fetchPlaylist(PLAYLISTS.turkey),
    fetchPlaylist(PLAYLISTS.global),
    fetchDailyChart(DAILY_CHARTS.turkey),
    fetchDailyChart(DAILY_CHARTS.global),
  ]);

  const turkeyMerged = mergeChartWithPlaylist(turkeyDaily, turkeyPlaylist);
  const globalMerged = mergeChartWithPlaylist(globalDaily, globalPlaylist);
  const [turkey, global] = await Promise.all([
    enrichTopCovers(turkeyMerged),
    enrichTopCovers(globalMerged),
  ]);

  return {
    source: 'Spotify Top 50 playlists + public daily chart data',
    updatedAt: new Date().toISOString(),
    chartDates: {
      turkey: turkeyDaily.status === 'fulfilled' ? turkeyDaily.value.chartDate : null,
      global: globalDaily.status === 'fulfilled' ? globalDaily.value.chartDate : null,
    },
    turkey,
    global,
  };
}

async function getCharts(force = false) {
  const isFresh = cache && Date.now() - cacheTime < CACHE_MS;
  if (!force && isFresh) return cache;
  if (activeRequest) return activeRequest;

  activeRequest = buildCharts()
    .then((data) => {
      cache = data;
      cacheTime = Date.now();
      return data;
    })
    .finally(() => {
      activeRequest = null;
    });

  return activeRequest;
}

app.get('/', (_req, res) => {
  res.json({
    name: 'Manify Spotify Daily Top 50 API',
    endpoints: ['/api/charts', '/api/charts?refresh=1', '/health'],
    trackFields: [
      'rank',
      'title',
      'artist',
      'imageUrl',
      'spotifyUrl',
      'dailyStreams',
      'dailyChange',
      'totalStreams',
      'chartDate',
    ],
  });
});

app.get('/health', (_req, res) => {
  res.json({ ok: true, cached: Boolean(cache), updatedAt: cache?.updatedAt || null });
});

app.get('/api/charts', async (req, res) => {
  try {
    const data = await getCharts(req.query.refresh === '1');
    res.set('Cache-Control', 'public, max-age=300');
    res.json(data);
  } catch (error) {
    console.error(error);
    res.status(502).json({
      error: 'Spotify listeleri alınamadı.',
      detail: error instanceof Error ? error.message : String(error),
    });
  }
});

app.listen(port, '0.0.0.0', () => {
  console.log(`Manify backend: http://localhost:${port}`);
  console.log(`Charts JSON: http://localhost:${port}/api/charts`);
});
