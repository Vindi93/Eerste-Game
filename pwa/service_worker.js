// Vervangt de service worker van Godot (zie finish_export.sh).
//
// Die van Godot gebruikte altijd eerst de opgeslagen bestanden. Na een update kon hij het
// oude spelbestand uit het geheugen van de browser halen en als nieuwe versie bewaren, zodat
// de telefoon op de oude versie bleef hangen. Deze vraagt bij elke start aan de server of er
// iets nieuws is, en gebruikt de opgeslagen bestanden alleen zonder internet.
//
// De opgeslagen spellen staan in IndexedDB. Daar komt dit bestand nooit aan.

const VERSION = '__VERSION__';   // verandert bij elke publicatie, zodat de browser dit bestand vernieuwt
const CACHE_NAME = 'eerste-game-files';
const OLD_CACHE_PREFIX = 'Eerste Game-sw-cache-';   // van de service worker van Godot
const PACK_CACHE = 'eerste-game-packs';
// De naam van een pakketje verandert mee met de inhoud (zie Packs.gd). Wat er al is, hoeft dus nooit opnieuw.
const PACKS = [__PACKS__];
const FILES = [
	'index.html', 'index.js', 'index.wasm', 'index.pck',
	'index.audio.worklet.js', 'index.audio.position.worklet.js',
	'index.png', 'index.icon.png', 'index.apple-touch-icon.png',
];

self.addEventListener('install', () => self.skipWaiting());

self.addEventListener('activate', (event) => {
	event.waitUntil((async () => {
		for (const key of await caches.keys()) {
			if (key.startsWith(OLD_CACHE_PREFIX)) await caches.delete(key);
		}
		// Pakketjes van oude versies weg
		const packs = await caches.open(PACK_CACHE);
		for (const request of await packs.keys()) {
			if (!PACKS.includes(request.url.split('/').pop())) await packs.delete(request);
		}
		if (self.registration.navigationPreload) await self.registration.navigationPreload.disable();
		await self.clients.claim();
	})());
});

self.addEventListener('fetch', (event) => {
	const scope = self.registration.scope;
	const url = event.request.url.split(/[?#]/)[0];
	if (event.request.method !== 'GET' || !url.startsWith(scope)) return;
	const file = url.slice(scope.length) || 'index.html';
	if (FILES.includes(file)) event.respondWith(newest(event, scope + file));
	else if (file.startsWith('packs/')) event.respondWith(saved(event, scope + file));
});

async function saved(event, url) {
	const cache = await caches.open(PACK_CACHE);
	const found = await cache.match(url);
	if (found) return found;
	const response = await fetch(url);
	if (response.ok) event.waitUntil(cache.put(url, response.clone()).catch(() => {}));
	return response;
}

async function newest(event, url) {
	const cache = await caches.open(CACHE_NAME);
	try {
		// no-cache: altijd bij de server navragen. Is er niets veranderd, dan wordt er niets opnieuw gedownload.
		const response = await fetch(url, { cache: 'no-cache' });
		if (response.ok) {
			event.waitUntil(cache.put(url, response.clone()).catch(() => {}));
			return response;
		}
		return (await cache.match(url)) || response;
	} catch (error) {
		const saved = await cache.match(url);
		if (saved) return saved;
		throw error;
	}
}

// De updatemelding in versies van voor deze service worker stuurt dit bericht
self.addEventListener('message', (event) => {
	if (event.data !== 'update') return;
	event.waitUntil((async () => {
		await self.clients.claim();
		for (const client of await self.clients.matchAll({ type: 'window' })) await client.navigate(client.url);
	})());
});
