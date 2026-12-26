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
import o0.P0;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class CState {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String extendMessage;
    private final String message;
    private final Integer state;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return CState$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public CState() {
        this((Integer) null, (String) null, (String) null, 7, (AbstractC0916l5) null);
    }

    public static /* synthetic */ CState copy$default(CState cState, Integer num, String str, String str2, int i, Object obj) {
        if ((i & 1) != 0) {
            num = cState.state;
        }
        if ((i & 2) != 0) {
            str = cState.message;
        }
        if ((i & 4) != 0) {
            str2 = cState.extendMessage;
        }
        return cState.copy(num, str, str2);
    }

    public static final /* synthetic */ void write$Self$app_release(CState cState, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || cState.state != null) {
            i2.I0l0o(serialDescriptor, 0, C1573xh.I00, cState.state);
        }
        if (i2.I0OooI11(serialDescriptor) || cState.message != null) {
            i2.I0l0o(serialDescriptor, 1, C1558xF.I00, cState.message);
        }
        if (!i2.I0OooI11(serialDescriptor) && cState.extendMessage == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 2, C1558xF.I00, cState.extendMessage);
    }

    public final Integer component1() {
        return this.state;
    }

    public final String component2() {
        return this.message;
    }

    public final String component3() {
        return this.extendMessage;
    }

    public final CState copy(Integer num, String str, String str2) {
        return new CState(num, str, str2);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof CState)) {
            return false;
        }
        CState cState = (CState) obj;
        return AbstractC0280Uh.I00oOIl(this.state, cState.state) && AbstractC0280Uh.I00oOIl(this.message, cState.message) && AbstractC0280Uh.I00oOIl(this.extendMessage, cState.extendMessage);
    }

    public final String getExtendMessage() {
        return this.extendMessage;
    }

    public final String getMessage() {
        return this.message;
    }

    public final Integer getState() {
        return this.state;
    }

    public int hashCode() {
        Integer num = this.state;
        int iHashCode = (num == null ? 0 : num.hashCode()) * 31;
        String str = this.message;
        int iHashCode2 = (iHashCode + (str == null ? 0 : str.hashCode())) * 31;
        String str2 = this.extendMessage;
        return iHashCode2 + (str2 != null ? str2.hashCode() : 0);
    }

    public String toString() {
        Integer num = this.state;
        String str = this.message;
        String str2 = this.extendMessage;
        StringBuilder sb = new StringBuilder("CState(state=");
        sb.append(num);
        sb.append(", message=");
        sb.append(str);
        sb.append(", extendMessage=");
        return P0.I0OOo01(sb, str2, ")");
    }

    public /* synthetic */ CState(int i, Integer num, String str, String str2, IC ic) {
        if ((i & 1) == 0) {
            this.state = null;
        } else {
            this.state = num;
        }
        if ((i & 2) == 0) {
            this.message = null;
        } else {
            this.message = str;
        }
        if ((i & 4) == 0) {
            this.extendMessage = null;
        } else {
            this.extendMessage = str2;
        }
    }

    public CState(Integer num, String str, String str2) {
        this.state = num;
        this.message = str;
        this.extendMessage = str2;
    }

    public /* synthetic */ CState(Integer num, String str, String str2, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : num, (i & 2) != 0 ? null : str, (i & 4) != 0 ? null : str2);
    }
}
