const {chromium}=require('playwright'); const fs=require('fs');
const [lang,W,H,DSF,out,...steps]=process.argv.slice(2);
const state=fs.readFileSync(`${__dirname}/state_${lang}.json`,'utf8');
const loc={ko:'ko-KR',en:'en-US',ja:'ja-JP',zh:'zh-CN','zh-Hant':'zh-TW',es:'es-ES',vi:'vi-VN'}[lang];
(async()=>{const b=await chromium.launch();const p=await (await b.newContext({viewport:{width:+W,height:+H},deviceScaleFactor:+DSF,locale:loc})).newPage();
await p.goto('http://127.0.0.1:8767/');await p.waitForTimeout(1500);
await p.evaluate(s=>{localStorage.clear();localStorage.setItem('flutter.childmbti',JSON.stringify(s));},state);
await p.goto('http://127.0.0.1:8767/?l='+lang);await p.waitForTimeout(10000);
let n=0;for(const st of steps){if(st==='k'){await p.screenshot({path:`${out}_${n}.png`});n++;continue}
if(st[0]==='w'){await p.waitForTimeout(+st.slice(1));continue}
const [x,y]=st.split(',').map(Number);await p.mouse.click(x,y);await p.waitForTimeout(2500)}
await b.close()})();
