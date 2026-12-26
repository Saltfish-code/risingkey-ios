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
public final class VehicleInfoSeat {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final Integer flSeatHeatLvl;
    private final Integer flSeatVentLvl;
    private final Integer frSeatHeatLvl;
    private final Integer frSeatVentLvl;
    private final Integer slSeatHeatLvl;
    private final Integer srSeatHeatLvl;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return VehicleInfoSeat$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public VehicleInfoSeat() {
        this((Integer) null, (Integer) null, (Integer) null, (Integer) null, (Integer) null, (Integer) null, 63, (AbstractC0916l5) null);
    }

    public static /* synthetic */ VehicleInfoSeat copy$default(VehicleInfoSeat vehicleInfoSeat, Integer num, Integer num2, Integer num3, Integer num4, Integer num5, Integer num6, int i, Object obj) {
        if ((i & 1) != 0) {
            num = vehicleInfoSeat.flSeatHeatLvl;
        }
        if ((i & 2) != 0) {
            num2 = vehicleInfoSeat.frSeatHeatLvl;
        }
        if ((i & 4) != 0) {
            num3 = vehicleInfoSeat.flSeatVentLvl;
        }
        if ((i & 8) != 0) {
            num4 = vehicleInfoSeat.frSeatVentLvl;
        }
        if ((i & 16) != 0) {
            num5 = vehicleInfoSeat.slSeatHeatLvl;
        }
        if ((i & 32) != 0) {
            num6 = vehicleInfoSeat.srSeatHeatLvl;
        }
        Integer num7 = num5;
        Integer num8 = num6;
        return vehicleInfoSeat.copy(num, num2, num3, num4, num7, num8);
    }

