// 0 = player, 1 = opponent. Row 0 is always the front rank.
let game, savedGame=null, selected=-1, focusCol=-1, focusRow=0, hoverCard=-1, modal='', previewId='', notice='', noticeEnd=0;
const spellBook=Object.keys(cards).slice(0,20);
function message(s,duration=1050){notice=s;noticeEnd=now+duration}
function createUnit(){
  return {alive:false,death:-1000,center:{x:0,y:0},top:0,bottom:0,buffs:[],slots:makeBuffs(),
    get shield(){return value(this,'shield')},get attack(){return Math.max(0,this.base+value(this,'atk_up')-value(this,'atk_down'))}};
}
const duelUnits=pool(22,createUnit),practiceUnits=pool(22,createUnit);
function locate(u,col,row){
  u.col=col;u.row=row;u.center.x=columns[col].centerX;u.center.y=rows[u.side][row];
  u.top=u.center.y-28;u.bottom=u.center.y+28;
}
function place(side,col,row,id){
  for(const u of game.units){
    if(u.alive||now-u.death<850)continue;
    u.hero=id==='hero';u.id=id;u.side=side;u.name=u.hero?(side?'对手':'我方'):id==='S12'?'守护神':cards[id].name;
    u.maxHP=u.hero?20:id==='S12'?4:cards[id].health;u.hp=u.maxHP;
    u.base=u.hero?0:id==='S12'?2:cards[id].attack;u.alive=true;u.buffs.length=0;
    for(const k in u.slots)u.slots[k].fade=0;
    u.flash=u.recoil=u.shake=u.step=u.arrive=u.wand=-1000;u.acted=false;u.exhaust=0;
    locate(u,col,row);return u;
  }
}
function cell(side,col,row){for(const u of game.units)if(u.alive&&u.side===side&&u.col===col&&u.row===row)return u;return null}
function front(side,col){return cell(side,col,0)||cell(side,col,1)}
function reset(practice=''){
  clearFeedback();selected=hoverCard=focusCol=-1;modal=notice='';noticeEnd=0;focusRow=0;
  const units=practice?practiceUnits:duelUnits;
  for(const u of units){u.alive=false;u.death=-1000;u.arrive=u.flash=u.wand=-1000}
  game={turn:1,stage:'player',mana:6,practice,units,heroes:[],locked:[false,false],
    hand:['S03','S01','S06','S04','M05','P10'],deck:['I08','S11','S12','S02','S05','S07','S08','S09','S10','M07','M09','S13','S14','S15','P02','P11','M12','P04','P06','P01'],
    grave:[[],[]],last:['',''],discount:0,enemyCards:4,phaseAt:0,cursor:0,winner:-1,resultAt:0};
  for(let s=0;s<2;s++)game.heroes[s]=place(s,1,1,'hero');
  const a=place(1,0,0,'P06'),b=place(1,1,0,'P04'),c=place(1,2,0,'P11');
  const d=place(0,0,0,'P02'),e=place(0,2,0,'P01');
  grant(a,'shield',2,2,'S06',true);grant(b,'taunt',1,0,'P04',true);
  grant(d,'shield',1,2,'P02',true);e.hp-=2;
  if(practice){
    game.mana=10;game.last[0]='S04';game.hand=[practice];game.grave[0].push('P10');
    if(practice==='S09')game.hand.push('S03','S06');
    place(1,0,1,'P10');place(0,2,1,'P04').hp=2;
    if(practice==='S07'||practice==='S14'){removeBuff(a,'shield');a.slots.shield.fade=0}
    const col=practice==='S12'||practice==='M07'?1:practice==='M05'||practice==='S06'||practice==='M09'?2:0;
    play(0,col,0);
  }
}
function practiceCard(id){
  if(!game.practice){if(hasPending()){message('当前咒语即将命中');return}savedGame=game}
  reset(id);
}
function returnDuel(){
  if(!savedGame)return;
  clearFeedback();game=savedGame;savedGame=null;notice=modal='';noticeEnd=0;selected=hoverCard=focusCol=-1;
}
function cost(id){return Math.max(0,cards[id].cost-game.discount)}
function drawCard(n=1){while(n-->0&&game.deck.length&&game.hand.length<9)game.hand.push(game.deck.shift());handGlow=now}
function targetSide(id,side){return cards[id]?.target==='enemy_column'?1-side:side}
function reserved(side,col,row){
  for(const j of jobs)if(j.live&&!j.hit&&j.side===side&&j.col===col&&j.row===row&&deploy(j.key))return true;
  return false;
}
function deploy(id){return id[0]==='P'||id==='S12'||id==='M07'}
function legal(id,side,col,row){
  if(!id||col<0||col>2||row<0||row>1)return false;
  if(id==='S10')id=game.last[side];if(!id)return false;
  const target=targetSide(id,side),u=front(target,col);
  if(deploy(id))return (id[0]==='P'||row===0)&&!cell(side,col,row)&&!reserved(side,col,row)&&(id!=='M07'||game.grave[side].length>0);
  if(id==='S08'||id==='S09')return true;
  if(!u)return false;
  if(id==='S05'||id==='S01')return u.row===0;
  if(id==='S13'||id==='S15'||id==='M09'||id==='M12')return !u.hero;
  return true;
}
function play(index,col,row){
  if(game.stage!=='player'||game.locked[0]||game.winner>=0)return false;
  const id=game.hand[index];if(!id)return false;
  const key=id==='S10'?game.last[0]:id;
  if(!key){message('本回合还没施放咒语');return false}
  if(cost(id)>game.mana){message('魔力不足，请结束回合');return false}
  if(!legal(id,0,col,row)){message(key==='M07'&&!game.grave[0].length?'暂无可复活的伙伴':'请选择亮起的目标');return false}
  if(!schedule(id,0,col,row,game.heroes[0],deploy(key)?null:front(targetSide(key,0),col),id==='S10'?key:''))return false;
  game.mana-=cost(id);game.discount=0;game.hand.splice(index,1);
  if(id[0]==='S'&&id!=='S10')game.last[0]=id;
  selected=hoverCard=focusCol=-1;noticeEnd=0;return true;
}
function die(u){
  u.alive=false;u.death=now;
  while(u.buffs.length)removeBuff(u,u.buffs[0].id);
  if(u.hero){
    if(game.winner<0){game.winner=1-u.side;game.stage='done';game.resultAt=now+720}
  }else if(u.id==='S12')refreshImmunity(u.side);
  else game.grave[u.side].push(u.id);
}
function refreshImmunity(side){
  let remaining=0;
  for(const u of game.units)if(u.alive&&u.side===side&&u.id==='S12')remaining=Math.max(remaining,u.slots.patronus.duration);
  const h=game.heroes[side];
  if(!remaining)removeBuff(h,'immune_direct');
  else if(!has(h,'immune_direct'))grant(h,'immune_direct',1,remaining,'S12');
  else h.slots.immune_direct.duration=remaining;
}
function hurt(u,n,kind='damage'){
  if(!u||!u.alive||n<=0)return;
  if((kind==='attack'&&has(u,'immune_direct'))||(kind==='damage'&&has(u,'untargetable_spell'))){float(u,'immune');return}
  const absorbed=kind==='curse'?0:Math.min(n,u.shield);
  if(absorbed){
    u.slots.shield.value-=absorbed;n-=absorbed;float(u,'loss',absorbed);
    if(!u.shield)removeBuff(u,'shield');tone('shield');
  }
  if(n){
    const hit=Math.min(u.hp,n);u.hp-=hit;
    float(u,kind==='attack'?'damage':kind,hit);removeBuff(u,'sleep');
  }
  u.flash=u.recoil=now;removeBuff(u,'disguise');
  if(kind!=='curse')impactParticles(resolving,u,absorbed>0);
  if(u.hp<=0)die(u);
}
function heal(u,amount){
  if(!u||!u.alive)return;
  const gain=Math.min(amount,u.maxHP-u.hp);
  if(gain>0){u.hp+=gain;float(u,'heal',gain);tone('heal')}
}
function attackVictim(u){
  if(has(u,'puppet')){
    const friend=cell(u.side,u.col,1-u.row);
    return friend||u;
  }
  const side=1-u.side,back=cell(side,u.col,1);
  return has(back,'taunt')?back:front(side,u.col)||game.heroes[side];
}
function strikeColumn(f,col,n){const t=front(1-f.side,col);if(t)hurt(t,n)}
function settle(f){
  const {side,col,row,key,actor}=f, enemy=1-side, ts=targetSide(key,side);
  if(f.id==='attack'){
    if(actor.alive){actor.acted=true;hurt(f.target,actor.attack,'attack')}
    return;
  }
  if(f.id==='tick'){hurt(f.target,1,'burn');return}
  if(isDark(key))hurt(game.heroes[side],1,'curse');
  if(deploy(key)){
    if(cell(side,col,row))return;
    const id=key==='M07'?game.grave[side].pop():key;
    if(!id)return;
    const u=place(side,col,row,id);if(!u)return;
    u.arrive=now;
    if(key==='M07'){u.hp=2;float(u,'revive',2);tone('heal');return}
    if(key==='S12'){grant(u,'patronus',1,2);refreshImmunity(side)}
    if(key==='P02')grant(front(side,col),'shield',1,1);
    if(key==='P04')grant(u,'taunt',1,0);
    if(key==='P10')for(let r=0;r<2;r++)heal(cell(side,col,r),2);
    if(key==='P11')for(let r=0;r<2;r++){const v=cell(enemy,col,r);hurt(v,2);grant(v,'slow')}
    return;
  }
  let t=front(ts,col);
  if(t){f.aimX=t.center.x;f.aimY=t.center.y}
  if(t&&has(t,'untargetable_spell')&&ts===enemy){float(t,'immune');return}
  const bonus=front(side,col)?.id==='P06'?1:0;
  switch(key){
    case 'S01':
      if(t){
        t.wand=now;hurt(t,3+bonus);
        for(let i=t.buffs.length-1;i>=0;i--){const b=t.buffs[i];if(b.type==='buff'&&b.id!=='patronus'&&b.id!=='immune_direct')removeBuff(t,b.id)}
      }break;
    case 'S02':{
      hurt(t,2+bonus);if(!t?.alive||t.row!==0)break;
      const back=cell(enemy,col,1);
      if(back){grant(t,'stun');grant(back,'stun')}
      else if(!has(t,'slow')&&!has(t,'bind')&&!has(t,'no_move')){
        t.step=now;t.prevY=t.center.y;locate(t,col,1);
      }break;
    }
    case 'S03':case 'S04':case 'S07':case 'S06':case 'M05':case 'M09':case 'M12':
      for(let r=0;r<2;r++){
        const u=cell(ts,col,r);if(!u)continue;
        if(key==='S06')grant(u,'shield',2,1);
        if(key==='S07')hurt(u,3+bonus);
        if(key==='S03'){hurt(u,2+bonus);grant(u,'burn',1,2)}
        if(key==='S04'){hurt(u,1+bonus);grant(u,'slow')}
        if(key==='M05'){heal(u,3);grant(u,'regen',1,2)}
        if(key==='M09'&&!u.hero){grant(u,'atk_up',2);u.exhaust=game.turn+1}
        if(key==='M12')grant(u,'sleep');
      }break;
    case 'S05':grant(t,'bind');break;
    case 'S08':drawCard(t&&!t.hero?2:1);break;
    case 'S09':game.discount=1;handGlow=now;message('下一张牌费用 −1',750);break;
    case 'S11':
      strikeColumn(f,col,2+bonus);
      if(col>0)strikeColumn(f,col-1,1);if(col<2)strikeColumn(f,col+1,1);break;
    case 'S13':grant(t,'puppet');break;
    case 'S14':if(t){t.shake=now;hurt(t,2+bonus);grant(t,'no_attack')}break;
    case 'S15':if(t&&!t.hero)hurt(t,t.shield+t.hp);break;
    case 'I08':if(t)hurt(t,t.acted?1:2);break;
  }
  if(f.id[0]==='S')for(let r=0;r<2;r++)if(cell(side,col,r)?.id==='P01')hurt(cell(enemy,col,0),1);
}
function endTurn(){
  if(game.practice||game.stage!=='player')return;
  selected=hoverCard=focusCol=-1;game.stage='pending';game.cursor=0;game.phaseAt=now;noticeEnd=0;
}
function queueAttacker(side){
  while(game.cursor<6){
    const i=game.cursor++,u=cell(side,i%3,i<3?0:1);
    if(!u||u.hero||!u.attack||has(u,'stun')||has(u,'sleep')||has(u,'bind')||has(u,'no_attack'))continue;
    schedule('attack',side,u.col,u.row,u,attackVictim(u));game.phaseAt=now+225;return true;
  }
  return false;
}
function roundEnd(){
  for(const u of game.units){
    if(!u.alive)continue;
    if(u.id==='P10')for(let r=0;r<2;r++)heal(cell(u.side,u.col,r),1);
    if(u.id==='P04'&&!cell(u.side,u.col,0))heal(u,1);
    if(has(u,'regen'))heal(u,1);
    if(has(u,'burn'))schedule('tick',u.side,u.col,u.row,u,u);
  }
}
function nextRound(){
  game.turn++;game.discount=0;game.locked.fill(false);game.last.fill('');
  for(const u of game.units){
    if(!u.alive)continue;
    u.acted=false;
    for(let i=u.buffs.length-1;i>=0;i--){
      const b=u.buffs[i];
      if(b.duration<=0||b.id==='immune_direct')continue;
      if(--b.duration===0){if(b.id==='patronus'){die(u);break}removeBuff(u,b.id)}
    }
    if(u.exhaust===game.turn)grant(u,'no_attack',1,1,'M09');
    u.buffs.sort(byDuration);
  }
  refreshImmunity(0);refreshImmunity(1);
  game.mana=Math.min(10,5+game.turn);drawCard(2);game.stage='player';game.enemyCards=4;
}
function tickBattle(){
  if(game.stage==='player'||game.winner>=0||now<game.phaseAt||hasPending())return;
  switch(game.stage){
    case 'pending':game.stage='attack';break;
    case 'attack':
      if(queueAttacker(0))break;
      game.cursor=0;game.stage='enemy';game.phaseAt=now+170;break;
    case 'enemy':{
      const col=(game.turn-1)%3;
      let empty=-1;
      for(let i=0;i<3;i++)if(!cell(1,(col+i)%3,0)){empty=(col+i)%3;break}
      if(empty>=0)schedule(game.turn%2?'P04':'P02',1,empty,0,game.heroes[1],null);
      else {
        let target=front(0,col)||front(0,1);
        schedule(game.turn%3===0?'S04':'I08',1,target.col,0,game.heroes[1],target);
      }
      game.enemyCards=3;game.stage='defend';game.phaseAt=now+335;break;
    }
    case 'defend':
      if(!queueAttacker(1)){game.stage='tick';game.phaseAt=now+220}break;
    case 'tick':roundEnd();game.stage='refresh';game.phaseAt=now+360;break;
    case 'refresh':nextRound();break;
  }
}
