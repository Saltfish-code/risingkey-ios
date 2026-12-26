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
import o0.S6;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class VehicleInfoAC {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final Integer acAutoStatus;
    private final Integer acFilterLife;
    private final Integer acFrontBlowerSpeed;
    private final Double acLTemDspCmd;
    private final Integer acOnOffDspCmd;
    private final Double acRTemDspCmd;
    private final Integer acStatus;
    private final Integer dfstState;
    private final Long eventTime;
    private final Integer htdRrWndState;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return VehicleInfoAC$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public VehicleInfoAC() {
        this((Integer) null, (Integer) null, (Double) null, (Double) null, (Integer) null, (Integer) null, (Integer) null, (Integer) null, (Integer) null, (Long) null, 1023, (AbstractC0916l5) null);
    }

    public static /* synthetic */ VehicleInfoAC copy$default(VehicleInfoAC vehicleInfoAC, Integer num, Integer num2, Double d, Double d2, Integer num3, Integer num4, Integer num5, Integer num6, Integer num7, Long l, int i, Object obj) {
        if ((i & 1) != 0) {
            num = vehicleInfoAC.acStatus;
        }
        if ((i & 2) != 0) {
            num2 = vehicleInfoAC.acOnOffDspCmd;
        }
        if ((i & 4) != 0) {
            d = vehicleInfoAC.acLTemDspCmd;
        }
        if ((i & 8) != 0) {
            d2 = vehicleInfoAC.acRTemDspCmd;
        }
        if ((i & 16) != 0) {
            num3 = vehicleInfoAC.acFrontBlowerSpeed;
        }
        if ((i & 32) != 0) {
            num4 = vehicleInfoAC.acAutoStatus;
        }
        if ((i & 64) != 0) {
            num5 = vehicleInfoAC.acFilterLife;
        }
        if ((i & 128) != 0) {
            num6 = vehicleInfoAC.dfstState;
        }
        if ((i & 256) != 0) {
            num7 = vehicleInfoAC.htdRrWndState;
        }
        if ((i & 512) != 0) {
            l = vehicleInfoAC.eventTime;
        }
        Integer num8 = num7;
        Long l2 = l;
        Integer num9 = num5;
        Integer num10 = num6;
        Integer num11 = num3;
        Integer num12 = num4;
        return vehicleInfoAC.copy(num, num2, d, d2, num11, num12, num9, num10, num8, l2);
    }

    public static final /* synthetic */ void write$Self$app_release(VehicleInfoAC vehicleInfoAC, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoAC.acStatus != null) {
            i2.I0l0o(serialDescriptor, 0, C1573xh.I00, vehicleInfoAC.acStatus);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoAC.acOnOffDspCmd != null) {
            i2.I0l0o(serialDescriptor, 1, C1573xh.I00, vehicleInfoAC.acOnOffDspCmd);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoAC.acLTemDspCmd != null) {
            i2.I0l0o(serialDescriptor, 2, S6.I00, vehicleInfoAC.acLTemDspCmd);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoAC.acRTemDspCmd != null) {
            i2.I0l0o(serialDescriptor, 3, S6.I00, vehicleInfoAC.acRTemDspCmd);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoAC.acFrontBlowerSpeed != null) {
            i2.I0l0o(serialDescriptor, 4, C1573xh.I00, vehicleInfoAC.acFrontBlowerSpeed);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoAC.acAutoStatus != null) {
            i2.I0l0o(serialDescriptor, 5, C1573xh.I00, vehicleInfoAC.acAutoStatus);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoAC.acFilterLife != null) {
            i2.I0l0o(serialDescriptor, 6, C1573xh.I00, vehicleInfoAC.acFilterLife);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoAC.dfstState != null) {
            i2.I0l0o(serialDescriptor, 7, C1573xh.I00, vehicleInfoAC.dfstState);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoAC.htdRrWndState != null) {
            i2.I0l0o(serialDescriptor, 8, C1573xh.I00, vehicleInfoAC.htdRrWndState);
        }
        if (!i2.I0OooI11(serialDescriptor) && vehicleInfoAC.eventTime == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 9, C0147Km.I00, vehicleInfoAC.eventTime);
    }

    public final Integer component1() {
        return this.acStatus;
    }

    public final Long component10() {
        return this.eventTime;
    }

    public final Integer component2() {
        return this.acOnOffDspCmd;
    }

    public final Double component3() {
        return this.acLTemDspCmd;
    }

    public final Double component4() {
        return this.acRTemDspCmd;
    }

    public final Integer component5() {
        return this.acFrontBlowerSpeed;
    }

    public final Integer component6() {
        return this.acAutoStatus;
    }

    public final Integer component7() {
        return this.acFilterLife;
    }

    public final Integer component8() {
        return this.dfstState;
    }

    public final Integer component9() {
        return this.htdRrWndState;
    }

    public final VehicleInfoAC copy(Integer num, Integer num2, Double d, Double d2, Integer num3, Integer num4, Integer num5, Integer num6, Integer num7, Long l) {
        return new VehicleInfoAC(num, num2, d, d2, num3, num4, num5, num6, num7, l);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof VehicleInfoAC)) {
            return false;
        }
        VehicleInfoAC vehicleInfoAC = (VehicleInfoAC) obj;
        return AbstractC0280Uh.I00oOIl(this.acStatus, vehicleInfoAC.acStatus) && AbstractC0280Uh.I00oOIl(this.acOnOffDspCmd, vehicleInfoAC.acOnOffDspCmd) && AbstractC0280Uh.I00oOIl(this.acLTemDspCmd, vehicleInfoAC.acLTemDspCmd) && AbstractC0280Uh.I00oOIl(this.acRTemDspCmd, vehicleInfoAC.acRTemDspCmd) && AbstractC0280Uh.I00oOIl(this.acFrontBlowerSpeed, vehicleInfoAC.acFrontBlowerSpeed) && AbstractC0280Uh.I00oOIl(this.acAutoStatus, vehicleInfoAC.acAutoStatus) && AbstractC0280Uh.I00oOIl(this.acFilterLife, vehicleInfoAC.acFilterLife) && AbstractC0280Uh.I00oOIl(this.dfstState, vehicleInfoAC.dfstState) && AbstractC0280Uh.I00oOIl(this.htdRrWndState, vehicleInfoAC.htdRrWndState) && AbstractC0280Uh.I00oOIl(this.eventTime, vehicleInfoAC.eventTime);
    }

    public final Integer getAcAutoStatus() {
        return this.acAutoStatus;
    }

    public final Integer getAcFilterLife() {
        return this.acFilterLife;
    }

    public final Integer getAcFrontBlowerSpeed() {
        return this.acFrontBlowerSpeed;
    }

    public final Double getAcLTemDspCmd() {
        return this.acLTemDspCmd;
    }

    public final Integer getAcOnOffDspCmd() {
        return this.acOnOffDspCmd;
    }

    public final Double getAcRTemDspCmd() {
        return this.acRTemDspCmd;
    }

    public final Integer getAcStatus() {
        return this.acStatus;
    }

    public final Integer getDfstState() {
        return this.dfstState;
    }

    public final Long getEventTime() {
        return this.eventTime;
    }

    public final Integer getHtdRrWndState() {
        return this.htdRrWndState;
    }

    public int hashCode() {
        Integer num = this.acStatus;
        int iHashCode = (num == null ? 0 : num.hashCode()) * 31;
        Integer num2 = this.acOnOffDspCmd;
        int iHashCode2 = (iHashCode + (num2 == null ? 0 : num2.hashCode())) * 31;
        Double d = this.acLTemDspCmd;
        int iHashCode3 = (iHashCode2 + (d == null ? 0 : d.hashCode())) * 31;
        Double d2 = this.acRTemDspCmd;
        int iHashCode4 = (iHashCode3 + (d2 == null ? 0 : d2.hashCode())) * 31;
        Integer num3 = this.acFrontBlowerSpeed;
        int iHashCode5 = (iHashCode4 + (num3 == null ? 0 : num3.hashCode())) * 31;
        Integer num4 = this.acAutoStatus;
        int iHashCode6 = (iHashCode5 + (num4 == null ? 0 : num4.hashCode())) * 31;
        Integer num5 = this.acFilterLife;
        int iHashCode7 = (iHashCode6 + (num5 == null ? 0 : num5.hashCode())) * 31;
        Integer num6 = this.dfstState;
        int iHashCode8 = (iHashCode7 + (num6 == null ? 0 : num6.hashCode())) * 31;
        Integer num7 = this.htdRrWndState;
        int iHashCode9 = (iHashCode8 + (num7 == null ? 0 : num7.hashCode())) * 31;
        Long l = this.eventTime;
        return iHashCode9 + (l != null ? l.hashCode() : 0);
    }

    public String toString() {
        return "VehicleInfoAC(acStatus=" + this.acStatus + ", acOnOffDspCmd=" + this.acOnOffDspCmd + ", acLTemDspCmd=" + this.acLTemDspCmd + ", acRTemDspCmd=" + this.acRTemDspCmd + ", acFrontBlowerSpeed=" + this.acFrontBlowerSpeed + ", acAutoStatus=" + this.acAutoStatus + ", acFilterLife=" + this.acFilterLife + ", dfstState=" + this.dfstState + ", htdRrWndState=" + this.htdRrWndState + ", eventTime=" + this.eventTime + ")";
    }

    public /* synthetic */ VehicleInfoAC(int i, Integer num, Integer num2, Double d, Double d2, Integer num3, Integer num4, Integer num5, Integer num6, Integer num7, Long l, IC ic) {
        if ((i & 1) == 0) {
            this.acStatus = null;
        } else {
            this.acStatus = num;
        }
        if ((i & 2) == 0) {
            this.acOnOffDspCmd = null;
        } else {
            this.acOnOffDspCmd = num2;
        }
        if ((i & 4) == 0) {
            this.acLTemDspCmd = null;
        } else {
            this.acLTemDspCmd = d;
        }
        if ((i & 8) == 0) {
            this.acRTemDspCmd = null;
        } else {
            this.acRTemDspCmd = d2;
        }
        if ((i & 16) == 0) {
            this.acFrontBlowerSpeed = null;
        } else {
            this.acFrontBlowerSpeed = num3;
        }
        if ((i & 32) == 0) {
            this.acAutoStatus = null;
        } else {
            this.acAutoStatus = num4;
        }
        if ((i & 64) == 0) {
            this.acFilterLife = null;
        } else {
            this.acFilterLife = num5;
        }
        if ((i & 128) == 0) {
            this.dfstState = null;
        } else {
            this.dfstState = num6;
        }
        if ((i & 256) == 0) {
            this.htdRrWndState = null;
        } else {
            this.htdRrWndState = num7;
        }
        if ((i & 512) == 0) {
            this.eventTime = null;
        } else {
            this.eventTime = l;
        }
    }

    public VehicleInfoAC(Integer num, Integer num2, Double d, Double d2, Integer num3, Integer num4, Integer num5, Integer num6, Integer num7, Long l) {
        this.acStatus = num;
        this.acOnOffDspCmd = num2;
        this.acLTemDspCmd = d;
        this.acRTemDspCmd = d2;
        this.acFrontBlowerSpeed = num3;
        this.acAutoStatus = num4;
        this.acFilterLife = num5;
        this.dfstState = num6;
        this.htdRrWndState = num7;
        this.eventTime = l;
    }

    public /* synthetic */ VehicleInfoAC(Integer num, Integer num2, Double d, Double d2, Integer num3, Integer num4, Integer num5, Integer num6, Integer num7, Long l, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : num, (i & 2) != 0 ? null : num2, (i & 4) != 0 ? null : d, (i & 8) != 0 ? null : d2, (i & 16) != 0 ? null : num3, (i & 32) != 0 ? null : num4, (i & 64) != 0 ? null : num5, (i & 128) != 0 ? null : num6, (i & 256) != 0 ? null : num7, (i & 512) != 0 ? null : l);
    }

    public static /* synthetic */ void getAcAutoStatus$annotations() {
    }

    public static /* synthetic */ void getAcFilterLife$annotations() {
    }

    public static /* synthetic */ void getAcFrontBlowerSpeed$annotations() {
    }

    public static /* synthetic */ void getAcLTemDspCmd$annotations() {
    }

    public static /* synthetic */ void getAcOnOffDspCmd$annotations() {
    }

    public static /* synthetic */ void getAcRTemDspCmd$annotations() {
    }

    public static /* synthetic */ void getAcStatus$annotations() {
    }

    public static /* synthetic */ void getDfstState$annotations() {
    }

    public static /* synthetic */ void getEventTime$annotations() {
    }

    public static /* synthetic */ void getHtdRrWndState$annotations() {
    }
}
