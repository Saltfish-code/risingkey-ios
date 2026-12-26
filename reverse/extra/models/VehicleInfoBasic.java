package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.C0147Km;
import o0.C1573xh;
import o0.HC;
import o0.I2;
import o0.IC;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class VehicleInfoBasic {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final Long eventTime;
    private final Integer fotaStatus;
    private final Integer shifterPosition;
    private final Integer sysPwrMd;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return VehicleInfoBasic$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public VehicleInfoBasic() {
        this((Long) null, (Integer) null, (Integer) null, (Integer) null, 15, (AbstractC0916l5) null);
    }

    public static /* synthetic */ VehicleInfoBasic copy$default(VehicleInfoBasic vehicleInfoBasic, Long l, Integer num, Integer num2, Integer num3, int i, Object obj) {
        if ((i & 1) != 0) {
            l = vehicleInfoBasic.eventTime;
        }
        if ((i & 2) != 0) {
            num = vehicleInfoBasic.fotaStatus;
        }
        if ((i & 4) != 0) {
            num2 = vehicleInfoBasic.shifterPosition;
        }
        if ((i & 8) != 0) {
            num3 = vehicleInfoBasic.sysPwrMd;
        }
        return vehicleInfoBasic.copy(l, num, num2, num3);
    }

    public static final /* synthetic */ void write$Self$app_release(VehicleInfoBasic vehicleInfoBasic, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoBasic.eventTime != null) {
            i2.I0l0o(serialDescriptor, 0, C0147Km.I00, vehicleInfoBasic.eventTime);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoBasic.fotaStatus != null) {
            i2.I0l0o(serialDescriptor, 1, C1573xh.I00, vehicleInfoBasic.fotaStatus);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoBasic.shifterPosition != null) {
            i2.I0l0o(serialDescriptor, 2, C1573xh.I00, vehicleInfoBasic.shifterPosition);
        }
        if (!i2.I0OooI11(serialDescriptor) && vehicleInfoBasic.sysPwrMd == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 3, C1573xh.I00, vehicleInfoBasic.sysPwrMd);
    }

    public final Long component1() {
        return this.eventTime;
    }

    public final Integer component2() {
        return this.fotaStatus;
    }

    public final Integer component3() {
        return this.shifterPosition;
    }

    public final Integer component4() {
        return this.sysPwrMd;
    }

    public final VehicleInfoBasic copy(Long l, Integer num, Integer num2, Integer num3) {
        return new VehicleInfoBasic(l, num, num2, num3);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof VehicleInfoBasic)) {
            return false;
        }
        VehicleInfoBasic vehicleInfoBasic = (VehicleInfoBasic) obj;
        return AbstractC0280Uh.I00oOIl(this.eventTime, vehicleInfoBasic.eventTime) && AbstractC0280Uh.I00oOIl(this.fotaStatus, vehicleInfoBasic.fotaStatus) && AbstractC0280Uh.I00oOIl(this.shifterPosition, vehicleInfoBasic.shifterPosition) && AbstractC0280Uh.I00oOIl(this.sysPwrMd, vehicleInfoBasic.sysPwrMd);
    }

    public final Long getEventTime() {
        return this.eventTime;
    }

    public final Integer getFotaStatus() {
        return this.fotaStatus;
    }

    public final Integer getShifterPosition() {
        return this.shifterPosition;
    }

    public final Integer getSysPwrMd() {
        return this.sysPwrMd;
    }

    public int hashCode() {
        Long l = this.eventTime;
        int iHashCode = (l == null ? 0 : l.hashCode()) * 31;
        Integer num = this.fotaStatus;
        int iHashCode2 = (iHashCode + (num == null ? 0 : num.hashCode())) * 31;
        Integer num2 = this.shifterPosition;
        int iHashCode3 = (iHashCode2 + (num2 == null ? 0 : num2.hashCode())) * 31;
        Integer num3 = this.sysPwrMd;
        return iHashCode3 + (num3 != null ? num3.hashCode() : 0);
    }

    public String toString() {
        return "VehicleInfoBasic(eventTime=" + this.eventTime + ", fotaStatus=" + this.fotaStatus + ", shifterPosition=" + this.shifterPosition + ", sysPwrMd=" + this.sysPwrMd + ")";
    }

    public /* synthetic */ VehicleInfoBasic(int i, Long l, Integer num, Integer num2, Integer num3, IC ic) {
        if ((i & 1) == 0) {
            this.eventTime = null;
        } else {
            this.eventTime = l;
        }
        if ((i & 2) == 0) {
            this.fotaStatus = null;
        } else {
            this.fotaStatus = num;
        }
        if ((i & 4) == 0) {
            this.shifterPosition = null;
        } else {
            this.shifterPosition = num2;
        }
        if ((i & 8) == 0) {
            this.sysPwrMd = null;
        } else {
            this.sysPwrMd = num3;
        }
    }

    public VehicleInfoBasic(Long l, Integer num, Integer num2, Integer num3) {
        this.eventTime = l;
        this.fotaStatus = num;
        this.shifterPosition = num2;
        this.sysPwrMd = num3;
    }

    public /* synthetic */ VehicleInfoBasic(Long l, Integer num, Integer num2, Integer num3, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : l, (i & 2) != 0 ? null : num, (i & 4) != 0 ? null : num2, (i & 8) != 0 ? null : num3);
    }

    public static /* synthetic */ void getEventTime$annotations() {
    }

    public static /* synthetic */ void getFotaStatus$annotations() {
    }

    public static /* synthetic */ void getShifterPosition$annotations() {
    }

    public static /* synthetic */ void getSysPwrMd$annotations() {
    }
}
