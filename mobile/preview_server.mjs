import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.join(__dirname, 'build', 'web');
const PORT = 5174;

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.mjs': 'application/javascript; charset=utf-8',
  '.wasm': 'application/wasm',
  '.json': 'application/json; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.woff2': 'font/woff2',
};

http
  .createServer((req, res) => {
    const cleanPath = decodeURIComponent((req.url || '/').split('?')[0]);
    let target = path.join(ROOT, cleanPath === '/' ? 'index.html' : cleanPath);
    if (!target.startsWith(ROOT)) {
      res.writeHead(403);
      return res.end('Forbidden');
    }
    if (!fs.existsSync(target) || fs.statSync(target).isDirectory()) {
      target = path.join(ROOT, 'index.html');
    }
    const ext = path.extname(target).toLowerCase();
    res.writeHead(200, {
      'Content-Type': MIME[ext] || 'application/octet-stream',
      'Cache-Control': 'no-cache',
    });
    fs.createReadStream(target).pipe(res);
  })
  .listen(PORT, '0.0.0.0', () => {
    console.log(`Open Sipil Flutter Simulator running on http://localhost:${PORT}`);
  });
