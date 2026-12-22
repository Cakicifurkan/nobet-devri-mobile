// P-6.8 – Senaryoyu tarayıcıda çalıştırır. Kullanım: node run.mjs <web derlemesi> [firebase npm klasörü]
import { createServer } from 'node:http';
import { existsSync, readFileSync } from 'node:fs';
import { extname, join } from 'node:path';
import { chromium } from 'playwright';

const [root, sdk] = process.argv.slice(2);
const types = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json' };
const server = createServer((req, res) => {
  const path = join(root, req.url.split('?')[0] === '/' ? 'index.html' : req.url.split('?')[0]);
  if (!existsSync(path)) { res.writeHead(404).end(); return; }
  res.writeHead(200, { 'content-type': types[extname(path)] ?? 'application/octet-stream' });
  res.end(readFileSync(path));
}).listen(5055);

const browser = await chromium.launch();
const page = await browser.newPage();
if (sdk) {
  await page.route('https://www.gstatic.com/firebasejs/**', (route) => {
    const file = join(sdk, route.request().url().split('/').pop());
    return existsSync(file)
      ? route.fulfill({ contentType: 'text/javascript', body: readFileSync(file) })
      : route.abort();
  });
}
let failed = true;
const done = new Promise((resolve) => {
  page.on('console', async (message) => {
    const text = message.text();
    if (!text.startsWith('E2E ')) { if (process.env.VERBOSE) console.log(text); return; }
    console.log(text.slice(4));
    if (text.includes('ADMIN_YAP')) {
      const uid = text.split(' ').pop();
      const url = `http://127.0.0.1:8080/v1/projects/demo-nobet/databases/(default)/documents/users/${uid}`
        + '?updateMask.fieldPaths=role&updateMask.fieldPaths=status';
      const response = await fetch(url, {
        method: 'PATCH',
        headers: { authorization: 'Bearer owner', 'content-type': 'application/json' },
        body: JSON.stringify({ fields: { role: { stringValue: 'admin' }, status: { stringValue: 'ACTIVE' } } }),
      });
      if (!response.ok) console.log('yönetici atanamadı', response.status);
    }
    if (text.includes('SONUC')) failed = false;
    if (text.includes('BITTI')) resolve();
  });
  page.on('pageerror', (e) => console.log('sayfa hatası:', String(e.stack ?? e).slice(0, 1500)));
  setTimeout(resolve, 240000);
});
await page.goto('http://127.0.0.1:5055/');
await done;
await browser.close();
server.close();
process.exit(failed ? 1 : 0);
