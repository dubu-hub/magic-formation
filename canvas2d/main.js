// Canvas UI, input and lifecycle. One pointer system for a mouse, stylus or touch.
const shortRules={
  S01:'前排受 3 点伤害，驱散增益', S02:'击退并造成 2 点伤害', S03:'全列伤害 2，灼烧两回合', S04:'全列受 1 点伤害并减速',
  S05:'前排束缚一回合', S06:'同列友方获得 2 点护盾', S07:'穿透前后排，各伤害 3', S08:'抽一张，有伙伴再抽一张', S09:'下一张手牌费用减 1',
  S10:'重演本回合上一张咒语', S11:'伤害 2，相邻列各溅射 1', S12:'召唤守护神，保护巫师', S13:'操纵敌人攻击友军', S14:'伤害 2，禁止攻击', S15:'击倒伙伴，停止出牌',
  I08:'造成 1 至 2 点伤害', M05:'治疗 3，持续恢复两回合', M07:'以 2 点生命复活伙伴', M09:'攻击加 2，下回合休战', M12:'整列沉睡，受伤后解除',
  P01:'咒语追击敌方前排',P02:'我方前排获得 1 点护盾',P04:'嘲讽，空列时恢复生命',P06:'同列咒语伤害加 1',P10:'出场治疗同列伙伴',P11:'造成伤害并减速'
};
const displayId=()=>game.practice||game.hand[hoverCard]||game.hand[selected]||game.hand[0];
let pointerX=-1,pointerY=-1,drag=-1,downX=0,downY=0,live=false,prevFrame=-1,dirty=true;
let sound=true,audio=null,lastChime=-1000,rotated=false,hostInset=null,hostBound=false;
function unlock(){
  if(!sound)return;
  try{
    if(!audio&&window.AudioContext)audio=new AudioContext();
    if(audio?.state==='suspended')audio.resume().catch(()=>{});
  }catch{sound=false}
}
function note(freq,to,duration,gain,delay=0){
  const a=audio,osc=a.createOscillator(),vol=a.createGain(),start=a.currentTime+delay;
  osc.type='sine';osc.frequency.setValueAtTime(freq,start);osc.frequency.exponentialRampToValueAtTime(to,start+duration);
  vol.gain.setValueAtTime(.0001,start);vol.gain.exponentialRampToValueAtTime(gain,start+.009);vol.gain.exponentialRampToValueAtTime(.0001,start+duration);
  osc.connect(vol);vol.connect(a.destination);osc.start(start);osc.stop(start+duration+.005);
}
function tone(type){
  if(!sound||!audio||audio.state!=='running')return;
  if(type==='cast'){note(360,1100,.11,.038);return}
  if(type==='hit'){note(215,50,.08,.065);return}
  if(now-lastChime<65)return;lastChime=now;
  if(type==='heal'){note(520,540,.10,.035);note(695,726,.11,.032,.075)}
  else note(type==='shield'?1260:920,1540,type==='shield'?.145:.09,.025);
}
function plate(s,x,y,w=150,h=46,variant='red',size=18){
  img('plate_'+variant,x,y,w,h*1.18);text(s,x,y-.5,size,cream,w*.8,1.6);
}
function inBox(x,y,w,h){return Math.abs(pointerX-x)<w/2&&Math.abs(pointerY-y)<h/2}
function button(s,x,y,w,variant='red'){
  const hot=inBox(x,y,w,50);if(hot)aura(x,y,57,'#ffd573',.4);
  plate(s,x,y,w+(hot?4:0),46,variant,17);
}
function cardFace(id,x,y,w,lit=false,detail=false){
  if(!id)return;
  const h=w*1.5,d=cards[id];
  g.save();g.translate(x,y);g.shadowColor=lit?'#ffdf76':'#120912c7';g.shadowOffsetY=lit?0:4;g.shadowBlur=lit?16:8;
  if(lit)box(-w/2-1,-h/2-1,w+2,h+2,6,'#fff1a7','#ffde75',2.5);
  img(id,0,0,w,h);g.shadowBlur=g.shadowOffsetY=0;g.shadowColor='transparent';
  text(d.name,0,.385*w,detail?16:Math.max(10,Math.round(w*.126)),ink,w*.84);
  if(detail){
    const rule=shortRules[id], split=rule.indexOf('，')+1||(rule.length<=8?rule.length:Math.ceil(rule.length/2));
    text(rule.slice(0,split).replace('，',''),0,(split===rule.length?.568:.523)*w,11,ink,w*.80);text(rule.slice(split),0,.616*w,11,ink,w*.80);
  }else{
    const rule=d.type==='character'?'攻击 '+d.attack+'   生命 '+d.health:shortRules[id];
    text(rule,0,.57*w,9,ink,w*.82);
  }
  if(id==='S15'||(game.discount&&(!game.practice||id!==game.practice))){
    dot(-.374*w,-.622*w,w*.081,'#f7d587');ring(-.374*w,-.622*w,w*.081,'#905221',1);
    text(game.practice&&id===game.practice?d.cost:cost(id),-.374*w,-.62*w,detail?16:12,game.discount?'#066351':ink,w*.14);
  }
  g.restore();
}
const handSlots=pool(9,()=>({x:0,y:0,w:0,a:0}));
function layoutHand(){
  const n=game.hand.length,gap=Math.min(109,554/Math.max(1,n-1));
  for(let i=0;i<n;i++){
    const r=handSlots[i],dx=(i-(n-1)/2)*gap,active=i===selected||i===hoverCard;
    r.x=576+dx;r.w=active?97:86;r.y=active?542:554+Math.abs(dx)*.040;r.a=dx*.00043;
  }
}
function renderCard(i){
  const a=handSlots[i];g.save();g.translate(a.x,a.y);g.rotate(a.a);
  if(now-handGlow<360)aura(0,0,86,'#ffd573',.74*(1-(now-handGlow)/360));
  cardFace(game.hand[i],0,0,a.w,i===selected||i===hoverCard);
  if(game.locked[0]||cost(game.hand[i])>game.mana)box(-a.w/2,-a.w*.75,a.w,a.w*1.5,5,'#24152a55');
  g.restore();
}
function drawHand(){
  if(game.practice){
    if(game.practice==='S08'||game.practice==='S09'){
      for(let i=0;i<game.hand.length;i++){
        const q=ease((now-handGlow)/175),x=551+i*50;
        if(now-handGlow<360)aura(x,507,49,'#ffd573',1-(now-handGlow)/360);
        g.save();g.translate(x,509+24*(1-q));g.scale(.5+.5*q,.5+.5*q);
        cardFace(game.hand[i],0,0,39);g.restore();
      }
    }
    button('上一张',388,565,127,'teal');button('返回对局',576,565,169);button('下一张',764,565,127,'teal');
    text('试咒不会消耗对局中的卡牌',576,609,13,'#ebcd97');return;
  }
  layoutHand();
  if(!game.hand.length)text('手牌已空，结束回合后抽牌',576,562,18,cream,420,2);
  for(let i=0;i<game.hand.length;i++)if(i!==selected&&i!==hoverCard)renderCard(i);
  if(selected>=0&&selected!==hoverCard&&game.hand[selected])renderCard(selected);
  if(hoverCard>=0&&game.hand[hoverCard])renderCard(hoverCard);
}
function sidebar(){
  img('pause',65,61,49);
  text(game.practice?'试 咒':'第 '+game.turn+' 回合',145,61,20,cream,116,2);
  const action=game.practice?'试咒练习':game.stage==='player'?'我方行动':game.stage==='enemy'||game.stage==='defend'?'对方行动':'回合结算';
  plate(action,127,121,166,48,game.stage==='player'?'red':'teal',19);
  const id=displayId(),key=id==='S10'&&game.last[0]?game.last[0]:id;
  if(id)cardFace(id,127,257,134,false,true);else img('back',127,257,130,188);
  let a='点击手牌选择',b='再点目标列施放';
  if(game.practice){a='点击沙漏';b='再次试放'}
  else if(game.locked[0]){a='本回合出牌结束';b='点击沙漏交锋'}
  else if(!id||cost(id)>game.mana){a=id?'魔力不足':'暂无手牌';b='点击沙漏交锋'}
  else if(selected>=0){a=deploy(key)?'选择我方空格':targetSide(key,0)?'选择敌方一列':'选择我方一列';b=deploy(key)?'部署此牌':'施放此牌'}
  text(a,127,400,15,ink,145);text(b,127,422,15,ink,145);
  text('魔 力',126,493,17,'#f4cd83',123,2);text(game.mana+' / 10',126,532,30,cream,151,2);
  for(let i=0;i<10;i++)img(i<game.mana?'mana1':'mana0',47+i*17.5,574,21,30);
  text('对手手牌',995,60,17,cream,112,1.7);img(sound?'music':'muted',1087,60,48);
  const n=game.enemyCards;
  for(let i=0;i<n;i++){
    const t=(i-(n-1)*.5)/1.5;
    g.save();g.translate(1027+t*48,139+Math.abs(t)*13);g.rotate(.278*t);img('back',0,0,83,111);g.restore();
  }
  const endHot=inBox(1026,342,160,225)&&!modal;
  img('hourglass',1026,316,endHot?172:164);
  plate(game.practice?'再次试放':game.stage==='player'?'结束回合':'正在交锋',1026,430,166,52,game.stage==='player'?'red':'wine',19);
  const bookHot=inBox(1026,550,162,126)&&!modal;
  img('book',1026,518,bookHot?80:74);text('试咒手册',1026,564,18,cream,158,2);
  text(game.practice?game.practice+'  ·  '+cards[game.practice].name:'牌库  ·  '+game.deck.length,1026,592,14,'#e9c789',152,1.6);
}
function castId(){const id=game.hand[selected];return id==='S10'?game.last[0]:id}
function targetHints(){
  const id=castId();if(!id||game.locked[0]||game.stage!=='player')return;
  const side=targetSide(id,0);
  for(let col=0;col<3;col++)for(let row=0;row<2;row++){
    if(!legal(id,0,col,row))continue;
    const x=columns[col].centerX,y=rows[side][row],on=focusCol===col&&(!deploy(id)||focusRow===row);
    box(x-106,y-51,212,102,6,on?'#ffdf8229':'#ffe9b30b',on?'#fff0a1':'#eed2948f',on?2.2:1.15);
    if(on&&!cell(side,col,row)){
      ring(x,y,53,'#fff7c3',1.3,17);ring(x,y,47,'#eacb77',1,13);flashStar(x,y,15,'#ffd573');
    }
  }
}
function drawNotices(){
  if(now-pulse<800){
    const h=game.heroes[curseSide];g.globalAlpha=clamp((800-now+pulse)/160);
    const y=h.center.y-82;box(h.center.x-105,y-12,210,24,7,'#f6e6cc','#6b4285');text('黑魔法反噬：巫师 -1 HP',h.center.x,y,14,'#42155c',197);
    g.globalAlpha=1;
  }
  const lock=now-lockedAt<600;
  if(lock||noticeEnd>now){
    box(469,243,214,34,9,'#321e19f0','#d2a855',1.5);
    text(lock?'本回合不能再出牌':notice,576,260,15,cream,201);
  }
}
function parchment(w,h,title){
  g.fillStyle='#120a11bb';g.fillRect(0,0,W,H);img('paper',576,324,w,h);text(title,576,324-h/2+55,26,'#572d1c');
  img('x',576+w/2-51,324-h/2+50,39);
}
const glossary=Object.keys(defs);
const descriptions=['先抵消伤害，上限 9','每回合单独扣血','下回合不可换列','不能移动或攻击',
  '优先成为攻击目标','受击时解除','受到伤害后解除','角标为增加的攻击力',
  '角标为减少的攻击力','本回合无法攻击','本回合无法移动','守护神保护巫师',
  '敌方咒语无法指定','显示下回合行动','到指定回合生效','持续影响所在列',
  '附着在伙伴身上','在前排保护巫师','可获得动物加成','施法者失去生命',
  '碰撞后无法行动','被迫攻击同列友军','每回合恢复生命'];
