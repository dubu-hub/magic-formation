import React from 'react';
import {AbsoluteFill, Img, useCurrentFrame} from 'remotion';
import {cl,Color,ease,fade,Glint,Seal,src,Title} from './Elements';
export const Spell:React.FC<{kind:number;word?:string}>=({kind,word})=>{
 const f=useCurrentFrame(),u=f-25,p=fade(f,0,46,10);
 const c=['gold','blue','violet'][kind],tint=['#ffbb49','#6ac9ff','#cc89ff'][kind];
 const v=fade(f,0,37,10),r=1160+u*6+480*ease(Math.max(0,u)/18);
 return <AbsoluteFill>
 <Color bg={`radial-gradient(ellipse,${tint}44 0%,#08041bce 57%,#060214f2 100%)`} a={v*(word?.91:.37)}/>
 <Seal deg={u*(kind===2?-1.43:1.14)} color={c} w={r} a={v*(word?.77:.42)}/>
 {word?<><Color bg="radial-gradient(ellipse,#08071bf0 0%,#0e052475 26%,transparent 53%)" a={v}/><Title id={word} from={1} to={30} y={517} size={1.01+ease(f/30)*.08}/></>:null}
 <Img src={src(`ink/${kind}-${Math.min(f,45)}.webp`)} style={{position:'absolute',width:1920,height:1080,mixBlendMode:'screen',opacity:p*(word?(.56+.44*cl((f-18)/6)):.74)}}/>
 <Glint time={25} strength={word?.92:.55} tint={tint}/>
 </AbsoluteFill>;
};
