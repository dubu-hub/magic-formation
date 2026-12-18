const canvas=document.getElementById('game'),g=canvas.getContext('2d',{alpha:false});
const serif='Folio,"Songti SC",SimSun,"Microsoft YaHei",serif',sans='"Microsoft YaHei","PingFang SC",sans-serif';
const numberFont='bold 18px Georgia,"Times New Roman",serif';
const fontTable=pool(48,i=>'700 '+i+'px '+serif);
function text(s,x,y,size=14,color=cream,width=1000,outline=0){
  g.font=fontTable[size];g.textAlign='center';g.textBaseline='middle';
  if(outline){g.lineWidth=outline;g.strokeStyle=ink;g.strokeText(s,x,y,width)}
  g.fillStyle=color;g.fillText(s,x,y,width);
}
function img(id,x,y,w,h){const im=art[id];h=h||w*im.height/im.width;g.drawImage(im,x-w/2,y-h/2,w,h)}
function box(x,y,w,h,r,fill,border='',lw=1){
  g.beginPath();g.roundRect(x,y,w,h,r);
  if(fill){g.fillStyle=fill;g.fill()}
  if(border){g.lineWidth=lw;g.strokeStyle=border;g.stroke()}
}
function line(x,y,x2,y2,c,w=1){g.beginPath();g.moveTo(x,y);g.lineTo(x2,y2);g.lineWidth=w;g.strokeStyle=c;g.stroke()}
function ring(x,y,r,c,lw=1,h=r){g.beginPath();g.ellipse(x,y,Math.max(.1,r),Math.max(.1,h),0,0,TAU);g.lineWidth=lw;g.strokeStyle=c;g.stroke()}
function dot(x,y,r,c){g.fillStyle=c;g.beginPath();g.arc(x,y,r,0,TAU);g.fill()}
function aura(x,y,r,c,alpha=1){
  // Cache the soft brush, including alpha falloff. No sprite animation or per-frame gradients.
  const stamp=brushes[c];if(!stamp)return;
  const a=g.globalAlpha;g.globalAlpha*=alpha;g.drawImage(stamp,x-r,y-r,r*2,r*2);g.globalAlpha=a;
}
const brushes={};
function brush(color){
  if(brushes[color])return;
  const el=document.createElement('canvas');el.width=el.height=96;
  const c=el.getContext('2d'),grad=c.createRadialGradient(48,48,0,48,48,48);
  grad.addColorStop(0,'#fffef4');grad.addColorStop(.18,color+'e9');grad.addColorStop(.52,color+'55');grad.addColorStop(1,color+'00');
  c.fillStyle=grad;c.fillRect(0,0,96,96);brushes[color]=el;
}
for(const k in spells)brush(spells[k].color);
brush('#ffd573');brush('#ffffff');
const icons={
  shield:'M0 -6 Q3 -4 5 -5 L4 1 Q4 4 0 6 Q-4 4 -4 1 L-5 -5 Q-3 -4 0 -6 Z M0 -4V4',
  burn:'M-4 0 Q-2 1 -3 -4 L-1 -2 Q2 -5 0 -7 Q6 -3 5 2 A5 5 0 0 1 -5 1 L-4 0Z M0 5 Q-2 3 1 0 Q3 3 0 5',
  slow:'M0 -6V6 M-5 -3L5 3 M-5 3L5 -3 M-2 -5L0 -3L2 -5 M-2 5L0 3L2 5 M-5 -1L-3 -2L-3 -4 M5 1L3 2L3 4 M-5 1L-3 2L-3 4 M5 -1L3 -2L3 -4',
  bind:'M-5 5L3 -3C6 -6 7 2 1 1L-2 -4C-5 -8 -7 0 -2 1L5 5 M-4 3L3 -4',
  taunt:'M0 -6A6 6 0 1 0 .1 -6 M0 -3V1 M0 3V3.3',
  disguise:'M-6 -3Q0 -1 6 -3L5 2Q3 5 0 2 Q-3 5 -5 2Z M-4 0L-2 1 M4 0L2 1',
  sleep:'M-5 -2H1L-5 5H1 M1 -6H5L1 -2H5',
  atk_up:'M-5 5L1 -1L1 -4L-2 -3L-5 2 M-5 0L-2 3 M4 4V-4 M2 -2L4 -5L6 -2',
  atk_down:'M-5 5L1 -1L1 -4L-2 -3L-5 2 M-5 0L-2 3 M4 -4V4 M2 2L4 5L6 2',
  no_attack:'M-5 5L4 -4L5 -6L2 -5L-4 1 M-5 0L0 5 M-5 -5L5 5',
  no_move:'M-4 -5H0L1 0Q6 2 4 4H-4Z M-5 -6L5 6',
  immune_direct:'M-6 -4L-5 2L0 6L5 2L6 -4 M-3 -5L-2 -1L2 -1L3 -5 M0 -1V3',
  untargetable_spell:'M-5 5Q-4 -5 0 -6Q4 -5 5 5 L0 3Z M-2 -2Q0 1 2 -2 M0 0V3',
  intent_visible:'M-6 0Q0 -7 6 0Q0 7 -6 0Z M0 -2A2 2 0 1 1 -.1 -2',
  delayed:'M-4 -5H4L-3 4H3L-4 -5 M-5 -6H5 M-5 5H5',field:'M-5 -5H5V5H-5Z M-2 -5V5 M2 -5V5 M-5 0H5',
  equipment:'M0 -5L4 -3L4 1L0 3L-4 1L-4 -3Z M-1 3V5H1V3 M-2 -2L2 0',
  patronus:'M0 5L-2 1L-1 -2L1 -2L2 1Z M-1 -2L-5 -3L-6 -5 M-3 -2V-6 M1 -2L5 -3L6 -5 M3 -2V-6 M-1 0L-5 -1 M1 0L5 -1',
  magical_creature:'M-4 3Q0 -4 4 3Q3 5 0 4Q-3 5 -4 3 M-5 -1V-2 M-2 -3V-5 M2 -3V-5 M5 -1V-2',
  dark_curse:'M1 -6L-2 -2L1 0L-2 5L4 0L1 -2L4 -4 M-1 -1L-5 0 M2 2L5 4',
  stun:'M0 -6L2 -2L6 -1L3 1L4 5L0 3L-4 5L-3 1L-6 -1L-2 -2Z',
  puppet:'M-5 -5L5 -3 M-5 -3L5 -5 M-4 -3V1 M4 -3V1 M0 -3V0 M-4 1L0 2L4 1 M0 2V5',regen:'M-2 -5H2V-2H5V2H2V5H-2V2H-5V-2H-2Z'
};
for(const k in icons)icons[k]=new Path2D(icons[k]);
const stag=new Path2D('M-32 4Q-27 -5 -19 -3L1 -5Q8 -5 9 -15L12 -23L19 -21L22 -17L32 -14L30 -10L20 -10L15 5L25 8L29 21L25 21L21 12L10 11L7 15L12 30L8 30L1 17L1 8L-13 10L-21 21L-32 26L-34 24L-25 17L-24 9L-31 14L-40 16L-41 13L-34 9L-32 4L-38 -5L-30 0 M15 -22Q-1 -29 -1 -42 M9 -26L7 -40 M4 -31L-7 -35 M17 -20Q29 -33 22 -41 M24 -32L33 -39 M21 -25L30 -27 M14 -21L8 -24L11 -18');
const hex=new Path2D('M-1 0L-.5 -.87H.5L1 0L.5 .87H-.5Z');
const edgeShade=pool(4,()=>null);
function setupGradients(){
  for(let i=0;i<4;i++){
    const x=i===1?W:0,y=i===3?H:0;
    const q=g.createLinearGradient(x,y,x+(i===0?85:i===1?-85:0),y+(i===2?75:i===3?-75:0));
    q.addColorStop(0,'#7B2CBF');q.addColorStop(1,'#7B2CBF00');edgeShade[i]=q;
  }
}
function icon(b,x,y,size,permanent){
  g.save();g.translate(x,y);g.scale(size/16,size/16);
  box(-7.5,-7.5,15,15,5,ink,gold,1);
  g.strokeStyle=b.color;g.lineWidth=1.5;g.stroke(icons[b.icon]);
  if(permanent){
    if(b.maxDuration){g.fillStyle='#21170e';g.fillRect(-6,5,12,2);g.fillStyle=b.color;g.fillRect(-6,5,12*b.duration/b.maxDuration,2)}
    if(b.flash>now){g.globalAlpha*=clamp((b.flash-now)/120);box(-7,-7,14,14,4,'white')}
    if(b.value&&(b.id==='shield'||b.id==='atk_up'||b.id==='atk_down')){
      const sign=b.id==='shield'?'':b.id==='atk_up'?'+':'-';
      text(sign+b.value,5,-5,10,'white',13,2.5);
    }
  }
  g.restore();
}
let iconsDrawn=0;
function drawBuffs(){
  iconsDrawn=0;
  for(const u of game.units){
    if(!u.alive&&now-u.death>200)continue;
    let n=0,fade=0;
    for(const b of u.buffs)if(b.show<=now)n++;
    for(const k in u.slots)if(u.slots[k].fade>now)fade++;
    if(n+fade===0)continue;
    const width=Math.min(4,n+fade)+(n>4?1:0);
    const y=u.bottom+15, left=u.center.x-(width-1)*9;
    let i=0;
    for(const b of u.buffs){
      if(i>=4||iconsDrawn>=budget.icons)break;
      if(b.show>now)continue;
      icon(b,left+i++*18,y,16,true);iconsDrawn++;
    }
    if(n>4&&iconsDrawn<budget.icons){
      dot(left+72,y,8,ink);ring(left+72,y,8,gold);text('+'+(n-4),left+72,y,10,cream,14);iconsDrawn++;
    }
    if(fade)for(const k in u.slots){
      if(i>=4||iconsDrawn>=budget.icons)break;
      const b=u.slots[k];if(b.fade<=now)continue;
      g.globalAlpha=(b.fade-now)/200;icon(b,left+i++*18,y-6*(1-g.globalAlpha),16,true);g.globalAlpha=1;iconsDrawn++;
    }
  }
}
function tipCount(u){let n=0;for(const t of tips)if(t.u===u&&t.end>now)n++;return n}
function drawTips(){
  for(const t of tips){
    if(t.end<=now)continue;
    const elapsed=now-t.start, u=t.u, q=ease(elapsed/250), scale=1+.3*(1-ease(elapsed/150));
    const name=t.extra?'+'+t.extra+' 效果':t.b.name;
    const y=Math.max(15+(tipCount(u)-1-t.line)*18,u.top-12-24*q-t.line*18);
    g.save();g.translate(u.center.x-14,y);g.scale(scale,scale);g.globalAlpha=clamp((t.end-now)/200);
    const w=27+name.length*12;box(-w/2,-8,w,16,6,'#fbebc7','#ae7a40');
    icon(t.b,10-w/2,0,20,false);text(name,10,.6,12,ink,w-21);g.restore();
  }
}
function drawNumbers(){
  for(const f of numbers){
    if(f.end<=now)continue;
    const u=f.u,elapsed=now-f.start,p=clamp(elapsed/650),s=p<.25?1.2-.8*p:1-.1*(p-.25)/.75;
    let y=u.center.y-20-28*ease(p)-f.line*14;
    const tipN=tipCount(u);
    let x=u.center.x+f.dx+(tipN?18:0);
    for(const a of numbers)if(a.end>now&&a.u!==u&&a.u.col===u.col&&a.u.center.y>u.center.y){y-=14;break}
    if(tipN&&y<u.top-12-24*ease(elapsed/250)+18)x+=30;
    if(f.sums[4])x=u.center.x;
    let entries=0;for(let i=0;i<kinds.length;i++)if(f.sums[i])entries++;
    g.save();g.translate(x,clamp(y,14,475));g.scale(s,s);g.globalAlpha=clamp((f.end-now)/150);
    g.lineWidth=3;g.strokeStyle=ink;g.textBaseline='middle';g.textAlign='center';
    let left=-(entries-1)*18;
    for(let i=0;i<kinds.length;i++){
      const n=f.sums[i];if(!n)continue;
      const type=kinds[i],positive=i===1||i===2||i===7,tag=i===2||i===3?'盾':i===4?'反噬':'';
      const str=type==='immune'?'免疫':(positive?'+':'-')+n;
      g.font=numberFont;g.fillStyle=floatColors[type];
      g.strokeText(str,left,0,37);g.fillText(str,left,0,37);
      if(tag){g.font=fontTable[11];const tx=left+12+tag.length*5;g.strokeText(tag,tx,2);g.fillText(tag,tx,2)}
      left+=36;
    }
    g.restore();
  }
}
function drawUnit(u){
  if(!u.alive&&now-u.death>=240)return;
  const enemy=u.side, side=enemy?'enemy':'player', x=u.center.x, kick=clamp((now-u.recoil)/120);
  let y=u.center.y+(enemy?-4:4)*Math.sin(kick*Math.PI);
  const step=clamp((now-u.step)/175),shaking=now-u.shake<210;
  if(step<1){
    y=u.prevY+(u.center.y-u.prevY)*ease(step);
    g.globalAlpha=.34*(1-step);img('unit_'+side,x,u.prevY,119);img('face_'+u.id,x,u.prevY,51);g.globalAlpha=1;
  }
  const ratio=u.hero?149:123;
  g.save();g.translate(x+(shaking?Math.sin((now-u.shake)/10)*3:0),y);
  if(!u.alive)g.globalAlpha=clamp(1-(now-u.death)/240);
  if(shaking)g.scale(1,.86);
  if(now-u.arrive<160){const s=.75+.25*ease((now-u.arrive)/160);g.scale(s,s)}
  img((u.hero?'hero_':'unit_')+side,0,0,ratio);
  if(!u.hero)img('face_'+u.id,0,0,51.5);
  if(has(u,'puppet')){aura(-5,-3,8,'#7B2CBF');aura(5,-3,8,'#7B2CBF')}
  if(now-u.flash<80)dot(0,0,u.hero?34:28,'#ffffffbd');
  if(u.hero){
    img(enemy?'plate_teal':'plate_red',-74,0,57,26);text(u.name,-74,0,13,cream,42,1.5);
  }else{
    img(enemy?'plate_teal':'plate_wine',0,28,68,26);text('攻击 '+u.attack,0,28,12,cream,52,1.5);
  }
  const hpX=u.hero?40:35;
  img('hp_'+side,hpX,15,u.hero?43:35);text(u.hp,hpX,16,u.hero?19:16,'#fff1cc',29,1.8);
  if(u.shield){
    box(-47,5,25,18,8,'#152f40','#9be7ff',1.4);g.save();g.translate(-40,14);g.scale(.73,.73);g.strokeStyle='#a8e5ff';g.lineWidth=1.8;g.stroke(icons.shield);g.restore();
    text(u.shield,-30,14,12,'#c8efff');
  }
  g.restore();
}
function beam(x,y,ex,ey,c,w=6){
  line(x,y,ex,ey,ink,w+2);line(x,y,ex,ey,c,w);line(x,y,ex,ey,'#fff8e6',w*.28);
}
function flashStar(x,y,r,c){
  aura(x,y,r*1.7,c,.84);line(x-r,y,x+r,y,'#fffbee',1);line(x,y-r,x,y+r,'white',1);
  dot(x,y,Math.max(1,r*.17),'white');
}
function paintField(){
  for(const f of jobs){
    if(!f.visual)continue;
    const a=now-f.start, t=a-f.spec.hit, x=columns[f.col].centerX;
    if(f.key==='S15'&&t>=0&&t<120){g.globalAlpha=.16*(1-t/120);g.fillStyle='#39FF14';g.fillRect(x-109,43,218,438)}
    if(f.key==='S03'){
      g.globalAlpha=.33*clamp(a/f.spec.hit)*clamp((f.end-now)/210);g.fillStyle='#ff7330';g.fillRect(x-108,f.side?263:43,216,217);
    }
    g.globalAlpha=1;
  }
}
function drawShape(f,s,q,t){
  const c=s.color,x=f.aimX,y=f.aimY, startX=f.x,startY=f.y,px=startX+(x-startX)*q,py=startY+(y-startY)*q;
  const impact=t>=0,k=clamp(t/f.spec.spread),expand=ease(k),sign=f.side?-1:1;
  const alpha=g.globalAlpha;
  switch(s.shape){
    case 'beam':case 'curse':case 'strike':{
      const tail=s.shape==='strike'?Math.max(0,q-.4):impact?expand*.9:0;
      beam(startX+(x-startX)*tail,startY+(y-startY)*tail,px,py,c,s.shape==='strike'?3:6);
      if(s.shape==='curse'){
        line(startX+6,startY,px+4,py,c,1);line(startX-3,startY,px-6,py,c,1);
      }
      flashStar(px,py,12,c);break;
    }
    case 'wave':
      for(let i=0;i<3;i++){
        const r=16+q*24+i*13+expand*29;
        g.beginPath();g.arc(px,py+16*sign,r,(sign===1?-2.55:.59),(sign===1?-.59:2.55));
        g.lineWidth=5-i;g.strokeStyle=i===1?'white':c;g.stroke();
      }break;
    case 'fire':{
      const floor=f.side?264:260;
      for(let i=-4;i<=4;i++){
        const h=(141+Math.cos(i*1.4+now/93)*33+19*(i%2))*q*(1-k*.32),w=15+Math.sin(i+now/135)*4;
        g.save();g.translate(x+i*21,floor);g.scale(1,sign);
        g.beginPath();g.moveTo(-w,0);g.bezierCurveTo(-w*1.7,-h*.45,7,-h*.43,-w*.4,-h);
        g.bezierCurveTo(w,-h*.76,w*1.5,-h*.28,w,0);g.closePath();
        g.globalAlpha=alpha*.61;g.fillStyle=c;g.fill();g.strokeStyle='#ffbd68';g.lineWidth=1.3;g.stroke();
        g.beginPath();g.moveTo(-w*.7,-1);g.quadraticCurveTo(3,-h*.22,3,-h*.58);g.lineTo(w*.6,-1);g.fillStyle='#ffdf8b';g.fill();g.restore();
      }
      break;
    }
    case 'ice':
      g.save();g.translate(x,y+41*sign);g.scale(q*sign,q*sign);
      for(let i=-4;i<=4;i++){
        g.save();g.rotate(i*.24);const h=85+28*Math.cos(i*2.5)+expand*24;
        g.beginPath();g.moveTo(0,0);g.lineTo(-10,-h*.6);g.lineTo(0,-h);g.lineTo(9,-h*.58);g.closePath();
        g.globalAlpha=alpha*.68;g.fillStyle=c;g.fill();g.strokeStyle='#ffffff';g.lineWidth=1.5;g.stroke();line(0,-h,0,-10,'white');g.restore();
      }g.restore();
      if(impact){g.save();g.translate(x,y+32);g.scale(6,3);g.strokeStyle=c;g.lineWidth=.5;g.stroke(icons.slow);g.restore()}break;
    case 'rope':
      if(!impact){g.beginPath();g.moveTo(startX,startY);g.quadraticCurveTo(px-138,py+28,px,py);g.lineWidth=4;g.strokeStyle=c;g.stroke()}
      for(let i=0;i<3;i++){const a=impact?x:px,b=(impact?y:py)+(i-1)*14+22*expand;
        ring(a,b,20+q*23-12*expand,c,3.6,9);ring(a,b,20+q*23-12*expand,'#fff9bc',1,9)}break;
    case 'dome':{
      for(let i=0;i<2;i++){
        const u=cell(f.side,f.col,i);if(!u)continue;
        const r=10+q*38+expand*4,cy=u.center.y;
        g.globalAlpha=alpha*.24;dot(x,cy,r,c);g.globalAlpha=alpha;ring(x,cy,r,c,3);ring(x,cy,r-5,'#fff9ed',1);
        g.beginPath();g.arc(x,cy,r-8,3.7,4.85);g.lineWidth=3;g.strokeStyle='white';g.stroke();
        flashStar(x+r*.72,cy-r*.72,9,c);
      }break;
    }
    case 'cut':
      for(let r=0;r<2;r++){
        const cy=rows[1-f.side][r];beam(x-76,cy+39,x-76+q*152,cy+39-78*q,c,4);
        line(x-38,cy+27,x-38+90*q,cy+27-46*q,'white',1.4);
        if(impact)line(x+2,cy,x-13,cy-24,c,2);
      }
      if(impact)text('穿透',x+64,y-16,14,c,40,3);break;
    case 'orb':{
      const r=9+17*q;
      aura(px,py,r*2.2,c);ring(px,py,r,c,1.8);ring(px,py,r*1.6,'white',1,r*.5);
      if(impact)for(let i=-1;i<=1;i++)flashStar(x+(576-x+i*60)*expand,y+(520-y)*expand,8,c);
      break;
    }
    case 'speed':
      for(let i=-3;i<=3;i++){
        const dest=534+i*25, t2=clamp(q+.04*i),end=410+145*t2;
        line(dest-150*(1-t2)-45,end-55,dest-150*(1-t2),end,i%2?c:'#fff6b3',2.2);
      }break;
    case 'blast':
      if(!impact){aura(px,py,30,c);dot(px,py,8,'white');break}
      for(let i=0;i<12;i++){
        const a=i*TAU/12,r=(i%2?75:50)*expand;
        line(x+Math.cos(a)*r*.5,y+Math.sin(a)*r*.5,x+Math.cos(a)*r,y+Math.sin(a)*r,c,4);
      }
      for(let i=-1;i<=1;i+=2)if(columns[f.col+i]){
        const ex=x+i*222*expand,ey=y-32*Math.sin(expand*Math.PI);
        line(x, y, ex, ey, c, 1.5);flashStar(ex,ey,14,c);
      }break;
    case 'stag':
      g.save();g.translate(px,py-10*expand);g.scale(q*1.45,q*1.45);g.globalAlpha=alpha*.19;g.fillStyle=c;g.fill(stag);g.globalAlpha=alpha;
      g.lineWidth=2.2;g.strokeStyle=c;g.stroke(stag);g.lineWidth=.65;g.strokeStyle='white';g.stroke(stag);g.restore();
      ring(px,py+26,60*q,c,1.6,11*q);break;
    case 'strings':
      for(let i=-2;i<=2;i++){
        const ax=x+i*22,ay=y-76,ex=px+i*10,ey=py+Math.abs(i)*9;
        g.beginPath();g.moveTo(ax,ay);g.quadraticCurveTo(ax+Math.sin(i+now/55)*12,ay+43,ex,ey);g.strokeStyle=c;g.lineWidth=2.6;g.stroke();
        dot(ex,ey,2,'#d0a2ff');
      }
      beam(x-53,y-80,x+54,y-72,c,5);break;
    case 'bolt':{
      let ax=startX,ay=startY;
      for(let i=1;i<=11;i++){
        const ex=startX+(px-startX)*i/11+(i===11?0:Math.sin(i*57+Math.floor(now/35))*25);
        const ey=startY+(py-startY)*i/11;beam(ax,ay,ex,ey,c,5);ax=ex;ay=ey;
      }break;
    }
    case 'voice':{
      for(let i=-1;i<=1;i+=2){
        g.save();g.translate(px+i*32*expand,py);g.rotate(i*expand);g.scale(i,1);
        box(0,-12,20,24,2,c,ink,1.5);line(0,4,19,-11,'#ffe5ad',2);g.restore();
      }
      for(let i=0;i<3;i++)ring(px,py,12+i*13+49*expand,c,2);break;
    }
    default:
      ring(px,py,12+35*q,c,2,10+5*q);flashStar(px,py,14,c);
  }
}
function paintEffects(){
  // A disarmed wand is target feedback. It can finish after the 320 ms red beam retires.
  for(const u of game.units)if(now-u.wand<200){
    const t=clamp((now-u.wand)/200);
    g.save();g.globalAlpha=clamp((1-t)*4);g.translate(u.center.x+65*ease(t),u.center.y-39*Math.sin(t*Math.PI));g.rotate(t*7.4);
    line(0,-15,0,14,ink,4);line(0,-14,0,14,'#efc26e',2);flashStar(0,-14,5,'#ffd573');g.restore();
  }
  for(const f of jobs){
    if(!f.visual)continue;
    const spec=f.spec,a=now-f.start,t=a-spec.hit,c=spec.color;
    if(a<spec.wind){flashStar(f.x,f.y,6+11*ease(a/spec.wind),c);continue}
    const q=clamp((a-spec.wind)/(spec.hit-spec.wind)),impact=clamp(t/spec.spread);
    if(t>=0&&impact>=1)continue;
    g.save();g.globalAlpha=1-impact*impact;
    if(spec.shape==='echo'){
      const old=spells[f.key];
      for(let i=-1;i<=1;i+=2){g.save();g.translate(i*10,-i*4);g.globalAlpha*=.5;drawShape(f,old,q,t);g.restore()}
      ring(f.aimX,f.aimY,19+q*28,c,2);
    }else drawShape(f,spec,q,t);
    if(t>=0){
      const r=ease(impact)*49;
      ring(f.aimX,f.aimY,r+4,c,2);ring(f.aimX,f.aimY,r*.81+2,'#fffbf1',1.2);
      flashStar(f.aimX,f.aimY,20*(1-impact),c);
    }
    g.restore();
  }
  for(const p of particles){
    if(p.end<=now||(lowFPS&&p.style==='dust'))continue;
    const t=clamp((now-p.start)/(p.end-p.start)),q=ease(t),x=p.x+q*p.dx,y=p.y+q*p.dy;
    g.globalAlpha=1-t;
    if(p.style==='hex'){
      g.save();g.translate(x,y);g.rotate(p.angle+t*3);g.scale(p.size+1,p.size+1);g.fillStyle=p.color;g.fill(hex);g.lineWidth=.38;g.strokeStyle='white';g.stroke(hex);g.restore();
    }else if(p.style==='spark')line(x,y,x+p.dx*.17,y+p.dy*.17,p.color,p.size*.7);
    else {dot(x,y,p.size*(1-t*.7),p.color);if(p.style==='dark')ring(x,y,p.size,'#210c2a',1.2)}
  }
  g.globalAlpha=1;
  if(now-pulse<200){
    g.globalAlpha=.12*Math.sin(Math.PI*(now-pulse)/200);
    for(const q of edgeShade){g.fillStyle=q;g.fillRect(0,0,W,H)}g.globalAlpha=1;
  }
}
