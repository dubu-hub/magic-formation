import React from 'react';
import {Img,AbsoluteFill,useCurrentFrame,interpolate} from 'remotion';
import {Dust,Ring,asset} from './Motifs';
export const End:React.FC=()=>{
 const f=useCurrentFrame();const z=interpolate(f,[0,5,13,32,119],[.79,.959,1.008,1.014,1.06]);
 const logo=asset('logo.png');const shine=-1100+Math.min(2200,Math.max(0,(f-19)*59));
 return <AbsoluteFill style={{backgroundColor:'#0c0915'}}>
 <Img src={asset('castle.jpg')} style={{width:1920,height:1080,transform:`scale(${1.095-f*.00072})`,opacity:.81}}/>
 <AbsoluteFill style={{background:'radial-gradient(ellipse at center, #0f0a1ad6 1%,#0a0a1c8c 41%, #20112a24 60%, #090415c0 95%),linear-gradient(0deg,#0a0516aa,transparent 39%,transparent 65%,#08061a5e)'}}/>
 <Ring deg={f*.085} opacity={.53}/><Dust offset={73}/>
 <AbsoluteFill style={{transform:`translateY(-14px) scale(${z})`,opacity:Math.min(1,(f+2)/9)}}>
 <Img src={logo} style={{position:'absolute',width:1040,left:440,top:192}}/>
 <div style={{position:'absolute',width:1040,height:696,top:192,left:440,WebkitMaskImage:`url("${logo}")`,WebkitMaskSize:'100% 100%',background:`linear-gradient(112deg,transparent ${415+shine}px,#fffad5e6 ${522+shine}px,transparent ${640+shine}px)`}}/>
 </AbsoluteFill>
 <AbsoluteFill style={{background:'#07040d',opacity:interpolate(f,[103,119],[0,1],{extrapolateLeft:'clamp'})}}/>
 </AbsoluteFill>;
};
