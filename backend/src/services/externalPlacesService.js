const env = require('../config/env');
const { haversineKm } = require('./smartMatchService');
const { findNearestTamilNaduLocation } = require('../data/tamilNaduLocations');

const CACHE_TTL_MS = 10 * 60 * 1000; // 10 minutes
const STALE_TTL_MS = 60 * 60 * 1000; // 1 hour stale fallback on upstream error
const MAX_CACHE_ENTRIES = 150;
const OVERPASS_MIN_INTERVAL_MS = 1500;
const NOMINATIM_MIN_INTERVAL_MS = 1150; // Nominatim usage policy: max 1 req/sec
const OVERPASS_TIMEOUT_MS = 3500;
const NOMINATIM_TIMEOUT_MS = 3000;
const OSM_TOTAL_BUDGET_MS = 6500;
const OVERPASS_BACKOFF_MS = 60 * 1000;

const OVERPASS_ENDPOINTS = ['https://overpass-api.de/api/interpreter'];

const cacheStore = new Map();
const inFlightRequests = new Map();
let lastOverpassRequestAt = 0;
let lastNominatimRequestAt = 0;
let overpassUnavailableUntil = 0;

function getExternalProviderStatus() {
  const provider = env.externalPlaces.provider || 'none';
  const hasGoogleKey = Boolean(env.externalPlaces.googlePlacesApiKey);
  return {
    enabled: Boolean(env.externalPlaces.enabled),
    provider,
    configured:
      provider === 'google_places'
        ? hasGoogleKey
        : provider === 'osm_overpass',
    requiresCredentials: provider === 'google_places' && !hasGoogleKey,
    attribution:
      provider === 'osm_overpass'
        ? '© OpenStreetMap contributors (ODbL)'
        : provider === 'google_places'
        ? 'Powered by Google'
        : '',
  };
}

function normalizeNameForDedup(name) {
  return String(name || '')
    .toLowerCase()
    .replace(
      /\b(demo|hostel|hostal|paying guest|pg|residency|homes?|stay|ladies|mens|men's|women's)\b/g,
      ''
    )
    .replace(/[^a-z0-9]/g, '')
    .trim();
}

function isRelevantAccommodation(tags = {}, meta = {}) {
  const name = String(tags.name || meta.name || '').trim();
  if (!name) return false;
  const lowerName = name.toLowerCase();

  // Exclude non-accommodation campus/commercial entries unless explicitly a hostel/dormitory
  const osmType = String(meta.type || '').toLowerCase();
  const osmClass = String(meta.class || '').toLowerCase();
  if (
    ['college', 'university', 'school', 'hospital', 'clinic', 'restaurant', 'cafe', 'bank'].includes(
      osmType
    ) ||
    ['restaurant', 'cafe', 'bank', 'hospital', 'clinic', 'school', 'college'].includes(
      String(tags.amenity || '').toLowerCase()
    )
  ) {
    if (tags.tourism !== 'hostel' && osmType !== 'hostel') {
      return false;
    }
  }

  if (
    osmType === 'hostel' ||
    osmType === 'guest_house' ||
    tags.tourism === 'hostel' ||
    tags.amenity === 'dormitory' ||
    tags.building === 'dormitory'
  ) {
    return true;
  }

  if (
    /\b(pg|p\.g\.|paying guest|hostel|hostal|dormitory|co-living|coliving|ladies hostel|mens hostel|men's hostel|women's hostel|working women)\b/i.test(
      lowerName
    )
  ) {
    return true;
  }

  if (tags.tourism === 'guest_house' || (osmClass === 'tourism' && osmType === 'guest_house')) {
    if (/\b(resort|villa|palace|spa|club)\b/i.test(lowerName)) {
      return false;
    }
    return true;
  }

  return false;
}

