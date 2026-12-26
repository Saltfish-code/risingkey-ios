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
public final class VehicleInfoWarning {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final Integer frontLeftTireStatus;
    private final Integer frontRightTireStatus;
    private final Integer rearLeftTireStatus;
    private final Integer rearRightTireStatus;
    private final Integer securityAlarmTriggeredStatus;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return VehicleInfoWarning$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public VehicleInfoWarning() {
        this((Integer) null, (Integer) null, (Integer) null, (Integer) null, (Integer) null, 31, (AbstractC0916l5) null);
    }

    public static /* synthetic */ VehicleInfoWarning copy$default(VehicleInfoWarning vehicleInfoWarning, Integer num, Integer num2, Integer num3, Integer num4, Integer num5, int i, Object obj) {
        if ((i & 1) != 0) {
            num = vehicleInfoWarning.frontLeftTireStatus;
        }
        if ((i & 2) != 0) {
            num2 = vehicleInfoWarning.frontRightTireStatus;
        }
        if ((i & 4) != 0) {
            num3 = vehicleInfoWarning.rearLeftTireStatus;
        }
        if ((i & 8) != 0) {
            num4 = vehicleInfoWarning.rearRightTireStatus;
        }
        if ((i & 16) != 0) {
            num5 = vehicleInfoWarning.securityAlarmTriggeredStatus;
        }
        Integer num6 = num5;
        Integer num7 = num3;
        return vehicleInfoWarning.copy(num, num2, num7, num4, num6);
    }

