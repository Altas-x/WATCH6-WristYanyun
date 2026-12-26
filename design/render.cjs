// Original parametric artwork. Run with @napi-rs/canvas, from any directory.
const {createCanvas,Path2D}=require('@napi-rs/canvas');
const fs=require('fs'), path=require('path');
const out=path.join(__dirname,'../entry/src/main/resources/base/media');
const themes=[
 ['#69f2da','#167e7a','#092c33'],['#ffb062','#ba5027','#441e16'],
 ['#ff8381','#a92f40','#41141f'],['#95dbff','#286da9','#112845'],
 ['#c5aeff','#6450ae','#291944'],['#ffd389','#a97437','#40301b'],
 ['#ff8f62','#b72924','#3e1214'],['#ffadd6','#9d4773','#361c32']];
const TAU=Math.PI*2;
// Each move has a weapon silhouette and a palette. The arc tracks the move, not the palette.
const kinds = [0,2,2,3,3,4,4,4,9,4,9,4,5,6,7,7,7,8,8,8,10,8,8,10,1];
const palettes = [0,3,2,5,3,3,1,0,5,4,4,5,0,4,1,7,0,7,0,4,5,3,6,0,6];
function draw(index,mode){
 const k=kinds[index], side=512;
 const board=createCanvas(side,side),p=board.getContext('2d');p.scale(side/480,side/480);
 let seed=7531+index;
 const r=()=>{seed=(1664525*seed+1013904223)>>>0;return seed/4294967296};
 const [a,b,d]=themes[palettes[index]],g='#edc88b',f='#ffedc1',h='#fff7e0',ink='#071215';
 const group=(x,y,rot,sx,sy,fn)=>{p.save();p.translate(x,y);p.rotate(rot);p.scale(sx,sy);fn();p.restore()};
 function shape(z,F,S,w=1,alpha=1){
  p.save();p.globalAlpha=alpha;let q=typeof z==='string'?new Path2D(z):z;
  if(F){p.fillStyle=F;p.fill(q)}if(S){p.strokeStyle=S;p.lineWidth=w;p.lineCap='round';p.lineJoin='round';p.stroke(q)}p.restore()
 }
 function e(x,y,R,F,S,w=1,alpha=1,Y=R){let q=new Path2D();q.ellipse(x,y,R,Y,0,0,TAU);shape(q,F,S,w,alpha)}
 const arc=(x,y,R,u,v,S,w,alpha=1)=>{let q=new Path2D();q.arc(x,y,R,u,v);shape(q,null,S,w,alpha)};
 const stops=(q,c)=>{c.forEach((v,i)=>q.addColorStop(i/(c.length-1),v));return q};
 const grad=(x,y,u,v,...c)=>stops(p.createLinearGradient(x,y,u,v),c);
 const glow=(x,y,R,color,op)=>e(x,y,R,stops(p.createRadialGradient(x,y,0,x,y,R),[color,color+'00']),null,0,op);
 function star(x,y,size,col){group(x,y,.12,size,size,()=>shape('M0 -1Q.05 -.06 .67 0Q.05 .04 0 1Q-.04 .07 -.67 0Q-.04 -.07 0 -1',col))}
 function base(){
  p.fillStyle=stops(p.createRadialGradient(240,230,30,240,231,243),[d,'#09141a','#030609']);p.fillRect(0,0,480,480);
  glow(240,229,196,b,.52);
  e(240,232,95,grad(240,130,240,326,f,a,b+'33'),null,0,.3);
  for(let rad of [94,102])arc(240,232,rad,-2.85,-.33,g,rad===94?1.2:.7,.55);
  for(let j=0;j<6;j++){
   let q='M0 410 ';
   for(let x=0;x<=484;x+=4){
     const y=204+j*22+Math.sin(.031*x+j*2.3)*23+Math.cos(.086*x+j*3)*8+Math.sin(.22*x)*3+r()*11-38*Math.abs(x-240)/220;
     q+='L'+x+' '+y+' '
   }
   shape(q+'L480 410Z',grad(0,136+j*19,0,330+j*12,j<2?b:'#0d1c27','#060d11','#070c11'),null,0,.33+j*.102);
  }
  for(let j=0;j<70;j++){
   let x=r()*480,y=165+r()*147,w=20+100*r();
   shape('M'+x+' '+y+'q'+w/2+' -5 '+w+' -4q-20 5 -'+w+' 4',a,null,0,.014+r()*.049)
  }
  for(let j=0;j<180;j++){let x=r()*480,y=60+r()*274;e(x,y,r()*1.45,r()<.5?a:g,null,0,r()*.45)}
  p.fillStyle=grad(0,304,0,389,'#06090d00','#06090df4');p.fillRect(0,304,480,85);p.fillStyle='#06090d';p.fillRect(0,389,480,91)
 }
 function ring(){
  for(let j=0;j<kinds.length;j++){
   const mid=-Math.PI/2+(j-(kinds.length-1)/2)*.045, active=j===index;
   arc(240,245,219,mid-.012,mid+.012,active?a:'#ab9f85',active?6:2,active?1:.64);
   if(active)glow(240+219*Math.cos(mid),245+219*Math.sin(mid),14,a,.45)
  }
  for(let s of [-1,1])group(240,240,0,s,1,()=>{
   arc(0,0,224,-.87,.87,g,1.2,.38);
   for(let i=-9;i<=9;i++){
    let u=i*.091;group(0,0,u,1,1,()=>shape('M214 0H220',null,g,i%3===0?2.5:1,.6))
   }
   shape('M177 -14L191 0L177 14',null,f,3.3,.95);
   shape('M175 -7L182 0L175 7',null,g,1.3,.65);
   shape('M79 -165H134',null,grad(75,0,137,0,g,g+'00'),1.6);
   shape('M70 -165l5 -4 5 4 -5 4Z',g);
   shape('M37 176Q64 176 87 165',null,g,1.1,.55)
  });
  e(240,418,28,'#152128',g,1.25,.9);
  for(let y of [-7,7]){
   shape('M225 '+(418+y)+'h30',null,f,2.5);
   e(240+y*.84,418+y,4.3,ink,a,2.7)
  }
 }
 function swoosh(x,y,rot,rad,col,width,alpha){
  group(x,y,rot,rad,rad,()=>{shape('M-1 .12C-.97 -.66 .04 -1.21 1 -.24 C.09 -1.07 -.77 -.63 -1 .12',col,null,0,alpha);
    for(let j=0;j<13;j++)arc(.02,.53,.98+r()*.29,3.5+r()*.5,4.82+r()*.8,col,width*r()/rad,alpha*r()*.72)
  })
 }
 function wing(){
   for(let side of [-1,1])group(0,0,side===1?-.06:.04,side,1,()=>{
     shape('M-4 4 Q24 -33 64 -43 L137 -92 Q124 -50 95 -25 Q61 3 18 31L-4 21Z',d,g,2);
     for(let i=0;i<9;i++){
       let x=137-i*6.5,y=-92+i*16-(i>5?(i-5)*3:0);
       shape('M4 10 Q52 '+(-30+i*8)+' '+x+' '+y+' Q'+(x-12)+' '+(y+33)+' 15 '+(i*5+4)+'Z',grad(15,0,x,y,d,b,a,f),ink,1.6)
     }
     for(let i=0;i<5;i++){
       group(13,i*7-4,-.46+i*.1,1,1,()=>shape('M-4 0L73 -9L51 3L12 12Z',grad(0,0,70,0,b,d,g),f,1.2))
     }
     shape('M4 -8L44 -40L80 -46L54 -32L29 -11L14 19Z',g,ink,1);
   })
   shape('M-18 19L-35 81L-9 69L0 89L12 70L37 80L17 11Z',grad(0,0,0,94,ink,b,a),g,2);
   shape('M-27 -7 L-10 -39 L12 -40 L30 -24 L14 26 L0 66 L-23 13Z',grad(-18,0,23,0,ink,b,d),f,2.1);
   shape('M-17 -5L0 24L20 -9L0 46Z',g);
   shape('M-21 -14Q-12 -52 19 -38 L33 -28L13 -27L2 -13L-4 -2Z',f);
   shape('M3 -30L20 -27L8 -22Z',ink);shape('M18 -26Q35 -31 31 -14L23 -18L12 -20Z',g);
   star(8,-26,5,a);
 }
 function fist(){
  group(0,-4,-.25,1,1,()=>{
   shape('M-52 -23L47 -29L49 48L36 77L-42 77L-50 35Z',grad(-55,0,55,0,b,ink,d,b),g,3);
   for(let i=0;i<4;i++)group(-49+i*32,-53+Math.abs(i-1.3)*8,.04*i,1,1,()=>{
     shape('M-15 0L-11 -17L7 -20L15 -13L15 31L6 41L-11 36Z',grad(-17,0,18,0,ink,b,g,d,ink),f,2);
     shape('M-10 10L1 18L11 9M-9 23L0 30L10 22',null,g,2)
   });
   shape('M-55 23L-72 9L-71 -9L-57 -19L-10 -8L1 5L-10 20L-32 16L-34 39Z',grad(-40,-25,-39,33,g,b,d),f,3)
   shape('M-47 38L-2 55L48 36L48 76L0 92L-47 75Z',grad(-48,0,51,0,g,d,ink,b,f),g,2.5)
   shape('M-19 58L0 41L20 57L0 79Z',d,g,2.4);star(0,59,15,a)
  })
 }
 function weapon(x,y,ang,s=1,kind='sword'){
  group(x,y,ang,s,s,()=>{
    let spear=kind==='spear',short=kind==='saber';
    const edge=short?'M-9 28Q-22 -58 16 -105Q10 -57 11 28Z':spear?'M-3 12L-14 -60L0 -128L14 -60L3 15Z':'M-8 28L-7 -92L0 -115L7 -92L8 28Z';
    shape(edge,grad(-10,0,10,0,b,h,f,d,a),f,1.25);
    shape('M0 -100V26',null,ink,1.1,.55);
    shape(spear?'M-4 0H4V154H-4Z':'M-6 29H6V85H-6Z',grad(-7,0,7,0,a,ink,g),g,1.1);
    if(!spear){
     shape('M-36 20L-26 32L-8 36L0 43L7 36L26 32L36 20L13 25L0 20L-13 25Z',grad(-30,0,30,0,g,d,f,b,g),g,1.8)
     for(let j=0;j<6;j++)shape('M-5 '+(38+7*j)+'l10 7',null,f,1.4)
     shape('M-9 78L0 94L9 78Z',g);
     e(0,30,4,a,ink,1.4)
    }else{
     shape('M0 -18 Q-66 -22 -80 24 Q-61 4 -40 17L-64 26Q-15 16 0 -6Z','#c14827',g,1.4);
     for(let j=0;j<3;j++)shape('M-8 '+(-14+4*j)+'H8',null,g,2)
    }
    star(short?9:4,-78,10,h)
  })
 }
 function dart(){
   for(let j=0;j<29;j++){
    let u=j*.172+.75,x=104*Math.cos(u),y=62*Math.sin(u);
    group(x,y,Math.atan2(62*Math.cos(u),-104*Math.sin(u)),1,1,()=>{
      e(0,0,12,d,g,2.4,1,j%2?3:6);shape('M-9 -2H6',null,f,1)
    })
   }
   group(0,0,.94,1,1,()=>{
     shape('M0 -136L26 -26L8 -41L0 8L-8 -41L-26 -26Z',grad(-19,0,24,0,b,h,ink,g,d),f,2);
     e(0,7,9,null,g,4);shape('M0 16Q-67 64 19 94Q63 110 62 138Q96 92 18 67Q-12 57 0 16Z','#a43522',g,1.6)
   })
 }
 function umbrella(){
  group(0,-9,-.17,1,.81,()=>{
   e(0,0,102,grad(-70,-80,65,85,f,a,b,d),f,2)
   for(let i=0;i<28;i++)group(0,0,TAU*i/28,1,1,()=>{
    shape('M0 0L-11 -101L0 -97Z',d,null,0,.32)
    shape('M0 0L0 -105',null,d,1.1,.7);e(0,-104,2.1,f)
    shape('M-9 -87Q0 -78 10 -87',null,f,1.4)
   })
   e(0,0,57,null,g,1.3);e(0,0,68,null,d,1.3)
   for(let j=0;j<7;j++)group(0,0,j*TAU/7,1,1,()=>shape('M0 -12 Q-24 -34 0 -48Q21 -32 0 -12',b,f,1.7))
   e(0,0,12,ink,g,2);e(0,0,6,g)
  })
  shape('M0 -10Q59 66 90 26Q121 -2 130 18Q111 9 100 49Q74 78 27 32Z','#812149',g,1.4)
  for(let i=0;i<18;i++)group((r()-.5)*278,(r()-.5)*166,r()*6,1,1,()=>shape('M-6 0Q1 -7 7 0Q0 4 -6 0',f))
 }
 function fan(){
  group(0,57,-.1,1,1,()=>{
   for(let i=-7;i<=7;i++)group(0,0,i*.158,1,1,()=>{
    shape('M-4 -44L-11 -135Q0 -141 11 -135L4 -44Z',grad(-11,-115,10,-112,b,a,b,d),g,1.2);
    shape('M-3 12L0 -113L4 12Z',grad(-2,0,3,0,d,g,ink),f,.9);
    shape('M-10 -124L0 -113L10 -124M-7 -89L0 -79L7 -89',null,f,1.4);
    if(i%2===0)star(0,-126,6,f)
   })
   shape('M0 0Q5 45 49 19Q89 -2 104 26Q69 17 54 35 Q19 59 0 0Z',grad(0,0,82,30,g,b,a),g,1.4);
   e(0,0,10,d,g,2);e(0,0,4,a);
  })
 }
 function blade(){
  group(0,2,.84,1,1,()=>{
   shape('M-16 29Q-25 -92 23 -138Q2 -83 8 29Z',grad(-20,0,12,0,f,a,d,b,g),f,2);
   shape('M-11 19Q-14 -68 16 -120',null,f,1.8);
   shape('M-6 28H6V112L0 125L-6 112Z',d,g,2);
   for(let j=0;j<8;j++)shape('M-5 '+(41+9*j)+'l10 7',null,f,1.6);
   shape('M-41 13L-26 38L0 42L25 35L39 13L13 26L0 17L-14 25Z',grad(-35,0,38,0,g,d,a,b,g),f,2);
   star(0,31,10,g);star(5,-95,15,h)
  })
 }
 function brush(){
  shape('M-108 42Q-43 -58 81 -37Q-37 -77 -108 42 M93 -9Q36 63 -85 48Q44 98 93 -9',a,null,0,.55);
  group(0,-2,.93,1,1,()=>{
   shape('M-6 -136L6 -136L11 54L-11 54Z',grad(-11,0,11,0,g,b,ink,g),f,1.6);
   for(let y of [-128,-120,-113,23,32,49])shape('M-9 '+y+'h18',null,g,3);
   shape('M-11 55Q-34 93 5 135Q-1 120 14 99Q28 77 11 55Z',grad(0,55,0,113,h,g,a,d,ink),g,1.8);
   shape('M0 57Q-11 76 2 108 M11 60Q15 81 8 89',null,b,1.3);
   star(0,16,12,a)
  })
  for(let i=0;i<22;i++)group((r()-.5)*220,(r()-.5)*134,r()*6,1,1,()=>shape('M-6 0Q1 -7 7 0Q0 4 -6 0',index===23?'#ffb4a4':f))
 }
 if(mode==='fx'){
  group(240,240,0,1,1,()=>{
   for(let j=0;j<4;j++)swoosh(0,0,j*1.57,130+r()*35,j%2?a:g,2,.88);
   for(let j=0;j<100;j++)group(0,0,r()*TAU,1,1,()=>{
    const x=60+r()*125;
    shape('M'+x+' 0l'+(9+36*r())+' -5L'+x+' 3Z',r()<.6?a:f,null,0,r()*.93)
   })
   glow(0,0,137,a,.6);star(0,0,96,h);
  })
 }else{
  base();
  let icon=mode==='icon';
  group(240,icon?240:254,0,icon?1.44:1.065,icon?1.44:1.065,()=>{
   swoosh(0,0,-.34,132,a,1.6,.78);swoosh(1,0,2.86,144,g,1.2,.64);
   if(k===0)wing();if(k===1)fist();
   if(k===2)for(let j of [-4,4,-3,3,-2,2,-1,1,0])group(0,62,j*.275,1,1,()=>weapon(0,-77,0,.75-Math.abs(j)*.057))
   if(k===3){weapon(-8,0,.858,1.16);star(50,-65,16,h)}
   if(k===4){shape('M-59 -85L-16 -70L-53 -24L4 -27L-35 32 M49 77L74 33L50 33L77 -18',null,a,3);weapon(3,-6,.893,1,'spear')}
   if(k===5)dart();
   if(k===6){weapon(-9,3,-.77,1.12,'saber');weapon(9,3,.77,1.12,'saber');star(0,15,18,f)}
   if(k===7)umbrella();
   if(k===8)fan();if(k===9)blade();if(k===10)brush();
   for(let j=0;j<23;j++){let u=r()*TAU,R=100+r()*35;star(Math.cos(u)*R,Math.sin(u)*R*.78,2+r()*5,r()<.6?g:a)}
  });
  if(!icon)ring();
 }
 return board
}
for(let k=0;k<kinds.length;k++)for(let mode of ['art','fx'])fs.writeFileSync(path.join(out,mode+'_'+k+'.png'),draw(k,mode).toBuffer('image/png'));
fs.writeFileSync(path.join(__dirname,'../AppScope/resources/base/media/app_icon.png'),draw(0,'icon').toBuffer('image/png'));
