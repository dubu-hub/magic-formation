// Run with Node and Playwright, passing the freshly extracted ZIP directory.
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const {chromium} = require('playwright');
const folder = process.argv[2];
const shell = fs.readFileSync(path.join(folder, 'index.html'), 'utf8');
const view = path.join(folder, shell.match(/src="\.\/(view-[a-f0-9]+\.js)"/)[1]);
(async () => {
  const browser = await chromium.launch(fs.existsSync('C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe') ?
    {executablePath:'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'} : {});
  try {
    const page = await browser.newPage({viewport:{width:780,height:320},isMobile:true,deviceScaleFactor:3});
    const errors = [];
    page.on('pageerror', e => errors.push(e.message));
    await page.setContent(shell.split('<script')[0].replace(/src="\.\/title-[^"]+"/, 'width="650" height="500"') + '</body></html>');
    await page.evaluate(() => {
      document.querySelector('#insets').style.padding='11px 22px 13px 42px';
      window.pending=[]; window.listeners=new Set(); window.mode=[];
      window.toy={
        isSupport:async () => true,
        getContainerState:() => new Promise(resolve=>pending.push(resolve)),
        onContainerChange:fn => {listeners.add(fn);return ()=>listeners.delete(fn)},
        setContainerMode:async req => mode.push(req)
      };
    });
    await page.addScriptTag({path:view});
    const check = async expected => {
      await page.waitForFunction(values=>['top','right','bottom','left'].every((key,i)=>
        Math.abs(FormationView[key]*(i%2?innerWidth:innerHeight)-values[i]) < 0.05), expected, {timeout:2500});
      assert.equal(await page.evaluate(([t,r,b,l])=>{
        const box=document.getElementById('seal').getBoundingClientRect();
        return box.top>=t-1 && box.left>=l-1 && box.bottom<=innerHeight-b+1 && box.right<=innerWidth-r+1;
      },expected),true);
    };
    await check([11,22,13,42]);
    await page.waitForFunction(()=>mode.length===1);
    await page.evaluate(()=>pending[0]({safeArea:{top:48,right:0,bottom:35,left:6}}));
    await check([48,0,35,6]); // delivered after the landscape-request timeout
    await page.waitForFunction(()=>pending.length>=2);
    await page.evaluate(()=>{
      for(const fn of listeners)fn({safeArea:{top:21,right:38,bottom:16,left:40}});
      pending.at(-1)({safeArea:{top:99,bottom:66}});
      document.getElementById('retry').hidden=false;
    });
    await check([21,38,16,40]);
    await page.evaluate(()=>{ for(let i=0;i<12;i++) window.dispatchEvent(new Event('resize')); });
    await page.waitForTimeout(240);
    assert.equal(await page.evaluate(()=>pending.length),3);
    await page.evaluate(()=>{
      window.dispatchEvent(new PageTransitionEvent('pagehide',{persisted:true}));
      delete window.toy;
      window.dispatchEvent(new PageTransitionEvent('pageshow',{persisted:true}));
      pending.at(-1)({safeArea:{top:87}});
    });
    await check([11,22,13,42]);
    assert.equal(await page.evaluate(()=>listeners.size),0);
    await page.setViewportSize({width:320,height:780});
    await check([11,22,13,42]);
    assert.deepEqual(errors,[]);
    console.log('PASS: late SDK read, stale response, CSS fallback, retry UI, resize coalescing, page restore without SDK');
  } finally { await browser.close(); }
})().catch(error=>{console.error(error);process.exitCode=1;});