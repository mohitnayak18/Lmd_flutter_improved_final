// Location, near me, search, stay-type icons, home sections.
// All search, filtering, and ranking delegate directly to unifiedHotelSearchService.searchHotels().
import axios from 'axios';
import { searchHotels } from '../../hotels/services/unifiedHotelSearchService.js';
import { typeLabel, brandOf, ptypeOf, googleReviews } from '../lib/cards.js';
import { hotelId as pubId } from '../lib/ids.js';
import { cached, peek, put } from '../lib/cache.js';
import { km, round1 } from '../lib/geo.js';
import CITIES from '../data/cities.js';
import { COUNTRIES } from '../../../Constants/countryConstants.js';
import { AppError } from '../lib/inner.js';
import { remember } from '../lib/seen.js';
import { suggest, index as contentIndex } from './suggest.js';

const UA = () => process.env.OSM_USER_AGENT || 'LastMinutesDeal/1.0 (info@lastminutessdeal.com)';
const H = 3600e3;
const day = (n = 0) => new Date(Date.now() + n * 864e5).toISOString().slice(0, 10);

// ---------- request context ----------
export function ctxFrom(q = {}, ip) {
  let occ = q.occupancies;
  try { if (typeof occ === 'string') occ = JSON.parse(occ); } catch { occ = null; }
  const guests = (Array.isArray(occ) && occ.length ? occ : [{ adults: 2, children: [] }])
    .map((o) => ({ adults: Math.max(1, +o.adults || 1), children: (o.children || []).map(Number).filter((n) => n >= 0 && n < 18) }));
  const lat = Number(q.lat), lng = Number(q.lng);
  const point = q.lat !== undefined && q.lng !== undefined && Number.isFinite(lat) && Number.isFinite(lng) && Math.abs(lat) <= 90 && Math.abs(lng) <= 180 ? { lat, lng } : null;
  let checkin = /^\d{4}-\d{2}-\d{2}$/.test(q.checkin || '') ? q.checkin : day(0);
  let checkout = /^\d{4}-\d{2}-\d{2}$/.test(q.checkout || '') ? q.checkout : null;
  if (checkin < day(0)) checkin = day(0);
  if (!checkout || checkout <= checkin) checkout = new Date(new Date(checkin).getTime() + 864e5).toISOString().slice(0, 10);
  return { point, checkin, checkout, guests, currency: 'INR', lang: q.lang || 'en', ip };
}
export const nightsOf = (c) => Math.max(1, Math.round((new Date(c.checkout) - new Date(c.checkin)) / 864e5));

// ---------- 1. where is the guest ----------
async function ipPoint(ip) {
  if (!ip || /^(127\.|10\.|192\.168\.|::1|::ffff:127)/.test(ip)) return null;
  return cached('ip:' + ip, 24 * H, async () => {
    const r = await axios.get(`https://ipwho.is/${ip}`, { timeout: 4000 }).then((x) => x.data).catch(() => null);
    return r?.success ? { lat: r.latitude, lng: r.longitude } : null;
  });
}
export async function ensurePoint(c) {
  if (!c.point) c.point = await ipPoint(c.ip);
  if (!c.point) throw new AppError('Location needed', 400);
  return c;
}
export async function where(c) {
  const p = c.point || (await ipPoint(c.ip));
  if (!p) return { area: '', city: '', country: '', countryCode: '' };
  return cached(`rev:${p.lat.toFixed(3)}:${p.lng.toFixed(3)}`, 7 * 24 * H, async () => {
    const r = await axios.get('https://nominatim.openstreetmap.org/reverse', { params: { format: 'jsonv2', lat: p.lat, lon: p.lng, zoom: 14, addressdetails: 1 }, headers: { 'User-Agent': UA() }, timeout: 6000 }).then((x) => x.data).catch(() => ({}));
    const a = r.address || {};
    return { area: a.suburb || a.neighbourhood || a.quarter || a.city_district || a.town || a.village || '', city: a.city || a.town || a.municipality || a.county || a.state_district || '', country: a.country || '', countryCode: (a.country_code || '').toUpperCase(), lat: p.lat, lng: p.lng };
  });
}

