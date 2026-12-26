package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.C1558xF;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.P0;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class TimeSyncResponse {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String signature;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return TimeSyncResponse$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    /* JADX WARN: Multi-variable type inference failed */
    public TimeSyncResponse() {
        this((String) null, 1, (AbstractC0916l5) (0 == true ? 1 : 0));
    }

    public static /* synthetic */ TimeSyncResponse copy$default(TimeSyncResponse timeSyncResponse, String str, int i, Object obj) {
        if ((i & 1) != 0) {
            str = timeSyncResponse.signature;
        }
        return timeSyncResponse.copy(str);
    }

    public static final /* synthetic */ void write$Self$app_release(TimeSyncResponse timeSyncResponse, I2 i2, SerialDescriptor serialDescriptor) {
        if (!i2.I0OooI11(serialDescriptor) && timeSyncResponse.signature == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 0, C1558xF.I00, timeSyncResponse.signature);
    }

    public final String component1() {
        return this.signature;
    }

    public final TimeSyncResponse copy(String str) {
        return new TimeSyncResponse(str);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        return (obj instanceof TimeSyncResponse) && AbstractC0280Uh.I00oOIl(this.signature, ((TimeSyncResponse) obj).signature);
    }

    public final String getSignature() {
        return this.signature;
    }

    public int hashCode() {
        String str = this.signature;
        if (str == null) {
            return 0;
        }
        return str.hashCode();
    }

    public String toString() {
        return P0.I0oo1o("TimeSyncResponse(signature=", this.signature, ")");
    }

    public /* synthetic */ TimeSyncResponse(int i, String str, IC ic) {
        if ((i & 1) == 0) {
            this.signature = null;
        } else {
            this.signature = str;
        }
    }

    public TimeSyncResponse(String str) {
        this.signature = str;
    }

    public /* synthetic */ TimeSyncResponse(String str, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : str);
    }
}
