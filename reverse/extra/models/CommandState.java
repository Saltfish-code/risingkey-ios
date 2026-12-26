package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.C1558xF;
import o0.C1573xh;
import o0.HC;
import o0.I2;
import o0.IC;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class CommandState {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final CState constraint;
    private final CState controlResult;
    private final String identify;
    private final Integer identifyCode;
    private final CState isOnline;
    private final CState sim;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return CommandState$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public CommandState() {
        this((String) null, (Integer) null, (CState) null, (CState) null, (CState) null, (CState) null, 63, (AbstractC0916l5) null);
    }

    public static /* synthetic */ CommandState copy$default(CommandState commandState, String str, Integer num, CState cState, CState cState2, CState cState3, CState cState4, int i, Object obj) {
        if ((i & 1) != 0) {
            str = commandState.identify;
        }
        if ((i & 2) != 0) {
            num = commandState.identifyCode;
        }
        if ((i & 4) != 0) {
            cState = commandState.constraint;
        }
        if ((i & 8) != 0) {
            cState2 = commandState.controlResult;
        }
        if ((i & 16) != 0) {
            cState3 = commandState.isOnline;
        }
        if ((i & 32) != 0) {
            cState4 = commandState.sim;
        }
        CState cState5 = cState3;
        CState cState6 = cState4;
        return commandState.copy(str, num, cState, cState2, cState5, cState6);
    }

    public static final /* synthetic */ void write$Self$app_release(CommandState commandState, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || commandState.identify != null) {
            i2.I0l0o(serialDescriptor, 0, C1558xF.I00, commandState.identify);
        }
        if (i2.I0OooI11(serialDescriptor) || commandState.identifyCode != null) {
            i2.I0l0o(serialDescriptor, 1, C1573xh.I00, commandState.identifyCode);
        }
        if (i2.I0OooI11(serialDescriptor) || commandState.constraint != null) {
            i2.I0l0o(serialDescriptor, 2, CState$$serializer.INSTANCE, commandState.constraint);
        }
        if (i2.I0OooI11(serialDescriptor) || commandState.controlResult != null) {
            i2.I0l0o(serialDescriptor, 3, CState$$serializer.INSTANCE, commandState.controlResult);
        }
        if (i2.I0OooI11(serialDescriptor) || commandState.isOnline != null) {
            i2.I0l0o(serialDescriptor, 4, CState$$serializer.INSTANCE, commandState.isOnline);
        }
        if (!i2.I0OooI11(serialDescriptor) && commandState.sim == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 5, CState$$serializer.INSTANCE, commandState.sim);
    }

    public final String component1() {
        return this.identify;
    }

    public final Integer component2() {
        return this.identifyCode;
    }

    public final CState component3() {
        return this.constraint;
    }

    public final CState component4() {
        return this.controlResult;
    }

    public final CState component5() {
        return this.isOnline;
    }

    public final CState component6() {
        return this.sim;
    }

    public final CommandState copy(String str, Integer num, CState cState, CState cState2, CState cState3, CState cState4) {
        return new CommandState(str, num, cState, cState2, cState3, cState4);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof CommandState)) {
            return false;
        }
        CommandState commandState = (CommandState) obj;
        return AbstractC0280Uh.I00oOIl(this.identify, commandState.identify) && AbstractC0280Uh.I00oOIl(this.identifyCode, commandState.identifyCode) && AbstractC0280Uh.I00oOIl(this.constraint, commandState.constraint) && AbstractC0280Uh.I00oOIl(this.controlResult, commandState.controlResult) && AbstractC0280Uh.I00oOIl(this.isOnline, commandState.isOnline) && AbstractC0280Uh.I00oOIl(this.sim, commandState.sim);
    }

    public final CState getConstraint() {
        return this.constraint;
    }

    public final CState getControlResult() {
        return this.controlResult;
    }

    public final String getIdentify() {
        return this.identify;
    }

    public final Integer getIdentifyCode() {
        return this.identifyCode;
    }

    public final CState getSim() {
        return this.sim;
    }

    public int hashCode() {
        String str = this.identify;
        int iHashCode = (str == null ? 0 : str.hashCode()) * 31;
        Integer num = this.identifyCode;
        int iHashCode2 = (iHashCode + (num == null ? 0 : num.hashCode())) * 31;
        CState cState = this.constraint;
        int iHashCode3 = (iHashCode2 + (cState == null ? 0 : cState.hashCode())) * 31;
        CState cState2 = this.controlResult;
        int iHashCode4 = (iHashCode3 + (cState2 == null ? 0 : cState2.hashCode())) * 31;
        CState cState3 = this.isOnline;
        int iHashCode5 = (iHashCode4 + (cState3 == null ? 0 : cState3.hashCode())) * 31;
        CState cState4 = this.sim;
        return iHashCode5 + (cState4 != null ? cState4.hashCode() : 0);
    }

    public final CState isOnline() {
        return this.isOnline;
    }

    public String toString() {
        return "CommandState(identify=" + this.identify + ", identifyCode=" + this.identifyCode + ", constraint=" + this.constraint + ", controlResult=" + this.controlResult + ", isOnline=" + this.isOnline + ", sim=" + this.sim + ")";
    }

    public /* synthetic */ CommandState(int i, String str, Integer num, CState cState, CState cState2, CState cState3, CState cState4, IC ic) {
        if ((i & 1) == 0) {
            this.identify = null;
        } else {
            this.identify = str;
        }
        if ((i & 2) == 0) {
            this.identifyCode = null;
        } else {
            this.identifyCode = num;
        }
        if ((i & 4) == 0) {
            this.constraint = null;
        } else {
            this.constraint = cState;
        }
        if ((i & 8) == 0) {
            this.controlResult = null;
        } else {
            this.controlResult = cState2;
        }
        if ((i & 16) == 0) {
            this.isOnline = null;
        } else {
            this.isOnline = cState3;
        }
        if ((i & 32) == 0) {
            this.sim = null;
        } else {
            this.sim = cState4;
        }
    }

    public CommandState(String str, Integer num, CState cState, CState cState2, CState cState3, CState cState4) {
        this.identify = str;
        this.identifyCode = num;
        this.constraint = cState;
        this.controlResult = cState2;
        this.isOnline = cState3;
        this.sim = cState4;
    }

    public /* synthetic */ CommandState(String str, Integer num, CState cState, CState cState2, CState cState3, CState cState4, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : str, (i & 2) != 0 ? null : num, (i & 4) != 0 ? null : cState, (i & 8) != 0 ? null : cState2, (i & 16) != 0 ? null : cState3, (i & 32) != 0 ? null : cState4);
    }
}
