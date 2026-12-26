import { media } from '@kit.MediaKit';
import { audio } from '@kit.AudioKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { vibrator } from '@kit.SensorServiceKit';
import { MOVES } from '../core/Punch';

const SOUND_COUNT: number = MOVES.length * 2;

function soundFile(index: number): string {
  return 'move' + (index % MOVES.length) + (index < MOVES.length ? '_0.wav' : '_1.wav');
}

export class CombatAudio {
  private pool: media.SoundPool | undefined = undefined;
  private ids: number[] = [];
  private decoded: number[] = [];
  private pendingHeavy: boolean = false;
  private stream: number[] = [];
  private opened: string[] = [];
  private context: common.UIAbilityContext | undefined = undefined;
  private loading: boolean = false;
  private slowTimer: number = -1;
  private epoch: number = 0;
  private round: number = 0;
  private notify: (value: number) => void = (value: number): void => {};
  private pendingTone: number = -1;
  private pendingLevel: number = 0;
  private pendingAt: number = 0;
  private ready: boolean = false;

  async open(ctx: common.UIAbilityContext, update: (phase: number) => void): Promise<void> {
    if (this.loading || this.ready) {
      return;
    }
    this.context = ctx;
    this.notify = update;
    this.loading = true;
    this.notify(0);
    const id = ++this.epoch;
    this.slowTimer = setTimeout(() => {
      if (id === this.epoch && !this.ready) {
        this.failed('decode timeout');
      }
    }, 15000);
    try {
      let pool: media.SoundPool;
      if (canIUse('SystemCapability.Multimedia.Audio.Core') &&
        canIUse('SystemCapability.Multimedia.Media.Core') &&
        canIUse('SystemCapability.Multimedia.Media.SoundPool')) {
        pool = await media.createSoundPool(9, {
          usage: audio.StreamUsage.STREAM_USAGE_MUSIC, rendererFlags: 0
        });
      } else {
        this.failed('sound pool unavailable');
        return;
      }
      if (id !== this.epoch) {
        await pool.release();
        return;
      }
      this.pool = pool;
      pool.on('playFinishedWithStreamId', (streamId: number) => {
        if (id === this.epoch) {
          const slot = this.stream.indexOf(streamId);
          if (slot >= 0) {
            this.stream[slot] = 0;
          }
        }
      });
      pool.on('loadComplete', (soundId: number) => {
        if (id !== this.epoch) {
          return;
        }
        this.decoded.push(soundId);
        this.checkReady();
      });
      pool.on('error', (error: BusinessError) => {
        if (id === this.epoch) {
          this.failed('media ' + error.code);
        }
      });
      for (let i = 0; i < SOUND_COUNT; i++) {
        const fileName = soundFile(i);
        const fd = ctx.resourceManager.getRawFdSync(fileName);
        this.opened.push(fileName);
        const soundId = await pool.load(fd.fd, fd.offset, fd.length);
        if (id !== this.epoch) {
          return;
        }
        if (soundId <= 0) {
          this.failed('invalid sound id');
          return;
        }
        this.ids.push(soundId);
        // Some devices report loadComplete before the Promise continuation.
        this.checkReady();
      }
    } catch (err) {
      if (id === this.epoch) {
        this.failed('load ' + (err as BusinessError).code);
      }
    }
  }

  private checkReady(): void {
    if (!this.loading || this.ids.length !== SOUND_COUNT) {
      return;
    }
    for (let i = 0; i < this.ids.length; i++) {
      if (this.decoded.indexOf(this.ids[i]) < 0) {
        return;
      }
    }
    clearTimeout(this.slowTimer);
    this.slowTimer = -1;
    this.closeDescriptors();
    this.loading = false;
    this.ready = true;
    this.notify(1);
    if (this.pendingTone >= 0 && Date.now() - this.pendingAt < 350) {
      this.play(this.pendingTone, this.pendingLevel, this.pendingHeavy);
    }
    this.pendingTone = -1;
  }

  play(tone: number, level: number, heavy: boolean): void {
    if (this.loading) {
      this.pendingTone = tone;
      this.pendingHeavy = heavy;
      this.pendingLevel = level;
      this.pendingAt = Date.now();
      return;
    }
    if (!this.ready || this.pool === undefined || tone < 0 || tone >= MOVES.length) {
      return;
    }
    const pool = this.pool;
    const id = this.epoch;
    
    const index = tone + (heavy ? MOVES.length : 0);
    this.hush();
    const active = this.round;
    const params: media.PlayParameters = {
      loop: 0, leftVolume: level, rightVolume: level, priority: 1
    };
    try {
      pool.play(this.ids[index], params).then((streamId: number) => {
        if (id !== this.epoch) {
          return;
        }
        if (active !== this.round) {
          pool.stop(streamId).catch(() => {});
          return;
        }
        this.stream[index] = streamId;
      }).catch((error: BusinessError) => {
        if (id === this.epoch && active === this.round) {
          this.failed('play ' + error.code);
        }
      });
    } catch (err) {
      this.failed('play exception');
    }
  }

  hush(): void {
    this.pendingTone = -1;
    this.round++;
    const pool = this.pool;
    if (pool !== undefined) {
      for (let i = 0; i < this.stream.length; i++) {
        const handle = this.stream[i];
        if (handle > 0) {
          try {
            pool.stop(handle).catch(() => {});
          } catch (err) {
            // The short sound may have already finished.
          }
        }
      }
    }
    this.stream = [];
  }

  private closeDescriptors(): void {
    const ctx = this.context;
    if (ctx !== undefined) {
      for (let i = 0; i < this.opened.length; i++) {
        try {
          ctx.resourceManager.closeRawFdSync(this.opened[i]);
        } catch (err) {
          console.warn('WristWuxia: resource already closed');
        }
      }
    }
    this.opened = [];
  }

  private failed(message: string): void {
    console.error('WristWuxia: ' + message);
    this.close();
    this.notify(-1);
  }

  close(): void {
    this.epoch++;
    this.round++;
    clearTimeout(this.slowTimer);
    this.slowTimer = -1;
    this.loading = false;
    this.ready = false;
    this.pendingTone = -1;
    const pool = this.pool;
    this.pool = undefined;
    if (pool !== undefined) {
      try {
        pool.release().catch(() => {});
      } catch (err) {
        console.warn('WristWuxia: media released');
      }
    }
    this.closeDescriptors();
    this.ids = [];
    this.stream = [];
    this.decoded = [];
    this.pendingHeavy = false;
    this.context = undefined;
  }
}

export function haptic(strength: number): void {
  try {
    vibrator.startVibration({
      type: 'time', duration: Math.round(14 + 26 * strength)
    }, { usage: 'touch', id: 0, deviceId: -1 }).catch(() => {
      console.warn('WristWuxia: vibration unavailable');
    });
  } catch (err) {
    // Optional feedback. Sound and visual feedback must keep working without a motor.
  }
}
