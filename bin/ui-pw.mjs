#!/usr/bin/env node
//
// Thao tác Chrome THẬT (có cửa sổ) bằng Playwright qua cổng debug — chọn phần tử theo vai trò + tên,
// không theo toạ độ. Mỗi lệnh in 1-vài dòng ngắn + mã thoát rõ ràng để biết khi nào fallback về ui.sh.
// Chạy:  node ui-pw.mjs <lệnh> ...   (cần playwright-core cài global: npm i -g playwright-core)
//
//   start [url]                         mở Chrome profile ~/.config/google-chrome-uipw + cổng 9222 (nếu chưa)
//   open <url> [--new]                  mở URL ở tab đang hiện (--new: tab mới)
//   snap [--in T] [--grep s] [--max n]  liệt kê phần tử bấm/gõ được, mỗi dòng là 1 target dùng thẳng được
//   click <T> [chờ]                     click đúng 1 phần tử
//   fill <T> <text> [chờ]               xoá + gõ, đọc lại giá trị để xác nhận
//   check <T> on|off [chờ]              bật/tắt checkbox/switch, đọc lại trạng thái
//   press <key> [--on T] [chờ]          phím, vd Enter, Escape
//   wait [chờ]                          chỉ chờ
//   read [T] [--max n]                  chữ hiện trên trang / trong T (rút gọn)
//   shot <file.png> [--full] [--in T]   chụp trang (hoặc 1 phần tử)
//   url                                 URL + tiêu đề tab đang dùng
//   [chờ] = --expect T (T hiện ra) | --gone T (T biến mất) | --url <chuỗi> (URL chứa chuỗi). Lặp được.
//
// Target T:  <role>:<tên>  tên khớp đúng   (button:Save, link:Price Sheets, textbox:Email, tab:Settings)
//            <role>~<tên>  tên chứa chuỗi  (row~INV-001)        <role>:   bất kỳ tên
//            text: text~  label:  ph: (placeholder)  testid:  title:  alt:  css:<selector>
//            thêm @N cuối = phần tử thứ N (1-based) khi snap báo trùng tên.
// Tuỳ chọn chung: --in T (tìm trong T), --timeout ms (mặc định 10000).
// Biến môi trường: UIPW_PORT (9222), UIPW_PROFILE, UIPW_TAB (chuỗi có trong URL tab cần dùng).
//
// Mã thoát — luật fallback:
//   0 OK
//   2 USAGE         sai cú pháp → sửa lệnh, KHÔNG fallback
//   3 EXPECT        thao tác xong, app không ra kết quả chờ → KẾT QUẢ TEST (có thể là bug), KHÔNG fallback
//   4 AMBIGUOUS     >1 phần tử khớp → thu hẹp bằng --in hoặc @N, KHÔNG fallback
//   10 NOCONN       không nối được Chrome/Playwright → FALLBACK ui.sh
//   11 NOTFOUND     0 phần tử sau timeout → snap 1 lần; vẫn không có → FALLBACK ui.sh shot để nhìn tận mắt
//   12 NOTACTIONABLE thấy nhưng bị che/disabled/ẩn → FALLBACK ui.sh shot
//   13 VERIFY       gõ/bật xong đọc lại không khớp → FALLBACK ui.sh shot

import { createRequire } from 'node:module';
import { spawn } from 'node:child_process';
import path from 'node:path';
import os from 'node:os';
import fs from 'node:fs';

const PORT = Number(process.env.UIPW_PORT || 9222);
const CDP = `http://127.0.0.1:${PORT}`;
const PROFILE = process.env.UIPW_PROFILE || path.join(os.homedir(), '.config/google-chrome-uipw');

