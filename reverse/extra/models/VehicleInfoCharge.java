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
public final class VehicleInfoCharge {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final Integer imcuChrgTrgtSocDspCmd;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return VehicleInfoCharge$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    /* JADX WARN: Multi-variable type inference failed */
    public VehicleInfoCharge() {
        this((Integer) null, 1, (AbstractC0916l5) (0 == true ? 1 : 0));
    }

    public static /* synthetic */ VehicleInfoCharge copy$default(VehicleInfoCharge vehicleInfoCharge, Integer num, int i, Object obj) {
        if ((i & 1) != 0) {
            num = vehicleInfoCharge.imcuChrgTrgtSocDspCmd;
        }
        return vehicleInfoCharge.copy(num);
    }

    public static final /* synthetic */ void write$Self$app_release(VehicleInfoCharge vehicleInfoCharge, I2 i2, SerialDescriptor serialDescriptor) {
        if (!i2.I0OooI11(serialDescriptor) && vehicleInfoCharge.imcuChrgTrgtSocDspCmd == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 0, C1573xh.I00, vehicleInfoCharge.imcuChrgTrgtSocDspCmd);
    }

    public final Integer component1() {
        return this.imcuChrgTrgtSocDspCmd;
    }

    public final VehicleInfoCharge copy(Integer num) {
        return new VehicleInfoCharge(num);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        return (obj instanceof VehicleInfoCharge) && AbstractC0280Uh.I00oOIl(this.imcuChrgTrgtSocDspCmd, ((VehicleInfoCharge) obj).imcuChrgTrgtSocDspCmd);
    }

    public final Integer getImcuChrgTrgtSocDspCmd() {
        return this.imcuChrgTrgtSocDspCmd;
    }

    public int hashCode() {
        Integer num = this.imcuChrgTrgtSocDspCmd;
        if (num == null) {
            return 0;
        }
        return num.hashCode();
    }

    public String toString() {
        return "VehicleInfoCharge(imcuChrgTrgtSocDspCmd=" + this.imcuChrgTrgtSocDspCmd + ")";
    }

    public /* synthetic */ VehicleInfoCharge(int i, Integer num, IC ic) {
        if ((i & 1) == 0) {
            this.imcuChrgTrgtSocDspCmd = null;
        } else {
            this.imcuChrgTrgtSocDspCmd = num;
        }
    }

    public VehicleInfoCharge(Integer num) {
        this.imcuChrgTrgtSocDspCmd = num;
    }

    public /* synthetic */ VehicleInfoCharge(Integer num, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : num);
    }

    public static /* synthetic */ void getImcuChrgTrgtSocDspCmd$annotations() {
    }
}
