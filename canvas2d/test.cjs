// Run against the built file. Test clock and state inspection exist only in memory here.
const fs=require('node:fs'), path=require('node:path'), assert=require('node:assert/strict');
const {pathToFileURL}=require('node:url');
const {chromium}=require('playwright');
const folder=path.resolve(__dirname,'../output'), qa=path.join(folder,'Canvas_QA');
const file=path.join(folder,'魔法布阵-Canvas2D/index.html');
fs.mkdirSync(qa,{recursive:true});
const html=fs.readFileSync(file,'utf8');
assert(Buffer.byteLength(html)<1e6);
const edge='C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';
const errors=[];
const inspect=`
  window.runInGame=(expr)=>eval(expr);
  window.step=(ms)=>{tickFeedback(ms);tickBattle();paint()};
  sound=false;
`;
(async()=>{
  const browser=await chromium.launch(fs.existsSync(edge)?{executablePath:edge}:{});
  try{
    const p=await browser.newPage({viewport:{width:1152,height:648}});
    p.on('pageerror',err=>errors.push(err.stack));p.on('request',req=>{if(/^https?:/.test(req.url()))errors.push('external '+req.url())});
    const ready=()=>p.waitForFunction(()=>document.getElementById('loading').hidden,{timeout:5000});
    const shot=name=>p.screenshot({path:path.join(qa,name+'.png')});
    await p.goto(pathToFileURL(file).href);await ready();await shot('01-决斗');
    await p.mouse.click(304,557);await p.mouse.click(354,207);await p.waitForTimeout(1050);
    await p.mouse.click(1026,520);await shot('02-手册');await p.mouse.click(872,381);
    await p.waitForTimeout(800);await p.mouse.click(576,565);
    await p.mouse.click(1026,431);await p.waitForTimeout(3650);await shot('03-第二回合');
    await p.mouse.click(65,61);await p.mouse.click(676,413);await shot('04-状态图鉴');
    await p.keyboard.press('Escape');await p.keyboard.press('Escape');await p.setViewportSize({width:896,height:414});
    await p.waitForTimeout(120);await shot('手机横屏');
    const lit=await p.evaluate(()=>document.getElementById('game').getContext('2d').getImageData(0,0,1152,648).data.some((v,i)=>i%32===0&&v>150));
    assert(lit,'blank after resize');
    await p.setViewportSize({width:1152,height:648});
    assert.deepEqual(errors,[]);
    const run=script=>p.evaluate(s=>window.runInGame(s),script);
    await p.setContent(html.replace('paint();requestAnimationFrame(frame);','paint();'+inspect));await ready();
    await p.waitForFunction(()=>!!window.runInGame);
    const summary=await run(`(()=>{
      const check=(a,name)=>{if(!a)throw Error(name)};
      const result={casts:0,peaks:{visual:0,particles:0,one:0,activation:0,numbers:0,icons:0}};
      const peaks=result.peaks;
      function testLimits(){
        peaks.visual=Math.max(peaks.visual,jobs.filter(j=>j.visual).length);
        peaks.particles=Math.max(peaks.particles,particles.filter(j=>j.end>now).length);
        peaks.one=Math.max(peaks.one,...jobs.map(j=>j.used||0));
        peaks.activation=Math.max(peaks.activation,births);
        peaks.numbers=Math.max(peaks.numbers,numbers.filter(j=>j.end>now).length);
        peaks.icons=Math.max(peaks.icons,iconsDrawn);
        check(peaks.visual<=3&&peaks.particles<=120&&peaks.one<=36&&peaks.activation<=8&&peaks.numbers<=24&&peaks.icons<=40,'exceeded budget');
      }
      const active=(u,k)=>numbers.filter(x=>x.end>now&&x.u===u&&x.sums[kinds.indexOf(k)]);
      for(const id of spellBook){
        meanDelta=16;lowFPS=false;reset(id);
        const job=jobs.find(j=>j.live),before=landed;
        check(job&&job.id===id,'casting '+id);
        const start=now;const hp=game.heroes[0].hp;
        while(now+17<job.at){step(17);testLimits()}
        step(job.at-now-.2);check(before===landed&&!job.hit&&game.heroes[0].hp===hp,id+' early');
        step(.21);check(job.hit&&landed===before+1,id+' hit timing');
        const a=cell(1,0,0),b=cell(1,0,1),e=cell(0,2,0);
        const tests={
          S01:()=>a.hp===5&&a.shield===0&&active(a,'loss').length===1&&active(a,'damage').length===1,
          S02:()=>has(a,'stun')&&has(b,'stun'),S03:()=>has(a,'burn')&&has(b,'burn')&&a.hp===6&&active(a,'damage').length===0,
          S04:()=>has(a,'slow')&&has(b,'slow'),S05:()=>has(a,'bind'),S06:()=>e.shield===2&&active(e,'shield').length===1,
          S07:()=>a.hp===3&&b.hp===2,S08:()=>game.hand.length===2,S09:()=>game.discount===1,
          S10:()=>job.key==='S04'&&has(b,'slow'),S11:()=>cell(1,1,0).hp===3,
          S12:()=>has(cell(0,1,0),'patronus')&&has(game.heroes[0],'immune_direct'),
          S13:()=>has(a,'puppet')&&attackVictim(a)===b,S14:()=>has(a,'no_attack'),S15:()=>!a&&game.locked[0],
          I08:()=>a.shield===0&&a.hp===6,M05:()=>e.hp===e.maxHP&&has(e,'regen')&&active(e,'heal').length===1,
          M07:()=>cell(0,1,0).hp===2&&active(cell(0,1,0),'revive').length===1,M09:()=>e.attack===e.base+2,M12:()=>has(a,'sleep')
        };
        check(tests[id](),id+' result');
        if(id==='S12'){hurt(game.heroes[0],2,'attack');check(game.heroes[0].hp===20&&active(game.heroes[0],'immune').length===1,'immunity')}
        if(isDark(id))check(hp-game.heroes[0].hp===1&&active(game.heroes[0],'curse').length===1,'backlash '+id);
        while(now-start<job.spec.ms+45){step(17);testLimits()}
        check(!job.live&&landed===before+1,'retire '+id);result.casts++;
      }
      reset();const u=cell(1,2,0);
      grant(u,'shield',6,1);grant(u,'shield',5,2);
      check(u.shield===9&&u.buffs.length===1&&active(u,'shield')[0].sums[2]===9,'shield cap and merge');
      grant(u,'burn',1,2);grant(u,'burn',1,1);grant(u,'atk_up',1,3);grant(u,'atk_up',2,3);grant(u,'atk_down',1,2);grant(u,'taunt',1,1);
      check(has(u,'burn')&&u.buffs[0].id==='burn'&&u.buffs.length===5&&u.attack===u.base+2,'duration/order/stacking');
      check(tipCount(u)===3&&tips.some(t=>t.u===u&&t.extra>1),'tip overflow');
      step(602);check(iconsDrawn>=5&&tipCount(u)===3,'persistent row');step(201);check(tipCount(u)===0,'tip expiry');
      removeBuff(u,'burn');check(u.slots.burn.fade===now+200&&!has(u,'burn'),'buff exit');
      clearFeedback();float(u,'damage',1);step(100);float(u,'damage',2);check(active(u,'damage').length===1&&active(u,'damage')[0].sums[0]===3,'merge');
      step(121);float(u,'damage',3);check(active(u,'damage').length===2,'merge boundary');float(u,'burn');float(u,'heal');check(numbers.filter(t=>t.end>now&&t.u===u).length===3&&active(u,'burn').length===1,'three lines');
      step(651);check(!numbers.some(t=>t.end>now),'float expiration');
      reset();game.hand=['S03','S06'];play(0,0,0);step(12);check(play(0,0,0),'concurrent input');
      step(400);check(cell(0,0,0).shield===3&&has(cell(1,0,0),'burn'),'overlapping casts');
      reset();game.hand=['S02'];play(0,0,0);step(210);check(cell(1,0,0)===null&&cell(1,0,1).id==='P06','single target knockback');
      reset();const old=landed;for(let i=0;i<12;i++)schedule('S03',0,i%3,0,game.heroes[0],front(1,i%3));
      check(jobs[3].start-jobs[0].start===80,'lane staggering');
      for(let i=0;i<4;i++){step(42);testLimits()}step(1000);testLimits();check(landed-old===12,'frame skip');
      reset();for(let i=0;i<35;i++)tickFeedback(35);
      const weak=schedule('S03',0,0,0,game.heroes[0],front(1,0));
      check(lowFPS&&weak.limit===18,'low fps budget');
      for(let i=0;i<19;i++){step(35);check(!particles.some(p=>p.end>now&&p.style==='dust'),'low fps dust')}
      reset();for(let s=0;s<2;s++)for(let c=0;c<3;c++)for(let r=0;r<2;r++){
        const unit=cell(s,c,r)||place(s,c,r,'P06');for(const id in defs)grant(unit,id,1,2,'',true);
        float(unit,'damage');float(unit,'heal');float(unit,'shield');
      }
      paint();testLimits();check(iconsDrawn===40&&peaks.numbers===24,'global caps');
      reset();play(0,0,0);endTurn();step(25);check(game.stage==='pending','pending cast');
      for(let i=0;i<210;i++)step(17);
      check(game.turn===2&&game.stage==='player','turn');
      reset();game.hand=['S15','S06'];game.mana=10;play(0,0,0);check(!play(0,0,0)&&game.mana===5,'card lock');
      endTurn();for(let i=0;i<210;i++)step(17);check(!game.locked[0]&&game.turn===2,'unlock');
      reset();game.hand=['S12'];play(0,1,0);step(350);nextRound();nextRound();check(!has(game.heroes[0],'immune_direct')&&!cell(0,1,0),'guardian lifetime');
      reset();practiceCard('S15');step(400);returnDuel();check(game.heroes[0].hp===20&&game.hand.length===6&&front(1,0).hp===6,'practice isolation');
      return result;
    })()`);
    console.log(JSON.stringify(summary));
    for(const id of ['S01','S02','S03','S04','S05','S06','S07','S08','S09','S10','S11','S12','S13','S14','S15','I08','M05','M07']){
      await run(`meanDelta=16;lowFPS=false;reset('${id}');for(let i=0;i<Math.ceil((spells.${id}?.hit||200)/16)+3;i++)step(16)`);
      await shot(id+'-命中');
    }
    await run('reset();paint()');await p.setViewportSize({width:390,height:844});await run('paint()');
    const box=await p.locator('#game').boundingBox();
    const press=(x,y)=>p.mouse.click(box.x+(1-y/648)*box.width,box.y+x/1152*box.height);
    await press(303,562);assert.equal(await run('selected'),0);
    await press(354,207);await run('step(365)');assert.equal(await run("has(cell(1,0,0),'burn')"),true);await shot('竖屏-旋转触控');
    await p.setViewportSize({width:896,height:414});await run('reset();resize();paint()');
    const mobile=await browser.newPage({viewport:{width:390,height:844},hasTouch:true,isMobile:true,deviceScaleFactor:2});
    mobile.on('pageerror',err=>errors.push(err.stack));
    await mobile.goto(pathToFileURL(file).href);await mobile.waitForFunction(()=>document.getElementById('loading').hidden);
    const m=await mobile.locator('#game').boundingBox();
    const tap=(x,y)=>mobile.touchscreen.tap(m.x+(1-y/648)*m.width,m.y+x/1152*m.height);
    await tap(1026,536);await mobile.waitForTimeout(100);await tap(872,381);await mobile.waitForTimeout(650);
    await mobile.screenshot({path:path.join(qa,'手机触控.png')});
    await mobile.close();
    assert.deepEqual(errors,[]);console.log('PASS standalone launch, desktop and mobile controls, cast timeline, combat, pools, frame skipping and low FPS');
  }finally{await browser.close()}
})().catch(err=>{console.error(err,errors);process.exitCode=1});