const ROLES = new Set(('alert alertdialog application article banner blockquote button caption cell checkbox code ' +
  'columnheader combobox complementary contentinfo definition deletion dialog directory document emphasis feed ' +
  'figure form generic grid gridcell group heading img insertion link list listbox listitem log main marquee math ' +
  'meter menu menubar menuitem menuitemcheckbox menuitemradio navigation none note option paragraph presentation ' +
  'progressbar radio radiogroup region row rowgroup rowheader scrollbar search searchbox separator slider spinbutton ' +
  'status strong subscript superscript switch tab table tablist tabpanel term textbox time timer toolbar tooltip tree ' +
  'treegrid treeitem').split(' '));
const SNAP_ROLES = new Set(['button', 'link', 'textbox', 'searchbox', 'combobox', 'checkbox', 'radio', 'switch', 'tab',
  'menuitem', 'menuitemcheckbox', 'menuitemradio', 'option', 'slider', 'spinbutton', 'treeitem']);
const CONTEXT_ROLES = new Set(['dialog', 'alertdialog', 'heading', 'alert']);

let pageTitle = '';

function out(line) { process.stdout.write(line + '\n'); }

function fail(code, name, detail) {
  const fb = code >= 10
    ? ` | FALLBACK: UI_WIN='${(pageTitle || 'Google Chrome').replace(/'/g, '')}' ${path.join(path.dirname(new URL(import.meta.url).pathname), 'ui.sh')} shot <ảnh>`
    : '';
  out(`ERR${code} ${name} ${detail}${fb}`);
  process.exit(code);
}

function loadPw() {
  const nvm = path.join(os.homedir(), '.nvm/versions/node');
  let nvmRoots = [];
  try { nvmRoots = fs.readdirSync(nvm).sort().reverse().map((v) => path.join(nvm, v, 'lib/node_modules')); } catch { /* không có nvm */ }
  const roots = [process.env.UIPW_PW_ROOT,
    path.join(path.dirname(process.execPath), '../lib/node_modules'), ...nvmRoots].filter(Boolean);
  for (const r of roots) {
    try { return createRequire(path.join(r, 'noop.js'))('playwright-core'); } catch { /* thử chỗ khác */ }
  }
  return fail(10, 'NOCONN', 'không tìm thấy playwright-core (npm i -g playwright-core) — hoặc đặt UIPW_PW_ROOT');
}

function parseArgs(argv) {
  const pos = [], opt = { expect: [], gone: [], url: [] };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (!a.startsWith('--')) { pos.push(a); continue; }
    const k = a.slice(2);
    if (['full', 'new'].includes(k)) { opt[k] = true; continue; }
    const v = argv[++i];
    if (v === undefined) fail(2, 'USAGE', `thiếu giá trị cho ${a}`);
    if (['expect', 'gone', 'url'].includes(k)) opt[k].push(v);
    else if (['in', 'grep', 'max', 'timeout', 'on'].includes(k)) opt[k] = v;
    else fail(2, 'USAGE', `tuỳ chọn lạ ${a}`);
  }
  return { pos, opt };
}

function locate(base, spec) {
  const m = /^([a-z]+)([:~])([\s\S]*)$/.exec(spec || '');
  if (!m) fail(2, 'USAGE', `target sai: "${spec}" (dạng role:tên, text:..., css:...)`);
  let [, kind, sep, rest] = m;
  let nth = null;
  if (kind !== 'css') {
    const n = /@(\d+)$/.exec(rest);
    if (n) { nth = Number(n[1]); rest = rest.slice(0, n.index); }
  }
  const exact = sep === ':';
  let loc;
  switch (kind) {
    case 'text': loc = base.getByText(rest, { exact }); break;
    case 'label': loc = base.getByLabel(rest, { exact }); break;
    case 'ph': loc = base.getByPlaceholder(rest, { exact }); break;
    case 'title': loc = base.getByTitle(rest, { exact }); break;
    case 'alt': loc = base.getByAltText(rest, { exact }); break;
    case 'testid': loc = base.getByTestId(rest); break;
    case 'css': loc = base.locator(rest); break;
    default:
      if (!ROLES.has(kind)) fail(2, 'USAGE', `role lạ "${kind}"`);
      loc = rest === '' && exact ? base.getByRole(kind) : base.getByRole(kind, { name: rest, exact });
  }
  return { loc: loc.filter({ visible: true }), nth, spec };
}

