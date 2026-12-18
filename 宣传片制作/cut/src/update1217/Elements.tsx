import React from 'react';
import {AbsoluteFill,Img,interpolate,staticFile,useCurrentFrame} from 'remotion';
import {Video} from '@remotion/media';
import titles from './titles.json';
export const src=(p:string)=>staticFile('update1217/'+p);
export const cl=(x:number)=>Math.max(0,Math.min(1,x));
export const smooth=(x:number)=>{const p=cl(x);return p*p*(3-2*p)};
export const ease=(x:number)=>1-Math.pow(1-cl(x),3);
export const lerp=(a:number,b:number,x:number)=>a+(b-a)*x;
export const fade=(f:number,s:number,e:number,r=8)=>cl((f-s+1)/r)*cl((e-f)/r);
export const key=(f:number,t:number[],v:number[])=>interpolate(f,t,v,{extrapolateLeft:'clamp',extrapolateRight:'clamp'});
export const Color:React.FC<{bg:string;a?:number}>=({bg,a=1})=><AbsoluteFill style={{background:bg,opacity:a}}/>;
export const Vignette=()=> <Color bg="radial-gradient(ellipse at center,transparent 37%,#14091524 66%,#0504119a 105%)"/>;
export const shade=(edge:'top'|'bottom'|'left'|'right',deep=0.97,at=60)=>`linear-gradient(to ${edge==='top'?'bottom':edge==='left'?'right':edge==='right'?'left':'top'},rgba(7,5,16,${deep}) 0%,rgba(10,6,18,${deep*.73}) ${at*.40}%,transparent ${at}%)`;
export const Title:React.FC<{id:string;x?:number;y:number;from?:number;to?:number;size?:number;trim?:boolean;a?:number;glint?:boolean}>=({id,x=960,y,from=0,to=9000,size=1,trim=false,a=1,glint=false})=>{
 const f=useCurrentFrame();const [ww,hh]=(titles as Record<string,number[]>)[id];const t=f-from;
 if(t<0||f>=to)return null;
 const z=(.93+.07*ease(t/12)+.016*cl(t/95))*size;const w=z*ww,h=z*hh;
 const off=21*(1-ease(t/10))-9*smooth((f-to+6)/6);const img=src(id+'.png');
 return <AbsoluteFill style={{opacity:a*fade(f,from,to,7),translate:`0px ${off}px`}}>
 {trim&&[-1,1].map(m=><Img key={m} src={src('flourish.png')} style={{width:186,position:'absolute',left:x-93+m*(w/2+80+24*ease(t/16)),top:y-13,scale:`${-m} 1`,opacity:.86}}/>)}
 <Img src={img} style={{width:w,height:h,position:'absolute',left:x-w/2,top:y-h/2}}/>
 {glint&&t<42&&t>6?<div style={{position:'absolute',left:x-w/2,top:y-h/2,width:w,height:h,WebkitMaskImage:`url("${img}")`,WebkitMaskSize:'100% 100%',background:`linear-gradient(110deg,transparent ${-47+4.8*t}%,#fffdf0da ${-38+4.8*t}%,transparent ${-29+4.8*t}%)`}}/>:null}
 </AbsoluteFill>;
};
export const Seal:React.FC<{x?:number;y?:number;w?:number;a?:number;deg?:number;color?:string}>=({x=960,y=540,w=1300,a=.52,deg=0,color='gold'})=><Img src={src(`rune-${color}.webp`)} style={{position:'absolute',left:x-w/2,top:y-w/2,width:w,height:w,opacity:a,rotate:`${deg}deg`}}/>;
export const Dust:React.FC<{seed?:number;n?:number;cool?:boolean}>=({seed=0,n=48,cool=false})=>{
 const f=useCurrentFrame()+seed;return <AbsoluteFill>{Array.from({length:n},(_,i)=>{
 const x=(i*864.7189+f*.22+57*Math.cos(i*3+f*.015)+80)%1990-40;const y=(i*471.45-f*(.51+.39*(i%5))+6120)%1160-40;
 const size=i%13===0?6:i%9===0?4:1.4+i%3;const c=cool?'#b7defb':'#ffd57f';return <div key={i} style={{position:'absolute',left:x,top:y,width:size,height:size,borderRadius:'100%',background:i%3?c:'#fffece',boxShadow:`0 0 ${size*2.9}px ${size*.7}px ${c}85`,opacity:.54+.43*Math.sin(i*93+f*.058)}}/>})}</AbsoluteFill>
};
export const Card:React.FC<{id:string;x:number;y:number;w:number;rz?:number;ry?:number;a?:number;shine?:number}>=({id,x,y,w,rz=0,ry=0,a=1,shine=-99})=>{
 const h=w*1.5;return <div style={{position:'absolute',width:w,height:h,left:x-w/2,top:y-h/2,transform:`perspective(2100px) rotateZ(${rz}deg) rotateY(${ry}deg)`,borderRadius:w*.061,overflow:'hidden',boxShadow:'0 16px 50px #020007c9, 0 1px 10px #ffe7a77d',opacity:a}}>
 <Img src={src(id+'.webp')} style={{width:w,height:h}}/>{shine>-1&&shine<2&&<Color bg={`linear-gradient(116deg,transparent ${shine*100-14}%,#fffad58a ${shine*100}%,transparent ${shine*100+13}%)`}/>}</div>
};
export const Clip:React.FC<{start:number;rate?:number;z?:number;cx?:number;cy?:number;dx?:number;dy?:number;hit?:number;bleed?:boolean}>=({start,rate=1,z=1,cx=960,cy=540,dx=960,dy=540,hit=-100,bleed=false})=>{
 const f=useCurrentFrame();const j=f-hit;const shake=j>=0?Math.exp(-j/4.5):0;const mag=z+shake*.035;
 const tx=dx-cx*mag+shake*Math.sin(j*1.9)*7,ty=dy-cy*mag+shake*Math.sin(j*2.22)*6;
 const x=bleed?tx:Math.max(1920*(1-mag),Math.min(0,tx));const y=Math.max(1080*(1-mag),Math.min(0,ty));
 return <AbsoluteFill style={{transformOrigin:'0 0',transform:`translate(${x}px,${y}px) scale(${mag})`}}>
 <Video src={src('duel.mp4')} muted trimBefore={start} playbackRate={rate} style={{width:1920,height:1080}}/></AbsoluteFill>;
};
export const Pulse:React.FC<{x:number;y:number;t:number;c?:string;w?:number}>=({x,y,t,c='#ffca68',w=175})=>{
 const f=useCurrentFrame()-t;if(f<0||f>24)return null;const r=w*(.17+.84*ease(f/23));return <>
 <div style={{position:'absolute',left:x-r,top:y-r,width:2*r,height:2*r,borderRadius:'50%',border:`${4-2*f/24}px solid #fffbe3`,boxShadow:`0 0 18px 3px ${c},inset 0 0 22px 3px ${c}`,opacity:(1-f/24)**1.45}}/>
 <Color bg={`radial-gradient(circle at ${x}px ${y}px,#fffde9 0,${c}99 ${r*.45}px,transparent ${r*1.7}px)`} a={.62*Math.exp(-f/4.1)}/></>;
};
export const Glint:React.FC<{time:number;x?:number;y?:number;tint?:string;strength?:number}>=({time,x=960,y=540,tint='#ffd680',strength=.6})=>{
 const f=useCurrentFrame()-time; if(f< -4||f>14)return null;
 return <Color bg={`radial-gradient(ellipse at ${x}px ${y}px,#fffdf1 2%,${tint}cf 26%,${tint}63 57%,transparent 97%)`} a={strength*(f<0?(1+f/4)**2:Math.exp(-f/3.63))}/>;
};
export const Mist:React.FC<{id:string;a?:number}>=({id,a=.58})=><Img src={src('mist-'+id+'.jpg')} style={{position:'absolute',width:1920,height:1080,opacity:a}}/>;
