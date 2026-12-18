import React from 'react';
import {Img,AbsoluteFill,staticFile,useCurrentFrame} from 'remotion';
export const asset=(name:string)=>staticFile(`art/${name}`);
export const Dust:React.FC<{offset?:number}>=({offset=0})=>{
 const n=useCurrentFrame()+offset;
 return <AbsoluteFill>{Array.from({length:76},(_,i)=>{
 const x=(i*357.83+Math.sin(n/28+i*12)*19)%1940, y=((1320+i*483.52-n*(.46+(i%7)*.31))%1160)-36;
 const r=i%13===0?5:1+i%3; const a=.57+.42*Math.sin(n*.065+i*9);
 return <div key={i} style={{position:'absolute',background:i%3?'#ffcf75':'#fff7c4',width:r,height:r,left:x,top:y,opacity:a,borderRadius:'50%',boxShadow:`0 0 ${r*3}px ${r*.52}px #ff9a3977`}}/>;})}</AbsoluteFill>;
};
export const Ring:React.FC<{deg:number;opacity:number}>=({deg,opacity})=><Img src={asset('ring.png')} style={{position:'absolute',width:1230,height:1230,left:345,top:-75,opacity,transform:`rotate(${deg}deg)`}}/>;