// Phân giải về đúng 1 phần tử đang hiện. 0 → NOTFOUND, >1 (không có @N) → AMBIGUOUS.
async function resolveOne(t, timeout) {
  const deadline = Date.now() + timeout;
  let n = 0;
  while (Date.now() < deadline) {
    n = await t.loc.count();
    if (n > 0) break;
    await new Promise(r => setTimeout(r, 200));
  }
  if (n === 0) fail(11, 'NOTFOUND', `${t.spec} (0 phần tử đang hiện sau ${timeout}ms)`);
  if (t.nth !== null) {
    if (t.nth < 1 || t.nth > n) fail(11, 'NOTFOUND', `${t.spec} (chỉ có ${n} phần tử)`);
    return t.loc.nth(t.nth - 1);
  }
  if (n > 1) fail(4, 'AMBIGUOUS', `${t.spec} khớp ${n} phần tử → dùng --in hoặc @1..@${n}`);
  return t.loc;
}

function actionError(e, spec) {
  const msg = String(e && e.message || e);
  if (/Target (page, context or browser )?(has been )?closed|Browser has been closed|disconnected/i.test(msg)) {
    fail(10, 'NOCONN', `mất kết nối Chrome (${spec})`);
  }
  const why = msg.split('\n').map(s => s.trim())
    .find(s => /intercepts pointer events|not enabled|not editable|not stable|not visible|outside of the viewport|detached/.test(s));
  fail(12, 'NOTACTIONABLE', `${spec}: ${(why || msg.split('\n')[0]).slice(0, 160)}`);
}

// Theo dõi request XHR/fetch/document trong lúc thao tác: chờ mạng yên + gom lỗi HTTP/console.
function track(page) {
  const inflight = new Set(), errs = [];
  let last = Date.now();
  const isApi = r => ['xhr', 'fetch', 'document'].includes(r.resourceType());
  const short = u => { try { return new URL(u).pathname; } catch { return u.slice(0, 80); } };
  const h = {
    request: r => { if (isApi(r)) { inflight.add(r); last = Date.now(); } },
    requestfinished: r => { inflight.delete(r); last = Date.now(); },
    requestfailed: r => {
      inflight.delete(r); last = Date.now();
      if (isApi(r)) errs.push(`FAIL ${r.method()} ${short(r.url())} ${r.failure()?.errorText || ''}`.trim());
    },
    response: r => { if (r.status() >= 400 && isApi(r.request())) errs.push(`${r.status()} ${r.request().method()} ${short(r.url())}`); },
    console: m => { if (m.type() === 'error') errs.push(`console: ${m.text().slice(0, 120)}`); },
    pageerror: e => errs.push(`pageerror: ${String(e.message).slice(0, 120)}`),
  };
  for (const [k, f] of Object.entries(h)) page.on(k, f);
  return {
    errs,
    async settle(max = 8000, quiet = 400) {
      const end = Date.now() + max;
      await new Promise(r => setTimeout(r, 150));
      while (Date.now() < end) {
        if (inflight.size === 0 && Date.now() - last >= quiet) return true;
        await new Promise(r => setTimeout(r, 100));
      }
      return false;
    },
  };
}

async function visibleMessages(page) {
  return page.evaluate(() => {
    const sel = '[role=alert], .ant-message-notice, .ant-notification-notice, .ant-form-item-explain-error, .Toastify__toast';
    return [...document.querySelectorAll(sel)]
      .filter(e => e.offsetParent !== null || getComputedStyle(e).position === 'fixed')
      .map(e => e.innerText.replace(/\s+/g, ' ').trim()).filter(Boolean).slice(0, 3);
  }).catch(() => []);
}