// ---------- 2. places autocomplete ----------
// Our content first (partner, RateHawk, Hotelbeds: places + fuzzy hotel names, all with coordinates, services/suggest.js).
// The geocoder fills in only when no place of ours matches, e.g. a city where only live suppliers (Nuitée, FX-Port) have stays.
const GEO_PLACE = /^(city|town|administrative|state|country|municipality)$/;
export async function places(text = '') {
  const rawOwn = await suggest(text).catch((e) => { console.warn('[app] suggest', e.message); return []; });
  const own = rawOwn.filter(p => p.country === 'India' || (p.kind === 'hotel' && !p.country));
  own.strongHotel = rawOwn.strongHotel && own[0]?.kind === 'hotel';
  if (own.strongHotel || own.some((p) => p.kind !== 'hotel')) return own.slice(0, 8);
  const geo = (await geocodedPlaces(text)).filter((p) => GEO_PLACE.test(p.type) && /^[\x20-\x7E]+$/.test(p.name))
    .map((p) => ({ ...p, kind: 'city', subtitle: ['Place', p.country].filter(Boolean).join(' · ') }));
  return [...own, ...geo].slice(0, 8);
}
async function geocodedPlaces(text = '') {
  const t = String(text).trim();
  if (t.length < 2) return [];
  return cached('pl:' + t.toLowerCase(), 7 * 24 * H, async () => {
    const local = CITIES.filter((c) => c.name.toLowerCase().startsWith(t.toLowerCase())).map((c) => ({ placeId: 'city:' + c.name, name: c.name, country: c.country, type: 'city', lat: c.lat, lng: c.lng }));
    const r = await axios.get('https://nominatim.openstreetmap.org/search', { params: { format: 'jsonv2', q: t, countrycodes: 'in', limit: 8, addressdetails: 1 }, headers: { 'User-Agent': UA() }, timeout: 6000 }).then((x) => x.data).catch(() => []);
    const osm = (r || []).map((p) => ({ placeId: `osm:${p.osm_type}${p.osm_id}`, name: p.name || String(p.display_name).split(',')[0], country: String(p.display_name).split(',').slice(1).join(',').trim(), type: p.type, lat: +p.lat, lng: +p.lon }));
    const seen = new Set();
    return [...local, ...osm].filter((p) => { const k = p.name.toLowerCase() + Math.round(p.lat * 10); if (seen.has(k)) return false; seen.add(k); return true; }).slice(0, 8);
  });
}

// ---------- 3. lists (delegated to unifiedHotelSearchService) ----------
const KINDS = ['hotel', 'villa', 'luxury-villa', 'resort', 'camping', 'homestay', 'bnb'];

function toAppCard(h) {
  return {
    hotelId: pubId(h.source, h.id),
    name: h.name,
    kind: h.category || 'hotel',
    type: typeLabel(h.category || 'hotel'),
    area: h.address && h.address !== h.city ? String(h.address).split(',')[0].trim() : '',
    city: h.city || '',
    lat: h.location?.coordinates?.[1] ?? null,
    lng: h.location?.coordinates?.[0] ?? null,
    distanceKm: h.distanceKm,
    rating: h.rating,
    reviewCount: h.reviewCount || 0,
    stars: h.starRating || null,
    photo: h.image || null,
    price: h.price,
    priceLabel: h.price == null ? (h.isPartner ? 'Ask for price' : null) : null,
    currency: 'INR',
    liveDeal: h.price != null,
    payAtHotel: h.payAtHotel === true,
    isPartner: Boolean(h.isPartner),
    tags: [],
    freeCancel: h.freeCancellation === true,
    breakfast: h.breakfastIncluded === true,
    brand: brandOf(h.name),
    ptype: ptypeOf({ name: h.name, kind: h.category }),
    meal: h.breakfastIncluded ? 'Breakfast included' : 'Room only',
    roomType: null,
  };
}

