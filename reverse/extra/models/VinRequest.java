package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.HC;
import o0.IC;
import o0.P0;
import o0.Xv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class VinRequest {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String vin;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return VinRequest$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ VinRequest(int i, String str, IC ic) {
        if (1 == (i & 1)) {
            this.vin = str;
        } else {
            Xv.I0oIo(i, 1, VinRequest$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
    }

    public static /* synthetic */ VinRequest copy$default(VinRequest vinRequest, String str, int i, Object obj) {
        if ((i & 1) != 0) {
            str = vinRequest.vin;
        }
        return vinRequest.copy(str);
    }

    public final String component1() {
        return this.vin;
    }

    public final VinRequest copy(String str) {
        AbstractC0280Uh.I0O(str, "vin");
        return new VinRequest(str);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        return (obj instanceof VinRequest) && AbstractC0280Uh.I00oOIl(this.vin, ((VinRequest) obj).vin);
    }

    public final String getVin() {
        return this.vin;
    }

    public int hashCode() {
        return this.vin.hashCode();
    }

    public String toString() {
        return P0.I0oo1o("VinRequest(vin=", this.vin, ")");
    }

    public VinRequest(String str) {
        AbstractC0280Uh.I0O(str, "vin");
        this.vin = str;
    }
}
