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
import org.bouncycastle.pqc.crypto.rainbow.util.GF2Field;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class VehicleInfoDoor {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final Integer bonnetOpenStatus;
    private final Integer chargeCapOpenStatus;
    private final Long eventTime;
    private final Integer frontLeftDoorStatus;
    private final Integer frontRightDoorStatus;
    private final Integer rearLeftDoorOpenStatus;
    private final Integer rearRightDoorOpenStatus;
    private final Integer trunkOpenStatus;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return VehicleInfoDoor$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public VehicleInfoDoor() {
        this((Integer) null, (Integer) null, (Integer) null, (Integer) null, (Integer) null, (Integer) null, (Integer) null, (Long) null, GF2Field.MASK, (AbstractC0916l5) null);
    }

    public static /* synthetic */ VehicleInfoDoor copy$default(VehicleInfoDoor vehicleInfoDoor, Integer num, Integer num2, Integer num3, Integer num4, Integer num5, Integer num6, Integer num7, Long l, int i, Object obj) {
        if ((i & 1) != 0) {
            num = vehicleInfoDoor.frontLeftDoorStatus;
        }
        if ((i & 2) != 0) {
            num2 = vehicleInfoDoor.frontRightDoorStatus;
        }
        if ((i & 4) != 0) {
            num3 = vehicleInfoDoor.rearLeftDoorOpenStatus;
        }
        if ((i & 8) != 0) {
            num4 = vehicleInfoDoor.rearRightDoorOpenStatus;
        }
        if ((i & 16) != 0) {
            num5 = vehicleInfoDoor.trunkOpenStatus;
        }
        if ((i & 32) != 0) {
            num6 = vehicleInfoDoor.bonnetOpenStatus;
        }
        if ((i & 64) != 0) {
            num7 = vehicleInfoDoor.chargeCapOpenStatus;
        }
        if ((i & 128) != 0) {
            l = vehicleInfoDoor.eventTime;
        }
        Integer num8 = num7;
        Long l2 = l;
        Integer num9 = num5;
        Integer num10 = num6;
        return vehicleInfoDoor.copy(num, num2, num3, num4, num9, num10, num8, l2);
    }

    public static final /* synthetic */ void write$Self$app_release(VehicleInfoDoor vehicleInfoDoor, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoDoor.frontLeftDoorStatus != null) {
            i2.I0l0o(serialDescriptor, 0, C1573xh.I00, vehicleInfoDoor.frontLeftDoorStatus);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoDoor.frontRightDoorStatus != null) {
            i2.I0l0o(serialDescriptor, 1, C1573xh.I00, vehicleInfoDoor.frontRightDoorStatus);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoDoor.rearLeftDoorOpenStatus != null) {
            i2.I0l0o(serialDescriptor, 2, C1573xh.I00, vehicleInfoDoor.rearLeftDoorOpenStatus);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoDoor.rearRightDoorOpenStatus != null) {
            i2.I0l0o(serialDescriptor, 3, C1573xh.I00, vehicleInfoDoor.rearRightDoorOpenStatus);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoDoor.trunkOpenStatus != null) {
            i2.I0l0o(serialDescriptor, 4, C1573xh.I00, vehicleInfoDoor.trunkOpenStatus);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoDoor.bonnetOpenStatus != null) {
            i2.I0l0o(serialDescriptor, 5, C1573xh.I00, vehicleInfoDoor.bonnetOpenStatus);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoDoor.chargeCapOpenStatus != null) {
            i2.I0l0o(serialDescriptor, 6, C1573xh.I00, vehicleInfoDoor.chargeCapOpenStatus);
        }
        if (!i2.I0OooI11(serialDescriptor) && vehicleInfoDoor.eventTime == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 7, C0147Km.I00, vehicleInfoDoor.eventTime);
    }

    public final Integer component1() {
        return this.frontLeftDoorStatus;
    }

    public final Integer component2() {
        return this.frontRightDoorStatus;
    }

    public final Integer component3() {
        return this.rearLeftDoorOpenStatus;
    }

    public final Integer component4() {
        return this.rearRightDoorOpenStatus;
    }

    public final Integer component5() {
        return this.trunkOpenStatus;
    }

    public final Integer component6() {
        return this.bonnetOpenStatus;
    }

    public final Integer component7() {
        return this.chargeCapOpenStatus;
    }

    public final Long component8() {
        return this.eventTime;
    }

    public final VehicleInfoDoor copy(Integer num, Integer num2, Integer num3, Integer num4, Integer num5, Integer num6, Integer num7, Long l) {
        return new VehicleInfoDoor(num, num2, num3, num4, num5, num6, num7, l);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof VehicleInfoDoor)) {
            return false;
        }
        VehicleInfoDoor vehicleInfoDoor = (VehicleInfoDoor) obj;
        return AbstractC0280Uh.I00oOIl(this.frontLeftDoorStatus, vehicleInfoDoor.frontLeftDoorStatus) && AbstractC0280Uh.I00oOIl(this.frontRightDoorStatus, vehicleInfoDoor.frontRightDoorStatus) && AbstractC0280Uh.I00oOIl(this.rearLeftDoorOpenStatus, vehicleInfoDoor.rearLeftDoorOpenStatus) && AbstractC0280Uh.I00oOIl(this.rearRightDoorOpenStatus, vehicleInfoDoor.rearRightDoorOpenStatus) && AbstractC0280Uh.I00oOIl(this.trunkOpenStatus, vehicleInfoDoor.trunkOpenStatus) && AbstractC0280Uh.I00oOIl(this.bonnetOpenStatus, vehicleInfoDoor.bonnetOpenStatus) && AbstractC0280Uh.I00oOIl(this.chargeCapOpenStatus, vehicleInfoDoor.chargeCapOpenStatus) && AbstractC0280Uh.I00oOIl(this.eventTime, vehicleInfoDoor.eventTime);
    }

    public final Integer getBonnetOpenStatus() {
        return this.bonnetOpenStatus;
    }

    public final Integer getChargeCapOpenStatus() {
        return this.chargeCapOpenStatus;
    }

    public final Long getEventTime() {
        return this.eventTime;
    }

    public final Integer getFrontLeftDoorStatus() {
        return this.frontLeftDoorStatus;
    }

    public final Integer getFrontRightDoorStatus() {
        return this.frontRightDoorStatus;
    }

    public final Integer getRearLeftDoorOpenStatus() {
        return this.rearLeftDoorOpenStatus;
    }

    public final Integer getRearRightDoorOpenStatus() {
        return this.rearRightDoorOpenStatus;
    }

    public final Integer getTrunkOpenStatus() {
        return this.trunkOpenStatus;
    }

    public int hashCode() {
        Integer num = this.frontLeftDoorStatus;
        int iHashCode = (num == null ? 0 : num.hashCode()) * 31;
        Integer num2 = this.frontRightDoorStatus;
        int iHashCode2 = (iHashCode + (num2 == null ? 0 : num2.hashCode())) * 31;
        Integer num3 = this.rearLeftDoorOpenStatus;
        int iHashCode3 = (iHashCode2 + (num3 == null ? 0 : num3.hashCode())) * 31;
        Integer num4 = this.rearRightDoorOpenStatus;
        int iHashCode4 = (iHashCode3 + (num4 == null ? 0 : num4.hashCode())) * 31;
        Integer num5 = this.trunkOpenStatus;
        int iHashCode5 = (iHashCode4 + (num5 == null ? 0 : num5.hashCode())) * 31;
        Integer num6 = this.bonnetOpenStatus;
        int iHashCode6 = (iHashCode5 + (num6 == null ? 0 : num6.hashCode())) * 31;
        Integer num7 = this.chargeCapOpenStatus;
        int iHashCode7 = (iHashCode6 + (num7 == null ? 0 : num7.hashCode())) * 31;
        Long l = this.eventTime;
        return iHashCode7 + (l != null ? l.hashCode() : 0);
    }

    public String toString() {
        return "VehicleInfoDoor(frontLeftDoorStatus=" + this.frontLeftDoorStatus + ", frontRightDoorStatus=" + this.frontRightDoorStatus + ", rearLeftDoorOpenStatus=" + this.rearLeftDoorOpenStatus + ", rearRightDoorOpenStatus=" + this.rearRightDoorOpenStatus + ", trunkOpenStatus=" + this.trunkOpenStatus + ", bonnetOpenStatus=" + this.bonnetOpenStatus + ", chargeCapOpenStatus=" + this.chargeCapOpenStatus + ", eventTime=" + this.eventTime + ")";
    }

    public /* synthetic */ VehicleInfoDoor(int i, Integer num, Integer num2, Integer num3, Integer num4, Integer num5, Integer num6, Integer num7, Long l, IC ic) {
        if ((i & 1) == 0) {
            this.frontLeftDoorStatus = null;
        } else {
            this.frontLeftDoorStatus = num;
        }
        if ((i & 2) == 0) {
            this.frontRightDoorStatus = null;
        } else {
            this.frontRightDoorStatus = num2;
        }
        if ((i & 4) == 0) {
            this.rearLeftDoorOpenStatus = null;
        } else {
            this.rearLeftDoorOpenStatus = num3;
        }
        if ((i & 8) == 0) {
            this.rearRightDoorOpenStatus = null;
        } else {
            this.rearRightDoorOpenStatus = num4;
        }
        if ((i & 16) == 0) {
            this.trunkOpenStatus = null;
        } else {
            this.trunkOpenStatus = num5;
        }
        if ((i & 32) == 0) {
            this.bonnetOpenStatus = null;
        } else {
            this.bonnetOpenStatus = num6;
        }
        if ((i & 64) == 0) {
            this.chargeCapOpenStatus = null;
        } else {
            this.chargeCapOpenStatus = num7;
        }
        if ((i & 128) == 0) {
            this.eventTime = null;
        } else {
            this.eventTime = l;
        }
    }

    public VehicleInfoDoor(Integer num, Integer num2, Integer num3, Integer num4, Integer num5, Integer num6, Integer num7, Long l) {
        this.frontLeftDoorStatus = num;
        this.frontRightDoorStatus = num2;
        this.rearLeftDoorOpenStatus = num3;
        this.rearRightDoorOpenStatus = num4;
        this.trunkOpenStatus = num5;
        this.bonnetOpenStatus = num6;
        this.chargeCapOpenStatus = num7;
        this.eventTime = l;
    }

    public /* synthetic */ VehicleInfoDoor(Integer num, Integer num2, Integer num3, Integer num4, Integer num5, Integer num6, Integer num7, Long l, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : num, (i & 2) != 0 ? null : num2, (i & 4) != 0 ? null : num3, (i & 8) != 0 ? null : num4, (i & 16) != 0 ? null : num5, (i & 32) != 0 ? null : num6, (i & 64) != 0 ? null : num7, (i & 128) != 0 ? null : l);
    }

    public static /* synthetic */ void getBonnetOpenStatus$annotations() {
    }

    public static /* synthetic */ void getChargeCapOpenStatus$annotations() {
    }

    public static /* synthetic */ void getEventTime$annotations() {
    }

    public static /* synthetic */ void getFrontLeftDoorStatus$annotations() {
    }

    public static /* synthetic */ void getFrontRightDoorStatus$annotations() {
    }

    public static /* synthetic */ void getRearLeftDoorOpenStatus$annotations() {
    }

    public static /* synthetic */ void getRearRightDoorOpenStatus$annotations() {
    }

    public static /* synthetic */ void getTrunkOpenStatus$annotations() {
    }
}
