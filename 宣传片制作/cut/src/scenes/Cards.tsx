import React from 'react';
import {Img,AbsoluteFill,useCurrentFrame,interpolate} from 'remotion';
import {Dust,Ring,asset} from './Motifs';
export const Cards:React.FC<{spells:boolean}>=({spells})=>{
 const f=useCurrentFrame();const deck=spells?['S12','S03','S04','S01']:['P01','P02','P03','P06','P11','P05','M01','I03'];
 const id=Math.floor(f/15), t=f%15;
 const card=(d:number)=>deck[(id+d+deck.length)%deck.length];
 const shift=interpolate(t,[0,2,5,11,14],[.19,.039,.004,-.012,-.156]);
 return <AbsoluteFill style={{background:'#120c20'}}>
 <Img src={asset(card(0)+'bg.jpg')} style={{width:1920,height:1080,opacity:.57}}/>
 <AbsoluteFill style={{background:'radial-gradient(ellipse at 50% 48%,#ffb03480 3%,#68354710 50%,#070511ee 93%)'}}/>
 <Ring deg={f*.21} opacity={.72}/>
 {[-1,1].map((d)=><Img key={d} src={asset(card(d)+'.webp')} style={{width:461,position:'absolute',top:232,left:960-230+(d+shift)*646,transform:`perspective(2100px) rotateY(${d*-22}deg) rotateZ(${d*10}deg)`,opacity:.51}}/>)}
 <AbsoluteFill style={{background:'linear-gradient(90deg,#0b061988,transparent 30%,transparent 70%,#0b061988)'}}/>
 <Dust/>
 <Img src={asset(card(0)+'.webp')} style={{width:626,position:'absolute',left:647+shift*610,top:70,transform:`perspective(1700px) rotateY(${shift*91}deg) rotateZ(${shift*17+(id%2?1:-1)*1.2}deg) scale(${interpolate(t,[0,4,12,14],[.927,.998,1.035,1.017])})`,boxShadow:'0 18px 58px #0b0307a8,0 0 41px #ffd2795c',borderRadius:36}}/>
 <AbsoluteFill style={{background:`linear-gradient(117deg,transparent 36%,#fff9d677 48%,transparent 55%)`,transform:`translateX(${(t-2)*280}px)`,opacity:t<6?.45:0}}/>
 </AbsoluteFill>;
};