async function waitConditions(page, base, opt, timeout) {
  const t0 = Date.now();
  const left = () => Math.max(500, timeout - (Date.now() - t0));
  for (const s of opt.expect) {
    const { loc } = locate(base, s);
    try { await loc.first().waitFor({ state: 'visible', timeout: left() }); }
    catch { return `--expect ${s} không hiện`; }
  }
  for (const s of opt.gone) {
    const { loc } = locate(base, s);
    const end = Date.now() + left();
    while ((await loc.count()) > 0) {
      if (Date.now() > end) return `--gone ${s} vẫn còn`;
      await new Promise(r => setTimeout(r, 200));
    }
  }
  for (const u of opt.url) {
    try { await page.waitForURL(x => String(x).includes(u), { timeout: left() }); }
    catch { return `--url chưa chứa "${u}" (đang ${new URL(page.url()).pathname})`; }
  }
  return null;
}

async function pickPage(ctx) {
  const pages = ctx.pages();
  if (!pages.length) return ctx.newPage();
  if (process.env.UIPW_TAB) {
    const p = pages.filter(x => x.url().includes(process.env.UIPW_TAB)).pop();
    if (!p) fail(11, 'NOTFOUND', `không có tab nào có URL chứa "${process.env.UIPW_TAB}"`);
    return p;
  }
  let pick = null;
  for (const p of pages) {
    if (/^(chrome|devtools|chrome-extension):/.test(p.url())) continue;
    const vis = await p.evaluate(() => document.visibilityState).catch(() => 'hidden');
    if (vis === 'visible') pick = p;
  }
  return pick || pages.filter(p => !/^(devtools|chrome-extension):/.test(p.url())).pop() || pages[pages.length - 1];
}

async function cdpUp() {
  try { const r = await fetch(`${CDP}/json/version`); return r.ok; } catch { return false; }
}

async function start(url) {
  if (await cdpUp()) return out(`OK start (đã chạy, cổng ${PORT})`);
  const args = [`--remote-debugging-port=${PORT}`, `--user-data-dir=${PROFILE}`, '--no-first-run',
    '--no-default-browser-check'];
  if (url) args.push(url);
  spawn('google-chrome', args, { detached: true, stdio: 'ignore' }).unref();
  for (let i = 0; i < 60; i++) {
    await new Promise(r => setTimeout(r, 250));
    if (await cdpUp()) return out(`OK start (cổng ${PORT}, profile ${PROFILE})`);
  }
  fail(10, 'NOCONN', `Chrome không mở cổng ${PORT} sau 15s`);
}

function summarizeSnapshot(yaml, opt) {
  const lines = [], seen = new Map();
  const re = /^(\s*)- ([a-z]+)(?: "((?:[^"\\]|\\.)*)")?(.*)$/;
  for (const raw of yaml.split('\n')) {
    const m = re.exec(raw);
    if (!m) continue;
    const [, , role, qname, tail] = m;
    if (!SNAP_ROLES.has(role) && !CONTEXT_ROLES.has(role)) continue;
    let name = '';
    try { name = qname !== undefined ? JSON.parse(`"${qname}"`) : ''; } catch { name = qname || ''; }
    const key = `${role}:${name}`;
    const idx = (seen.get(key) || 0) + 1;
    seen.set(key, idx);
    const flags = (tail.match(/\[[^\]]+\]/g) || []).join('');
    const val = /:\s*(\S.*)$/.exec(tail.replace(/\[[^\]]+\]/g, ''));
    lines.push({ role, key, idx, flags, val: val ? val[1].slice(0, 40) : '' });
  }
  const res = [];
  for (const l of lines) {
    let s;
    if (CONTEXT_ROLES.has(l.role)) s = `# ${l.key}`;
    else s = l.key + (seen.get(l.key) > 1 ? `@${l.idx}` : '') + (l.flags ? ` ${l.flags}` : '') + (l.val ? ` = ${l.val}` : '');
    if (opt.grep && !s.toLowerCase().includes(opt.grep.toLowerCase())) continue;
    res.push(s);
  }
  return res;
}

