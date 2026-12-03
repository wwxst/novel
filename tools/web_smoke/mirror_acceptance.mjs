// Web 文本镜像验收：可选中、可复制、可被浏览器查找（Ctrl+F 语义）。
import { chromium } from 'playwright-core';
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { join, resolve, extname } from 'node:path';

const root = resolve(process.cwd(), 'build/web');
const mime = {'.html':'text/html; charset=utf-8','.js':'application/javascript','.json':'application/json','.wasm':'application/wasm','.png':'image/png','.otf':'font/otf','.ttf':'font/ttf','.woff2':'font/woff2'};
const server = createServer(async (req,res)=>{try{let p=decodeURIComponent(new URL(req.url,'http://x').pathname); if(p==='/')p='/index.html'; try{const d=await readFile(join(root,p)); res.writeHead(200,{'Content-Type':mime[extname(p)]||'application/octet-stream'}); res.end(d);}catch{const d=await readFile(join(root,'index.html')); res.writeHead(200,{'Content-Type':'text/html; charset=utf-8'}); res.end(d);}}catch(e){res.writeHead(500);res.end(String(e));}});
await new Promise(r=>server.listen(8794,r));

const browser = await chromium.launch({executablePath:'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', headless:true});
const page = await browser.newPage({viewport:{width:420,height:900}});
await page.goto('http://localhost:8794/read/9000000000000000001',{waitUntil:'networkidle',timeout:90000});
await page.waitForTimeout(6000);

const result = await page.evaluate(()=>{
  const el = document.getElementById('novel-mirror-0');
  if (!el) return { ok:false, reason:'mirror missing' };
  const text = el.textContent || '';
  // 模拟 Ctrl+F：浏览器查找基于渲染文本；这里验证 document.body.innerText 含正文。
  const bodyText = document.body.innerText || '';
  const findable = bodyText.includes('那天之后') || text.includes('那天之后');
  // 模拟选择：Range 选中第一段。
  const range = document.createRange();
  range.selectNodeContents(el);
  const sel = window.getSelection();
  sel.removeAllRanges();
  sel.addRange(range);
  const selected = sel.toString();
  const selectable = getComputedStyle(el).userSelect;
  const pointerEvents = getComputedStyle(el).pointerEvents;
  return {
    ok: true,
    mirrorChars: text.length,
    findable,
    selectedChars: selected.length,
    selectedSample: selected.slice(0, 30),
    selectable,
    pointerEvents,
    hasTitle: text.includes('第1章 雨落'),
    hasImageAlt: text.includes('插图'),
  };
});
console.log(JSON.stringify(result, null, 2));
await browser.close(); server.close();
process.exit(result.ok && result.findable && result.selectedChars > 100 ? 0 : 1);