function inferGenderFromTags(tags = {}, fallbackName = '') {
  const name = String(tags.name || fallbackName || '').toLowerCase();
  if (
    tags.female === 'only' ||
    tags.women === 'only' ||
    /\b(girls|ladies|women|women's|womens|female)\b/i.test(name)
  ) {
    return 'Girls';
  }
  if (
    tags.male === 'only' ||
    tags.men === 'only' ||
    /\b(boys|gents|mens|men's|male)\b/i.test(name)
  ) {
    return 'Boys';
  }
  return 'Not specified';
}

function buildListingFromTags({
  id,
  name,
  lat,
  lng,
  userLat,
  userLng,
  tags = {},
  addrObj = {},
  sourceType = 'node',
  osmId = '',
  displayName = '',
}) {
  const nearest = findNearestTamilNaduLocation(lat, lng, 60);
  const phone = String(
    tags['contact:phone'] ||
      tags.phone ||
      tags['contact:mobile'] ||
      tags.mobile ||
      ''
  ).trim();
  const email = String(tags['contact:email'] || tags.email || '').trim();
  const website = String(
    tags['contact:website'] || tags.website || tags.url || ''
  ).trim();
  const openingHours = String(tags.opening_hours || '').trim();

  const locality = String(
    tags['addr:suburb'] ||
      tags['addr:neighbourhood'] ||
      tags['addr:hamlet'] ||
      addrObj.suburb ||
      addrObj.neighbourhood ||
      addrObj.quarter ||
      addrObj.residential ||
      nearest?.name ||
      ''
  ).trim();
  const city = String(
    tags['addr:city'] ||
      tags['addr:town'] ||
      addrObj.city ||
      addrObj.town ||
      addrObj.village ||
      nearest?.city ||
      ''
  ).trim();
  const district = String(
    tags['addr:district'] ||
      addrObj.state_district ||
      addrObj.county ||
      nearest?.district ||
      ''
  )
    .replace(/\s+district$/i, '')
    .trim();
  const state = String(tags['addr:state'] || addrObj.state || 'Tamil Nadu').trim();
  const pincode = String(
    tags['addr:postcode'] || addrObj.postcode || nearest?.pincode || ''
  ).trim();
  const line1 = [
    tags['addr:housenumber'] || addrObj.house_number,
    tags['addr:street'] || addrObj.road,
  ]
    .filter(Boolean)
    .join(' ')
    .trim();

  const composedAddr = [line1, locality, city, district, state, pincode]
    .filter((v, idx, arr) => v && arr.indexOf(v) === idx)
    .join(', ');

  const fullAddress =
    String(tags['addr:full'] || '').trim() ||
    composedAddr ||
    String(displayName || '').trim();

  const hasWifi = ['wlan', 'yes', 'wifi'].includes(
    String(tags.internet_access || '').toLowerCase()
  );
  const amenities = {
    wifi: hasWifi,
    washingMachine: false,
    parking: tags.parking === 'yes' || tags.parking === 'surface',
    powerBackup: false,
    cctv: false,
    housekeeping: false,
    waterPurifier: false,
    attachedBathroom: false,
    gym: false,
    studyRoom: false,
    others: [],
  };
  const amenityTags = [];
  if (amenities.wifi) amenityTags.push('Wi-Fi');
  if (amenities.parking) amenityTags.push('Parking');

  const descParts = ['Publicly mapped accommodation via OpenStreetMap.'];
  if (website) descParts.push(`Website: ${website}`);
  if (!phone) descParts.push('Contact & rent not listed in public OpenStreetMap data.');

  return {
    id,
    ownerId: 'external',
    pgName: String(name).trim(),
    description: descParts.join(' '),
    businessContact: {
      phone,
      email,
      enquiryHours: openingHours || 'Not listed',
    },
    address: {
      line1,
      locality,
      city,
      district: district || nearest?.district || '',
      state,
      pincode,
      fullAddress,
    },
    location: { type: 'Point', coordinates: [Number(lng), Number(lat)] },
    minRent: 0,
    maxRent: 0,
    genderCategory: inferGenderFromTags(tags, name),
    sharingTypes: [],
    roomTypes: [],
    foodAvailable: false,
    foodDetails: '',
    amenities,
    amenityTags,
    photos: [],
    favouriteCount: 0,
    status: 'published',
    isDemo: false,
    listingSource: 'external',
    externalAttribution: {
      provider: 'OpenStreetMap (ODbL)',
      attribution: '© OpenStreetMap contributors (ODbL)',
      placeId: osmId ? `${sourceType}/${osmId}` : id,
      sourceUrl: osmId
        ? `https://www.openstreetmap.org/${sourceType}/${osmId}`
        : `https://www.openstreetmap.org/?mlat=${lat}&mlon=${lng}#map=16/${lat}/${lng}`,
      website,
    },
    distanceKm: Number(haversineKm(userLat, userLng, lat, lng).toFixed(2)),
  };
}

function mapOverpassElementToListing(el, userLat, userLng) {
  const pLat = el.lat ?? el.center?.lat;
  const pLng = el.lon ?? el.center?.lon;
  const tags = el.tags || {};

  if (pLat === undefined || pLng === undefined || !isRelevantAccommodation(tags)) {
    return null;
  }

  return buildListingFromTags({
    id: `ext_osm_${el.type}_${el.id}`,
    name: tags.name,
    lat: Number(pLat),
    lng: Number(pLng),
    userLat,
    userLng,
    tags,
    sourceType: el.type,
    osmId: el.id,
  });
}

function mapNominatimPlaceToListing(place, userLat, userLng) {
  const pLat = Number(place.lat);
  const pLng = Number(place.lon);
  const tags = place.extratags || {};
  const name = String(place.name || '').trim();

  if (
    Number.isNaN(pLat) ||
    Number.isNaN(pLng) ||
    !isRelevantAccommodation(tags, { name, type: place.type, class: place.class })
  ) {
    return null;
  }

  return buildListingFromTags({
    id: `ext_osm_${place.osm_type || 'node'}_${place.osm_id || place.place_id}`,
    name,
    lat: pLat,
    lng: pLng,
    userLat,
    userLng,
    tags,
    addrObj: place.address || {},
    sourceType: place.osm_type || 'node',
    osmId: place.osm_id || '',
    displayName: place.display_name || '',
  });
}

function deduplicateWithRegistered(registeredPgs = [], externalPgs = []) {
  const seenExternal = [];
  const registeredSignatures = registeredPgs.map((pg) => {
    const coords = pg.location?.coordinates || [0, 0];
    return {
      normName: normalizeNameForDedup(pg.pgName),
      rawName: String(pg.pgName || '').toLowerCase().trim(),
      lng: Number(coords[0] || 0),
      lat: Number(coords[1] || 0),
    };
  });

  for (const ext of externalPgs) {
    const extCoords = ext.location?.coordinates || [0, 0];
    const extLng = Number(extCoords[0] || 0);
    const extLat = Number(extCoords[1] || 0);
    const extNorm = normalizeNameForDedup(ext.pgName);
    const extRaw = String(ext.pgName || '').toLowerCase().trim();

    const matchesRegistered = registeredSignatures.some((reg) => {
      const distKm = haversineKm(reg.lat, reg.lng, extLat, extLng);
      if (distKm <= 0.04) return true;
      if (distKm <= 0.25 && extNorm && reg.normName) {
        return (
          reg.normName === extNorm ||
          reg.normName.includes(extNorm) ||
          extNorm.includes(reg.normName)
        );
      }
      return distKm <= 0.2 && reg.rawName === extRaw;
    });
    if (matchesRegistered) continue;

    const matchesSeenExt = seenExternal.some((prev) => {
      if (prev.id === ext.id) return true;
      const prevCoords = prev.location?.coordinates || [0, 0];
      const distKm = haversineKm(
        Number(prevCoords[1] || 0),
        Number(prevCoords[0] || 0),
        extLat,
        extLng
      );
      if (distKm <= 0.05) return true;
      const prevNorm = normalizeNameForDedup(prev.pgName);
      if (distKm <= 0.15 && prevNorm && extNorm && prevNorm === extNorm) return true;
      return distKm <= 0.15 && String(prev.pgName || '').toLowerCase() === extRaw;
    });
    if (matchesSeenExt) continue;

    seenExternal.push(ext);
  }

  return seenExternal;
}

function setCacheEntry(key, listings) {
  if (cacheStore.size >= MAX_CACHE_ENTRIES) {
    const oldestKey = cacheStore.keys().next().value;
    if (oldestKey) cacheStore.delete(oldestKey);
  }
  cacheStore.set(key, { timestamp: Date.now(), listings });
}

async function fetchFromOverpass(lat, lng, radiusKm) {
  const now = Date.now();
  if (now < overpassUnavailableUntil) {
    return { listings: [], busy: true };
  }

  const waitMs = OVERPASS_MIN_INTERVAL_MS - (now - lastOverpassRequestAt);
  if (waitMs > 0) {
    await new Promise((resolve) => setTimeout(resolve, waitMs));
  }
  lastOverpassRequestAt = Date.now();

  const radiusMeters = Math.min(25000, Math.max(1000, Math.round(radiusKm * 1000)));
  const query = `[out:json][timeout:6];(node["tourism"="hostel"](around:${radiusMeters},${lat},${lng});way["tourism"="hostel"](around:${radiusMeters},${lat},${lng});node["tourism"="guest_house"](around:${radiusMeters},${lat},${lng});way["tourism"="guest_house"](around:${radiusMeters},${lat},${lng});node["amenity"="dormitory"](around:${radiusMeters},${lat},${lng});way["amenity"="dormitory"](around:${radiusMeters},${lat},${lng}););out center 40;`;

  let busy = false;
  for (const endpoint of OVERPASS_ENDPOINTS) {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), OVERPASS_TIMEOUT_MS);
    try {
      const resp = await fetch(endpoint, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'User-Agent': 'PGApp/1.0 (TamilNadu; contact@pgapp.local)',
        },
        body: `data=${encodeURIComponent(query)}`,
        signal: controller.signal,
      });
      clearTimeout(timer);

      if ([429, 502, 503, 504].includes(resp.status)) {
        busy = true;
        overpassUnavailableUntil = Date.now() + OVERPASS_BACKOFF_MS;
        continue;
      }
      if (!resp.ok) continue;

      const contentType = resp.headers.get('content-type') || '';
      if (!contentType.includes('json')) {
        continue;
      }

      const data = await resp.json();
      const elements = Array.isArray(data.elements) ? data.elements : [];
      const mapped = elements
        .map((el) => mapOverpassElementToListing(el, lat, lng))
        .filter(Boolean);
      return { listings: mapped, busy: false };
    } catch (_) {
      clearTimeout(timer);
      busy = true;
      overpassUnavailableUntil = Date.now() + OVERPASS_BACKOFF_MS;
    }
  }

  return { listings: [], busy };
}

