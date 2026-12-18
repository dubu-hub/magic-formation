// Simulation clock, in logical milliseconds. The renderer never decides whether a hit lands.
const W=1152, H=648, TAU=2*Math.PI, ink='#3B2A1A', gold='#C9A227', cream='#ffedbc';
const columns=[{centerX:354},{centerX:576},{centerX:798}], rows=[[316,426],[207,97]];
const clamp=(n,lo=0,hi=1)=>Math.max(lo,Math.min(n,hi));
const ease=t=>1-(1-clamp(t))**3;
const pool=(n,create)=>Array.from({length:n},(_,i)=>create(i));
const budget={effects:3,perSpell:36,particles:120,births:8,numbers:24,icons:40};
let now=0, lowFPS=false, meanDelta=16.7, births=0, sequence=0, resolving=null;
const weakDevice=(navigator.hardwareConcurrency||8)<=4 || (navigator.deviceMemory||8)<=2;
const spells={
  S01:['#D7263D','beam',320,20], S02:['#6EC6FF','wave',380,24],
  S03:['#FF6B2C','fire',600,36], S04:['#9BE7FF','ice',420,24],
  S05:['#C9A227','rope',360,18], S06:['#8FD3FF','dome',400,16],
  S07:['#E8F4FF','cut',300,12], S08:['#FFD166','orb',350,18],
  S09:['#C9A227','speed',300,10], S10:['#9AA7B8','echo',420,16],
  S11:['#FFB703','blast',450,32], S12:['#DCEBFF','stag',600,28],
  S13:['#7B2CBF','strings',450,20], S14:['#8B0000','bolt',400,24],
  S15:['#39FF14','curse',500,30], I08:['#D7263D','voice',350,16],
  attack:['#ffcf8a','strike',330,12], ally:['#7ad69d','heal',410,16],
  summon:['#efd184','summon',400,12], tick:['#FF6B2C','tick',300,8]
};
// Preserve exact card lengths. The shortest cards overlap their impact and afterglow.
for (const key in spells) {
  const [color,shape,ms,n]=spells[key], wind=clamp(ms*.2,80,120), flight=clamp(ms*.32,120,260);
  const hit=wind+flight, spread=Math.min(ms-hit,clamp(ms*.44,180,260));
  spells[key]={color,shape,ms,n,wind,hit,spread,dust:Math.max(hit,ms-clamp(ms*.38,200,400))};
}
const defs={
  shield:['护盾','buff','#7FD4FF'], burn:['灼烧','debuff','#FF6B2C'], slow:['减速','debuff','#9BE7FF'],
  bind:['束缚','debuff','#C9A227'], taunt:['嘲讽','neutral','#B07A3A'], disguise:['伪装','buff','#9A7BB8'],
  sleep:['沉睡','debuff','#8FA3B8'], atk_up:['攻击提升','buff','#E63946'], atk_down:['攻击降低','debuff','#8A8A8A'],
  no_attack:['不能攻击','debuff','#8A8A8A'], no_move:['不能移动','debuff','#8A8A8A'],
  immune_direct:['免疫直接攻击','buff','#DCEBFF'], untargetable_spell:['不能被咒语选中','buff','#B8C4CC'],
  intent_visible:['意图可见','neutral','#E8D5B0'], delayed:['延迟触发','neutral','#C9A227'], field:['场地效果','neutral','#8B6F47'],
  equipment:['装备','neutral','#B08D57'], patronus:['守护神','buff','#DCEBFF'], magical_creature:['神奇动物','neutral','#B07A3A'],
  dark_curse:['黑魔法反噬','debuff','#7B2CBF'], stun:['眩晕','debuff','#ffd166'], puppet:['傀儡','debuff','#c78cff'], regen:['持续治疗','buff','#63d99b']
};
const types={debuff:0,buff:1,neutral:2};
function makeBuffs(){
  const slots=Object.create(null);
  for (const id in defs) {
    const [name,type,color]=defs[id];
    slots[id]={id,name,type,color,icon:id,value:0,duration:0,maxDuration:0,stacks:1,source:'',hint:'',show:0,flash:0,fade:0};
  }
  return slots;
}
function byDuration(a,b){return types[a.type]-types[b.type] || (a.duration||99)-(b.duration||99)}
const tips=pool(42,()=>({u:null,end:0}));
const floatColors={damage:'#E63946',heal:'#2E9E5B',shield:'#7FD4FF',loss:'#5FB7E8',curse:'#7B2CBF',immune:gold,burn:'#FF6B2C',revive:'#2E9E5B'};
const kinds=Object.keys(floatColors), numbers=pool(budget.numbers,()=>({u:null,end:0,sums:new Int16Array(kinds.length)}));
function tip(u,b){
  let free=null, top=null, count=0,occupied=0;
  for(const t of tips){
    if(t.end<=now){if(!free)free=t;continue}
    if(t.u===u){occupied|=1<<t.line;count++;if(!top||t.line>top.line)top=t}
  }
  if(count>=3){top.extra=(top.extra||1)+1;top.end=now+800;top.start=now;return}
  if(!free)return;
  free.u=u;free.b=b;free.start=now;free.end=now+800;free.line=!(occupied&1)?0:!(occupied&2)?1:2;free.extra=0;
  tone('buff');
}
function grant(u,id,value=1,duration=1,source='',quiet=false){
  if(!u||!u.alive)return;
  const b=u.slots[id],refresh=u.buffs.includes(b), old=refresh?b.value:0;
  if(id==='shield') value=clamp(old+value,0,9);
  else if(id==='atk_up'||id==='atk_down')value=old+Math.abs(value);
  b.value=value;b.duration=duration;b.maxDuration=duration;b.fade=0;b.source=source||resolving?.id||'';
  b.hint=((b.type==='debuff'?'受到':'获得')+(id==='shield'?value+'点':'')+b.name).slice(0,8);
  if(!refresh){u.buffs.push(b);b.show=quiet?now:now+600;b.flash=0}
  else {b.show=now;b.flash=now+120}
  u.buffs.sort(byDuration);
  if(!quiet){
    tip(u,b);
    if(id==='shield'&&value>old){float(u,'shield',value-old);tone('shield')}
  }
  return b;
}
function removeBuff(u,id){
  const b=u.slots[id],i=u.buffs.indexOf(b);
  if(i<0)return;
  u.buffs.splice(i,1);b.fade=now+200;b.show=now;
}
function has(u,id){return !!u&&u.buffs.includes(u.slots[id])}
function value(u,id){return has(u,id)?u.slots[id].value:0}
function float(u,type,amount=1){
  const k=kinds.indexOf(type);let count=0, occupied=0, top=null, free=null, oldest=numbers[0];
  for(const f of numbers){
    if(f.end<=now){if(!free)free=f;continue}
    if(f.end<oldest.end)oldest=f;
    if(f.u!==u)continue;
    occupied|=1<<f.line;
    if(type!=='burn'&&f.sums[k]&&now-f.last<=120){
      f.sums[k]+=amount;f.last=now;f.end=now+650;f.start=now;return;
    }
    if(!top||top.line<f.line)top=f;
    count++;
  }
  const f=count>=3?top:(free||oldest);
  if(count<3){f.sums.fill(0);f.line=!(occupied&1)?0:!(occupied&2)?1:2;f.u=u;f.dx=type==='curse'?0:Math.random()*12-6;f.serial=++sequence}
  f.sums[k]+=amount;f.start=now;f.last=now;f.end=now+650;
}
// Jobs own the hit, never the visual slot. Eviction and slow frames cannot cancel damage.
const jobs=pool(32,()=>({live:false,visual:false})), lanes=new Float64Array(3);
const particles=pool(budget.particles,()=>({end:0}));
// A column can hit two units in one frame. Defer excess fragments, never the hit itself.
const bursts=pool(12,()=>({count:0}));
let pulse=-1e6,handGlow=-1e6,curseSide=0,lockedAt=-1e6,landed=0;
function clearFeedback(){
  for(const f of jobs)f.live=f.visual=false;
  for(const p of particles)p.end=0;
  for(const b of bursts)b.count=0;
  for(const f of numbers)f.end=0;
  for(const t of tips)t.end=0;
  lanes.fill(-1000);pulse=handGlow=lockedAt=-1e6;resolving=null;
}
function isDark(id){return id==='S13'||id==='S14'||id==='S15'}
function schedule(id,side,col,row,actor,target,copy=''){
  const f=jobs.find(unusedJob);if(!f)return null;
  const spec=spells[id]||(id[0]==='P'?spells.summon:spells.ally);
  f.id=id;f.key=copy||id;f.spec=spec;f.side=side;f.col=col;f.row=row;f.actor=actor;f.target=target;
  f.serial=++sequence;f.live=true;f.visual=false;f.started=false;f.hit=false;
  f.start=Math.max(now,lanes[col]+80);lanes[col]=f.start;
  f.at=f.start+spec.hit;f.end=f.start+spec.ms;f.used=0;f.aimX=target?target.center.x:columns[col].centerX;
  f.aimY=target?target.center.y:rows[targetSide(f.key,side)][row];
  f.x=actor.center.x+(f.aimX<actor.center.x?-18:18);f.y=actor.center.y+(side?18:-18);
  if(isDark(f.key)){
    pulse=now;curseSide=side;f.dark=10;
    if(f.key==='S15'){game.locked[side]=true;lockedAt=now}
  }else f.dark=0;
  if(f.start<=now)begin(f);
  return f;
}
function unusedJob(j){return !j.live}
function begin(f){
  let oldest=null,n=0;
  for(const j of jobs)if(j.live&&j.visual){n++;if(!oldest||j.start<oldest.start)oldest=j}
  if(n>=budget.effects){
    oldest.visual=false;
    for(const p of particles)if(p.owner===oldest.serial)p.end=0;
  }
  f.visual=f.started=true;
  f.limit=Math.min(budget.perSpell,Math.ceil(f.spec.n/((weakDevice||lowFPS||n>=budget.effects)?2:1)));
  if(f.dark)f.dark=Math.min(f.dark,Math.ceil(f.limit*.5));
  f.baseLimit=f.limit;
  if(f.id!=='tick')tone('cast');
}
function emit(f,x,y,color,n,style,ms,spread){
  if(f&&!f.visual)return 0;
  const max=Math.min(n,budget.births-births,f?f.limit-f.used:8);
  if(max<=0)return 0;
  let count=0;
  for(let i=0;i<particles.length&&count<max;i++){
    const p=particles[i];if(p.end>now)continue;
    const a=TAU*Math.random(),r=spread*(.4+Math.random()*.6);
    p.owner=f?f.serial:0;p.x=x;p.y=y;p.dx=Math.cos(a)*r;p.dy=Math.sin(a)*r-(style==='dust'?17:4);
    p.start=now;p.end=now+ms;p.color=color;p.style=style;p.size=1+Math.random()*2.4;p.angle=a;
    if(f)f.used++;count++;births++;
  }
  return count;
}
function impactParticles(f,u,shield){
  for(const b of bursts)if(!b.count){
    b.fx=f;b.owner=f?.serial;b.x=u.center.x;b.y=u.center.y;b.until=now+200;
    b.color=shield?'#7FD4FF':'#E63946';b.count=shield?7:5;b.style=shield?'hex':'spark';
    pump(b);return;
  }
}
function pump(b){
  const f=b.fx;
  if(now>=b.until||(f&&(!f.visual||f.serial!==b.owner||f.used>=f.limit))){b.count=0;return}
  b.count-=emit(f,b.x,b.y,b.color,b.count,b.style,b.until-now,36);
}
function hasPending(){for(const f of jobs)if(f.live&&!f.hit)return true;return false}
function tickFeedback(delta){
  now+=delta;births=0;
  for(const b of bursts)if(b.count)pump(b);
  meanDelta+=(clamp(delta,1,150)-meanDelta)*.14;lowFPS=meanDelta>25;
  // Resolve crossed boundaries in chronological order, even if one frame covers a whole cast.
  for(;;){
    let next=null;
    for(const f of jobs)if(f.live&&!f.hit){
      if(!f.started&&f.start<=now)begin(f);
      if(f.started&&lowFPS)f.limit=Math.min(f.baseLimit,Math.ceil(f.spec.n/2));
      if(now>=f.at&&(!next||f.at<next.at||(f.at===next.at&&f.serial<next.serial)))next=f;
    }
    if(!next)break;
    next.hit=true;landed++;resolving=next;
    settle(next);resolving=null;
    if(next.visual){
      tone('hit');
      if(next.id!=='attack')emit(next,next.aimX,next.aimY,next.spec.color,6,'spark',180,34);
    }
  }
  for(const f of jobs){
    if(!f.live)continue;
    if(now>=f.end&&f.hit){f.live=f.visual=false;continue}
    if(!f.visual)continue;
    if(lowFPS)f.limit=Math.min(f.baseLimit,Math.ceil(f.spec.n/2));
    const age=now-f.start;
    if(f.dark>0){const h=game.heroes[f.side];f.dark-=emit(f,h.center.x,h.center.y,'#562075',f.dark,'dark',300,47)}
    if(!f.hit&&age>=f.spec.wind){
      const q=clamp((age-f.spec.wind)/(f.spec.hit-f.spec.wind));
      if(f.used<f.limit-(f.key==='S15'||f.key==='S11'?15:f.key==='S03'||f.key==='S04'?12:8))emit(f,f.x+(f.aimX-f.x)*q,f.y+(f.aimY-f.y)*q,f.spec.color,1,'trail',110,10);
    }else if(f.hit&&!lowFPS&&age>=f.spec.dust&&f.used<f.limit){
      emit(f,f.aimX,f.aimY,f.key==='S15'?'#39FF14':f.spec.color,3,'dust',Math.min(250,f.end-now),44);
    }
  }
}
