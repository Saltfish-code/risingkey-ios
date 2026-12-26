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
public final class VehicleInfoHVBattery {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final Integer bmsChargeStatus;
    private final Integer bmsChrgSpRsn;
    private final Integer bmsFastPlugOn;
    private final Integer bmsOnboardChargeTargetSoc;
    private final Integer bmsSlowPlugOn;
    private final Long eventTime;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return VehicleInfoHVBattery$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public VehicleInfoHVBattery() {
        this((Integer) null, (Integer) null, (Integer) null, (Integer) null, (Integer) null, (Long) null, 63, (AbstractC0916l5) null);
    }

    public static /* synthetic */ VehicleInfoHVBattery copy$default(VehicleInfoHVBattery vehicleInfoHVBattery, Integer num, Integer num2, Integer num3, Integer num4, Integer num5, Long l, int i, Object obj) {
        if ((i & 1) != 0) {
            num = vehicleInfoHVBattery.bmsChargeStatus;
        }
        if ((i & 2) != 0) {
            num2 = vehicleInfoHVBattery.bmsChrgSpRsn;
        }
        if ((i & 4) != 0) {
            num3 = vehicleInfoHVBattery.bmsFastPlugOn;
        }
        if ((i & 8) != 0) {
            num4 = vehicleInfoHVBattery.bmsSlowPlugOn;
        }
        if ((i & 16) != 0) {
            num5 = vehicleInfoHVBattery.bmsOnboardChargeTargetSoc;
        }
        if ((i & 32) != 0) {
            l = vehicleInfoHVBattery.eventTime;
        }
        Integer num6 = num5;
        Long l2 = l;
        return vehicleInfoHVBattery.copy(num, num2, num3, num4, num6, l2);
    }