    public static final /* synthetic */ void write$Self$app_release(VehicleInfoWarning vehicleInfoWarning, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoWarning.frontLeftTireStatus != null) {
            i2.I0l0o(serialDescriptor, 0, C1573xh.I00, vehicleInfoWarning.frontLeftTireStatus);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoWarning.frontRightTireStatus != null) {
            i2.I0l0o(serialDescriptor, 1, C1573xh.I00, vehicleInfoWarning.frontRightTireStatus);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoWarning.rearLeftTireStatus != null) {
            i2.I0l0o(serialDescriptor, 2, C1573xh.I00, vehicleInfoWarning.rearLeftTireStatus);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoWarning.rearRightTireStatus != null) {
            i2.I0l0o(serialDescriptor, 3, C1573xh.I00, vehicleInfoWarning.rearRightTireStatus);
        }
        if (!i2.I0OooI11(serialDescriptor) && vehicleInfoWarning.securityAlarmTriggeredStatus == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 4, C1573xh.I00, vehicleInfoWarning.securityAlarmTriggeredStatus);
    }

    public final Integer component1() {
        return this.frontLeftTireStatus;
    }

    public final Integer component2() {
        return this.frontRightTireStatus;
    }

    public final Integer component3() {
        return this.rearLeftTireStatus;
    }

    public final Integer component4() {
        return this.rearRightTireStatus;
    }

    public final Integer component5() {
        return this.securityAlarmTriggeredStatus;
    }

    public final VehicleInfoWarning copy(Integer num, Integer num2, Integer num3, Integer num4, Integer num5) {
        return new VehicleInfoWarning(num, num2, num3, num4, num5);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof VehicleInfoWarning)) {
            return false;
        }
        VehicleInfoWarning vehicleInfoWarning = (VehicleInfoWarning) obj;
        return AbstractC0280Uh.I00oOIl(this.frontLeftTireStatus, vehicleInfoWarning.frontLeftTireStatus) && AbstractC0280Uh.I00oOIl(this.frontRightTireStatus, vehicleInfoWarning.frontRightTireStatus) && AbstractC0280Uh.I00oOIl(this.rearLeftTireStatus, vehicleInfoWarning.rearLeftTireStatus) && AbstractC0280Uh.I00oOIl(this.rearRightTireStatus, vehicleInfoWarning.rearRightTireStatus) && AbstractC0280Uh.I00oOIl(this.securityAlarmTriggeredStatus, vehicleInfoWarning.securityAlarmTriggeredStatus);
    }

    public final Integer getFrontLeftTireStatus() {
        return this.frontLeftTireStatus;
    }

    public final Integer getFrontRightTireStatus() {
        return this.frontRightTireStatus;
    }

    public final Integer getRearLeftTireStatus() {
        return this.rearLeftTireStatus;
    }

    public final Integer getRearRightTireStatus() {
        return this.rearRightTireStatus;
    }

    public final Integer getSecurityAlarmTriggeredStatus() {
        return this.securityAlarmTriggeredStatus;
    }

    public int hashCode() {
        Integer num = this.frontLeftTireStatus;
        int iHashCode = (num == null ? 0 : num.hashCode()) * 31;
        Integer num2 = this.frontRightTireStatus;
        int iHashCode2 = (iHashCode + (num2 == null ? 0 : num2.hashCode())) * 31;
        Integer num3 = this.rearLeftTireStatus;
        int iHashCode3 = (iHashCode2 + (num3 == null ? 0 : num3.hashCode())) * 31;
        Integer num4 = this.rearRightTireStatus;
        int iHashCode4 = (iHashCode3 + (num4 == null ? 0 : num4.hashCode())) * 31;
        Integer num5 = this.securityAlarmTriggeredStatus;
        return iHashCode4 + (num5 != null ? num5.hashCode() : 0);
    }

    public String toString() {
        return "VehicleInfoWarning(frontLeftTireStatus=" + this.frontLeftTireStatus + ", frontRightTireStatus=" + this.frontRightTireStatus + ", rearLeftTireStatus=" + this.rearLeftTireStatus + ", rearRightTireStatus=" + this.rearRightTireStatus + ", securityAlarmTriggeredStatus=" + this.securityAlarmTriggeredStatus + ")";
    }

    public /* synthetic */ VehicleInfoWarning(int i, Integer num, Integer num2, Integer num3, Integer num4, Integer num5, IC ic) {
        if ((i & 1) == 0) {
            this.frontLeftTireStatus = null;
        } else {
            this.frontLeftTireStatus = num;
        }
        if ((i & 2) == 0) {
            this.frontRightTireStatus = null;
        } else {
            this.frontRightTireStatus = num2;
        }
        if ((i & 4) == 0) {
            this.rearLeftTireStatus = null;
        } else {
            this.rearLeftTireStatus = num3;
        }
        if ((i & 8) == 0) {
            this.rearRightTireStatus = null;
        } else {
            this.rearRightTireStatus = num4;
        }
        if ((i & 16) == 0) {
            this.securityAlarmTriggeredStatus = null;
        } else {
            this.securityAlarmTriggeredStatus = num5;
        }
    }

    public VehicleInfoWarning(Integer num, Integer num2, Integer num3, Integer num4, Integer num5) {
        this.frontLeftTireStatus = num;
        this.frontRightTireStatus = num2;
        this.rearLeftTireStatus = num3;
        this.rearRightTireStatus = num4;
        this.securityAlarmTriggeredStatus = num5;
    }

    public /* synthetic */ VehicleInfoWarning(Integer num, Integer num2, Integer num3, Integer num4, Integer num5, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : num, (i & 2) != 0 ? null : num2, (i & 4) != 0 ? null : num3, (i & 8) != 0 ? null : num4, (i & 16) != 0 ? null : num5);
    }

    public static /* synthetic */ void getFrontLeftTireStatus$annotations() {
    }

    public static /* synthetic */ void getFrontRightTireStatus$annotations() {
    }

    public static /* synthetic */ void getRearLeftTireStatus$annotations() {
    }

    public static /* synthetic */ void getRearRightTireStatus$annotations() {
    }

    public static /* synthetic */ void getSecurityAlarmTriggeredStatus$annotations() {
    }
}