async function main() {
  const [cmd, ...rest] = process.argv.slice(2);
  const { pos, opt } = parseArgs(rest);
  const timeout = Number(opt.timeout || 10000);
  if (!cmd || cmd === '-h' || cmd === '--help') {
    out('Xem phần đầu file ui-pw.mjs'); process.exit(0);
  }
  if (cmd === 'start') return start(pos[0]);

  const { chromium } = loadPw();
  if (!(await cdpUp())) fail(10, 'NOCONN', `Chrome chưa mở cổng ${PORT} → chạy: node ui-pw.mjs start`);
  let browser;
  try { browser = await chromium.connectOverCDP(CDP, { timeout: 8000 }); }
  catch (e) { fail(10, 'NOCONN', String(e.message).split('\n')[0].slice(0, 160)); }
  const ctx = browser.contexts()[0];
  let page = await pickPage(ctx);
  if (cmd === 'open' && opt.new) page = await ctx.newPage();
  pageTitle = await page.title().catch(() => '');
  const base = opt.in ? await resolveOne(locate(page, opt.in), timeout) : page;
  const net = track(page);

  const finish = async (line) => {
    const busy = !(await net.settle(Math.min(timeout, 8000)));
    const why = await waitConditions(page, page, opt, timeout);
    pageTitle = await page.title().catch(() => pageTitle);
    const errs = net.errs.slice(0, 3).map(e => `  net: ${e}`);
    if (net.errs.length > 3) errs.push(`  net: (+${net.errs.length - 3})`);
    if (why) {
      const msgs = await visibleMessages(page);
      out(`ERR3 EXPECT ${line}: ${why}${msgs.length ? ` | thông báo: ${msgs.join(' / ').slice(0, 200)}` : ''}`);
      errs.forEach(out);
      process.exit(3);
    }
    out(`OK ${line}${busy ? ' (mạng chưa yên sau 8s)' : ''}`);
    errs.forEach(out);
  };

  switch (cmd) {
    case 'open': {
      if (!pos[0]) fail(2, 'USAGE', 'open <url>');
      try { await page.goto(pos[0], { waitUntil: 'domcontentloaded', timeout: Math.max(timeout, 30000) }); }
      catch (e) { fail(11, 'NOTFOUND', `không mở được ${pos[0]}: ${String(e.message).split('\n')[0].slice(0, 120)}`); }
      await page.bringToFront().catch(() => {});
      await finish(`open ${new URL(page.url()).pathname}`);
      break;
    }
    case 'snap': {
      const scope = opt.in ? base : page.locator('body');
      let yaml;
      try { yaml = await scope.ariaSnapshot({ timeout }); }
      catch (e) { actionError(e, 'snap'); }
      const max = Number(opt.max || 60);
      const res = summarizeSnapshot(yaml, opt);
      out(`OK snap ${new URL(page.url()).pathname} | ${pageTitle.slice(0, 60)} | ${res.length} dòng`);
      res.slice(0, max).forEach(out);
      if (res.length > max) out(`… +${res.length - max} dòng (thu hẹp bằng --in / --grep, hoặc --max)`);
      break;
    }
    case 'click': {
      if (!pos[0]) fail(2, 'USAGE', 'click <target>');
      const el = await resolveOne(locate(base, pos[0]), timeout);
      try { await el.click({ timeout }); } catch (e) { actionError(e, pos[0]); }
      await finish(`click ${pos[0]}`);
      break;
    }
    case 'fill': {
      if (!pos[0] || pos[1] === undefined) fail(2, 'USAGE', 'fill <target> <text>');
      const el = await resolveOne(locate(base, pos[0]), timeout);
      try { await el.fill(pos[1], { timeout }); } catch (e) { actionError(e, pos[0]); }
      const got = await el.inputValue().catch(() => null);
      const secret = (await el.getAttribute('type').catch(() => '')) === 'password';
      if (got !== pos[1]) {
        fail(13, 'VERIFY', `${pos[0]}: đọc lại khác giá trị gõ` +
          (secret || got === null ? '' : ` (gõ "${pos[1].slice(0, 40)}", đang "${String(got).slice(0, 40)}")`));
      }
      await finish(`fill ${pos[0]} (${pos[1].length} ký tự, đã đọc lại khớp)`);
      break;
    }
    case 'check': {
      const want = pos[1];
      if (!pos[0] || !['on', 'off'].includes(want)) fail(2, 'USAGE', 'check <target> on|off');
      const el = await resolveOne(locate(base, pos[0]), timeout);
      const state = () => el.evaluate(e => {
        const a = e.getAttribute('aria-checked');
        if (a !== null) return a === 'true';
        const inp = e.matches('input') ? e : e.querySelector('input[type=checkbox],input[type=radio]');
        return inp ? inp.checked : null;
      });
      const before = await state().catch(() => null);
      if (before === null) fail(12, 'NOTACTIONABLE', `${pos[0]} không phải checkbox/switch (không đọc được trạng thái)`);
      if (before !== (want === 'on')) {
        try { await el.click({ timeout }); } catch (e) { actionError(e, pos[0]); }
      }
      await net.settle(2000);
      const after = await state().catch(() => null);
      if (after !== (want === 'on')) fail(13, 'VERIFY', `${pos[0]}: sau khi bấm vẫn ${after ? 'on' : 'off'}`);
      await finish(`check ${pos[0]} ${want}${before === after ? ' (đã sẵn)' : ''}`);
      break;
    }
    case 'press': {
      if (!pos[0]) fail(2, 'USAGE', 'press <key> [--on target]');
      try {
        if (opt.on) await (await resolveOne(locate(base, opt.on), timeout)).press(pos[0], { timeout });
        else await page.keyboard.press(pos[0]);
      } catch (e) { actionError(e, opt.on || pos[0]); }
      await finish(`press ${pos[0]}`);
      break;
    }
    case 'wait': {
      if (!opt.expect.length && !opt.gone.length && !opt.url.length) fail(2, 'USAGE', 'wait cần --expect/--gone/--url');
      await finish('wait');
      break;
    }
    case 'read': {
      const el = pos[0] ? await resolveOne(locate(base, pos[0]), timeout) : (opt.in ? base : page.locator('body'));
      let txt;
      try { txt = await el.innerText({ timeout }); } catch (e) { actionError(e, pos[0] || 'body'); }
      const max = Number(opt.max || 1500);
      txt = txt.replace(/[ \t]+/g, ' ').replace(/\s*\n\s*/g, '\n').trim();
      out(`OK read ${pos[0] || 'body'} (${txt.length} ký tự)`);
      out(txt.length > max ? `${txt.slice(0, max)}\n… (+${txt.length - max} ký tự, thu hẹp bằng target/--in)` : txt);
      break;
    }
    case 'shot': {
      if (!pos[0]) fail(2, 'USAGE', 'shot <file.png>');
      await net.settle(5000);
      try {
        if (opt.in) await base.screenshot({ path: pos[0], timeout });
        else await page.screenshot({ path: pos[0], fullPage: !!opt.full, timeout });
      } catch (e) { actionError(e, 'shot'); }
      out(`OK shot ${pos[0]}`);
      break;
    }
    case 'url': {
      out(`OK url ${page.url().split('?')[0]} | ${pageTitle}`);
      break;
    }
    default:
      fail(2, 'USAGE', `lệnh lạ "${cmd}"`);
  }
  process.exit(0);
}

main().catch(e => fail(10, 'NOCONN', `lỗi không lường: ${String(e && e.message || e).split('\n')[0].slice(0, 160)}`));