    public static final /* synthetic */ void write$Self$app_release(VehicleInfoHVBattery vehicleInfoHVBattery, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoHVBattery.bmsChargeStatus != null) {
            i2.I0l0o(serialDescriptor, 0, C1573xh.I00, vehicleInfoHVBattery.bmsChargeStatus);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoHVBattery.bmsChrgSpRsn != null) {
            i2.I0l0o(serialDescriptor, 1, C1573xh.I00, vehicleInfoHVBattery.bmsChrgSpRsn);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoHVBattery.bmsFastPlugOn != null) {
            i2.I0l0o(serialDescriptor, 2, C1573xh.I00, vehicleInfoHVBattery.bmsFastPlugOn);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoHVBattery.bmsSlowPlugOn != null) {
            i2.I0l0o(serialDescriptor, 3, C1573xh.I00, vehicleInfoHVBattery.bmsSlowPlugOn);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoHVBattery.bmsOnboardChargeTargetSoc != null) {
            i2.I0l0o(serialDescriptor, 4, C1573xh.I00, vehicleInfoHVBattery.bmsOnboardChargeTargetSoc);
        }
        if (!i2.I0OooI11(serialDescriptor) && vehicleInfoHVBattery.eventTime == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 5, C0147Km.I00, vehicleInfoHVBattery.eventTime);
    }

    public final Integer component1() {
        return this.bmsChargeStatus;
    }

    public final Integer component2() {
        return this.bmsChrgSpRsn;
    }

    public final Integer component3() {
        return this.bmsFastPlugOn;
    }

    public final Integer component4() {
        return this.bmsSlowPlugOn;
    }

    public final Integer component5() {
        return this.bmsOnboardChargeTargetSoc;
    }

    public final Long component6() {
        return this.eventTime;
    }

    public final VehicleInfoHVBattery copy(Integer num, Integer num2, Integer num3, Integer num4, Integer num5, Long l) {
        return new VehicleInfoHVBattery(num, num2, num3, num4, num5, l);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof VehicleInfoHVBattery)) {
            return false;
        }
        VehicleInfoHVBattery vehicleInfoHVBattery = (VehicleInfoHVBattery) obj;
        return AbstractC0280Uh.I00oOIl(this.bmsChargeStatus, vehicleInfoHVBattery.bmsChargeStatus) && AbstractC0280Uh.I00oOIl(this.bmsChrgSpRsn, vehicleInfoHVBattery.bmsChrgSpRsn) && AbstractC0280Uh.I00oOIl(this.bmsFastPlugOn, vehicleInfoHVBattery.bmsFastPlugOn) && AbstractC0280Uh.I00oOIl(this.bmsSlowPlugOn, vehicleInfoHVBattery.bmsSlowPlugOn) && AbstractC0280Uh.I00oOIl(this.bmsOnboardChargeTargetSoc, vehicleInfoHVBattery.bmsOnboardChargeTargetSoc) && AbstractC0280Uh.I00oOIl(this.eventTime, vehicleInfoHVBattery.eventTime);
    }

    public final Integer getBmsChargeStatus() {
        return this.bmsChargeStatus;
    }

    public final Integer getBmsChrgSpRsn() {
        return this.bmsChrgSpRsn;
    }

    public final Integer getBmsFastPlugOn() {
        return this.bmsFastPlugOn;
    }

    public final Integer getBmsOnboardChargeTargetSoc() {
        return this.bmsOnboardChargeTargetSoc;
    }

    public final Integer getBmsSlowPlugOn() {
        return this.bmsSlowPlugOn;
    }

    public final Long getEventTime() {
        return this.eventTime;
    }

    public int hashCode() {
        Integer num = this.bmsChargeStatus;
        int iHashCode = (num == null ? 0 : num.hashCode()) * 31;
        Integer num2 = this.bmsChrgSpRsn;
        int iHashCode2 = (iHashCode + (num2 == null ? 0 : num2.hashCode())) * 31;
        Integer num3 = this.bmsFastPlugOn;
        int iHashCode3 = (iHashCode2 + (num3 == null ? 0 : num3.hashCode())) * 31;
        Integer num4 = this.bmsSlowPlugOn;
        int iHashCode4 = (iHashCode3 + (num4 == null ? 0 : num4.hashCode())) * 31;
        Integer num5 = this.bmsOnboardChargeTargetSoc;
        int iHashCode5 = (iHashCode4 + (num5 == null ? 0 : num5.hashCode())) * 31;
        Long l = this.eventTime;
        return iHashCode5 + (l != null ? l.hashCode() : 0);
    }

    public String toString() {
        return "VehicleInfoHVBattery(bmsChargeStatus=" + this.bmsChargeStatus + ", bmsChrgSpRsn=" + this.bmsChrgSpRsn + ", bmsFastPlugOn=" + this.bmsFastPlugOn + ", bmsSlowPlugOn=" + this.bmsSlowPlugOn + ", bmsOnboardChargeTargetSoc=" + this.bmsOnboardChargeTargetSoc + ", eventTime=" + this.eventTime + ")";
    }

    public /* synthetic */ VehicleInfoHVBattery(int i, Integer num, Integer num2, Integer num3, Integer num4, Integer num5, Long l, IC ic) {
        if ((i & 1) == 0) {
            this.bmsChargeStatus = null;
        } else {
            this.bmsChargeStatus = num;
        }
        if ((i & 2) == 0) {
            this.bmsChrgSpRsn = null;
        } else {
            this.bmsChrgSpRsn = num2;
        }
        if ((i & 4) == 0) {
            this.bmsFastPlugOn = null;
        } else {
            this.bmsFastPlugOn = num3;
        }
        if ((i & 8) == 0) {
            this.bmsSlowPlugOn = null;
        } else {
            this.bmsSlowPlugOn = num4;
        }
        if ((i & 16) == 0) {
            this.bmsOnboardChargeTargetSoc = null;
        } else {
            this.bmsOnboardChargeTargetSoc = num5;
        }
        if ((i & 32) == 0) {
            this.eventTime = null;
        } else {
            this.eventTime = l;
        }
    }

    public VehicleInfoHVBattery(Integer num, Integer num2, Integer num3, Integer num4, Integer num5, Long l) {
        this.bmsChargeStatus = num;
        this.bmsChrgSpRsn = num2;
        this.bmsFastPlugOn = num3;
        this.bmsSlowPlugOn = num4;
        this.bmsOnboardChargeTargetSoc = num5;
        this.eventTime = l;
    }

    public /* synthetic */ VehicleInfoHVBattery(Integer num, Integer num2, Integer num3, Integer num4, Integer num5, Long l, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : num, (i & 2) != 0 ? null : num2, (i & 4) != 0 ? null : num3, (i & 8) != 0 ? null : num4, (i & 16) != 0 ? null : num5, (i & 32) != 0 ? null : l);
    }

    public static /* synthetic */ void getBmsChargeStatus$annotations() {
    }

    public static /* synthetic */ void getBmsChrgSpRsn$annotations() {
    }

    public static /* synthetic */ void getBmsFastPlugOn$annotations() {
    }

    public static /* synthetic */ void getBmsOnboardChargeTargetSoc$annotations() {
    }

    public static /* synthetic */ void getBmsSlowPlugOn$annotations() {
    }

    public static /* synthetic */ void getEventTime$annotations() {
    }
}
