import React from 'react';
import {AbsoluteFill,Img,Sequence,useCurrentFrame} from 'remotion';
import {Card,Clip,Color,Dust,ease,fade,Glint,lerp,Pulse,Seal,shade,smooth,src,Title,Vignette} from './Elements';

export const Mana:React.FC=()=>{
 const f=useCurrentFrame();const a=ease((f-1)/63);const b=smooth((f-126)/56);
 return <AbsoluteFill>
 <Clip start={827} rate={.60} z={1.03+1.1*a-.55*b} cx={lerp(960,300,a)+324*b} cy={lerp(540,790,a)-28*b}/>
 <Color bg={shade('right',.94,67)} a={.94-.28*b}/><Color bg={shade('top',.65,47)}/><Vignette/>
 <Title id="m1" x={1320} y={278} trim from={4} to={86}/><Title id="carry2" x={1320} y={410} from={5} to={86} glint/><Title id="keep" x={1320} y={520} from={13} to={86}/>
 <Title id="m2" x={1320} y={277} trim from={90} to={178}/><Title id="five" x={1320} y={404} from={94} to={178} glint/><Title id="total" x={1320} y={520} from={102} to={178} size={1.13}/>
 <Pulse x={449} y={655} t={98} c="#89eeff" w={210}/><Glint time={98} x={435} y={676} strength={.32} tint="#87f4ff"/>
 </AbsoluteFill>;
};
export const Ally:React.FC=()=>{
 const f=useCurrentFrame();const a=smooth((f-73)/50);const u=fade(f,39,126,12);
 return <AbsoluteFill><Clip start={932} rate={.869} z={1.1+.085*ease(f/80)+.44*a} cx={886-215*a} cy={615+44*a}/>
 <Color bg={shade('top',.96,45)}/><Vignette/>
 <Title id="luna" y={130} from={0} to={78} trim/><Title id="drawpet" y={231} from={8} to={78}/>
 <Title id="bonus" y={163} from={76} to={134}/><Title id="pet" y={126} from={130} to={179} trim/><Title id="petplus" y={211} from={134} to={179}/>
 {u>0?<><Color bg={shade('right',.85,42)} a={u}/><Seal x={1509} y={614} w={729} a={u*.63} deg={.53*f}/>
 <Card id="C02" x={1500-40*u} y={600+(1-u)*250} w={364+u*25} rz={7-u*10} ry={(1-u)*42} a={u} shine={(f-56)/22}/></>:null}
 <Glint time={43} x={615} y={521} strength={.38}/><Glint time={130} x={823} y={655} strength={.4} tint="#bbffad"/></AbsoluteFill>;
};
export const Trial:React.FC=()=>{
 const f=useCurrentFrame();return <AbsoluteFill>
 <Sequence durationInFrames={40}><Clip start={151} rate={.94} z={1.06+.14*ease(f/38)} cx={966} cy={591}/><Pulse t={23} x={1096} y={843} w={126}/></Sequence>
 <Sequence from={40} durationInFrames={20}><Clip start={481} rate={1.32} z={1.3} cx={795} cy={421}/></Sequence>
 <Sequence from={60} durationInFrames={30}><Clip start={533} rate={1.26} z={1.34+.09*smooth((f-60)/30)} cx={770} cy={415} hit={13}/></Sequence>
 <Sequence from={90} durationInFrames={30}><Clip start={710} rate={1.41} z={1.15+.16*smooth((f-90)/32)} cx={877} cy={454} hit={15}/></Sequence>
 <Color bg={shade(f<40?'top':'bottom',1,f<40?37:39)}/><Vignette/>
 <Title id="trial" y={143} trim from={-2} to={43}/><Title id="trial" y={832} from={61} to={120} size={.88} trim/><Title id="free" y={921} from={63} to={120}/>
 <Glint time={40} x={490} y={416} strength={.55}/><Glint time={90} x={460} y={690} tint="#9ee1ff" strength={.41}/>
 </AbsoluteFill>;
};
export const Blade:React.FC=()=>{
 const f=useCurrentFrame();const u=smooth((f-37)/42);
 return <AbsoluteFill><Clip start={1415} rate={.99} z={1.19+.43*ease(f/62)-u*.52} cx={847+100*u} cy={360+233*u} hit={43}/>
 <Color bg={shade('left',1,59)} a={fade(f,-11,73,11)}/><Color bg={shade('bottom',1,40)} a={fade(f,50,126,10)}/><Vignette/>
 <Title id="first" x={392} y={375} from={1} to={64} trim/><Title id="blade" x={394} y={518} from={5} to={64} size={1.21} glint/>
 <Title id="early" y={876} from={57} to={120} size={1.05}/><Glint time={43} x={1168} y={282} tint="#d8ecff" strength={.47}/>
 </AbsoluteFill>;
};
export const Double:React.FC=()=>{
 const f=useCurrentFrame();const a=ease(f/40)-smooth((f-51)/71);
 return <AbsoluteFill><Clip start={1527} rate={1.19} z={1.06+.51*a} cx={992+118*a} cy={548+250*a} hit={110}/>
 <Color bg={shade('top',.99,51)}/><Vignette/>
 <Title id="two" y={156} from={6} to={120} glint/><Title id="limit" y={257} from={27} to={120}/>
 <Glint time={12} x={1397} y={893} tint="#ffda90" strength={.4}/><Pulse t={20} x={1244} y={868} w={136}/><Pulse t={24} x={1535} y={842} w={138}/>
 </AbsoluteFill>;
};
export const Triple:React.FC=()=>{
 const f=useCurrentFrame();const a=smooth(f/108);return <AbsoluteFill>
 <Clip start={1844} rate={1.447} z={1.05+.165*a} cx={900+60*a} cy={556-43*a}/>
 <Vignette/><Color bg={shade('left',.9,32)}/>
 {['S01','S07','S11'].map((id,i)=>{const t=f-40*i;if(t<0||t>=40)return null;const u=ease(t/9);return <Card key={id} id={id} w={303+23*u} x={252-212*(1-u)} y={476+11*Math.cos(t/12)} rz={-6+6*u} a={fade(t,0,40,6)} ry={-36+36*u} shine={(t-9)/17}/>})}
 <Color bg={shade('bottom',.98,39)}/><Title id="op" y={829} from={0} to={119} trim/><Title id="turn10" y={917} from={10} to={119}/>
 {[23,63,104].map((t,i)=><Glint key={t} time={t} x={i?944:640} y={326} strength={.33} tint={['#ff8279','#d2eaff','#ffcb51'][i]}/>)}
 </AbsoluteFill>;
};
export const Pile:React.FC=()=>{
 const f=useCurrentFrame();const u=ease(f/44);return <AbsoluteFill>
 <Clip start={1999} rate={1.415} z={1.47+u*.94} cx={1510+u*160} cy={719+u*142} dx={1340} dy={568}/>
 <Color bg={shade('left',1,73)}/><Vignette/><Title id="used" x={565} y={542} from={0} to={60}/><Pulse t={12} x={1449} y={898} w={176}/>
 </AbsoluteFill>;
};
export const Recycle:React.FC=()=>{
 const f=useCurrentFrame(),z=2.26+.21*ease(f/50);const u=smooth((f-85)/37);
 return <AbsoluteFill><Clip start={2085} rate={.497} z={z-1.39*u} cx={1655-685*u} cy={822-250*u} dx={1270-310*u} dy={480}/>
 <Color bg="linear-gradient(90deg,#050816f7,#0c0822de 32%,#11081a9c 49%,transparent 71%)" a={1-u}/><Vignette/>
 {Array.from({length:8},(_,i)=>{const p=(f-6-3.25*i)/28;if(p<0||p>=1)return null;const angle=p*3.14;const x=1510-783*Math.sin(angle);const y=790-p*220-376*Math.sin(angle);
 return <Img key={i} src={src('back.webp')} style={{position:'absolute',left:x-87,top:y-118,width:174,opacity:Math.sin(angle)**.65,transform:`perspective(1600px) rotateY(${380*p}deg) rotateZ(${38-167*p}deg) scale(${.35+sinScale(p)})`}}/>})}
 <Dust seed={31}/><Title id="drawagain" x={567} y={605} from={4} to={110} size={.92}/><Title id="continue" x={562} y={464} from={28} to={110} glint/>
 <Glint time={19} x={1457} y={389} strength={.48}/><Glint time={52} x={1451} y={654} strength={.39}/>
 </AbsoluteFill>;
};
const sinScale=(p:number)=>Math.sin(Math.PI*p)*.65;
export const Log:React.FC=()=>{
 const f=useCurrentFrame();return <AbsoluteFill>
 <Clip start={2147} rate={.51} z={1.52+.38*ease(f/57)} cx={911} cy={360}/>
 <Color bg={shade('bottom',1,41)}/><Title id="log" y={889} from={0} to={60} trim/><Vignette/></AbsoluteFill>;
};
export const Return:React.FC=()=>{
 const f=useCurrentFrame(),q=ease(f/26);return <AbsoluteFill>
 <Clip start={2181} rate={.75} z={1.075+.13*q} cx={823} cy={530} hit={35}/><Vignette/>
 <Color bg={shade('left',.94,45)}/><Card id="S01" x={355} y={463} w={424+20*q} a={fade(f,-3,60,8)} rz={-6+5*q} shine={(f-11)/20}/>
 <Color bg={shade('bottom',.97,43)}/><Title id="returned" y={862} trim to={60}/><Glint time={35} x={1116} y={287} strength={.37} tint="#ff7d62"/></AbsoluteFill>;
};
export const Climb:React.FC=()=>{
 const f=useCurrentFrame();return <AbsoluteFill>
 <Sequence durationInFrames={30}><Clip start={2362} rate={1.18} z={1.53+f*.003} cy={369} hit={18}/></Sequence>
 <Sequence from={30} durationInFrames={30}><Clip start={2583} rate={1.678} z={1.18+(f-30)*.009} cy={437} hit={15}/></Sequence><Vignette/>
 <Glint time={19} y={463} strength={.56}/><Glint time={31} y={410} strength={.35} tint="#cf9ffd"/>
 </AbsoluteFill>;
};
export const Dusk:React.FC=()=>{
 const f=useCurrentFrame();const z=1.08+.46*ease(f/73);return <AbsoluteFill>
 <Sequence durationInFrames={93}><Clip start={2632} rate={1.32} z={z} cx={958} cy={380} hit={15}/></Sequence>
 <Sequence from={93} durationInFrames={57}><Clip start={2755} rate={.52} z={1.54+(f-93)*.0038} cx={958} cy={380}/></Sequence><Color bg="radial-gradient(ellipse at 50% 40%,transparent 26%,#2b0b43a6 80%)"/><Color bg={shade('bottom',1,48)}/>
 <Title id="fatigue" y={781} from={8} to={149} glint trim/>
 <Title id="fat12" y={903} from={10} to={87}/><Title id="fat16" y={903} from={92} to={149}/>
 <Glint time={15} tint="#d498ff" strength={.43}/></AbsoluteFill>;
};
export const LastHand:React.FC=()=>{
 const f=useCurrentFrame();const a=smooth((f-24)/36);
 return <AbsoluteFill><Clip start={2701} rate={.960} z={2.07-.44*a} cx={1114+141*a} cy={695+83*a}/>
 <Color bg={shade('top',.94,51)}/><Vignette/>
 <Title id="one" y={160} from={-2} to={47} glint/><Title id="again" y={159} from={44} to={90} trim/>
 <Pulse t={6} x={812} y={628} w={139} c="#ff6065"/>
 <Glint time={40} x={1254} y={870} strength={.52} tint="#b0ecff"/>
 </AbsoluteFill>;
};
export const Strike:React.FC=()=>{
 const f=useCurrentFrame();const u=ease(f/36);
 return <AbsoluteFill><Clip start={2790} z={1.23+.68*u} cy={480-202*u} hit={33}/><Vignette/>
 <Color bg={shade('bottom',1,42)}/><Title id="last" y={852} from={-1} to={53} size={1.16} glint/>
 <Glint time={33} x={959} y={327} tint="#9adeff" strength={.81}/>
 </AbsoluteFill>;
};
export const Won:React.FC=()=>{
 const f=useCurrentFrame();return <AbsoluteFill>
 <Clip start={2898} rate={.957} z={1.05+.226*ease(f/54)} cx={655} cy={661}/>
 <Color bg={shade('right',.99,59)}/><Dust seed={61}/><Title id="win" x={1380} y={542} size={.94} from={2} to={57} glint/>
 <Glint time={0} x={653} y={440} strength={.78}/>
 </AbsoluteFill>;
};

