import { sensor } from '@kit.SensorServiceKit';
import { PunchDetector, Strike } from '../core/Punch';

export class WatchSensor {
  private live: boolean = false;
  private detector: PunchDetector = new PunchDetector();
  private level: number = 1;
  private blockedUntil: number = 0;
  private timer: number = -1;
  private onStrike: (hit: Strike) => void = (hit: Strike): void => {};
  private onStatus: (available: boolean) => void = (available: boolean): void => {};
  private reported: boolean = false;

  private receive = (point: sensor.AccelerometerResponse): void => {
    if (!this.live) {
      return;
    }
    if (!this.reported) {
      this.reported = true;
      clearTimeout(this.timer);
      this.onStatus(true);
    }
    const wall = Date.now();
    if (wall < this.blockedUntil) {
      return;
    }
    const ms = point.timestamp > 0 ? point.timestamp / 1000000 : wall;
    const result = this.detector.sample(point.x, point.y, point.z, ms, this.level);
    if (result !== null) {
      this.onStrike(result);
    }
  };

  start(level: number, onStrike: (hit: Strike) => void, onStatus: (available: boolean) => void): void {
    this.stop();
    this.onStrike = onStrike;
    this.onStatus = onStatus;
    this.reported = false;
    this.level = level;
    this.live = true;
    this.timer = setTimeout(() => {
      if (this.live && !this.reported) {
        this.onStatus(false);
      }
    }, 1800);
    try {
      sensor.on(sensor.SensorId.ACCELEROMETER, this.receive, { interval: 10000000 });
    } catch (err) {
      this.stop();
      this.onStatus(false);
    }
  }

  quietFor(ms: number): void {
    this.blockedUntil = Date.now() + ms;
    this.detector.reset();
  }

  stop(): void {
    clearTimeout(this.timer);
    this.timer = -1;
    if (this.live) {
      this.live = false;
      try {
        sensor.off(sensor.SensorId.ACCELEROMETER, this.receive);
      } catch (err) {
        console.warn('WristWuxia: sensor inactive');
      }
    }
    this.detector.reset();
    this.blockedUntil = 0;
  }
}
