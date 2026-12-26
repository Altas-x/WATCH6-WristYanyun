import { BaseGestureHandlingProposal, GestureHandlingResolution, NoneActionProposal,
  SmartGestureController, UIContext } from '@kit.ArkUI';
import { deviceInfo } from '@kit.BasicServicesKit';

// Only the visible dial handles the watch's native smart slide. A physical slide
// already contains two finger strokes. HarmonyOS delivers one intention for both.
export class ArtsGestures {
  private controller: SmartGestureController | undefined = undefined;
  private advance: () => void = (): void => {};

  private monitor = (proposal: BaseGestureHandlingProposal): GestureHandlingResolution => {
    if (this.controller === undefined || proposal.operateIntention !== OperateIntention.SLIDE_FORWARD) {
      return new GestureHandlingResolution(false);
    }
    const decision = new GestureHandlingResolution(true);
    decision.selectedProposal = new NoneActionProposal();
    this.advance();
    return decision;
  };

  start(ui: UIContext, advance: () => void): boolean {
    if (deviceInfo.sdkApiVersion < 26) {
      return false;
    }
    this.advance = advance;
    if (this.controller !== undefined) {
      return true;
    }
    try {
      const controller = ui.getSmartGestureController();
      this.controller = controller;
      controller.registerMonitor(this.monitor);
      controller.enableSmartTapAndSlideGestures(true);
      console.info('WristWuxia: smart slide ready');
      return true;
    } catch (err) {
      this.stop();
      console.warn('WristWuxia: smart slide unavailable');
      return false;
    }
  }

  stop(): void {
    const controller = this.controller;
    this.controller = undefined;
    this.advance = (): void => {};
    if (controller !== undefined) {
      try {
        controller.unregisterMonitor(this.monitor);
      } catch (err) {
        console.warn('WristWuxia: monitor inactive');
      }
      try {
        controller.enableSmartTapAndSlideGestures(false);
      } catch (err) {
        console.warn('WristWuxia: gesture controller unavailable');
      }
    }
  }
}
