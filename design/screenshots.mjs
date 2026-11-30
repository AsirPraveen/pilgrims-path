// Captures Play Store screenshots of the real game (build/web) at 1080x1920.
//
//   node --experimental-websocket design/screenshots.mjs design/shots.json
//
// - Serves build/web locally, opens it in headless Chrome (CDP, no npm deps).
// - Fakes the date (so a chosen Daily Verse shows) and seeds sample progress.
// - Blocks Firebase API calls so nothing is written to the live database.
// - Runs click/wait/shot actions from the JSON file; coordinates are CSS px
//   in a 412x732 viewport (x2.625 device scale = about 1080x1920 PNGs).
import { spawn } from 'node:child_process';
import { mkdirSync, readFileSync, writeFileSync, mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const plan = JSON.parse(readFileSync(process.argv[2], 'utf8'));
const OUT = plan.outDir ?? 'design/out/raw';
mkdirSync(OUT, { recursive: true });

const PORT = 8792;
const CDP_PORT = 9333;
const CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe';
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const server = spawn('python', ['-m', 'http.server', String(PORT), '--directory', 'build/web'], { stdio: 'ignore' });
const profile = mkdtempSync(join(tmpdir(), 'pp-shots-'));
const chrome = spawn(CHROME, [
  '--headless=new', `--remote-debugging-port=${CDP_PORT}`, `--user-data-dir=${profile}`,
  '--hide-scrollbars', '--disable-lcd-text', '--no-first-run', 'about:blank',
], { stdio: 'ignore' });

let ws;
let nextId = 1;
const pending = new Map();
function send(method, params = {}) {
  const id = nextId++;
  ws.send(JSON.stringify({ id, method, params }));
  return new Promise((resolve, reject) => pending.set(id, { resolve, reject }));
}

try {
  let targets;
  for (let i = 0; i < 40 && !targets; i++) {
    try { targets = await (await fetch(`http://127.0.0.1:${CDP_PORT}/json/list`)).json(); } catch { await sleep(250); }
  }
  const page = targets.find((t) => t.type === 'page');
  ws = new WebSocket(page.webSocketDebuggerUrl);
  await new Promise((r) => ws.addEventListener('open', r));
  ws.addEventListener('message', (e) => {
    const msg = JSON.parse(e.data);
    if (msg.id && pending.has(msg.id)) {
      const p = pending.get(msg.id);
      pending.delete(msg.id);
      msg.error ? p.reject(new Error(msg.error.message)) : p.resolve(msg.result);
    }
  });

  await send('Page.enable');
  await send('Network.enable');
  await send('Network.setBlockedURLs', {
    urls: ['*identitytoolkit.googleapis.com*', '*securetoken.googleapis.com*', '*firestore.googleapis.com*',
      '*firebaseinstallations.googleapis.com*'],
  });
  await send('Emulation.setDeviceMetricsOverride', { width: plan.width ?? 412, height: plan.height ?? 732, deviceScaleFactor: plan.scale ?? 2.625, mobile: true });
  await send('Emulation.setTouchEmulationEnabled', { enabled: false });

  const seed = JSON.stringify(JSON.stringify(plan.progress));
  await send('Page.addScriptToEvaluateOnNewDocument', {
    source: `
      (() => {
        const FIXED = new Date(${JSON.stringify(plan.fakeNow)}).getTime();
        const RealDate = Date, start = RealDate.now();
        const now = () => FIXED + (RealDate.now() - start);
        class FakeDate extends RealDate {
          constructor(...a) { if (a.length === 0) super(now()); else super(...a); }
          static now() { return now(); }
        }
        window.Date = FakeDate;
        try { localStorage.clear(); localStorage.setItem('flutter.progress_v1', ${JSON.stringify(seed)}); } catch (e) {}
      })();`,
  });

  await send('Page.navigate', { url: `http://localhost:${PORT}/` });
  await sleep(plan.loadWaitMs ?? 7000);

  for (const step of plan.steps) {
    if (step.wait) await sleep(step.wait);
    if (step.click) {
      const [x, y] = step.click;
      for (const type of ['mousePressed', 'mouseReleased']) {
        await send('Input.dispatchMouseEvent', { type, x, y, button: 'left', clickCount: 1 });
        await sleep(60);
      }
      await sleep(step.after ?? 900);
    }
    if (step.drag) {
      const [[x1, y1], [x2, y2]] = step.drag;
      await send('Input.dispatchMouseEvent', { type: 'mousePressed', x: x1, y: y1, button: 'left', clickCount: 1 });
      await sleep(700); // long-press style start for reorderable lists
      for (let i = 1; i <= 12; i++) {
        await send('Input.dispatchMouseEvent', {
          type: 'mouseMoved', x: x1 + ((x2 - x1) * i) / 12, y: y1 + ((y2 - y1) * i) / 12, button: 'left', buttons: 1,
        });
        await sleep(40);
      }
      await send('Input.dispatchMouseEvent', { type: 'mouseReleased', x: x2, y: y2, button: 'left', clickCount: 1 });
      await sleep(900);
    }
    if (step.shot) {
      const { data } = await send('Page.captureScreenshot', { format: 'png' });
      writeFileSync(join(OUT, `${step.shot}.png`), Buffer.from(data, 'base64'));
      console.log('shot', step.shot);
    }
  }
} finally {
  ws?.close();
  chrome.kill();
  server.kill();
}
