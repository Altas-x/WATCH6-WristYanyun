import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { systemDateTime } from '@kit.BasicServicesKit';
import { Strike, MOVES, moveIndex, volumeFor } from '../core/Punch';
import { CombatAudio, haptic } from '../platform/CombatAudio';
import { WatchSensor } from '../platform/WatchSensor';
import { ArtsGestures } from '../platform/ArtsGestures';

const IMAGES: Resource[] = [
  $r('app.media.art_0'), $r('app.media.art_1'), $r('app.media.art_2'), $r('app.media.art_3'),
  $r('app.media.art_4'), $r('app.media.art_5'), $r('app.media.art_6'), $r('app.media.art_7'),
  $r('app.media.art_8'), $r('app.media.art_9'), $r('app.media.art_10'), $r('app.media.art_11'),
  $r('app.media.art_12'), $r('app.media.art_13'), $r('app.media.art_14'), $r('app.media.art_15'),
  $r('app.media.art_16'), $r('app.media.art_17'), $r('app.media.art_18'), $r('app.media.art_19'),
  $r('app.media.art_20'), $r('app.media.art_21'), $r('app.media.art_22'), $r('app.media.art_23'),
  $r('app.media.art_24')
];
const FLARES: Resource[] = [
  $r('app.media.fx_0'), $r('app.media.fx_1'), $r('app.media.fx_2'), $r('app.media.fx_3'),
  $r('app.media.fx_4'), $r('app.media.fx_5'), $r('app.media.fx_6'), $r('app.media.fx_7'),
  $r('app.media.fx_8'), $r('app.media.fx_9'), $r('app.media.fx_10'), $r('app.media.fx_11'),
  $r('app.media.fx_12'), $r('app.media.fx_13'), $r('app.media.fx_14'), $r('app.media.fx_15'),
  $r('app.media.fx_16'), $r('app.media.fx_17'), $r('app.media.fx_18'), $r('app.media.fx_19'),
  $r('app.media.fx_20'), $r('app.media.fx_21'), $r('app.media.fx_22'), $r('app.media.fx_23'),
  $r('app.media.fx_24')
];
const ACCENTS: string[] = [
  '#69F2DA', '#95DBFF', '#FF9490', '#FFD389', '#95DBFF',
  '#95DBFF', '#FFB062', '#69F2DA', '#FFD389', '#CFB7FF',
  '#CFB7FF', '#FFD389', '#69F2DA', '#CFB7FF', '#FFB062',
  '#FFADD6', '#69F2DA', '#FFADD6', '#69F2DA', '#CFB7FF',
  '#FFD389', '#95DBFF', '#FF966E', '#69F2DA', '#FF966E'
];
const SCHOOLS: string[] = [
  '天志垂象 · 百淬', '积矩九剑 · 断霄', '积矩九剑', '无名剑法',
  '无名剑法 · 乾象', '九曲惊神枪', '无名枪法', '无名枪法 · 乾象',
  '嗟夫刀法', '八方风雷枪', '斩雪刀法', '十方破阵',
  '千机索天 · 百淬', '泥犁三垢', '粟子游尘', '醉梦游春',
  '粟子行云', '明川药典', '明川药典 · 露华', '千香引魂蛊',
  '文动霓裳 · 思弦', '九重春色', '九重春色 · 炎炀', '青山执笔',
  '悬身拳法 · 焚阙'
];
const LEVELS: string[] = ['低', '中', '高'];

function nowMs(): number {
  return systemDateTime.getUptime(systemDateTime.TimeType.ACTIVE);
}

@Entry
@Component
struct Index {
  @State move: number = 0;
  @State volume: number = 1;
  @State sensitivity: number = 1;
  @State vibrate: boolean = true;
  @State settings: boolean = false;
  @State picking: boolean = false;
  @State phase: number = 0;
  @State sensorReady: boolean = true;
  @State smartReady: boolean = false;
  @State flash: number = 0;
  @State twist: number = 0;
  @State sizeFactor: number = 1;