async function fetchFromNominatim(lat, lng, radiusKm, deadlineAt = Date.now() + OSM_TOTAL_BUDGET_MS) {
  // Compute bounding box around (lat, lng)
  const latDelta = Math.min(0.35, Math.max(0.03, radiusKm / 111.0));
  const lngDelta = Math.min(
    0.35,
    Math.max(0.03, radiusKm / (111.0 * Math.max(0.2, Math.cos((lat * Math.PI) / 180))))
  );
  const viewbox = `${(lng - lngDelta).toFixed(4)},${(lat + latDelta).toFixed(4)},${(
    lng + lngDelta
  ).toFixed(4)},${(lat - latDelta).toFixed(4)}`;

  const collected = [];
  for (const term of ['hostel', 'paying guest']) {
    if (Date.now() >= deadlineAt - 500) break;
    const waitMs = NOMINATIM_MIN_INTERVAL_MS - (Date.now() - lastNominatimRequestAt);
    if (waitMs > 0) {
      if (Date.now() + waitMs >= deadlineAt - 400) break;
      await new Promise((resolve) => setTimeout(resolve, waitMs));
    }
    lastNominatimRequestAt = Date.now();

    const remainingMs = Math.max(800, Math.min(NOMINATIM_TIMEOUT_MS, deadlineAt - Date.now()));
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), remainingMs);
    try {
      const url = `https://nominatim.openstreetmap.org/search?format=jsonv2&q=${encodeURIComponent(
        term
      )}&viewbox=${viewbox}&bounded=1&addressdetails=1&extratags=1&countrycodes=in&limit=20`;
      const resp = await fetch(url, {
        headers: {
          'User-Agent': 'PGApp/1.0 (TamilNadu; contact@pgapp.local)',
        },
        signal: controller.signal,
      });
      clearTimeout(timer);

      if (!resp.ok) continue;
      const list = await resp.json();
      if (Array.isArray(list)) {
        for (const place of list) {
          const item = mapNominatimPlaceToListing(place, lat, lng);
          if (item && (item.distanceKm ?? 9999) <= radiusKm) {
            collected.push(item);
          }
        }
      }
      if (collected.length >= 12) break; // Respect rate limits when primary term already returned ample matches
    } catch (_) {
      clearTimeout(timer);
    }
  }

  return collected;
}