function mapAppFacets(unified, items) {
  const prices = items.map((h) => h.price).filter((p) => p != null).sort((a, b) => a - b);
  const min = unified.priceRange?.min ?? prices[0] ?? 0;
  const max = unified.priceRange?.max ?? prices[prices.length - 1] ?? 0;
  const bins = 24;
  const step = Math.max(1, (max - min) / bins);
  const hist = Array.from({ length: bins }, (_, i) =>
    prices.filter((p) => p >= min + i * step && (i === bins - 1 ? p <= max : p < min + (i + 1) * step)).length
  );
  const f = unified.facets || {};
  return {
    price: { min, max, hist },
    kinds: Object.entries(f.categories || {}).map(([value, n]) => ({ value, n })),
    stars: Object.entries(f.starRatings || {}).filter(([, n]) => n > 0).map(([v, n]) => ({ value: Number(v), n })),
    brands: [],
    areas: [],
    ptypes: [],
    meals: [],
    rooms: [],
    ratings: [9, 8, 7, 6].map((r) => ({ value: r, n: items.filter((h) => (h.rating || 0) >= r).length })),
    distances: [1, 3, 5, 10, 25].map((d) => ({ value: d, n: items.filter((h) => (h.distanceKm ?? 1e9) <= d).length })),
    amen: [
      { value: 'free', n: f.freeCancellation || 0 },
      { value: 'pah', n: f.payAtHotel || 0 },
      { value: 'bf', n: f.breakfastIncluded || 0 },
      { value: 'pool', n: f.pool || 0 },
      { value: 'parking', n: f.parking || 0 },
      { value: 'wifi', n: f.wifi || 0 },
      { value: 'ac', n: f.ac || 0 },
    ].filter((x) => x.n > 0),
    total: unified.total ?? items.length,
  };
}

export async function list(c, o = {}) {
  const keys = String(o.filters || '').split(',').map((s) => s.trim()).filter(Boolean);
  const kind = KINDS.includes(String(o.type || o.category || '').toLowerCase())
    ? String(o.type || o.category).toLowerCase()
    : undefined;
  const offset = Math.max(0, +o.offset || 0);
  const size = Math.min(40, +o.size || 20);
  const page = Math.floor(offset / size) + 1;

  const point = o.centre || c.point;
  const sortMap = { price: 'price_asc', price_asc: 'price_asc', price_desc: 'price_desc', rating: 'rating', nearest: 'nearest' };
  const filters = {
    freeCancellation: keys.includes('free'),
    payAtHotel: keys.includes('pah'),
    breakfastIncluded: keys.includes('bf'),
    pool: keys.includes('pool'),
    parking: keys.includes('parking'),
    wifi: keys.includes('wifi'),
    ac: keys.includes('ac'),
    minRating: keys.includes('r9') ? 9 : keys.includes('r4') ? 8 : keys.includes('r7') ? 7 : (+o.minRating || undefined),
    starRating: o.starList || o.stars || undefined,
  };

  const unified = await searchHotels({
    lat: point?.lat,
    lng: point?.lng,
    q: o.text || o.q || '',
    name: o.name || '',
    category: kind,
    sort: sortMap[o.sort] || 'nearest',
    radiusKm: o.radiusKm || o.maxKm || undefined,
    minPrice: o.minPrice,
    maxPrice: o.maxPrice,
    filters,
    checkIn: c.checkin,
    checkOut: c.checkout,
    guests: c.guests,
    page,
    limit: size,
  });

  if (unified.partial && !unified.total) throw new AppError('Inventory temporarily unavailable; please retry', 503);
  remember((unified.results || []).map(h => ({ ...h, lat: h.location?.coordinates?.[1], lng: h.location?.coordinates?.[0] })));
  const items = (unified.results || []).map(toAppCard);
  const more = offset + items.length < unified.total;
  return {
    items,
    next: more && items.length ? offset + size : null,
    total: unified.total,
    partial: unified.partial, failedSources: unified.failedSources,
    radiusUsedKm: unified.radiusUsedKm, autoExpanded: Boolean(unified.autoExpanded),
    ...(offset === 0 ? { facets: mapAppFacets(unified, items) } : {}),
  };
}

// ---------- 4. stay-type icons (below the search box) ----------
const ICONS = [
  { key: 'hotel', label: 'Hotels', icon: 'hotel' }, { key: 'villa', label: 'Villas', icon: 'villa' },
  { key: 'luxury-villa', label: 'Luxury villas', icon: 'luxury' }, { key: 'resort', label: 'Resorts', icon: 'resort' },
  { key: 'bnb', label: 'BnBs', icon: 'homestay' }, { key: 'camping', label: 'Camping', icon: 'camping' }, { key: 'homestay', label: 'Homestays', icon: 'homestay' },
];
export async function stayTypes(c) {
  const key = `st:${c.point.lat.toFixed(2)}:${c.point.lng.toFixed(2)}:${c.checkin}:${c.checkout}:${JSON.stringify(c.guests)}`;
  return cached(key, 30 * 60e3, async () => {
    const unified = await searchHotels({
      lat: c.point.lat,
      lng: c.point.lng,
      checkIn: c.checkin,
      checkOut: c.checkout,
      guests: c.guests,
      limit: 1,
    });
    const count = unified.facets?.categories || {};
    return ICONS.filter((t) => count[t.key]).map((t) => ({ ...t, count: count[t.key] }));
  });
}

