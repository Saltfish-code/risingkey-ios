package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.C1558xF;
import o0.FF;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.P0;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class VehicleDriverState {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String status;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return VehicleDriverState$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    /* JADX WARN: Multi-variable type inference failed */
    public VehicleDriverState() {
        this((String) null, 1, (AbstractC0916l5) (0 == true ? 1 : 0));
    }

    public static /* synthetic */ VehicleDriverState copy$default(VehicleDriverState vehicleDriverState, String str, int i, Object obj) {
        if ((i & 1) != 0) {
            str = vehicleDriverState.status;
        }
        return vehicleDriverState.copy(str);
    }

    public static final /* synthetic */ void write$Self$app_release(VehicleDriverState vehicleDriverState, I2 i2, SerialDescriptor serialDescriptor) {
        if (!i2.I0OooI11(serialDescriptor) && vehicleDriverState.status == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 0, C1558xF.I00, vehicleDriverState.status);
    }

    public final String component1() {
        return this.status;
    }

    public final VehicleDriverState copy(String str) {
        return new VehicleDriverState(str);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        return (obj instanceof VehicleDriverState) && AbstractC0280Uh.I00oOIl(this.status, ((VehicleDriverState) obj).status);
    }

    public final String getStatus() {
        return this.status;
    }

    public int hashCode() {
        String str = this.status;
        if (str == null) {
            return 0;
        }
        return str.hashCode();
    }

    public final boolean isInMotion() {
        return FF.I0oOo00(this.status, "motion");
    }

    public String toString() {
        return P0.I0oo1o("VehicleDriverState(status=", this.status, ")");
    }

    public /* synthetic */ VehicleDriverState(int i, String str, IC ic) {
        if ((i & 1) == 0) {
            this.status = null;
        } else {
            this.status = str;
        }
    }

    public VehicleDriverState(String str) {
        this.status = str;
    }

    public /* synthetic */ VehicleDriverState(String str, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : str);
    }
}
