package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.C1573xh;
import o0.HC;
import o0.I2;
import o0.IC;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class VehicleInfoPowertrain {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final Integer eptReadyStatus;
    private final Integer remoteVehStartStatus;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return VehicleInfoPowertrain$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    /* JADX WARN: Multi-variable type inference failed */
    public VehicleInfoPowertrain() {
        this((Integer) null, (Integer) (0 == true ? 1 : 0), 3, (AbstractC0916l5) (0 == true ? 1 : 0));
    }

    public static /* synthetic */ VehicleInfoPowertrain copy$default(VehicleInfoPowertrain vehicleInfoPowertrain, Integer num, Integer num2, int i, Object obj) {
        if ((i & 1) != 0) {
            num = vehicleInfoPowertrain.eptReadyStatus;
        }
        if ((i & 2) != 0) {
            num2 = vehicleInfoPowertrain.remoteVehStartStatus;
        }
        return vehicleInfoPowertrain.copy(num, num2);
    }

    public static final /* synthetic */ void write$Self$app_release(VehicleInfoPowertrain vehicleInfoPowertrain, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPowertrain.eptReadyStatus != null) {
            i2.I0l0o(serialDescriptor, 0, C1573xh.I00, vehicleInfoPowertrain.eptReadyStatus);
        }
        if (!i2.I0OooI11(serialDescriptor) && vehicleInfoPowertrain.remoteVehStartStatus == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 1, C1573xh.I00, vehicleInfoPowertrain.remoteVehStartStatus);
    }

    public final Integer component1() {
        return this.eptReadyStatus;
    }

    public final Integer component2() {
        return this.remoteVehStartStatus;
    }

    public final VehicleInfoPowertrain copy(Integer num, Integer num2) {
        return new VehicleInfoPowertrain(num, num2);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof VehicleInfoPowertrain)) {
            return false;
        }
        VehicleInfoPowertrain vehicleInfoPowertrain = (VehicleInfoPowertrain) obj;
        return AbstractC0280Uh.I00oOIl(this.eptReadyStatus, vehicleInfoPowertrain.eptReadyStatus) && AbstractC0280Uh.I00oOIl(this.remoteVehStartStatus, vehicleInfoPowertrain.remoteVehStartStatus);
    }

    public final Integer getEptReadyStatus() {
        return this.eptReadyStatus;
    }

    public final Integer getRemoteVehStartStatus() {
        return this.remoteVehStartStatus;
    }

    public int hashCode() {
        Integer num = this.eptReadyStatus;
        int iHashCode = (num == null ? 0 : num.hashCode()) * 31;
        Integer num2 = this.remoteVehStartStatus;
        return iHashCode + (num2 != null ? num2.hashCode() : 0);
    }

    public String toString() {
        return "VehicleInfoPowertrain(eptReadyStatus=" + this.eptReadyStatus + ", remoteVehStartStatus=" + this.remoteVehStartStatus + ")";
    }

    public /* synthetic */ VehicleInfoPowertrain(int i, Integer num, Integer num2, IC ic) {
        if ((i & 1) == 0) {
            this.eptReadyStatus = null;
        } else {
            this.eptReadyStatus = num;
        }
        if ((i & 2) == 0) {
            this.remoteVehStartStatus = null;
        } else {
            this.remoteVehStartStatus = num2;
        }
    }

    public VehicleInfoPowertrain(Integer num, Integer num2) {
        this.eptReadyStatus = num;
        this.remoteVehStartStatus = num2;
    }

    public /* synthetic */ VehicleInfoPowertrain(Integer num, Integer num2, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : num, (i & 2) != 0 ? null : num2);
    }

    public static /* synthetic */ void getEptReadyStatus$annotations() {
    }

    public static /* synthetic */ void getRemoteVehStartStatus$annotations() {
    }
}
