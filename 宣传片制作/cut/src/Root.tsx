import {UpdateCompositions} from './update1217/Update';
import React from 'react';
import {AbsoluteFill,Composition,useCurrentFrame} from 'remotion';
import {TransitionSeries} from '@remotion/transitions';
import {End} from './scenes/End';
import {Play} from './scenes/Play';
import {Cards} from './scenes/Cards';
import cuts from './edl.json';
const Light:React.FC=()=>{
 const f=useCurrentFrame();const points=[2,5,10,16,24,28,35,44,50,52,58,62,65,68];
 const b=points.find(p=>f>=30*p-4&&f<=30*p+8); if(!b) return null;
 const u=f-b*30;const a=(u<0?(1+u/4)**2:Math.exp(-u/2.75))*(b===68?.92:[2,24,28,50,52,62].includes(b)?.56:.25);
 return <AbsoluteFill style={{background:`radial-gradient(ellipse at ${46+u*5}% 48%,#ffffee 2%,#ffebb3 30%, #ff9a4799 66%,transparent 96%)`,opacity:a}}/>;
};
const Main: React.FC = () => <AbsoluteFill style={{backgroundColor:'#0e0916',overflow:'hidden'}}>
 <TransitionSeries>{cuts.map((row,i)=>{
 const [a,b,source,rate,z0,z1,x,y]=row as number[];const frames=Math.round((b-a)*30);
 return <TransitionSeries.Sequence key={i} name={String(row[8])} durationInFrames={frames}>
 {source===-3?<End/>:source<0?<Cards spells={source===-2}/>:<Play {...{source,rate,z0,z1,x,y,frames}}/>}
 </TransitionSeries.Sequence>;
 })}</TransitionSeries><Light/>
 </AbsoluteFill>;
export const RemotionRoot:React.FC=()=> <><UpdateCompositions/><Composition id="Duel" component={Main} width={1920} height={1080} durationInFrames={2160} fps={30}/></>;

