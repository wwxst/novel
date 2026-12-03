import { chromium } from 'playwright-core';
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { join, resolve, extname } from 'node:path';
const root = resolve(process.cwd(), 'build/web');
const mime = {'.html':'text/html; charset=utf-8','.js':'application/javascript','.json':'application/json','.wasm':'application/wasm','.png':'image/png','.otf':'font/otf','.ttf':'font/ttf','.woff2':'font/woff2'};
const server = createServer(async (req,res)=>{try{let p=decodeURIComponent(new URL(req.url,'http://x').pathname); if(p==='/')p='/index.html'; try{const d=await readFile(join(root,p)); res.writeHead(200,{'Content-Type':mime[extname(p)]||'application/octet-stream'}); res.end(d);}catch{const d=await readFile(join(root,'index.html')); res.writeHead(200,{'Content-Type':'text/html; charset=utf-8'}); res.end(d);}}catch(e){res.writeHead(500);res.end(String(e));}});
await new Promise(r=>server.listen(8792,r));
const browser = await chromium.launch({executablePath:'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', headless:true});
const page = await browser.newPage({viewport:{width:420,height:900}});
await page.goto('http://localhost:8792/read/9000000000000000001',{waitUntil:'networkidle',timeout:90000});
await page.waitForTimeout(6000);
const mirror = await page.evaluate(()=>{
  const el = document.querySelector('[id^="novel-mirror-"]');
  return el ? { found:true, len:(el.textContent||'').length, sample:(el.textContent||'').slice(0,40) } : { found:false };
});
console.log(JSON.stringify(mirror));
await browser.close(); server.close();
