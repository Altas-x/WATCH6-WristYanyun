import {readFileSync} from 'node:fs';
import {stripTypeScriptTypes} from 'node:module';
import assert from 'node:assert/strict';
const src=readFileSync(new URL('../entry/src/main/ets/core/Punch.ets',import.meta.url),'utf8');
const {PunchDetector,moveIndex,volumeFor,MOVES}=await import('data:text/javascript;base64,'+Buffer.from(stripTypeScriptTypes(src)).toString('base64'));
function detect(dt,level,sample,count=2000){
  const d=new PunchDetector(),hits=[];
  for(let ms=0;ms<=count;ms+=dt){
    const h=d.sample(...sample(ms),ms,level);
    if(h)hits.push({ms,power:h.strength});
  }
  return hits;
}
const halfSine=(t,len)=>t>=0&&t<len?Math.sin(Math.PI*t/len):0;
const impulse=(t,amp)=>amp*(halfSine(t,98)-.96*halfSine(t-113,100)-.65*halfSine(t-242,115)+.54*halfSine(t-360,92));
const punch=(amp,axis=0,starts=[410])=>t=>{
  const a=[0,0,9.81];
  for(const start of starts)a[axis]+=impulse(t-start,amp);
  return a;
};
for(const dt of [8,10,16,20,25,32,40]){
  assert.equal(detect(dt,2,t=>[.35*Math.cos(t*.15),1,9.5+.17*Math.sin(.25*t)]).length,0);
  assert.equal(detect(dt,1,t=>[0,9.81*Math.sin(t*.0018),9.81*Math.cos(t*.0018)]).length,0);
  assert.equal(detect(dt,1,t=>[3.9*Math.sin(t*.011),0,9.81]).length,0);
  for(let ax=0;ax<3;ax++){
    const hits=detect(dt,1,punch(21,ax));
    assert.equal(hits.length,1,'One punch with recovery, step '+dt+', axis '+ax);
    assert.ok(hits[0].ms>=410 && hits[0].ms<=520);
    const again=detect(dt,1,punch(21,ax,[410,1120,1860]),2700);
    assert.equal(again.length,3);
  }
  console.log('三轴、单拳收拳、连续三拳、静止与抬腕通过',dt+'ms');
}
assert.equal(detect(10,2,t=>[t===480?34:0,0,9.81]).length,0);
assert.equal(detect(10,0,punch(9)).length,0);
assert.equal(detect(10,2,punch(9)).length,1);
assert.ok(detect(10,1,punch(11))[0].power<detect(10,1,punch(24))[0].power);
for (const n of [0,1,2]) assert.ok(volumeFor(.2,n)<volumeFor(.88,n)&&volumeFor(1,n)<=1);
assert.equal(MOVES.length,25);
assert.equal(new Set(MOVES).size,25);
assert.equal(MOVES[0],'青翼垂天');
assert.equal(moveIndex(0,-1),24);
assert.equal(moveIndex(24,1),0);
console.log('灵敏度、力度、循环切换通过');
