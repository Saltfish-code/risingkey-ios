package com.fanzi.ble;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
final class KeyDistanceActions {

    enum Action {
        WAIT_CONNECTION,
        WAIT_QUALIFICATION,
        SENDING,
        SAVE,
        CONTINUE,
        PREPARE,
        OBSERVE,
        NEXT,
        DONE
    }

    KeyDistanceActions() {
    }

    static final class Decision {
        final Action action;
        final boolean enabled;
        final String label;

        Decision(Action action, String str, boolean z) {
            this.action = action;
            this.label = str;
            this.enabled = z;
        }

        boolean applySetting(KeyDistanceController keyDistanceController, KeyDistanceController.Listener listener) {
            if (!this.enabled) {
                return false;
            }
            KeyDistanceController.State state = keyDistanceController.state();
            if (this.action == Action.SAVE && state.canSave()) {
                keyDistanceController.save(listener);
                return true;
            }
            if (this.action != Action.CONTINUE || !state.canContinueApply()) {
                return false;
            }
            keyDistanceController.userContinue(listener);
            return true;
        }
    }

    static Decision primary(KeyDistanceController.State state, int i, int i2, boolean z) {
        boolean z2 = false;
        if (!state.connected) {
            return new Decision(Action.WAIT_CONNECTION, "等待钥匙连接", false);
        }
        if (!state.eligible || state.invalidated) {
            return new Decision(Action.WAIT_QUALIFICATION, "距离设置暂不可用", false);
        }
        if (state.sending) {
            return new Decision(Action.SENDING, "正在发送…", false);
        }
        if (state.dirty) {
            Action action = Action.SAVE;
            if (z && state.canSave()) {
                z2 = true;
            }
            return new Decision(action, "保存设置", z2);
        }
        if (state.pendingApply) {
            Action action2 = Action.CONTINUE;
            if (z && state.canContinueApply()) {
                z2 = true;
            }
            return new Decision(action2, "继续发送", z2);
        }
        boolean z3 = canEdit(state, z) && !state.paused;
        if (i == 0) {
            return new Decision(Action.PREPARE, "准备好了，下一步", z3);
        }
        if (i == 1) {
            Action action3 = Action.OBSERVE;
            if (z && state.canObserve()) {
                z2 = true;
            }
            return new Decision(action3, "用当前设置开始测试", z2);
        }
        if (i2 < 2) {
            return new Decision(Action.NEXT, i2 == 0 ? "下一段：正常离车" : "下一段：走近车辆", z3);
        }
        return new Decision(Action.DONE, "完成体验", z3);
    }

    static boolean canEdit(KeyDistanceController.State state, boolean z) {
        return z && state.active && state.connected && state.eligible && !state.sending && !state.invalidated;
    }

    static boolean canDiscard(KeyDistanceController.State state, boolean z) {
        return z && state.active && state.dirty && !state.sending && !state.invalidated;
    }

    static boolean showsSecondaryActions(KeyDistanceController.State state) {
        return state.connected;
    }
}