// ---------- 5. home sections ----------
export async function popularCity(c) {
  const w = await where(c);
  const r = await list(c, { size: 20 });
  return { city: w.city, ...r };
}
// Home sections fan out to many cities. Each city waits on suppliers. Cap the whole
// section so a supplier timeout becomes an empty 200, not a proxy 500.
const SECTION_BUDGET_MS = Math.max(5000, Number(process.env.APP_SECTION_BUDGET_MS) || 20000);
function within(promise, ms) {
  return new Promise((resolve) => {
    let settled = false;
    const finish = (v) => { if (settled) return; settled = true; clearTimeout(timer); resolve(v); };
    const timer = setTimeout(() => finish(null), ms);
    Promise.resolve(promise).then((v) => finish(v), () => finish(null));
  });
}
async function poolBudget(arr, n, fn, budgetMs) {
  const slots = new Array(arr.length);
  let cursor = 0;
  const end = Date.now() + budgetMs;
  async function worker() {
    while (cursor < arr.length && Date.now() < end) {
      const idx = cursor++;
      const left = end - Date.now();
      if (left < 250) return;
      slots[idx] = await within(fn(arr[idx]), left);
    }
  }
  await Promise.all(Array.from({ length: Math.min(n, arr.length) }, () => worker()));
  return slots.filter(Boolean);
}
// ---------- destinations & getaways ----------
// Cities come from our own content (partner, RateHawk, Hotelbeds; services/suggest.js), merged with the curated
// list in data/cities.js (big cities whose stays are only live suppliers, e.g. Delhi). Importance = stays + population.
// Rows are returned at once from that data (real stay counts, a photo); "from ₹" prices are filled in the
// background from live search, so the first visitor never waits on every supplier for every city.
const CONTINENT = Object.fromEntries(Object.entries({
  Africa: 'DZ AO BJ BW BF BI CV CM CF TD KM CG CD CI DJ EG GQ ER SZ ET GA GM GH GN GW KE LS LR LY MG MW ML MR MU YT MA MZ NA NE NG RE RW SH ST SN SC SL SO ZA SS SD TZ TG TN UG EH ZM ZW',
  Asia: 'AF AM AZ BH BD BT BN KH CN CY GE HK IN ID IR IQ IL JP JO KZ KW KG LA LB MO MY MV MN MM NP KP OM PK PS PH QA SA SG KR LK SY TW TJ TH TL TR TM AE UZ VN YE',
  Europe: 'AX AL AD AT BY BE BA BG HR CZ DK EE FO FI FR DE GI GR GG HU IS IE IM IT JE XK LV LI LT LU MT MD MC ME NL MK NO PL PT RO RU SM RS SK SI ES SJ SE CH UA GB UK VA',
  'North America': 'AI AG AW BS BB BZ BM BQ VG CA KY CR CU CW DM DO SV GL GD GP GT HT HN JM MQ MX MS NI PA PR BL KN LC MF PM VC SX TT TC US VI UM',
  'South America': 'AR BO BR CL CO EC FK GF GY PY PE SR UY VE',
  Oceania: 'AS AU CK FJ PF GU KI MH FM NR NC NZ NU NF MP PW PG PN WS SB TK TO TV VU WF',
}).flatMap(([k, codes]) => codes.split(' ').map((c) => [c, k])));
const CC_OF = { ...Object.fromEntries(COUNTRIES.map((c) => [c.name.toLowerCase(), c.code.toUpperCase()])), 'united states': 'US', 'united kingdom': 'GB' };
const slugOf = (n) => String(n).toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
const SEO_SLUGS = new Set(CITIES.map((c) => slugOf(c.name))); // cities with a /hotels/<city> SEO page
async function cityPool(point) {
  const { places } = await contentIndex();
  const pool = places.filter((p) => p.kind === 'city' && p.countryCode === 'IN' && p.count >= 5 && !/[()]/.test(p.name)) // skip villages and district names like "Raigarh(MH)"
    .map((p) => ({ name: p.name, country: p.country, cc: p.countryCode, lat: p.lat, lng: p.lng, stays: p.count, photo: p.image, pop: 0 }));
  for (const c of CITIES) {
    const m = pool.find((p) => p.name.toLowerCase() === c.name.toLowerCase() && km(p, c) <= 40);
    if (m) m.pop = c.pop;
    else pool.push({ name: c.name, country: c.country, cc: CC_OF[c.country.toLowerCase()] || '', lat: c.lat, lng: c.lng, stays: 0, photo: null, pop: c.pop });
  }
  return pool.map((p) => ({ ...p, d: km(point, p), weight: Math.log10(1 + p.pop) + 2 * Math.log10(1 + p.stays) }));
}
const row = (p) => ({
  name: p.name, country: p.country, lat: p.lat, lng: p.lng, slug: SEO_SLUGS.has(slugOf(p.name)) ? slugOf(p.name) : null,
  continent: CONTINENT[p.cc] || null, distanceKm: Math.round(p.d), stayCount: p.stays || null, minPrice: null, currency: 'INR', photo: p.photo || null,
});
// Live "from ₹" for each row, nearest first, within the section budget. Rows are updated in place (they are the cached array).
const CITY_WARM_LIMIT = Math.max(0, Number(process.env.APP_CITY_PRICE_WARM_LIMIT ?? 6));
async function addLivePrices(rows, c) {
  const targets = rows.slice(0, CITY_WARM_LIMIT);
  if (!targets.length) return;
  await new Promise((r) => setTimeout(r, 1500).unref?.());
  await poolBudget(targets.map((_, i) => i), 1, async (i) => {
    const r = targets[i];
    const live = await list({ ...c, point: { lat: r.lat, lng: r.lng } }, { size: 12, radiusKm: 25 }).catch(() => ({ items: [] }));
    const priced = live.items.filter((h) => h.price);
    if (priced.length) r.minPrice = Math.min(...priced.map((h) => h.price));
    r.photo ||= live.items.find((h) => h.photo)?.photo || null;
    r.stayCount ||= live.items.length || null;
    if (!live.items.length && !r.stayCount) r.empty = true; // nothing bookable there right now
    return true;
  }, SECTION_BUDGET_MS);
}
const sectionInflight = new Map();
async function citySection(key, ttl, c, pick) {
  const hit = peek(key);
  if (hit) return hit.filter((r) => !r.empty); // no photo, no card
  if (sectionInflight.has(key)) return sectionInflight.get(key);
  const pending = (async () => {
    let rows = [];
    try { rows = (await pick(await cityPool(c.point))).map(row); } catch (e) { console.warn('[app] section', key, e.message); }
    put(key, rows, rows.length ? ttl : 60e3);
    if (rows.length) addLivePrices(rows, c).catch((e) => console.warn('[app] section prices', key, e.message));
    return rows;
  })().finally(() => {
    if (sectionInflight.get(key) === pending) sectionInflight.delete(key);
  });
  sectionInflight.set(key, pending);
  return pending;
}
const byWeight = (a, b) => b.weight - a.weight;
export const getaways = (c) => citySection(`ga:${c.point.lat.toFixed(1)}:${c.point.lng.toFixed(1)}:${c.checkin}:${c.checkout}:${JSON.stringify(c.guests)}`, 6 * H, c, (pool) =>
  pool.filter((p) => p.cc === 'IN' && p.d >= 25 && p.d <= 350).sort((a, b) => a.d - b.d).slice(0, 15));
