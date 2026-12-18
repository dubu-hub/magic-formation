import React from 'react';
import {AbsoluteFill,Img,staticFile,useCurrentFrame} from 'remotion';
import {Card,cl,Clip,Color,Dust,ease,fade,Glint,key,Mist,Seal,shade,smooth,src,Title,Vignette} from './Elements';
export const Hook:React.FC=()=>{
 const f=useCurrentFrame();const z=2.14+.35*ease(f/108);
 return <AbsoluteFill>
 <Clip start={1801} rate={.37} z={z} cx={1710} cy={841} dx={1370} dy={493}/>
 <Color bg="linear-gradient(90deg,#080715ff 0%,#140e21f7 24%,#130b1cce 42%,#12061a29 67%,transparent 85%)"/>
 <Seal x={191} y={510} w={1390} a={.20} deg={-14+f*.13}/><Vignette/><Dust seed={40}/>
 <Title id="round8" x={544} y={295} trim from={-6} to={101}/>
 <Title id="empty" x={544} y={468} from={-6} to={102} size={1.12} glint/>
 <Title id="comeback" x={552} y={656} from={27} to={104} size={1.09}/>
 <Glint time={0} x={1400} y={583} strength={.49}/></AbsoluteFill>;
};
export const Identity:React.FC<{end?:boolean}>=({end=false})=>{
 const f=useCurrentFrame();const mark=src('mark.png'),zoom=.98+.045*ease(f/120);
 return <AbsoluteFill style={{backgroundColor:'#0b0916'}}>
 <Img src={staticFile('art/castle.jpg')} style={{width:1920,height:1080,opacity:.75,scale:1.161-f*.0008}}/>
 <Color bg="radial-gradient(ellipse at 50% 38%,#ad6c3652,transparent 37%,#040819cb 93%),linear-gradient(0deg,#09061cf2,#0b071c3a 55%,#12091e7a)"/>
 <Seal deg={f*.10} w={1515} y={490} a={.46}/><Seal deg={-f*.23} w={1105} y={498} a={.32}/>
 {(end?['S13','S15','C07','C02','S07']:['C06','S15','S13','C07','C12']).map((card,i)=>{
 const d=[-2,2,-1,1,0][i],u=ease((f-2-i*2)/24);const x=960+(d*265)*u;const p=f/120;
 return <Card key={card} id={card} w={(397-17*Math.abs(d))*(.77+.23*u+.045*p)} x={x} y={396+Math.abs(d)*68+(1-u)*536-15*p+6*Math.sin(f*.04+i)} ry={-d*7+(1-u)*-63} rz={d*(11.5+1.4*p)} a={.25+.75*u} shine={(f-19-i*3)/26}/>})}
 <Color bg="linear-gradient(to top,#070717 1%,#080715ec 21%,#090b1be8 30%,#100b2088 45%,transparent 59%)"/>
 <Dust seed={62} n={79}/><AbsoluteFill style={{scale:zoom,translate:`0px ${40*(1-ease(f/20))}px`}}>
 <Img src={mark} style={{position:'absolute',left:445,top:486,width:1030}}/>
 <div style={{position:'absolute',width:1030,height:366,left:445,top:486,WebkitMaskImage:`url("${mark}")`,WebkitMaskSize:'100% 100%',background:`linear-gradient(110deg, transparent ${f*3-98}%,#fffbdc ${f*3-90}%,transparent ${f*3-78}%)`}}/>
 </AbsoluteFill>
 <Title id={end?'final':'update'} from={10} y={921} size={end?1.06:1.16} trim/>
 <Glint time={14} y={598} strength={.27}/>
 {end?<Color bg="#05030d" a={smooth((f-101)/17)}/>:null}</AbsoluteFill>;
};
export const Trio:React.FC=()=>{
 const f=useCurrentFrame();return <AbsoluteFill style={{backgroundColor:'#0b0716'}}>
 <Mist id="S13" a={.61}/><Color bg="linear-gradient(110deg,#3e1164aa,#450c25b0 49%,#03291acf)"/><Seal w={1350} deg={f*.21} a={.35}/>
 {['S13','S14','S15'].map((id,i)=>{const u=ease((f-i*6)/17);const m=i-1;return <Card key={id} id={id} x={960+m*(493-19*u)+90*m*(1-u)} y={409+38*Math.abs(m)+490*(1-u)-9*f/120} w={(450-28*Math.abs(m))*(.94+.061*u+.04*f/120)} rz={m*(8+18*(1-u))} ry={m*(-12-44*(1-u))} a={u} shine={(f-19-i*10)/20}/>})}
 <Vignette/><Color bg={shade('bottom',1,43)}/><Dust seed={12}/>
 <Title id="three" y={796} from={9} glint trim/><Title id="curse" y={917} from={17}/>
 </AbsoluteFill>;
};
export const Creatures:React.FC=()=>{
 const f=useCurrentFrame();const idx=Math.floor(f/60),t=f%60;
 return <AbsoluteFill style={{backgroundColor:'#0d0922'}}>
 <Mist id={['C06','C07','C12'][idx]} a={.6}/><Color bg="radial-gradient(ellipse,#d3a4554a 0%,#070b1ead 82%)"/>
 <Seal deg={f*.2} w={1670} a={.25}/>
 {[0,3,1,2].map(i=>{
 const g=t-2*i;const u=ease(g/13);const d=i-1.5,ex=smooth((t-52)/10);const id='C'+String(1+idx*4+i).padStart(2,'0');
 return <Card key={id} id={id} x={960+d*(417+12*t/60)+(1-u)*265-ex*162} y={431+Math.abs(d)*34+(1-u)*92+ex*101+Math.sin(f*.05+i)*6} w={394+11*t/60} rz={d*4-8*(1-u)+ex*9} a={fade(t,0,62,5)} ry={-d*4+51*(1-u)-44*ex} shine={(g-11)/19}/>})}
 <Color bg={shade('bottom',1,36)}/><Vignette/><Dust seed={5} cool={idx===1}/>
 <Title id="beasts" from={1} to={173} y={832} glint trim/>
 <Title id="tokens" from={8} to={173} y={946}/>
 {[60,120].map(n=><Glint key={n} time={n} x={n===60?420:1490} y={385} strength={.63}/>)}
 </AbsoluteFill>;
};
export const Curse:React.FC<{i:number}>=({i})=>{
 const f=useCurrentFrame();const id=`S${13+i}`,tt=id.toLowerCase(),tone=['#bd69f9','#ff6350','#8fff5c'][i];const t=[40,37,44][i],u=ease(f/14);
 const z=1.26+.061*smooth(f/118);const tx=1318,ty=532;
 return <AbsoluteFill style={{backgroundColor:'#0b0712'}}>
 <Clip start={190+94*i} rate={.766} z={z} cx={789} cy={424} dx={tx} dy={ty} hit={t} bleed/>
 <AbsoluteFill style={{width:990,overflow:'hidden',WebkitMaskImage:'linear-gradient(90deg,black 0%,black 67%,transparent 100%)',background:'#0a0612'}}>
 <Img src={src(`ill-${id}.jpg`)} style={{height:1190,position:'absolute',left:-137,top:-46,opacity:.38,scale:1.08+f*.00046}}/>
 <Color bg="linear-gradient(0deg,#090413 5%,#0c0819b2 54%,transparent 100%)"/>
 <Seal x={394} y={366} w={836} deg={f*.23} a={.37}/><Dust n={24}/></AbsoluteFill>
 <Vignette/><Card id={id} x={392} y={363+(1-u)*152} w={365+f*.11} ry={-23*(1-u)} rz={-3+f*.025} a={cl(f/7)} shine={(f-16)/23}/>
 <Title id={tt} x={406} y={737} from={2} to={118} size={.99} glint/>
 <Title id={tt+'a'} x={406} y={848} from={11} to={118}/><Title id={tt+'b'} x={406} y={927} from={23} to={118}/>
 <Glint time={t} x={1069} y={425} tint={tone} strength={.34}/>
 <Color bg={`radial-gradient(ellipse at 58% 43%,transparent 30%,${tone}49 92%)`} a={key(f,[0,18,40,80,119],[.26,.17,.95,.44,.15])}/></AbsoluteFill>;
};