    public static final /* synthetic */ void write$Self$app_release(VehicleInfoSeat vehicleInfoSeat, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoSeat.flSeatHeatLvl != null) {
            i2.I0l0o(serialDescriptor, 0, C1573xh.I00, vehicleInfoSeat.flSeatHeatLvl);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoSeat.frSeatHeatLvl != null) {
            i2.I0l0o(serialDescriptor, 1, C1573xh.I00, vehicleInfoSeat.frSeatHeatLvl);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoSeat.flSeatVentLvl != null) {
            i2.I0l0o(serialDescriptor, 2, C1573xh.I00, vehicleInfoSeat.flSeatVentLvl);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoSeat.frSeatVentLvl != null) {
            i2.I0l0o(serialDescriptor, 3, C1573xh.I00, vehicleInfoSeat.frSeatVentLvl);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoSeat.slSeatHeatLvl != null) {
            i2.I0l0o(serialDescriptor, 4, C1573xh.I00, vehicleInfoSeat.slSeatHeatLvl);
        }
        if (!i2.I0OooI11(serialDescriptor) && vehicleInfoSeat.srSeatHeatLvl == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 5, C1573xh.I00, vehicleInfoSeat.srSeatHeatLvl);
    }

    public final Integer component1() {
        return this.flSeatHeatLvl;
    }

    public final Integer component2() {
        return this.frSeatHeatLvl;
    }

    public final Integer component3() {
        return this.flSeatVentLvl;
    }

    public final Integer component4() {
        return this.frSeatVentLvl;
    }

    public final Integer component5() {
        return this.slSeatHeatLvl;
    }

    public final Integer component6() {
        return this.srSeatHeatLvl;
    }

    public final VehicleInfoSeat copy(Integer num, Integer num2, Integer num3, Integer num4, Integer num5, Integer num6) {
        return new VehicleInfoSeat(num, num2, num3, num4, num5, num6);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof VehicleInfoSeat)) {
            return false;
        }
        VehicleInfoSeat vehicleInfoSeat = (VehicleInfoSeat) obj;
        return AbstractC0280Uh.I00oOIl(this.flSeatHeatLvl, vehicleInfoSeat.flSeatHeatLvl) && AbstractC0280Uh.I00oOIl(this.frSeatHeatLvl, vehicleInfoSeat.frSeatHeatLvl) && AbstractC0280Uh.I00oOIl(this.flSeatVentLvl, vehicleInfoSeat.flSeatVentLvl) && AbstractC0280Uh.I00oOIl(this.frSeatVentLvl, vehicleInfoSeat.frSeatVentLvl) && AbstractC0280Uh.I00oOIl(this.slSeatHeatLvl, vehicleInfoSeat.slSeatHeatLvl) && AbstractC0280Uh.I00oOIl(this.srSeatHeatLvl, vehicleInfoSeat.srSeatHeatLvl);
    }

    public final Integer getFlSeatHeatLvl() {
        return this.flSeatHeatLvl;
    }

    public final Integer getFlSeatVentLvl() {
        return this.flSeatVentLvl;
    }

    public final Integer getFrSeatHeatLvl() {
        return this.frSeatHeatLvl;
    }

    public final Integer getFrSeatVentLvl() {
        return this.frSeatVentLvl;
    }

    public final Integer getSlSeatHeatLvl() {
        return this.slSeatHeatLvl;
    }

    public final Integer getSrSeatHeatLvl() {
        return this.srSeatHeatLvl;
    }

    public int hashCode() {
        Integer num = this.flSeatHeatLvl;
        int iHashCode = (num == null ? 0 : num.hashCode()) * 31;
        Integer num2 = this.frSeatHeatLvl;
        int iHashCode2 = (iHashCode + (num2 == null ? 0 : num2.hashCode())) * 31;
        Integer num3 = this.flSeatVentLvl;
        int iHashCode3 = (iHashCode2 + (num3 == null ? 0 : num3.hashCode())) * 31;
        Integer num4 = this.frSeatVentLvl;
        int iHashCode4 = (iHashCode3 + (num4 == null ? 0 : num4.hashCode())) * 31;
        Integer num5 = this.slSeatHeatLvl;
        int iHashCode5 = (iHashCode4 + (num5 == null ? 0 : num5.hashCode())) * 31;
        Integer num6 = this.srSeatHeatLvl;
        return iHashCode5 + (num6 != null ? num6.hashCode() : 0);
    }

    public String toString() {
        return "VehicleInfoSeat(flSeatHeatLvl=" + this.flSeatHeatLvl + ", frSeatHeatLvl=" + this.frSeatHeatLvl + ", flSeatVentLvl=" + this.flSeatVentLvl + ", frSeatVentLvl=" + this.frSeatVentLvl + ", slSeatHeatLvl=" + this.slSeatHeatLvl + ", srSeatHeatLvl=" + this.srSeatHeatLvl + ")";
    }

    public /* synthetic */ VehicleInfoSeat(int i, Integer num, Integer num2, Integer num3, Integer num4, Integer num5, Integer num6, IC ic) {
        if ((i & 1) == 0) {
            this.flSeatHeatLvl = null;
        } else {
            this.flSeatHeatLvl = num;
        }
        if ((i & 2) == 0) {
            this.frSeatHeatLvl = null;
        } else {
            this.frSeatHeatLvl = num2;
        }
        if ((i & 4) == 0) {
            this.flSeatVentLvl = null;
        } else {
            this.flSeatVentLvl = num3;
        }
        if ((i & 8) == 0) {
            this.frSeatVentLvl = null;
        } else {
            this.frSeatVentLvl = num4;
        }
        if ((i & 16) == 0) {
            this.slSeatHeatLvl = null;
        } else {
            this.slSeatHeatLvl = num5;
        }
        if ((i & 32) == 0) {
            this.srSeatHeatLvl = null;
        } else {
            this.srSeatHeatLvl = num6;
        }
    }

    public VehicleInfoSeat(Integer num, Integer num2, Integer num3, Integer num4, Integer num5, Integer num6) {
        this.flSeatHeatLvl = num;
        this.frSeatHeatLvl = num2;
        this.flSeatVentLvl = num3;
        this.frSeatVentLvl = num4;
        this.slSeatHeatLvl = num5;
        this.srSeatHeatLvl = num6;
    }

    public /* synthetic */ VehicleInfoSeat(Integer num, Integer num2, Integer num3, Integer num4, Integer num5, Integer num6, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : num, (i & 2) != 0 ? null : num2, (i & 4) != 0 ? null : num3, (i & 8) != 0 ? null : num4, (i & 16) != 0 ? null : num5, (i & 32) != 0 ? null : num6);
    }

    public static /* synthetic */ void getFlSeatHeatLvl$annotations() {
    }

    public static /* synthetic */ void getFlSeatVentLvl$annotations() {
    }

    public static /* synthetic */ void getFrSeatHeatLvl$annotations() {
    }

    public static /* synthetic */ void getFrSeatVentLvl$annotations() {
    }

    public static /* synthetic */ void getSlSeatHeatLvl$annotations() {
    }

    public static /* synthetic */ void getSrSeatHeatLvl$annotations() {
    }
}