function recomputeDistances(listings = [], lat, lng) {
  return listings.map((item) => {
    const [pLng, pLat] = item.location.coordinates;
    return {
      ...item,
      distanceKm: Number(haversineKm(lat, lng, pLat, pLng).toFixed(2)),
    };
  });
}

async function queryOsmWithCacheAndThrottle(
  lat,
  lng,
  effectiveRadiusKm,
  limit,
  { cacheOnly = false } = {}
) {
  const cacheKey = `${lat.toFixed(2)}:${lng.toFixed(2)}:${effectiveRadiusKm}`;
  const now = Date.now();
  const cached = cacheStore.get(cacheKey);
  if (cached && now - cached.timestamp < CACHE_TTL_MS) {
    return {
      listings: recomputeDistances(cached.listings, lat, lng).slice(0, limit),
      cached: true,
      overpassBusy: now < overpassUnavailableUntil,
    };
  }

  if (inFlightRequests.has(cacheKey)) {
    const shared = await inFlightRequests.get(cacheKey);
    return {
      listings: recomputeDistances(shared, lat, lng).slice(0, limit),
      cached: true,
      overpassBusy: Date.now() < overpassUnavailableUntil,
    };
  }

  if (cacheOnly) {
    const stale =
      cached && now - cached.timestamp < STALE_TTL_MS
        ? recomputeDistances(cached.listings, lat, lng).slice(0, limit)
        : [];
    return {
      listings: stale,
      cached: true,
      overpassBusy: now < overpassUnavailableUntil,
    };
  }

  const runPromise = (async () => {
    const deadlineAt = Date.now() + OSM_TOTAL_BUDGET_MS;
    // 1. Try Overpass API first
    const overpassRes = await fetchFromOverpass(lat, lng, effectiveRadiusKm);
    let merged = [...overpassRes.listings];

    // 2. If Overpass was busy/timed out or returned sparse results and budget remains, use Nominatim OSM Search fallback
    if (merged.length < 3 && Date.now() < deadlineAt - 800) {
      const nomListings = await fetchFromNominatim(lat, lng, effectiveRadiusKm, deadlineAt);
      merged = [...merged, ...nomListings];
    }

    if (merged.length > 0) {
      merged.sort((a, b) => (a.distanceKm ?? 9999) - (b.distanceKm ?? 9999));
      const deduped = deduplicateWithRegistered([], merged);
      setCacheEntry(cacheKey, deduped);
      return deduped;
    }

    if (cached && Date.now() - cached.timestamp < STALE_TTL_MS) {
      return cached.listings;
    }
    return [];
  })();

  inFlightRequests.set(cacheKey, runPromise);
  try {
    const allListings = await runPromise;
    return {
      listings: allListings.slice(0, limit),
      cached: false,
      overpassBusy: Date.now() < overpassUnavailableUntil,
    };
  } finally {
    inFlightRequests.delete(cacheKey);
  }
}

