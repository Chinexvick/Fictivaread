// Saves the live catalog and config next to the site so books always appear, even if the API is busy.
const API = 'https://fictiva-api-vick22.vercel.app/api/v1/';
const get = async (a) => { for (let i = 0; i < 12; i++) { try { const r = await fetch(API + a, { method: 'POST', headers: { 'content-type': 'application/json' }, body: '{}' }); const t = await r.text(); if (t.startsWith('{')) return JSON.parse(t); } catch {} await new Promise((r) => setTimeout(r, 700)); } throw new Error('API unreachable: ' + a); };
import { writeFileSync } from 'node:fs';
const c = await get('catalog'); const f = await get('config');
writeFileSync('catalog.json', JSON.stringify({ books: c.books }));
writeFileSync('config.json', JSON.stringify(f));
console.log('books', c.books.length);
