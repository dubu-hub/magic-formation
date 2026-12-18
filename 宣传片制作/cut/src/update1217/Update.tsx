import React from 'react';
import {Audio} from '@remotion/media';
import {src} from './Elements';
import {AbsoluteFill,Composition,Sequence,useCurrentFrame} from 'remotion';
import {TransitionSeries} from '@remotion/transitions';
import {Spell} from './Spell';
import {Glint} from './Elements';
import {Hook,Identity,Trio,Creatures,Curse} from './Showcase';
import {Mana,Ally,Trial,Blade,Double,Triple,Pile,Recycle,Log,Return,Climb,Dusk,LastHand,Strike,Won} from './Battle';
const timeline:[number,string,React.ReactNode][]=[
 [4,'牌库见底',<Hook/>],[4,'十二月更新',<Identity/>],[6,'结转与恢复',<Mana/>],[6,'卢娜与护树罗锅',<Ally/>],[6,'神奇动物图鉴',<Creatures/>],[4,'图鉴试放',<Trial/>],[4,'三道新咒语',<Trio/>],[4,'夺魂咒',<Curse i={0}/>],[4,'钻心咒',<Curse i={1}/>],[4,'阿瓦达索命',<Curse i={2}/>],[4,'第一次打出神锋无影',<Blade/>],[4,'双抽',<Double/>],[4,'连出三张',<Triple/>],[2,'弃牌',<Pile/>],[4,'洗回',<Recycle/>],[2,'战况',<Log/>],[2,'再抽除你武器',<Return/>],[2,'回合推进',<Climb/>],[5,'枯竭',<Dusk/>],[3,'最后一张牌',<LastHand/>],[2,'神锋无影',<Strike/>],[2,'决斗胜利',<Won/>],[4,'轮到你出牌',<Identity end/>]
];
const magic:[number,number,string?][]=[[4,0,'lumos'],[20,0],[28,1,'glacius'],[46,2,'echo'],[60,0],[82,0]];
const Reel:React.FC=()=> <AbsoluteFill style={{backgroundColor:'#060715',overflow:'hidden'}}>
 <TransitionSeries>{timeline.map(([length,name,body])=><TransitionSeries.Sequence key={name} durationInFrames={length*30} name={name}>{body}</TransitionSeries.Sequence>)}</TransitionSeries>
 {[8,14,26,30,34,38,42,50,54,58,64,66,68,70,75,78].map((t,i)=><Glint key={t} time={t*30} x={i%2===0?756:1210} strength={t===30||t===70?.52:.24} tint={i%3===0?'#dfc3ff':'#ffcb82'}/>)}
 {magic.map(([sec,k,text])=><Sequence key={sec} from={sec*30-25} durationInFrames={46} name={text||'魔法光轨'}><Spell kind={k} word={text}/></Sequence>)}
 </AbsoluteFill>;
const Film:React.FC=()=> <><Reel/><Audio src={src('master.wav')}/></>;
const samples=[2,62,106,121,180,292,351,442,487,532,573,643,690,751,802,834,854,879,958,1061,1121,1179,1240,1301,1367,1411,1473,1550,1619,1701,1780,1822,1868,1949,2016,2076,2142,2210,2276,2321,2373,2430,2528,2575];
const Review:React.FC=()=>{const f=useCurrentFrame();return <Sequence from={f-samples[f]}><Reel/></Sequence>};
export const UpdateCompositions:React.FC=()=> <>
 <Composition id="Update1217" component={Film} fps={30} width={1920} height={1080} durationInFrames={timeline.reduce((v,row)=>v+row[0]*30,0)}/>
 <Composition id="UpdateProof" component={Review} fps={30} width={1920} height={1080} durationInFrames={samples.length}/>
</>;