/**
 * Queries a legitimate external places provider only when configured & enabled.
 * Never fabricates rents, phone numbers, or room availability.
 */
async function fetchExternalNearbyPgs({
  lat,
  lng,
  radiusKm = 10,
  limit = 15,
  cacheOnly = false,
}) {
  const status = getExternalProviderStatus();
  if (!status.enabled || !status.configured) {
    return {
      listings: [],
      status,
    };
  }

  const latNum = Number(lat);
  const lngNum = Number(lng);
  const radiusNum = Number(radiusKm) || 10;
  if (
    !Number.isFinite(latNum) ||
    !Number.isFinite(lngNum) ||
    latNum < -90 ||
    latNum > 90 ||
    lngNum < -180 ||
    lngNum > 180
  ) {
    return {
      listings: [],
      status,
    };
  }

  if (status.provider === 'osm_overpass') {
    const cappedRadius = Math.min(30, Math.max(1, radiusNum));
    const res = await queryOsmWithCacheAndThrottle(
      latNum,
      lngNum,
      cappedRadius,
      limit,
      { cacheOnly }
    );
    return {
      listings: res.listings.filter(
        (item) => (item.distanceKm ?? 9999) <= radiusNum
      ),
      status: {
        ...status,
        cached: Boolean(res.cached),
        rateLimited: Boolean(res.overpassBusy),
      },
    };
  }

  if (status.provider === 'google_places') {
    try {
      const radiusMeters = Math.min(30000, Math.max(1000, Math.round(radiusKm * 1000)));
      const url = new URL('https://maps.googleapis.com/maps/api/place/nearbysearch/json');
      url.searchParams.set('location', `${lat},${lng}`);
      url.searchParams.set('radius', String(radiusMeters));
      url.searchParams.set('keyword', 'paying guest PG hostel');
      url.searchParams.set('key', env.externalPlaces.googlePlacesApiKey);

      const controller = new AbortController();
      const timer = setTimeout(() => controller.abort(), 5000);
      const resp = await fetch(url.toString(), { signal: controller.signal });
      clearTimeout(timer);

      if (!resp.ok) {
        return { listings: [], status };
      }

      const data = await resp.json();
      const results = Array.isArray(data.results) ? data.results.slice(0, limit) : [];
      const nearest = findNearestTamilNaduLocation(lat, lng, 60);

      const listings = results
        .filter((r) => r.name && r.geometry?.location)
        .map((r) => {
          const pLat = r.geometry.location.lat;
          const pLng = r.geometry.location.lng;
          return {
            id: `ext_gp_${r.place_id}`,
            ownerId: 'external',
            pgName: r.name,
            description: 'Publicly listed accommodation retrieved via Google Places directory.',
            businessContact: { phone: '', email: '', enquiryHours: '' },
            address: {
              line1: '',
              locality: nearest?.name || r.vicinity || '',
              city: nearest?.city || '',
              district: nearest?.district || '',
              state: 'Tamil Nadu',
              pincode: '',
              fullAddress: r.vicinity || '',
            },
            location: { type: 'Point', coordinates: [pLng, pLat] },
            minRent: 0,
            maxRent: 0,
            genderCategory: 'Not specified',
            sharingTypes: [],
            roomTypes: [],
            foodAvailable: false,
            foodDetails: '',
            amenities: {},
            amenityTags: [],
            photos: [],
            favouriteCount: 0,
            status: 'published',
            isDemo: false,
            listingSource: 'external',
            externalAttribution: {
              provider: 'Google Places',
              attribution: 'Powered by Google',
              placeId: r.place_id || '',
              sourceUrl: `https://www.google.com/maps/place/?q=place_id:${r.place_id}`,
            },
            distanceKm: Number(haversineKm(lat, lng, pLat, pLng).toFixed(2)),
          };
        });

      return { listings, status };
    } catch (_) {
      return { listings: [], status };
    }
  }

  return { listings: [], status };
}

module.exports = {
  getExternalProviderStatus,
  fetchExternalNearbyPgs,
  deduplicateWithRegistered,
};