// Global showcase: the best cities with a photo, spread over continents and countries (not one area).
// At most 2 cities per country; continents take turns. The guest's own country adds up to 5 more at the end (desktop "India" tab).
export const destinations = (c) => citySection(`ds:${c.point.lat.toFixed(0)}:${c.point.lng.toFixed(0)}:${c.checkin}:${c.checkout}:${JSON.stringify(c.guests)}`, 12 * H, c, (pool) => pool.filter((p) => p.cc === 'IN').sort(byWeight).slice(0, 40));
export function showcase(pool, max = 40) {
  const home = pool.reduce((a, b) => (b.d < a.d ? b : a), pool[0])?.cc; // country of the nearest city
  const perCountry = new Map();
  for (const p of pool.filter((x) => x.photo && CONTINENT[x.cc]).sort(byWeight)) { // photo + a known country (Hotelbeds has codes like 'C0')
    const k = p.cc || p.country, l = perCountry.get(k) || [];
    if (l.length < (k === home ? 6 : 2)) perCountry.set(k, [...l, p]);
  }
  // rank r = every country's r-th best city; inside a rank, continents take turns (best continent first)
  const out = [];
  for (let r = 0; r < 6; r++) {
    const byCont = new Map();
    for (const l of perCountry.values()) if (l[r]) { const k = CONTINENT[l[r].cc] || 'Other'; byCont.set(k, [...(byCont.get(k) || []), l[r]]); }
    const queues = [...byCont.values()].map((q) => q.sort(byWeight)).sort((a, b) => byWeight(a[0], b[0]));
    while (queues.some((q) => q.length)) for (const q of queues) if (q.length) out.push(q.shift());
  }
  // + the rest of the guest's own country after the global list (for the desktop "India" tab)
  return [...out.slice(0, max), ...(perCountry.get(home) || []).filter((p) => !out.slice(0, max).includes(p))];
}

