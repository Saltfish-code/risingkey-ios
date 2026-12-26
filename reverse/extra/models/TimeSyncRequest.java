package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.C1087oF;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.Xv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class TimeSyncRequest {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String keyId;
    private final String rnd;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return TimeSyncRequest$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ TimeSyncRequest(int i, String str, String str2, IC ic) {
        if (3 != (i & 3)) {
            Xv.I0oIo(i, 3, TimeSyncRequest$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        this.keyId = str;
        this.rnd = str2;
    }

    public static /* synthetic */ TimeSyncRequest copy$default(TimeSyncRequest timeSyncRequest, String str, String str2, int i, Object obj) {
        if ((i & 1) != 0) {
            str = timeSyncRequest.keyId;
        }
        if ((i & 2) != 0) {
            str2 = timeSyncRequest.rnd;
        }
        return timeSyncRequest.copy(str, str2);
    }

    public static final /* synthetic */ void write$Self$app_release(TimeSyncRequest timeSyncRequest, I2 i2, SerialDescriptor serialDescriptor) {
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0ol0(serialDescriptor, 0, timeSyncRequest.keyId);
        c1087oF.I0ol0(serialDescriptor, 1, timeSyncRequest.rnd);
    }

    public final String component1() {
        return this.keyId;
    }

    public final String component2() {
        return this.rnd;
    }

    public final TimeSyncRequest copy(String str, String str2) {
        AbstractC0280Uh.I0O(str, "keyId");
        AbstractC0280Uh.I0O(str2, "rnd");
        return new TimeSyncRequest(str, str2);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof TimeSyncRequest)) {
            return false;
        }
        TimeSyncRequest timeSyncRequest = (TimeSyncRequest) obj;
        return AbstractC0280Uh.I00oOIl(this.keyId, timeSyncRequest.keyId) && AbstractC0280Uh.I00oOIl(this.rnd, timeSyncRequest.rnd);
    }

    public final String getKeyId() {
        return this.keyId;
    }

    public final String getRnd() {
        return this.rnd;
    }

    public int hashCode() {
        return this.rnd.hashCode() + (this.keyId.hashCode() * 31);
    }

    public String toString() {
        return "TimeSyncRequest(keyId=" + this.keyId + ", rnd=" + this.rnd + ")";
    }

    public TimeSyncRequest(String str, String str2) {
        AbstractC0280Uh.I0O(str, "keyId");
        AbstractC0280Uh.I0O(str2, "rnd");
        this.keyId = str;
        this.rnd = str2;
    }
}
