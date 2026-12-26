// Run on Node.js 24. These are test doubles, not physical sensor or speaker tests.
import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';

const main = new URL('../entry/src/main/', import.meta.url);
async function load(path, mocks = {}) {
  const src = readFileSync(new URL('ets/' + path + '.ets', main), 'utf8')
    .replace(/^import [^;]+;/gm, '');
  const prefix = 'const {' + Object.keys(mocks).join(',') + '} = globalThis.watchMocks;\n';
  globalThis.watchMocks = mocks;
  const mod = await import('data:text/javascript;base64,' + Buffer.from(prefix + stripTypeScriptTypes(src)).toString('base64'));
  delete globalThis.watchMocks;
  return mod;
}
const { MOVES, moveIndex } = await load('core/Punch');
const deviceInfo = { sdkApiVersion: 26 };
class GestureHandlingResolution { constructor(isConsumed) { this.isConsumed = isConsumed; } }
class NoneActionProposal {}
const { ArtsGestures } = await load('platform/ArtsGestures', {
  deviceInfo, GestureHandlingResolution, NoneActionProposal, OperateIntention: { SLIDE_FORWARD: 1 }
});
let enabled = false, monitor, changes = 0, tone = 0;
const controller = {
  registerMonitor(cb) { assert.equal(monitor, undefined); monitor = cb; },
  unregisterMonitor(cb) { assert.equal(cb, monitor); monitor = undefined; },
  enableSmartTapAndSlideGestures(on) { enabled = on; }
};
const ui = { getSmartGestureController: () => controller };
const gestures = new ArtsGestures();
const advance = () => { changes++; tone = moveIndex(tone, 1); };
assert.equal(gestures.start(ui, advance), true);
assert.equal(gestures.start(ui, advance), true);
assert.equal(enabled, true);
for (const operateIntention of [0, 2]) assert.equal(monitor({ operateIntention }).isConsumed, false);
assert.equal(changes, 0);
for (let i = 1; i <= MOVES.length; i++) {
  const res = monitor({ operateIntention: 1 });
  assert.equal(res.isConsumed, true);
  assert.ok(res.selectedProposal instanceof NoneActionProposal);
  assert.equal(tone, i % MOVES.length);
  assert.equal(changes, i);
}
const stale = monitor;
gestures.stop();
assert.equal(enabled, false);
assert.equal(monitor, undefined);
assert.equal(stale({ operateIntention: 1 }).isConsumed, false);
deviceInfo.sdkApiVersion = 20;
assert.equal(gestures.start(ui, advance), false);
assert.equal(monitor, undefined);

const names = [], open = new Set(), listeners = {}, played = [], stopped = [];
const recordings = new Set();
const pool = {
  on(event, cb) { listeners[event] = cb; },
  async load(fd, offset, len) {
    assert.ok(len > 44);
    if (fd % 2 === 0) listeners.loadComplete(fd);
    else setTimeout(() => listeners.loadComplete(fd), 0);
    return fd;
  },
  async play(id) { played.push(id); return played.length; },
  async stop(id) { stopped.push(id); },
  async release() {}
};
const { CombatAudio } = await load('platform/CombatAudio', {
  audio: { StreamUsage: { STREAM_USAGE_MUSIC: 1 } }, media: { createSoundPool: async () => pool },
  canIUse: () => true, MOVES
});
const ctx = { resourceManager: {
  getRawFdSync(name) {
    const bytes = readFileSync(new URL('resources/rawfile/' + name, main));
    assert.equal(bytes.toString('ascii',0,4), 'RIFF');
    assert.equal(bytes.toString('ascii',8,12), 'WAVE');
    assert.equal(bytes.readUInt32LE(4) + 8, bytes.length);
    assert.equal(bytes.readUInt32LE(24), 32000);
    assert.equal(bytes.readUInt16LE(22), 1);
    assert.equal(bytes.readUInt16LE(34), 16);
    assert.equal(bytes.readUInt16LE(20), 1);
    assert.ok(bytes.length > 0.7*64000 && bytes.length <= 5.1*64000);
    recordings.add(createHash('sha256').update(bytes).digest('hex'));
    let onset = 0, peak = 0;
    for (let k = 44; k < bytes.length; k += 2) {
      const v = Math.abs(bytes.readInt16LE(k));
      if (k < 44 + 0.08 * 64000) onset = Math.max(onset, v);
      peak = Math.max(peak, v);
    }
    assert.ok(onset > 600 && peak < 30500, name);
    names.push(name); open.add(name);
    return { fd: names.length, offset: 0, length: bytes.length };
  },
  closeRawFdSync(name) { assert.equal(open.delete(name), true); }
}};
const sound = new CombatAudio();
const phases = [];
await sound.open(ctx, p => phases.push(p));
await new Promise(resolve => setTimeout(resolve, 20));
assert.deepEqual(phases, [0,1]);
assert.equal(open.size, 0);
assert.equal(new Set(names).size, 50);
assert.equal(recordings.size, 50);
const page = readFileSync(new URL('ets/pages/Index.ets', main),'utf8');
assert.ok(page.includes('this.switchMove(1)'));
assert.ok(page.includes('this.openPicker()'));
assert.ok(page.includes("prefs.getSync('videoMove', 0)"));
assert.ok(page.includes('ForEach(MOVES,'));
for (let i = 0; i < MOVES.length; i++) {
  for (let j = 0; j < 4; j++) {
    sound.play(i,.5,j%2===1);
    await Promise.resolve();
    assert.equal(names[played.at(-1)-1], 'move' + i + '_' + (j%2) + '.wav');
    listeners.playFinishedWithStreamId(played.length);
  }
  for (let layer of ['art','fx']) {
    const png = readFileSync(new URL('resources/base/media/' + layer + '_' + i + '.png',main));
    assert.ok(page.includes('app.media.' + layer + '_' + i + "'"));
    assert.equal(png.readUInt32BE(16),512);
    assert.equal(png.readUInt32BE(20),512);
  }
}
sound.hush();
assert.equal(stopped.length,0);
sound.play(0,.5,true);
await Promise.resolve();
sound.hush();
assert.deepEqual(stopped,[played.length]);
sound.close();
console.log('通过：25 档手势循环、退出与兼容处理、50 段独立录音、轻重出招与停止、50 个图层。');