// ---------- 6. near-me pages ----------
const POI = { station: '["railway"="station"]', metro: '["station"="subway"]', airport: '["aeroway"="aerodrome"]["iata"]', hospital: '["amenity"="hospital"]', landmark: '["tourism"~"attraction|museum|viewpoint"]' };
async function nearestPlaces(p, kind, n = 5) {
  return cached(`poi:${kind}:${p.lat.toFixed(2)}:${p.lng.toFixed(2)}`, 7 * 24 * H, async () => {
    const radius = kind === 'airport' ? 80000 : 15000;
    const q = `[out:json][timeout:20];nwr${POI[kind]}(around:${radius},${p.lat},${p.lng});out center 40;`;
    const r = await axios.post('https://overpass-api.de/api/interpreter', 'data=' + encodeURIComponent(q), { headers: { 'User-Agent': UA() }, timeout: 20000 }).then((x) => x.data).catch(() => ({}));
    return (r.elements || []).map((e) => ({ name: e.tags?.['name:en'] || e.tags?.name, lat: e.lat ?? e.center?.lat, lng: e.lon ?? e.center?.lon })).filter((x) => x.name && x.lat)
      .map((x) => ({ ...x, distanceKm: round1(km(p, x)) })).sort((a, b) => a.distanceKm - b.distanceKm).slice(0, n);
  });
}
export const nearbyPlaces = nearestPlaces;
const NEED = {
  station: { poi: 'station' }, metro: { poi: 'metro' }, airport: { poi: 'airport' }, hospital: { poi: 'hospital' }, landmark: { poi: 'landmark' },
  'couple-friendly': { filters: 'couple', t: 'Couple friendly stays' }, 'pet-friendly': { filters: 'pet', t: 'Pet friendly stays' }, pool: { filters: 'pool', t: 'Stays with a pool' },
  family: { filters: 'family', t: 'Family friendly stays' }, hourly: { t: 'Hourly stays' }, villas: { type: 'villa', t: 'Villas' }, '5-star': { stars: 5, t: '5-star hotels' }, 'best-price': { sort: 'price', t: 'Best price stays' },
};
export async function near(need, c, q = {}) {
  const n = NEED[need];
  if (!n) throw new AppError('Unknown page', 404);
  const w = await where(c);
  if (n.poi) {
    const ps = await nearestPlaces(c.point, n.poi);
    if (!ps.length) return { title: 'Stays near you', places: [], items: [], next: null, total: 0 };
    const r = await list(c, { centre: ps[0], offset: q.offset, filters: q.filters, radiusKm: q.radiusKm });
    return { title: `Stays near ${ps[0].name}`, place: ps[0], places: ps, ...r };
  }
  const r = await list(c, { offset: q.offset, radiusKm: q.radiusKm, sort: n.sort || q.sort, type: n.type, stars: n.stars, filters: [n.filters, q.filters].filter(Boolean).join(',') });
  return { title: `${n.t} near you${w.city ? ' in ' + w.city : ''}`, ...r };
}

// ---------- 7. social proof ----------
export async function guestReviews(c) {
  return cached(`gr:${c.point.lat.toFixed(1)}:${c.point.lng.toFixed(1)}`, 12 * H, async () => {
    const r = await searchHotels({ lat: c.point.lat, lng: c.point.lng, limit: 40 });
    const out = [];
    for (const h of (r.results || []).filter((x) => Array.isArray(x.google_reviews) && x.google_reviews.length).slice(0, 8)) {
      const best = googleReviews(h.google_reviews).find((x) => (x.score || 0) >= 8);
      if (best) out.push({ text: best.pros.slice(0, 280), name: best.name, score: best.score, hotelId: `${h.source}:${h.id}`, hotelName: h.name, city: h.city });
    }
    return out.slice(0, 6);
  });
}