function glossaryPage(){
  parchment(834,610,'状 态 图 鉴');
  for(let i=0;i<glossary.length;i++){
    const b=game.heroes[0].slots[glossary[i]],x=286+Math.floor(i/8)*255,y=135+i%8*54;
    icon(b,x-42,y,26,false);text(b.name,x+62,y-9,15,ink,168);
    text(descriptions[i],x+62,y+11,13,'#71482c',181);
  }
  text('金框下方的色条代表剩余回合，数字角标代表当前数值。',576,551,14,ink,668);
  text('点击任意处返回',576,574,13,'#734426');
}
const bookX=i=>280+(i%5)*148,bookY=i=>157+Math.floor(i/5)*112;
function drawModal(){
  if(modal==='glossary')glossaryPage();
  else if(modal==='book'){
    parchment(828,610,'试 咒 手 册');
    for(let i=0;i<spellBook.length;i++){
      const id=spellBook[i],x=bookX(i),y=bookY(i),hot=inBox(x,y,132,105);
      if(hot)box(x-66,y-50,132,101,8,'#9e562621','#b68943');
      const im=art[id];g.drawImage(im,0,0,im.width,im.width, x-33,y-44,66,66);
      if(id==='S15'){dot(x-24.7,y-35.6,5.6,'#f4d18b');text('5',x-24.7,y-35.4,9,ink)}
      text(cards[id].name,x,y+36,15,isDark(id)?'#6e2342':ink,129);
    }
    text('选择卡牌立即试放，可随时返回当前对局',576,574,15,'#69422c');
  }else if(modal==='detail'){
    const d=cards[previewId];parchment(626,474,'卡 牌 详 情');
    cardFace(d.id,445,334,178,false,true);text(d.name,693,234,23,ink,225);
    text(d.cost+' 点魔力',693,271,15,'#83512d');
    for(let i=0;i<d.effect.length;i+=13)text(d.effect.slice(i,i+13),693,310+i/13*25,16,ink,225);
    button('返回',693,452,155);
  }else if(modal==='pause'){
    parchment(610,455,'决 斗 暂 停');
    text('选中手牌，点击亮起的目标列。伙伴会在回合结束时攻击。',576,223,16,ink,504);
    text('蓝字表示护盾，红字表示伤害，绿字表示治疗。',576,256,16,ink,490);
    text('点击左侧卡面查看详情，在试咒手册里练习出牌。',576,289,16,ink,487);
    button('继续决斗',576,353,198);button('试咒手册',476,413,172,'teal');button('状态图鉴',676,413,172,'teal');button('重新开局',576,473,198,'wine');
  }else if(modal==='restart'){
    parchment(540,310,'重新开局');text('当前决斗的进度将清空。',576,314,19,ink);
    button('取消',472,389,160,'teal');button('重新开始',680,389,160);
  }else if(modal==='over'){
    parchment(520,340,game.winner===0?'决斗胜利':'决斗结束');
    text('第 '+game.turn+' 回合',576,291,18,ink);text('我方生命 '+game.heroes[0].hp+'    对方生命 '+game.heroes[1].hp,576,336,17,ink);
    button('再来一局',576,404,184);
  }
}
function paint(){
  g.globalAlpha=1;g.drawImage(art.board,0,0,W,H);paintField();targetHints();
  for(const u of game.units)drawUnit(u);
  paintEffects();drawNumbers();drawTips();drawBuffs();sidebar();drawHand();drawNotices();
  if(modal)drawModal();
}
function locatePointer(e){
  const r=canvas.getBoundingClientRect(),x=(e.clientX-r.left)/r.width,y=(e.clientY-r.top)/r.height;
  pointerX=(rotated?y:x)*W;pointerY=(rotated?1-x:y)*H;
}
function hitHand(){
  if(game.practice||pointerY<459||pointerX<228||pointerX>924)return -1;
  let nearest=-1,dist=1e6;
  for(let i=0;i<game.hand.length;i++){
    const a=handSlots[i],d=Math.abs(pointerX-a.x);
    if(d<dist&&inBox(a.x,a.y,a.w+7,a.w*1.5+7)){nearest=i;dist=d}
  }
  return nearest;
}
function pointAtBoard(){
  focusCol=pointerX>=243&&pointerX<909&&pointerY>=42&&pointerY<=480?Math.floor((pointerX-243)/222):-1;
  focusRow=pointerY<152||pointerY>=372?1:0;
}
function openBook(){
  if(!game.practice&&(game.stage!=='player'||hasPending())){modal='';message('请在我方行动时试咒');return}
  modal='book';hoverCard=-1;
}
function changePractice(step){practiceCard(spellBook[(spellBook.indexOf(game.practice)+step+spellBook.length)%spellBook.length])}
function select(index){
  if(game.stage!=='player'||game.practice)return;
  if(game.locked[0]){message('本回合不能再出牌',600);return}
  const id=game.hand[index];if(!id)return;
  if(cost(id)>game.mana){message('魔力不足，请结束回合');return}
  if(id==='S10'&&!game.last[0]){message('本回合还没施放咒语');return}
  if(id==='M07'&&!game.grave[0].length){message('暂无可复活的伙伴');return}
  selected=selected===index?-1:index;
  if(selected>=0&&castId()==='S09')play(index,1,0);
}
function playPoint(){
  const id=castId();if(!id||focusCol<0)return;
  if((pointerY<262?1:0)!==targetSide(id,0)){message('请选择亮起的目标',650);return}
  play(selected,focusCol,focusRow);
}
function clickModal(){
  if(modal==='glossary'){modal='pause';return}
  if(modal==='over'){if(inBox(576,404,190,54)){savedGame=null;reset()}return}
  if(modal==='restart'){
    if(inBox(680,389,164,55)){savedGame=null;reset()}else modal='pause';return;
  }
  if(modal==='pause'){
    if(inBox(476,413,177,51))openBook();
    else if(inBox(676,413,177,51))modal='glossary';
    else if(inBox(576,473,206,51))modal='restart';
    else modal='';return;
  }
  if(modal==='book'){
    for(let i=0;i<spellBook.length;i++)if(inBox(bookX(i),bookY(i),132,105)){practiceCard(spellBook[i]);return}
    if(inBox(939,69,60,60)||!inBox(576,324,805,595))modal='';return;
  }
  modal='';
}
function click(){
  if(modal){clickModal();return}
  if(inBox(65,61,56,56)){modal='pause';return}
  if(inBox(1087,60,58,56)){sound=!sound;unlock();tone('buff');return}
  if(inBox(1026,550,166,130)){openBook();return}
  if(inBox(1026,342,166,222)){if(game.practice)reset(game.practice);else endTurn();return}
  if(inBox(127,257,143,201)&&displayId()){previewId=displayId();modal='detail';return}
  if(game.practice){
    if(inBox(388,565,128,54))changePractice(-1);
    if(inBox(764,565,128,54))changePractice(1);
    if(inBox(576,565,170,54))returnDuel();return;
  }
  const index=hitHand();
  if(index>=0){select(index);return}
  pointAtBoard();if(focusCol>=0&&selected>=0)playPoint();else selected=-1;
}
canvas.addEventListener('pointerdown',e=>{
  if(!live||!e.isPrimary)return;
  if(e.button===2){selected=-1;dirty=true;return}
  unlock();locatePointer(e);downX=pointerX;downY=pointerY;drag=modal?-1:hitHand();
  canvas.setPointerCapture(e.pointerId);dirty=true;
});
canvas.addEventListener('pointermove',e=>{
  if(!live||!e.isPrimary)return;
  locatePointer(e);dirty=true;
  if(!modal){
    pointAtBoard();hoverCard=hitHand();
    if(drag>=0&&Math.hypot(pointerX-downX,pointerY-downY)>12&&selected!==drag&&game.hand[drag]!=='S09')select(drag);
  }
  canvas.style.cursor=modal||hoverCard>=0||pointerX>935||pointerX<211?'pointer':selected>=0?'crosshair':'default';
});
canvas.addEventListener('pointerup',e=>{
  if(!live||!e.isPrimary||e.button===2)return;
  locatePointer(e);dirty=true;
  if(drag>=0&&Math.hypot(pointerX-downX,pointerY-downY)>12){
    if(selected!==drag)select(drag);pointAtBoard();if(selected===drag)playPoint();
  }else click();
  drag=-1;hoverCard=-1;
});
canvas.addEventListener('pointercancel',()=>{drag=hoverCard=-1;dirty=true});
canvas.addEventListener('pointerleave',()=>{if(drag<0){hoverCard=focusCol=-1;pointerX=pointerY=-1;dirty=true}});
canvas.addEventListener('contextmenu',e=>e.preventDefault());
window.addEventListener('keydown',e=>{
  if(!live||e.repeat||e.ctrlKey||e.metaKey||e.altKey)return;
  const key=e.key;dirty=true;unlock();
  if(key==='Escape'){
    if(modal==='over')return;
    if(modal==='glossary'){modal='pause';return}
    if(modal)modal='';else if(game.practice)returnDuel();else if(selected>=0)selected=-1;else modal='pause';return;
  }
  if(modal)return;
  if(key.toLowerCase()==='b')openBook();
  else if(key===' '){e.preventDefault();if(game.practice)reset(game.practice);else endTurn()}
  else if(game.practice){if(key==='ArrowLeft')changePractice(-1);if(key==='ArrowRight')changePractice(1)}
  else if(/^[1-9]$/.test(key)){
    select(+key-1);if(selected>=0){focusCol=0;focusRow=0}
  }else if(selected>=0){
    if(key==='ArrowLeft'||key==='ArrowRight')focusCol=(focusCol+(key==='ArrowRight'?1:2))%3;
    if(key==='ArrowUp'||key==='ArrowDown')focusRow=1-focusRow;
    if(key==='Enter')play(selected,Math.max(focusCol,0),focusRow);
  }
});
function resize(){
  const css=getComputedStyle(document.getElementById('safe'));
  const l=hostInset?.left??parseFloat(css.paddingLeft),r=hostInset?.right??parseFloat(css.paddingRight);
  const t=hostInset?.top??parseFloat(css.paddingTop),b=hostInset?.bottom??parseFloat(css.paddingBottom);
  const w=Math.max(1,innerWidth-l-r),h=Math.max(1,innerHeight-t-b);
  rotated=w<h;
  const scale=rotated?Math.min(h/W,w/H):Math.min(w/W,h/H);
  const dpr=Math.min(weakDevice?1.5:2.25,Math.max(1,scale*devicePixelRatio));
  canvas.style.width=W*scale+'px';canvas.style.height=H*scale+'px';
  canvas.style.left=l+w/2+'px';canvas.style.top=t+h/2+'px';
  canvas.style.transform='translate(-50%,-50%)'+(rotated?' rotate(90deg)':'');
  canvas.width=Math.round(W*dpr);canvas.height=Math.round(H*dpr);
  g.setTransform(canvas.width/W,0,0,canvas.height/H,0,0);g.lineCap='round';g.lineJoin='round';g.imageSmoothingQuality='high';
  setupGradients();dirty=true;
  if(live)paint();
}
async function host(){
  if(hostBound||!window.toy)return;hostBound=true;
  function apply(s){if(s?.safeArea){hostInset=s.safeArea;resize()}}
  try{
    const bridge=window.toy;
    if(bridge.onContainerChange)bridge.onContainerChange(apply);
    if(bridge.getContainerState)apply(await bridge.getContainerState());
    if(bridge.setContainerMode&&innerWidth<innerHeight)await bridge.setContainerMode({orientation:'landscape',immersive:true});
  }catch{ /* CSS rotation and safe-area insets also work offline. */ }
}
window.addEventListener('resize',resize);window.addEventListener('pageshow',host);
document.addEventListener('visibilitychange',()=>{prevFrame=-1;dirty=true});
function animated(){
  if(modal)return false;
  if(game.stage!=='player'||noticeEnd>now||now-pulse<810||now-handGlow<360)return true;
  for(const f of jobs)if(f.live)return true;
  for(const p of particles)if(p.end>now)return true;
  for(const f of numbers)if(f.end>now)return true;
  for(const t of tips)if(t.end>now)return true;
  for(const u of game.units)if(now-u.death<240||now-u.arrive<200||now-u.flash<200||now-u.wand<200)return true;
  return false;
}
let until=0,wasAnimated=false;
function frame(stamp){
  const dt=prevFrame<0?0:Math.max(0,stamp-prevFrame);prevFrame=stamp;
  if(!modal){
    const stage=game.stage;tickFeedback(dt);tickBattle();
    if(game.winner>=0&&now>=game.resultAt)modal='over';
    if(stage!==game.stage)until=now+250;
    const running=animated();
    if(running||wasAnimated)dirty=true;
    wasAnimated=running;
    if(until>=now||modal)dirty=true;
  }
  if(dirty){paint();dirty=false}
  requestAnimationFrame(frame);
}
async function start(){
  const loads=[];
  for(const id in art){let im=new Image();im.src=art[id];art[id]=im;loads.push(im.decode())}
  loads.push(document.fonts.load('700 16px Folio'));await Promise.all(loads);
  document.getElementById('loading').hidden=true;resize();reset();host();live=true;
  paint();requestAnimationFrame(frame);
}
start().catch(err=>{document.getElementById('loading').hidden=false;document.getElementById('loading').textContent='载入失败，请重新打开页面';console.error(err)});
