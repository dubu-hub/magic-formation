import React from 'react';
import {AbsoluteFill,staticFile,useCurrentFrame,interpolate,Easing} from 'remotion';
import {Video} from '@remotion/media';
export const Play:React.FC<{source:number;rate:number;frames:number;z0:number;z1:number;x:number;y:number}>=({source,rate,frames,z0,z1,x,y})=>{
 const f=useCurrentFrame();const zoom=interpolate(f,[0,frames-1],[z0,z1],{easing:Easing.inOut(Easing.sin)});
 const impact=source===2215?50:source===2233?53:source===1909?53:source===1563?78:-90;
 const u=f-impact; const impulse=u>=0?Math.exp(-u/5):0;
 return <AbsoluteFill style={{transformOrigin:`${x*100}% ${y*100}%`,transform:`translate(${impulse*Math.sin(2.3*u)*6}px,${impulse*Math.cos(2*u)*5}px) scale(${zoom+impulse*.038})`}}>
 <Video src={staticFile('game.mp4')} trimBefore={source} playbackRate={rate} muted style={{width:1920,height:1080}}/>
 {impulse>.01?<AbsoluteFill style={{opacity:impulse*.42,background:`radial-gradient(ellipse at ${x*100}% ${y*100}%,#fff7cf,transparent 58%)`}}/>:null}
 </AbsoluteFill>;
};