  private sound: CombatAudio = new CombatAudio();
  private motion: WatchSensor = new WatchSensor();
  private gestures: ArtsGestures = new ArtsGestures();
  private prefs: preferences.Preferences | undefined = undefined;
  private active: boolean = false;
  private timer: number = -1;
  private lastTrigger: number = -1000;
  private lastSlide: number = -1000;

  private host(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  aboutToAppear(): void {
    try {
      const prefs = preferences.getPreferencesSync(this.host(), { name: 'wuxia' });
      this.prefs = prefs;
      // The old eight positions do not match these moves. Migrate only the preferences.
      this.move = moveIndex(prefs.getSync('videoMove', 0) as number, 0);
      this.volume = prefs.getSync('volume', 1) as number;
      this.sensitivity = prefs.getSync('sensitivity', 1) as number;
      this.vibrate = prefs.getSync('vibrate', true) as boolean;
    } catch (err) {
      console.warn('WristWuxia: defaults');
    }
  }

  private save(): void {
    const prefs = this.prefs;
    if (prefs === undefined) {
      return;
    }
    try {
      prefs.putSync('videoMove', this.move);
      prefs.putSync('volume', this.volume);
      prefs.putSync('sensitivity', this.sensitivity);
      prefs.putSync('vibrate', this.vibrate);
      prefs.flush().catch(() => { console.warn('WristWuxia: storage write failed'); });
    } catch (err) {
      console.warn('WristWuxia: preferences unavailable');
    }
  }

  private loadSounds(): void {
    this.sound.open(this.host(), (phase: number) => {
      this.phase = phase;
      if (phase === 1) {
        console.info('WristWuxia: ' + (MOVES.length * 2) + ' sounds ready, ' + MOVES[this.move]);
      }
    });
  }

  private listen(): void {
    if (!this.active || this.settings) {
      return;
    }
    this.smartReady = this.gestures.start(this.getUIContext(), () => {
      if (this.active && !this.settings && nowMs() - this.lastSlide >= 230) {
        this.lastSlide = nowMs();
        this.switchMove(1);
        console.info('WristWuxia: smart slide -> ' + MOVES[this.move]);
      }
    });
    this.motion.start(this.sensitivity, (hit: Strike) => {
      this.trigger(hit.strength, false);
    }, (ok: boolean) => {
      this.sensorReady = ok;
      console.info(ok ? 'WristWuxia: accelerometer ready' : 'WristWuxia: tap only');
    });
  }

  private pause(): void {
    this.gestures.stop();
    this.motion.stop();
    this.stopFlash();
    this.sound.hush();
  }

  onPageShow(): void {
    this.active = true;
    this.loadSounds();
    this.listen();
  }

  onPageHide(): void {
    this.active = false;
    this.pause();
  }

  aboutToDisappear(): void {
    this.active = false;
    this.pause();
    this.sound.close();
  }

  private showSettings(show: boolean): void {
    this.settings = show;
    if (show) {
      this.pause();
    } else {
      this.listen();
    }
  }

  private openPicker(): void {
    if (!this.settings) {
      this.showSettings(true);
    }
    this.picking = true;
  }

  private leavePicker(): void {
    this.picking = false;
    this.showSettings(false);
  }

  onBackPress(): boolean {
    if (this.picking) {
      this.leavePicker();
      return true;
    }
    if (this.settings) {
      this.showSettings(false);
      return true;
    }
    return false;
  }

  private stopFlash(): void {
    if (this.timer !== -1) {
      clearInterval(this.timer);
      this.timer = -1;
    }
    this.flash = 0;
    this.twist = 0;
    this.sizeFactor = 1;
  }

  private trigger(power: number, tapped: boolean): void {
    const start = nowMs();
    if (!this.active || this.settings || start - this.lastTrigger < 170) {
      return;
    }
    this.lastTrigger = start;
    if (tapped) {
      this.motion.quietFor(240);
      if (this.phase < 0) {
        this.loadSounds();
      }
    }
    const heavy = power >= 0.57;
    this.sound.play(this.move, volumeFor(power, this.volume), heavy);
    console.info('WristWuxia: ' + (tapped ? 'tap ' : 'punch ') + MOVES[this.move] + (heavy ? ' heavy' : ' light'));
    if (this.vibrate) {
      haptic(power);
    }
    this.stopFlash();
    this.flash = 0.85;
    this.sizeFactor = 0.58;
    const direction = this.move % 2 === 0 ? 1 : -1;
    this.timer = setInterval(() => {
      const t = (nowMs() - start) / (heavy ? 650 : 460);
      if (t >= 1 || t < 0) {
        this.stopFlash();
        return;
      }
      this.twist = direction * (1 - Math.pow(1 - t, 3)) * 68;
      this.sizeFactor = 0.58 + (1 - Math.exp(-t * 6)) * 0.6;
      this.flash = (1 - t) * (0.76 + 0.22 * Math.cos(16 * t));
    }, 20);
  }

  private switchMove(delta: number): void {
    this.motion.quietFor(260);
    this.stopFlash();
    this.sound.hush();
    this.move = moveIndex(this.move, delta);
    this.save();
    console.info('WristWuxia: move ' + MOVES[this.move]);
  }

  private subtitle(): string {
    if (this.phase < 0) {
      return '轻点重试';
    }
    if (this.phase === 0) {
      return '载入中';
    }
    return this.sensorReady ? SCHOOLS[this.move] : '轻点出招';
  }

  @Builder
  dial() {
    Stack({ alignContent: Alignment.TopStart }) {
      Image(IMAGES[this.move]).width('100%').height('100%').objectFit(ImageFit.Fill)
      if (this.flash > 0) {
        Image(FLARES[this.move]).width('100%').height('100%').objectFit(ImageFit.Fill)
          .opacity(this.flash)
          .rotate({ angle: this.twist })
          .scale({ x: this.sizeFactor, y: this.sizeFactor })
          .hitTestBehavior(HitTestMode.None)
      }
      Text(MOVES[this.move]).fontWeight(FontWeight.Bold).fontColor('#FFECC2')
        .fontSize(16).textAlign(TextAlign.Center).maxLines(1)
        .width('32%').height('10%').position({ x: '34%', y: '10.6%' })
      Text(this.subtitle()).fontColor(ACCENTS[this.move]).fontSize(11).maxLines(1)
        .textAlign(TextAlign.Center).width('57%').height('7%').position({ x: '21.5%', y: '20.7%' })
      Row().width('57%').height('19%').position({ x: '21.5%', y: '8%' })
        .accessibilityText('选择招式').onClick(() => { this.openPicker(); })
      if (this.smartReady) {
        Row().width('55%').height('53%').position({ x: '22.5%', y: '27%' })
          .id('WuxiaStrike')
          .smartGestureShortcut({ action: GestureShortcut.PRIMARY, enabled: true, selectable: false })
          .accessibilityText('施展' + MOVES[this.move]).onClick(() => { this.trigger(0.8, true); })
      } else {
        Row().width('55%').height('53%').position({ x: '22.5%', y: '27%' })
          .accessibilityText('施展' + MOVES[this.move]).onClick(() => { this.trigger(0.8, true); })
      }
      Row().width('22.5%').height('44%').position({ x: '0%', y: '28%' })
        .accessibilityText('上一招').onClick(() => { this.switchMove(-1); })
      Row().width('22.5%').height('44%').position({ x: '77.5%', y: '28%' })
        .accessibilityText('下一招').onClick(() => { this.switchMove(1); })
      Row().width('34%').height('20%').position({ x: '33%', y: '80%' })
        .accessibilityText('设置').onClick(() => { this.showSettings(true); })
    }
    .width('100%').height('100%')
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down || event.type === TouchType.Up) {
        this.motion.quietFor(260);
      }
    })
    .gesture(PanGesture({ direction: PanDirection.Horizontal, distance: 18 })
      .onActionEnd((event: GestureEvent) => {
        if (Math.abs(event.offsetX) >= 18) {
          this.switchMove(event.offsetX < 0 ? 1 : -1);
        }
      }))
  }

  @Builder
  option(label: string, value: string, field: number) {
    Row() {
      Text(label).fontSize(14).fontColor('#F7F2E6')
      Blank()
      Text(value).fontSize(14).fontWeight(FontWeight.Medium).fontColor(ACCENTS[this.move])
    }.width('71%').height('16%').padding({ left: '8%', right: '8%' })
    .backgroundColor('#19272D').borderRadius(30)
    .onClick(() => {
      if (field === 0) {
        this.volume = (this.volume + 1) % 3;
      } else if (field === 1) {
        this.sensitivity = (this.sensitivity + 1) % 3;
      } else {
        this.vibrate = !this.vibrate;
        if (this.vibrate) {
          haptic(0.5);
        }
      }
      this.save();
    })
  }

  @Builder
  controls() {
    Column({ space: 4 }) {
      Text('出招设置').fontSize(15).fontColor('#FFECC2').fontWeight(FontWeight.Medium).height('12%')
      this.option('音量', LEVELS[this.volume], 0)
      this.option('灵敏度', LEVELS[this.sensitivity], 1)
      this.option('振动', this.vibrate ? '开' : '关', 2)
      Row({ space: 6 }) {
        Button('选招').width('46%').height('100%').fontSize(13)
          .backgroundColor('#22343E').fontColor('#FFECC2')
          .onClick(() => { this.openPicker(); })
        Button('完成').width('46%').height('100%').fontSize(13)
          .backgroundColor(ACCENTS[this.move]).fontColor('#10171D')
          .onClick(() => { this.showSettings(false); })
      }.justifyContent(FlexAlign.Center).width('59%').height('15%')
    }.width('100%').height('100%').justifyContent(FlexAlign.Center).backgroundColor('#070E13')
  }

  @Builder
  picker() {
    Column() {
      Text('‹  选择招式').fontSize(15).fontWeight(FontWeight.Medium).fontColor('#FFECC2')
        .width('60%').height('22%').padding({ top: '6%' }).textAlign(TextAlign.Center)
        .accessibilityText('返回表盘').onClick(() => { this.leavePicker(); })
      List({ space: 4, initialIndex: Math.max(0, this.move - 1) }) {
        ForEach(MOVES, (name: string, i: number) => {
          ListItem() {
            Column({ space: 1 }) {
              Text(name).fontSize(15).fontColor(i === this.move ? ACCENTS[i] : '#FFECC2')
                .fontWeight(FontWeight.Medium)
              Text(SCHOOLS[i]).fontSize(11).fontColor('#CBD6D8').maxLines(1)
            }.justifyContent(FlexAlign.Center).height(43).width('100%')
              .backgroundColor(i === this.move ? '#1E3B42' : '#15232C')
              .borderRadius(22)
              .border({ width: i === this.move ? 1 : 0, color: ACCENTS[i] })
          }.onClick(() => {
            this.move = i;
            this.save();
            this.leavePicker();
            console.info('WristWuxia: selected ' + MOVES[this.move]);
          })
        }, (name: string) => name)
      }.width('73%').height('78%').contentEndOffset(58).scrollBar(BarState.Off)
    }.height('100%').width('100%').backgroundColor('#070E13')
  }

  build() {
    Stack() {
      if (this.picking) {
        this.picker()
      } else if (this.settings) {
        this.controls()
      } else {
        this.dial()
      }
    }.width('100%').height('100%').backgroundColor('#06090D')
  }
}
