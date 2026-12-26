export const MOVES: string[] = [
  '青翼垂天', '破空裂月', '一斩绛天', '万剑归宗', '游羽青穹',
  '飞霜点雪', '龙腾九霄', '白泽问灵', '戍魂丹心', '英魂照骨',
  '龙战玄黄', '骥跃长风', '腾蛟藏枢', '一雷惊蛰', '鱼龙焰舞',
  '霓裳徊天', '妙音千啭', '蝶舞飞花', '琼枝玉鲸', '蝶引寒星',
  '鸣鹤赴云', '青鸾望月', '赤焰其华', '清荷卷梦', '煞面山君'
];

export class Strike {
  strength: number = 0;
  constructor(strength: number) {
    this.strength = strength;
  }
}

// A short, coherent impulse is enough. The wrist need not return to its original
// position. Gravity adapts slowly compared to the launch phase of a quick punch.
export class PunchDetector {
  private time: number = -1;
  private warm: number = 0;
  private next: number = 0;
  private gx: number = 0;
  private gy: number = 0;
  private gz: number = 0;
  private px: number = 0;
  private py: number = 0;
  private pz: number = 0;
  private peak: number = 0;
  private start: number = -1;
  private count: number = 0;
  private impulse: number = 0;
  private latched: boolean = false;
  private rest: number = 0;

  private clearBurst(): void {
    this.peak = 0;
    this.start = -1;
    this.count = 0;
    this.impulse = 0;
  }

  reset(): void {
    this.time = -1;
    this.latched = false;
    this.next = 0;
    this.rest = 0;
    this.clearBurst();
  }

  sample(x: number, y: number, z: number, ms: number, level: number): Strike | null {
    if (!Number.isFinite(ms + x + y + z) || ms < 0) {
      return null;
    }
    if (this.time < 0 || ms < this.time || ms - this.time > 220) {
      this.reset();
      this.time = ms;
      this.warm = ms + 145;
      this.gx = x;
      this.gy = y;
      this.gz = z;
      return null;
    }
    const dt = ms - this.time;
    if (dt < 3) {
      return null;
    }
    this.time = ms;
    const f = 1 - Math.exp(-dt / 115);
    this.gx += (x - this.gx) * f;
    this.gy += (y - this.gy) * f;
    this.gz += (z - this.gz) * f;
    const dx = x - this.gx;
    const dy = y - this.gy;
    const dz = z - this.gz;
    const a = Math.sqrt(dx * dx + dy * dy + dz * dz);
    const threshold = level === 0 ? 10.8 : (level === 2 ? 4.6 : 6.8);
    if (ms < this.warm) {
      return null;
    }
    if (this.latched) {
      this.rest = a < threshold * 0.56 ? this.rest + dt : 0;
      if (ms < this.next || (this.rest < 38 && ms < this.next + 310)) {
        return null;
      }
      this.latched = false;
    }
    if (this.start >= 0 && (ms - this.start > 145 || a < threshold * 0.45 ||
      dx * this.px + dy * this.py + dz * this.pz < 0.25 * this.peak * a)) {
      this.clearBurst();
    }
    if (this.start < 0) {
      if (a < threshold * 0.82) {
        return null;
      }
      this.start = ms;
    }
    if (a > this.peak) {
      this.peak = a;
      this.px = dx;
      this.py = dy;
      this.pz = dz;
    }
    this.count++;
    this.impulse += Math.min(dt, 21) * Math.min(a, threshold * 2);
    if (this.peak < threshold || this.count < 2 || ms - this.start < 17 ||
      this.impulse < threshold * 31) {
      return null;
    }
    const power = Math.min(1, 0.32 + (this.peak - threshold) / 13);
    this.latched = true;
    this.rest = 0;
    this.next = ms + 410;
    this.clearBurst();
    return new Strike(power);
  }
}

export function moveIndex(current: number, delta: number): number {
  return ((current + delta) % MOVES.length + MOVES.length) % MOVES.length;
}

export function volumeFor(force: number, setting: number): number {
  return [0.32, 0.63, 0.94][setting] * (0.62 + 0.38 * Math.min(1, Math.max(0, force)));
}
