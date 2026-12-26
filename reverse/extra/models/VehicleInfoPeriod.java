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
import org.bouncycastle.pqc.crypto.newhope.NewHope;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class VehicleInfoPeriod {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final Double acInCarTemperature;
    private final Double battSoc;
    private final Double battVoltage;
    private final Double bmsPackCrnt;
    private final Double bmsPackSoc;
    private final Double bmsPackSocDsp;
    private final Double bmsPackSoh;
    private final Double bmsPackVol;
    private final Double chargingRemainTime;
    private final Double chrgngAddedElecRng;
    private final Integer coOdntSysFmt;
    private final Double disChargingRemainTime;
    private final Double elecConsumePer100Km;
    private final Double elecConsumeRunning;
    private final Double elecConsumeRunningAlt;
    private final Long eventTime;
    private final Double flTireTem;
    private final Double frTireTem;
    private final Long frontLeftTirePressure;
    private final Double frontLeftWindowPosition;
    private final Long frontRightTirePressure;
    private final Double frontRightWindowPosition;
    private final Double imcuChrgngEstdElecRng;
    private final Double imcuDschrgngEstdElecRng;
    private final Double imcuVehElecRng;
    private final Double latitude;
    private final Double longitude;
    private final Double outsideCarTemperature;
    private final Long rearLeftTirePressure;
    private final Double rearLeftWindowPosition;
    private final Long rearRightTirePressure;
    private final Double rearRightWindowPosition;
    private final Double rlTireTem;
    private final Double rrTireTem;
    private final Double vehOdo;
    private final Double vehSpeed;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return VehicleInfoPeriod$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public VehicleInfoPeriod() {
        this((Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Long) null, (Long) null, (Long) null, (Long) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Integer) null, (Long) null, -1, 15, (AbstractC0916l5) null);
    }

    public static /* synthetic */ VehicleInfoPeriod copy$default(VehicleInfoPeriod vehicleInfoPeriod, Double d, Double d2, Double d3, Double d4, Double d5, Double d6, Double d7, Double d8, Double d9, Double d10, Double d11, Double d12, Double d13, Double d14, Double d15, Double d16, Long l, Long l2, Long l3, Long l4, Double d17, Double d18, Double d19, Double d20, Double d21, Double d22, Double d23, Double d24, Double d25, Double d26, Double d27, Double d28, Double d29, Double d30, Integer num, Long l5, int i, int i2, Object obj) {
        Long l6;
        Integer num2;
        Double d31 = (i & 1) != 0 ? vehicleInfoPeriod.bmsPackSoc : d;
        Double d32 = (i & 2) != 0 ? vehicleInfoPeriod.bmsPackSocDsp : d2;
        Double d33 = (i & 4) != 0 ? vehicleInfoPeriod.bmsPackSoh : d3;
        Double d34 = (i & 8) != 0 ? vehicleInfoPeriod.bmsPackCrnt : d4;
        Double d35 = (i & 16) != 0 ? vehicleInfoPeriod.bmsPackVol : d5;
        Double d36 = (i & 32) != 0 ? vehicleInfoPeriod.imcuVehElecRng : d6;
        Double d37 = (i & 64) != 0 ? vehicleInfoPeriod.imcuChrgngEstdElecRng : d7;
        Double d38 = (i & 128) != 0 ? vehicleInfoPeriod.imcuDschrgngEstdElecRng : d8;
        Double d39 = (i & 256) != 0 ? vehicleInfoPeriod.vehOdo : d9;
        Double d40 = (i & 512) != 0 ? vehicleInfoPeriod.vehSpeed : d10;
        Double d41 = (i & 1024) != 0 ? vehicleInfoPeriod.acInCarTemperature : d11;
        Double d42 = (i & NewHope.SENDB_BYTES) != 0 ? vehicleInfoPeriod.outsideCarTemperature : d12;
        Double d43 = (i & 4096) != 0 ? vehicleInfoPeriod.frontLeftWindowPosition : d13;
        Double d44 = (i & 8192) != 0 ? vehicleInfoPeriod.frontRightWindowPosition : d14;
        Double d45 = d31;
        Double d46 = (i & 16384) != 0 ? vehicleInfoPeriod.rearLeftWindowPosition : d15;
        Double d47 = (i & 32768) != 0 ? vehicleInfoPeriod.rearRightWindowPosition : d16;
        Long l7 = (i & 65536) != 0 ? vehicleInfoPeriod.frontLeftTirePressure : l;
        Long l8 = (i & 131072) != 0 ? vehicleInfoPeriod.frontRightTirePressure : l2;
        Long l9 = (i & 262144) != 0 ? vehicleInfoPeriod.rearLeftTirePressure : l3;
        Long l10 = (i & 524288) != 0 ? vehicleInfoPeriod.rearRightTirePressure : l4;
        Double d48 = (i & 1048576) != 0 ? vehicleInfoPeriod.flTireTem : d17;
        Double d49 = (i & 2097152) != 0 ? vehicleInfoPeriod.frTireTem : d18;
        Double d50 = (i & 4194304) != 0 ? vehicleInfoPeriod.rlTireTem : d19;
        Double d51 = (i & 8388608) != 0 ? vehicleInfoPeriod.rrTireTem : d20;
        Double d52 = (i & 16777216) != 0 ? vehicleInfoPeriod.chargingRemainTime : d21;
        Double d53 = (i & 33554432) != 0 ? vehicleInfoPeriod.disChargingRemainTime : d22;
        Double d54 = (i & 67108864) != 0 ? vehicleInfoPeriod.chrgngAddedElecRng : d23;
        Double d55 = (i & 134217728) != 0 ? vehicleInfoPeriod.elecConsumePer100Km : d24;
        Double d56 = (i & 268435456) != 0 ? vehicleInfoPeriod.elecConsumeRunning : d25;
        Double d57 = (i & 536870912) != 0 ? vehicleInfoPeriod.elecConsumeRunningAlt : d26;
        Double d58 = (i & 1073741824) != 0 ? vehicleInfoPeriod.battSoc : d27;
        Double d59 = (i & Integer.MIN_VALUE) != 0 ? vehicleInfoPeriod.battVoltage : d28;
        Double d60 = (i2 & 1) != 0 ? vehicleInfoPeriod.latitude : d29;
        Double d61 = (i2 & 2) != 0 ? vehicleInfoPeriod.longitude : d30;
        Integer num3 = (i2 & 4) != 0 ? vehicleInfoPeriod.coOdntSysFmt : num;
        if ((i2 & 8) != 0) {
            num2 = num3;
            l6 = vehicleInfoPeriod.eventTime;
        } else {
            l6 = l5;
            num2 = num3;
        }
        return vehicleInfoPeriod.copy(d45, d32, d33, d34, d35, d36, d37, d38, d39, d40, d41, d42, d43, d44, d46, d47, l7, l8, l9, l10, d48, d49, d50, d51, d52, d53, d54, d55, d56, d57, d58, d59, d60, d61, num2, l6);
    }

    public static final /* synthetic */ void write$Self$app_release(VehicleInfoPeriod vehicleInfoPeriod, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.bmsPackSoc != null) {
            i2.I0l0o(serialDescriptor, 0, S6.I00, vehicleInfoPeriod.bmsPackSoc);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.bmsPackSocDsp != null) {
            i2.I0l0o(serialDescriptor, 1, S6.I00, vehicleInfoPeriod.bmsPackSocDsp);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.bmsPackSoh != null) {
            i2.I0l0o(serialDescriptor, 2, S6.I00, vehicleInfoPeriod.bmsPackSoh);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.bmsPackCrnt != null) {
            i2.I0l0o(serialDescriptor, 3, S6.I00, vehicleInfoPeriod.bmsPackCrnt);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.bmsPackVol != null) {
            i2.I0l0o(serialDescriptor, 4, S6.I00, vehicleInfoPeriod.bmsPackVol);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.imcuVehElecRng != null) {
            i2.I0l0o(serialDescriptor, 5, S6.I00, vehicleInfoPeriod.imcuVehElecRng);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.imcuChrgngEstdElecRng != null) {
            i2.I0l0o(serialDescriptor, 6, S6.I00, vehicleInfoPeriod.imcuChrgngEstdElecRng);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.imcuDschrgngEstdElecRng != null) {
            i2.I0l0o(serialDescriptor, 7, S6.I00, vehicleInfoPeriod.imcuDschrgngEstdElecRng);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.vehOdo != null) {
            i2.I0l0o(serialDescriptor, 8, S6.I00, vehicleInfoPeriod.vehOdo);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.vehSpeed != null) {
            i2.I0l0o(serialDescriptor, 9, S6.I00, vehicleInfoPeriod.vehSpeed);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.acInCarTemperature != null) {
            i2.I0l0o(serialDescriptor, 10, S6.I00, vehicleInfoPeriod.acInCarTemperature);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.outsideCarTemperature != null) {
            i2.I0l0o(serialDescriptor, 11, S6.I00, vehicleInfoPeriod.outsideCarTemperature);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.frontLeftWindowPosition != null) {
            i2.I0l0o(serialDescriptor, 12, S6.I00, vehicleInfoPeriod.frontLeftWindowPosition);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.frontRightWindowPosition != null) {
            i2.I0l0o(serialDescriptor, 13, S6.I00, vehicleInfoPeriod.frontRightWindowPosition);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.rearLeftWindowPosition != null) {
            i2.I0l0o(serialDescriptor, 14, S6.I00, vehicleInfoPeriod.rearLeftWindowPosition);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.rearRightWindowPosition != null) {
            i2.I0l0o(serialDescriptor, 15, S6.I00, vehicleInfoPeriod.rearRightWindowPosition);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.frontLeftTirePressure != null) {
            i2.I0l0o(serialDescriptor, 16, C0147Km.I00, vehicleInfoPeriod.frontLeftTirePressure);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.frontRightTirePressure != null) {
            i2.I0l0o(serialDescriptor, 17, C0147Km.I00, vehicleInfoPeriod.frontRightTirePressure);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.rearLeftTirePressure != null) {
            i2.I0l0o(serialDescriptor, 18, C0147Km.I00, vehicleInfoPeriod.rearLeftTirePressure);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.rearRightTirePressure != null) {
            i2.I0l0o(serialDescriptor, 19, C0147Km.I00, vehicleInfoPeriod.rearRightTirePressure);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.flTireTem != null) {
            i2.I0l0o(serialDescriptor, 20, S6.I00, vehicleInfoPeriod.flTireTem);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.frTireTem != null) {
            i2.I0l0o(serialDescriptor, 21, S6.I00, vehicleInfoPeriod.frTireTem);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.rlTireTem != null) {
            i2.I0l0o(serialDescriptor, 22, S6.I00, vehicleInfoPeriod.rlTireTem);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.rrTireTem != null) {
            i2.I0l0o(serialDescriptor, 23, S6.I00, vehicleInfoPeriod.rrTireTem);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.chargingRemainTime != null) {
            i2.I0l0o(serialDescriptor, 24, S6.I00, vehicleInfoPeriod.chargingRemainTime);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.disChargingRemainTime != null) {
            i2.I0l0o(serialDescriptor, 25, S6.I00, vehicleInfoPeriod.disChargingRemainTime);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.chrgngAddedElecRng != null) {
            i2.I0l0o(serialDescriptor, 26, S6.I00, vehicleInfoPeriod.chrgngAddedElecRng);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.elecConsumePer100Km != null) {
            i2.I0l0o(serialDescriptor, 27, S6.I00, vehicleInfoPeriod.elecConsumePer100Km);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.elecConsumeRunning != null) {
            i2.I0l0o(serialDescriptor, 28, S6.I00, vehicleInfoPeriod.elecConsumeRunning);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.elecConsumeRunningAlt != null) {
            i2.I0l0o(serialDescriptor, 29, S6.I00, vehicleInfoPeriod.elecConsumeRunningAlt);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.battSoc != null) {
            i2.I0l0o(serialDescriptor, 30, S6.I00, vehicleInfoPeriod.battSoc);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.battVoltage != null) {
            i2.I0l0o(serialDescriptor, 31, S6.I00, vehicleInfoPeriod.battVoltage);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.latitude != null) {
            i2.I0l0o(serialDescriptor, 32, S6.I00, vehicleInfoPeriod.latitude);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.longitude != null) {
            i2.I0l0o(serialDescriptor, 33, S6.I00, vehicleInfoPeriod.longitude);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoPeriod.coOdntSysFmt != null) {
            i2.I0l0o(serialDescriptor, 34, C1573xh.I00, vehicleInfoPeriod.coOdntSysFmt);
        }
        if (!i2.I0OooI11(serialDescriptor) && vehicleInfoPeriod.eventTime == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 35, C0147Km.I00, vehicleInfoPeriod.eventTime);
    }

    public final Double component1() {
        return this.bmsPackSoc;
    }

    public final Double component10() {
        return this.vehSpeed;
    }

    public final Double component11() {
        return this.acInCarTemperature;
    }

    public final Double component12() {
        return this.outsideCarTemperature;
    }

    public final Double component13() {
        return this.frontLeftWindowPosition;
    }

    public final Double component14() {
        return this.frontRightWindowPosition;
    }

    public final Double component15() {
        return this.rearLeftWindowPosition;
    }

    public final Double component16() {
        return this.rearRightWindowPosition;
    }

    public final Long component17() {
        return this.frontLeftTirePressure;
    }

    public final Long component18() {
        return this.frontRightTirePressure;
    }

    public final Long component19() {
        return this.rearLeftTirePressure;
    }

    public final Double component2() {
        return this.bmsPackSocDsp;
    }

    public final Long component20() {
        return this.rearRightTirePressure;
    }

    public final Double component21() {
        return this.flTireTem;
    }

    public final Double component22() {
        return this.frTireTem;
    }

    public final Double component23() {
        return this.rlTireTem;
    }

    public final Double component24() {
        return this.rrTireTem;
    }

    public final Double component25() {
        return this.chargingRemainTime;
    }

    public final Double component26() {
        return this.disChargingRemainTime;
    }

    public final Double component27() {
        return this.chrgngAddedElecRng;
    }

    public final Double component28() {
        return this.elecConsumePer100Km;
    }

    public final Double component29() {
        return this.elecConsumeRunning;
    }

    public final Double component3() {
        return this.bmsPackSoh;
    }

    public final Double component30() {
        return this.elecConsumeRunningAlt;
    }

    public final Double component31() {
        return this.battSoc;
    }

    public final Double component32() {
        return this.battVoltage;
    }

    public final Double component33() {
        return this.latitude;
    }

    public final Double component34() {
        return this.longitude;
    }

    public final Integer component35() {
        return this.coOdntSysFmt;
    }

    public final Long component36() {
        return this.eventTime;
    }

    public final Double component4() {
        return this.bmsPackCrnt;
    }

    public final Double component5() {
        return this.bmsPackVol;
    }

    public final Double component6() {
        return this.imcuVehElecRng;
    }

    public final Double component7() {
        return this.imcuChrgngEstdElecRng;
    }

    public final Double component8() {
        return this.imcuDschrgngEstdElecRng;
    }

    public final Double component9() {
        return this.vehOdo;
    }

    public final VehicleInfoPeriod copy(Double d, Double d2, Double d3, Double d4, Double d5, Double d6, Double d7, Double d8, Double d9, Double d10, Double d11, Double d12, Double d13, Double d14, Double d15, Double d16, Long l, Long l2, Long l3, Long l4, Double d17, Double d18, Double d19, Double d20, Double d21, Double d22, Double d23, Double d24, Double d25, Double d26, Double d27, Double d28, Double d29, Double d30, Integer num, Long l5) {
        return new VehicleInfoPeriod(d, d2, d3, d4, d5, d6, d7, d8, d9, d10, d11, d12, d13, d14, d15, d16, l, l2, l3, l4, d17, d18, d19, d20, d21, d22, d23, d24, d25, d26, d27, d28, d29, d30, num, l5);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof VehicleInfoPeriod)) {
            return false;
        }
        VehicleInfoPeriod vehicleInfoPeriod = (VehicleInfoPeriod) obj;
        return AbstractC0280Uh.I00oOIl(this.bmsPackSoc, vehicleInfoPeriod.bmsPackSoc) && AbstractC0280Uh.I00oOIl(this.bmsPackSocDsp, vehicleInfoPeriod.bmsPackSocDsp) && AbstractC0280Uh.I00oOIl(this.bmsPackSoh, vehicleInfoPeriod.bmsPackSoh) && AbstractC0280Uh.I00oOIl(this.bmsPackCrnt, vehicleInfoPeriod.bmsPackCrnt) && AbstractC0280Uh.I00oOIl(this.bmsPackVol, vehicleInfoPeriod.bmsPackVol) && AbstractC0280Uh.I00oOIl(this.imcuVehElecRng, vehicleInfoPeriod.imcuVehElecRng) && AbstractC0280Uh.I00oOIl(this.imcuChrgngEstdElecRng, vehicleInfoPeriod.imcuChrgngEstdElecRng) && AbstractC0280Uh.I00oOIl(this.imcuDschrgngEstdElecRng, vehicleInfoPeriod.imcuDschrgngEstdElecRng) && AbstractC0280Uh.I00oOIl(this.vehOdo, vehicleInfoPeriod.vehOdo) && AbstractC0280Uh.I00oOIl(this.vehSpeed, vehicleInfoPeriod.vehSpeed) && AbstractC0280Uh.I00oOIl(this.acInCarTemperature, vehicleInfoPeriod.acInCarTemperature) && AbstractC0280Uh.I00oOIl(this.outsideCarTemperature, vehicleInfoPeriod.outsideCarTemperature) && AbstractC0280Uh.I00oOIl(this.frontLeftWindowPosition, vehicleInfoPeriod.frontLeftWindowPosition) && AbstractC0280Uh.I00oOIl(this.frontRightWindowPosition, vehicleInfoPeriod.frontRightWindowPosition) && AbstractC0280Uh.I00oOIl(this.rearLeftWindowPosition, vehicleInfoPeriod.rearLeftWindowPosition) && AbstractC0280Uh.I00oOIl(this.rearRightWindowPosition, vehicleInfoPeriod.rearRightWindowPosition) && AbstractC0280Uh.I00oOIl(this.frontLeftTirePressure, vehicleInfoPeriod.frontLeftTirePressure) && AbstractC0280Uh.I00oOIl(this.frontRightTirePressure, vehicleInfoPeriod.frontRightTirePressure) && AbstractC0280Uh.I00oOIl(this.rearLeftTirePressure, vehicleInfoPeriod.rearLeftTirePressure) && AbstractC0280Uh.I00oOIl(this.rearRightTirePressure, vehicleInfoPeriod.rearRightTirePressure) && AbstractC0280Uh.I00oOIl(this.flTireTem, vehicleInfoPeriod.flTireTem) && AbstractC0280Uh.I00oOIl(this.frTireTem, vehicleInfoPeriod.frTireTem) && AbstractC0280Uh.I00oOIl(this.rlTireTem, vehicleInfoPeriod.rlTireTem) && AbstractC0280Uh.I00oOIl(this.rrTireTem, vehicleInfoPeriod.rrTireTem) && AbstractC0280Uh.I00oOIl(this.chargingRemainTime, vehicleInfoPeriod.chargingRemainTime) && AbstractC0280Uh.I00oOIl(this.disChargingRemainTime, vehicleInfoPeriod.disChargingRemainTime) && AbstractC0280Uh.I00oOIl(this.chrgngAddedElecRng, vehicleInfoPeriod.chrgngAddedElecRng) && AbstractC0280Uh.I00oOIl(this.elecConsumePer100Km, vehicleInfoPeriod.elecConsumePer100Km) && AbstractC0280Uh.I00oOIl(this.elecConsumeRunning, vehicleInfoPeriod.elecConsumeRunning) && AbstractC0280Uh.I00oOIl(this.elecConsumeRunningAlt, vehicleInfoPeriod.elecConsumeRunningAlt) && AbstractC0280Uh.I00oOIl(this.battSoc, vehicleInfoPeriod.battSoc) && AbstractC0280Uh.I00oOIl(this.battVoltage, vehicleInfoPeriod.battVoltage) && AbstractC0280Uh.I00oOIl(this.latitude, vehicleInfoPeriod.latitude) && AbstractC0280Uh.I00oOIl(this.longitude, vehicleInfoPeriod.longitude) && AbstractC0280Uh.I00oOIl(this.coOdntSysFmt, vehicleInfoPeriod.coOdntSysFmt) && AbstractC0280Uh.I00oOIl(this.eventTime, vehicleInfoPeriod.eventTime);
    }

    public final Double getAcInCarTemperature() {
        return this.acInCarTemperature;
    }

    public final Double getBattSoc() {
        return this.battSoc;
    }

    public final Double getBattVoltage() {
        return this.battVoltage;
    }

    public final Double getBmsPackCrnt() {
        return this.bmsPackCrnt;
    }

    public final Double getBmsPackSoc() {
        return this.bmsPackSoc;
    }

    public final Double getBmsPackSocDsp() {
        return this.bmsPackSocDsp;
    }

    public final Double getBmsPackSoh() {
        return this.bmsPackSoh;
    }

    public final Double getBmsPackVol() {
        return this.bmsPackVol;
    }

    public final Double getChargingRemainTime() {
        return this.chargingRemainTime;
    }

    public final Double getChrgngAddedElecRng() {
        return this.chrgngAddedElecRng;
    }

    public final Integer getCoOdntSysFmt() {
        return this.coOdntSysFmt;
    }

    public final Double getDisChargingRemainTime() {
        return this.disChargingRemainTime;
    }

    public final Double getElecConsumePer100Km() {
        return this.elecConsumePer100Km;
    }

    public final Double getElecConsumeRunning() {
        return this.elecConsumeRunning;
    }

    public final Double getElecConsumeRunningAlt() {
        return this.elecConsumeRunningAlt;
    }

    public final Long getEventTime() {
        return this.eventTime;
    }

    public final Double getFlTireTem() {
        return this.flTireTem;
    }

    public final Double getFrTireTem() {
        return this.frTireTem;
    }

    public final Long getFrontLeftTirePressure() {
        return this.frontLeftTirePressure;
    }

    public final Double getFrontLeftWindowPosition() {
        return this.frontLeftWindowPosition;
    }

    public final Long getFrontRightTirePressure() {
        return this.frontRightTirePressure;
    }

    public final Double getFrontRightWindowPosition() {
        return this.frontRightWindowPosition;
    }

    public final Double getImcuChrgngEstdElecRng() {
        return this.imcuChrgngEstdElecRng;
    }

    public final Double getImcuDschrgngEstdElecRng() {
        return this.imcuDschrgngEstdElecRng;
    }

    public final Double getImcuVehElecRng() {
        return this.imcuVehElecRng;
    }

    public final Double getLatitude() {
        return this.latitude;
    }

    public final Double getLongitude() {
        return this.longitude;
    }

    public final Double getOutsideCarTemperature() {
        return this.outsideCarTemperature;
    }

    public final Long getRearLeftTirePressure() {
        return this.rearLeftTirePressure;
    }

    public final Double getRearLeftWindowPosition() {
        return this.rearLeftWindowPosition;
    }

    public final Long getRearRightTirePressure() {
        return this.rearRightTirePressure;
    }

    public final Double getRearRightWindowPosition() {
        return this.rearRightWindowPosition;
    }

    public final Double getRlTireTem() {
        return this.rlTireTem;
    }

    public final Double getRrTireTem() {
        return this.rrTireTem;
    }

    public final Double getVehOdo() {
        return this.vehOdo;
    }

    public final Double getVehSpeed() {
        return this.vehSpeed;
    }

    public int hashCode() {
        Double d = this.bmsPackSoc;
        int iHashCode = (d == null ? 0 : d.hashCode()) * 31;
        Double d2 = this.bmsPackSocDsp;
        int iHashCode2 = (iHashCode + (d2 == null ? 0 : d2.hashCode())) * 31;
        Double d3 = this.bmsPackSoh;
        int iHashCode3 = (iHashCode2 + (d3 == null ? 0 : d3.hashCode())) * 31;
        Double d4 = this.bmsPackCrnt;
        int iHashCode4 = (iHashCode3 + (d4 == null ? 0 : d4.hashCode())) * 31;
        Double d5 = this.bmsPackVol;
        int iHashCode5 = (iHashCode4 + (d5 == null ? 0 : d5.hashCode())) * 31;
        Double d6 = this.imcuVehElecRng;
        int iHashCode6 = (iHashCode5 + (d6 == null ? 0 : d6.hashCode())) * 31;
        Double d7 = this.imcuChrgngEstdElecRng;
        int iHashCode7 = (iHashCode6 + (d7 == null ? 0 : d7.hashCode())) * 31;
        Double d8 = this.imcuDschrgngEstdElecRng;
        int iHashCode8 = (iHashCode7 + (d8 == null ? 0 : d8.hashCode())) * 31;
        Double d9 = this.vehOdo;
        int iHashCode9 = (iHashCode8 + (d9 == null ? 0 : d9.hashCode())) * 31;
        Double d10 = this.vehSpeed;
        int iHashCode10 = (iHashCode9 + (d10 == null ? 0 : d10.hashCode())) * 31;
        Double d11 = this.acInCarTemperature;
        int iHashCode11 = (iHashCode10 + (d11 == null ? 0 : d11.hashCode())) * 31;
        Double d12 = this.outsideCarTemperature;
        int iHashCode12 = (iHashCode11 + (d12 == null ? 0 : d12.hashCode())) * 31;
        Double d13 = this.frontLeftWindowPosition;
        int iHashCode13 = (iHashCode12 + (d13 == null ? 0 : d13.hashCode())) * 31;
        Double d14 = this.frontRightWindowPosition;
        int iHashCode14 = (iHashCode13 + (d14 == null ? 0 : d14.hashCode())) * 31;
        Double d15 = this.rearLeftWindowPosition;
        int iHashCode15 = (iHashCode14 + (d15 == null ? 0 : d15.hashCode())) * 31;
        Double d16 = this.rearRightWindowPosition;
        int iHashCode16 = (iHashCode15 + (d16 == null ? 0 : d16.hashCode())) * 31;
        Long l = this.frontLeftTirePressure;
        int iHashCode17 = (iHashCode16 + (l == null ? 0 : l.hashCode())) * 31;
        Long l2 = this.frontRightTirePressure;
        int iHashCode18 = (iHashCode17 + (l2 == null ? 0 : l2.hashCode())) * 31;
        Long l3 = this.rearLeftTirePressure;
        int iHashCode19 = (iHashCode18 + (l3 == null ? 0 : l3.hashCode())) * 31;
        Long l4 = this.rearRightTirePressure;
        int iHashCode20 = (iHashCode19 + (l4 == null ? 0 : l4.hashCode())) * 31;
        Double d17 = this.flTireTem;
        int iHashCode21 = (iHashCode20 + (d17 == null ? 0 : d17.hashCode())) * 31;
        Double d18 = this.frTireTem;
        int iHashCode22 = (iHashCode21 + (d18 == null ? 0 : d18.hashCode())) * 31;
        Double d19 = this.rlTireTem;
        int iHashCode23 = (iHashCode22 + (d19 == null ? 0 : d19.hashCode())) * 31;
        Double d20 = this.rrTireTem;
        int iHashCode24 = (iHashCode23 + (d20 == null ? 0 : d20.hashCode())) * 31;
        Double d21 = this.chargingRemainTime;
        int iHashCode25 = (iHashCode24 + (d21 == null ? 0 : d21.hashCode())) * 31;
        Double d22 = this.disChargingRemainTime;
        int iHashCode26 = (iHashCode25 + (d22 == null ? 0 : d22.hashCode())) * 31;
        Double d23 = this.chrgngAddedElecRng;
        int iHashCode27 = (iHashCode26 + (d23 == null ? 0 : d23.hashCode())) * 31;
        Double d24 = this.elecConsumePer100Km;
        int iHashCode28 = (iHashCode27 + (d24 == null ? 0 : d24.hashCode())) * 31;
        Double d25 = this.elecConsumeRunning;
        int iHashCode29 = (iHashCode28 + (d25 == null ? 0 : d25.hashCode())) * 31;
        Double d26 = this.elecConsumeRunningAlt;
        int iHashCode30 = (iHashCode29 + (d26 == null ? 0 : d26.hashCode())) * 31;
        Double d27 = this.battSoc;
        int iHashCode31 = (iHashCode30 + (d27 == null ? 0 : d27.hashCode())) * 31;
        Double d28 = this.battVoltage;
        int iHashCode32 = (iHashCode31 + (d28 == null ? 0 : d28.hashCode())) * 31;
        Double d29 = this.latitude;
        int iHashCode33 = (iHashCode32 + (d29 == null ? 0 : d29.hashCode())) * 31;
        Double d30 = this.longitude;
        int iHashCode34 = (iHashCode33 + (d30 == null ? 0 : d30.hashCode())) * 31;
        Integer num = this.coOdntSysFmt;
        int iHashCode35 = (iHashCode34 + (num == null ? 0 : num.hashCode())) * 31;
        Long l5 = this.eventTime;
        return iHashCode35 + (l5 != null ? l5.hashCode() : 0);
    }

    public String toString() {
        return "VehicleInfoPeriod(bmsPackSoc=" + this.bmsPackSoc + ", bmsPackSocDsp=" + this.bmsPackSocDsp + ", bmsPackSoh=" + this.bmsPackSoh + ", bmsPackCrnt=" + this.bmsPackCrnt + ", bmsPackVol=" + this.bmsPackVol + ", imcuVehElecRng=" + this.imcuVehElecRng + ", imcuChrgngEstdElecRng=" + this.imcuChrgngEstdElecRng + ", imcuDschrgngEstdElecRng=" + this.imcuDschrgngEstdElecRng + ", vehOdo=" + this.vehOdo + ", vehSpeed=" + this.vehSpeed + ", acInCarTemperature=" + this.acInCarTemperature + ", outsideCarTemperature=" + this.outsideCarTemperature + ", frontLeftWindowPosition=" + this.frontLeftWindowPosition + ", frontRightWindowPosition=" + this.frontRightWindowPosition + ", rearLeftWindowPosition=" + this.rearLeftWindowPosition + ", rearRightWindowPosition=" + this.rearRightWindowPosition + ", frontLeftTirePressure=" + this.frontLeftTirePressure + ", frontRightTirePressure=" + this.frontRightTirePressure + ", rearLeftTirePressure=" + this.rearLeftTirePressure + ", rearRightTirePressure=" + this.rearRightTirePressure + ", flTireTem=" + this.flTireTem + ", frTireTem=" + this.frTireTem + ", rlTireTem=" + this.rlTireTem + ", rrTireTem=" + this.rrTireTem + ", chargingRemainTime=" + this.chargingRemainTime + ", disChargingRemainTime=" + this.disChargingRemainTime + ", chrgngAddedElecRng=" + this.chrgngAddedElecRng + ", elecConsumePer100Km=" + this.elecConsumePer100Km + ", elecConsumeRunning=" + this.elecConsumeRunning + ", elecConsumeRunningAlt=" + this.elecConsumeRunningAlt + ", battSoc=" + this.battSoc + ", battVoltage=" + this.battVoltage + ", latitude=" + this.latitude + ", longitude=" + this.longitude + ", coOdntSysFmt=" + this.coOdntSysFmt + ", eventTime=" + this.eventTime + ")";
    }

    public VehicleInfoPeriod(int i, int i2, Double d, Double d2, Double d3, Double d4, Double d5, Double d6, Double d7, Double d8, Double d9, Double d10, Double d11, Double d12, Double d13, Double d14, Double d15, Double d16, Long l, Long l2, Long l3, Long l4, Double d17, Double d18, Double d19, Double d20, Double d21, Double d22, Double d23, Double d24, Double d25, Double d26, Double d27, Double d28, Double d29, Double d30, Integer num, Long l5, IC ic) {
        if ((i & 1) == 0) {
            this.bmsPackSoc = null;
        } else {
            this.bmsPackSoc = d;
        }
        if ((i & 2) == 0) {
            this.bmsPackSocDsp = null;
        } else {
            this.bmsPackSocDsp = d2;
        }
        if ((i & 4) == 0) {
            this.bmsPackSoh = null;
        } else {
            this.bmsPackSoh = d3;
        }
        if ((i & 8) == 0) {
            this.bmsPackCrnt = null;
        } else {
            this.bmsPackCrnt = d4;
        }
        if ((i & 16) == 0) {
            this.bmsPackVol = null;
        } else {
            this.bmsPackVol = d5;
        }
        if ((i & 32) == 0) {
            this.imcuVehElecRng = null;
        } else {
            this.imcuVehElecRng = d6;
        }
        if ((i & 64) == 0) {
            this.imcuChrgngEstdElecRng = null;
        } else {
            this.imcuChrgngEstdElecRng = d7;
        }
        if ((i & 128) == 0) {
            this.imcuDschrgngEstdElecRng = null;
        } else {
            this.imcuDschrgngEstdElecRng = d8;
        }
        if ((i & 256) == 0) {
            this.vehOdo = null;
        } else {
            this.vehOdo = d9;
        }
        if ((i & 512) == 0) {
            this.vehSpeed = null;
        } else {
            this.vehSpeed = d10;
        }
        if ((i & 1024) == 0) {
            this.acInCarTemperature = null;
        } else {
            this.acInCarTemperature = d11;
        }
        if ((i & NewHope.SENDB_BYTES) == 0) {
            this.outsideCarTemperature = null;
        } else {
            this.outsideCarTemperature = d12;
        }
        if ((i & 4096) == 0) {
            this.frontLeftWindowPosition = null;
        } else {
            this.frontLeftWindowPosition = d13;
        }
        if ((i & 8192) == 0) {
            this.frontRightWindowPosition = null;
        } else {
            this.frontRightWindowPosition = d14;
        }
        if ((i & 16384) == 0) {
            this.rearLeftWindowPosition = null;
        } else {
            this.rearLeftWindowPosition = d15;
        }
        if ((32768 & i) == 0) {
            this.rearRightWindowPosition = null;
        } else {
            this.rearRightWindowPosition = d16;
        }
        if ((65536 & i) == 0) {
            this.frontLeftTirePressure = null;
        } else {
            this.frontLeftTirePressure = l;
        }
        if ((131072 & i) == 0) {
            this.frontRightTirePressure = null;
        } else {
            this.frontRightTirePressure = l2;
        }
        if ((262144 & i) == 0) {
            this.rearLeftTirePressure = null;
        } else {
            this.rearLeftTirePressure = l3;
        }
        if ((524288 & i) == 0) {
            this.rearRightTirePressure = null;
        } else {
            this.rearRightTirePressure = l4;
        }
        if ((1048576 & i) == 0) {
            this.flTireTem = null;
        } else {
            this.flTireTem = d17;
        }
        if ((2097152 & i) == 0) {
            this.frTireTem = null;
        } else {
            this.frTireTem = d18;
        }
        if ((4194304 & i) == 0) {
            this.rlTireTem = null;
        } else {
            this.rlTireTem = d19;
        }
        if ((8388608 & i) == 0) {
            this.rrTireTem = null;
        } else {
            this.rrTireTem = d20;
        }
        if ((16777216 & i) == 0) {
            this.chargingRemainTime = null;
        } else {
            this.chargingRemainTime = d21;
        }
        if ((33554432 & i) == 0) {
            this.disChargingRemainTime = null;
        } else {
            this.disChargingRemainTime = d22;
        }
        if ((67108864 & i) == 0) {
            this.chrgngAddedElecRng = null;
        } else {
            this.chrgngAddedElecRng = d23;
        }
        if ((134217728 & i) == 0) {
            this.elecConsumePer100Km = null;
        } else {
            this.elecConsumePer100Km = d24;
        }
        if ((268435456 & i) == 0) {
            this.elecConsumeRunning = null;
        } else {
            this.elecConsumeRunning = d25;
        }
        if ((536870912 & i) == 0) {
            this.elecConsumeRunningAlt = null;
        } else {
            this.elecConsumeRunningAlt = d26;
        }
        if ((1073741824 & i) == 0) {
            this.battSoc = null;
        } else {
            this.battSoc = d27;
        }
        if ((i & Integer.MIN_VALUE) == 0) {
            this.battVoltage = null;
        } else {
            this.battVoltage = d28;
        }
        if ((i2 & 1) == 0) {
            this.latitude = null;
        } else {
            this.latitude = d29;
        }
        if ((i2 & 2) == 0) {
            this.longitude = null;
        } else {
            this.longitude = d30;
        }
        if ((i2 & 4) == 0) {
            this.coOdntSysFmt = null;
        } else {
            this.coOdntSysFmt = num;
        }
        if ((i2 & 8) == 0) {
            this.eventTime = null;
        } else {
            this.eventTime = l5;
        }
    }

    public VehicleInfoPeriod(Double d, Double d2, Double d3, Double d4, Double d5, Double d6, Double d7, Double d8, Double d9, Double d10, Double d11, Double d12, Double d13, Double d14, Double d15, Double d16, Long l, Long l2, Long l3, Long l4, Double d17, Double d18, Double d19, Double d20, Double d21, Double d22, Double d23, Double d24, Double d25, Double d26, Double d27, Double d28, Double d29, Double d30, Integer num, Long l5) {
        this.bmsPackSoc = d;
        this.bmsPackSocDsp = d2;
        this.bmsPackSoh = d3;
        this.bmsPackCrnt = d4;
        this.bmsPackVol = d5;
        this.imcuVehElecRng = d6;
        this.imcuChrgngEstdElecRng = d7;
        this.imcuDschrgngEstdElecRng = d8;
        this.vehOdo = d9;
        this.vehSpeed = d10;
        this.acInCarTemperature = d11;
        this.outsideCarTemperature = d12;
        this.frontLeftWindowPosition = d13;
        this.frontRightWindowPosition = d14;
        this.rearLeftWindowPosition = d15;
        this.rearRightWindowPosition = d16;
        this.frontLeftTirePressure = l;
        this.frontRightTirePressure = l2;
        this.rearLeftTirePressure = l3;
        this.rearRightTirePressure = l4;
        this.flTireTem = d17;
        this.frTireTem = d18;
        this.rlTireTem = d19;
        this.rrTireTem = d20;
        this.chargingRemainTime = d21;
        this.disChargingRemainTime = d22;
        this.chrgngAddedElecRng = d23;
        this.elecConsumePer100Km = d24;
        this.elecConsumeRunning = d25;
        this.elecConsumeRunningAlt = d26;
        this.battSoc = d27;
        this.battVoltage = d28;
        this.latitude = d29;
        this.longitude = d30;
        this.coOdntSysFmt = num;
        this.eventTime = l5;
    }

    public static /* synthetic */ void getAcInCarTemperature$annotations() {
    }

    public static /* synthetic */ void getBattSoc$annotations() {
    }

    public static /* synthetic */ void getBattVoltage$annotations() {
    }

    public static /* synthetic */ void getBmsPackCrnt$annotations() {
    }

    public static /* synthetic */ void getBmsPackSoc$annotations() {
    }

    public static /* synthetic */ void getBmsPackSocDsp$annotations() {
    }

    public static /* synthetic */ void getBmsPackSoh$annotations() {
    }

    public static /* synthetic */ void getBmsPackVol$annotations() {
    }

    public static /* synthetic */ void getChargingRemainTime$annotations() {
    }

    public static /* synthetic */ void getChrgngAddedElecRng$annotations() {
    }

    public static /* synthetic */ void getCoOdntSysFmt$annotations() {
    }

    public static /* synthetic */ void getDisChargingRemainTime$annotations() {
    }

    public static /* synthetic */ void getElecConsumePer100Km$annotations() {
    }

    public static /* synthetic */ void getElecConsumeRunning$annotations() {
    }

    public static /* synthetic */ void getElecConsumeRunningAlt$annotations() {
    }

    public static /* synthetic */ void getEventTime$annotations() {
    }

    public static /* synthetic */ void getFlTireTem$annotations() {
    }

    public static /* synthetic */ void getFrTireTem$annotations() {
    }

    public static /* synthetic */ void getFrontLeftTirePressure$annotations() {
    }

    public static /* synthetic */ void getFrontLeftWindowPosition$annotations() {
    }

    public static /* synthetic */ void getFrontRightTirePressure$annotations() {
    }

    public static /* synthetic */ void getFrontRightWindowPosition$annotations() {
    }

    public static /* synthetic */ void getImcuChrgngEstdElecRng$annotations() {
    }

    public static /* synthetic */ void getImcuDschrgngEstdElecRng$annotations() {
    }

    public static /* synthetic */ void getImcuVehElecRng$annotations() {
    }

    public static /* synthetic */ void getLatitude$annotations() {
    }

    public static /* synthetic */ void getLongitude$annotations() {
    }

    public static /* synthetic */ void getOutsideCarTemperature$annotations() {
    }

    public static /* synthetic */ void getRearLeftTirePressure$annotations() {
    }

    public static /* synthetic */ void getRearLeftWindowPosition$annotations() {
    }

    public static /* synthetic */ void getRearRightTirePressure$annotations() {
    }

    public static /* synthetic */ void getRearRightWindowPosition$annotations() {
    }

    public static /* synthetic */ void getRlTireTem$annotations() {
    }

    public static /* synthetic */ void getRrTireTem$annotations() {
    }

    public static /* synthetic */ void getVehOdo$annotations() {
    }

    public static /* synthetic */ void getVehSpeed$annotations() {
    }

    public /* synthetic */ VehicleInfoPeriod(Double d, Double d2, Double d3, Double d4, Double d5, Double d6, Double d7, Double d8, Double d9, Double d10, Double d11, Double d12, Double d13, Double d14, Double d15, Double d16, Long l, Long l2, Long l3, Long l4, Double d17, Double d18, Double d19, Double d20, Double d21, Double d22, Double d23, Double d24, Double d25, Double d26, Double d27, Double d28, Double d29, Double d30, Integer num, Long l5, int i, int i2, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : d, (i & 2) != 0 ? null : d2, (i & 4) != 0 ? null : d3, (i & 8) != 0 ? null : d4, (i & 16) != 0 ? null : d5, (i & 32) != 0 ? null : d6, (i & 64) != 0 ? null : d7, (i & 128) != 0 ? null : d8, (i & 256) != 0 ? null : d9, (i & 512) != 0 ? null : d10, (i & 1024) != 0 ? null : d11, (i & NewHope.SENDB_BYTES) != 0 ? null : d12, (i & 4096) != 0 ? null : d13, (i & 8192) != 0 ? null : d14, (i & 16384) != 0 ? null : d15, (i & 32768) != 0 ? null : d16, (i & 65536) != 0 ? null : l, (i & 131072) != 0 ? null : l2, (i & 262144) != 0 ? null : l3, (i & 524288) != 0 ? null : l4, (i & 1048576) != 0 ? null : d17, (i & 2097152) != 0 ? null : d18, (i & 4194304) != 0 ? null : d19, (i & 8388608) != 0 ? null : d20, (i & 16777216) != 0 ? null : d21, (i & 33554432) != 0 ? null : d22, (i & 67108864) != 0 ? null : d23, (i & 134217728) != 0 ? null : d24, (i & 268435456) != 0 ? null : d25, (i & 536870912) != 0 ? null : d26, (i & 1073741824) != 0 ? null : d27, (i & Integer.MIN_VALUE) != 0 ? null : d28, (i2 & 1) != 0 ? null : d29, (i2 & 2) != 0 ? null : d30, (i2 & 4) != 0 ? null : num, (i2 & 8) != 0 ? null : l5);
    }
}
