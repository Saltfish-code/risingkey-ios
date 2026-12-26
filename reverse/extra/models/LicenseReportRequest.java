package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0916l5;
import o0.C1087oF;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.O8;
import o0.Xv;
import org.bouncycastle.pqc.crypto.newhope.NewHope;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class LicenseReportRequest {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String androidVersion;
    private final String appVersion;
    private final boolean batteryOptIgnored;
    private final boolean bleAuthenticated;
    private final boolean bleBonded;
    private final boolean bleKeySynced;
    private final String bleLastStatus;
    private final boolean companionAssociated;
    private final String deviceId;
    private final String deviceModel;
    private final String event;
    private final String phone;
    private final String vehicleName;
    private final String vin;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return LicenseReportRequest$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ LicenseReportRequest(int i, String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, boolean z, boolean z2, boolean z3, boolean z4, boolean z5, String str9, IC ic) {
        if (1 != (i & 1)) {
            Xv.I0oIo(i, 1, LicenseReportRequest$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        this.phone = str;
        if ((i & 2) == 0) {
            this.vin = "";
        } else {
            this.vin = str2;
        }
        if ((i & 4) == 0) {
            this.vehicleName = "";
        } else {
            this.vehicleName = str3;
        }
        if ((i & 8) == 0) {
            this.deviceId = "";
        } else {
            this.deviceId = str4;
        }
        if ((i & 16) == 0) {
            this.deviceModel = "";
        } else {
            this.deviceModel = str5;
        }
        if ((i & 32) == 0) {
            this.androidVersion = "";
        } else {
            this.androidVersion = str6;
        }
        if ((i & 64) == 0) {
            this.appVersion = "";
        } else {
            this.appVersion = str7;
        }
        if ((i & 128) == 0) {
            this.event = "check";
        } else {
            this.event = str8;
        }
        if ((i & 256) == 0) {
            this.bleKeySynced = false;
        } else {
            this.bleKeySynced = z;
        }
        if ((i & 512) == 0) {
            this.bleBonded = false;
        } else {
            this.bleBonded = z2;
        }
        if ((i & 1024) == 0) {
            this.bleAuthenticated = false;
        } else {
            this.bleAuthenticated = z3;
        }
        if ((i & NewHope.SENDB_BYTES) == 0) {
            this.companionAssociated = false;
        } else {
            this.companionAssociated = z4;
        }
        if ((i & 4096) == 0) {
            this.batteryOptIgnored = false;
        } else {
            this.batteryOptIgnored = z5;
        }
        if ((i & 8192) == 0) {
            this.bleLastStatus = "";
        } else {
            this.bleLastStatus = str9;
        }
    }

    public static final /* synthetic */ void write$Self$app_release(LicenseReportRequest licenseReportRequest, I2 i2, SerialDescriptor serialDescriptor) {
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0ol0(serialDescriptor, 0, licenseReportRequest.phone);
        if (c1087oF.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseReportRequest.vin, "")) {
            c1087oF.I0ol0(serialDescriptor, 1, licenseReportRequest.vin);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseReportRequest.vehicleName, "")) {
            c1087oF.I0ol0(serialDescriptor, 2, licenseReportRequest.vehicleName);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseReportRequest.deviceId, "")) {
            c1087oF.I0ol0(serialDescriptor, 3, licenseReportRequest.deviceId);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseReportRequest.deviceModel, "")) {
            c1087oF.I0ol0(serialDescriptor, 4, licenseReportRequest.deviceModel);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseReportRequest.androidVersion, "")) {
            c1087oF.I0ol0(serialDescriptor, 5, licenseReportRequest.androidVersion);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseReportRequest.appVersion, "")) {
            c1087oF.I0ol0(serialDescriptor, 6, licenseReportRequest.appVersion);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseReportRequest.event, "check")) {
            c1087oF.I0ol0(serialDescriptor, 7, licenseReportRequest.event);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || licenseReportRequest.bleKeySynced) {
            c1087oF.I0l1OIo0(serialDescriptor, 8, licenseReportRequest.bleKeySynced);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || licenseReportRequest.bleBonded) {
            c1087oF.I0l1OIo0(serialDescriptor, 9, licenseReportRequest.bleBonded);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || licenseReportRequest.bleAuthenticated) {
            c1087oF.I0l1OIo0(serialDescriptor, 10, licenseReportRequest.bleAuthenticated);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || licenseReportRequest.companionAssociated) {
            c1087oF.I0l1OIo0(serialDescriptor, 11, licenseReportRequest.companionAssociated);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || licenseReportRequest.batteryOptIgnored) {
            c1087oF.I0l1OIo0(serialDescriptor, 12, licenseReportRequest.batteryOptIgnored);
        }
        if (!c1087oF.I0OooI11(serialDescriptor) && AbstractC0280Uh.I00oOIl(licenseReportRequest.bleLastStatus, "")) {
            return;
        }
        c1087oF.I0ol0(serialDescriptor, 13, licenseReportRequest.bleLastStatus);
    }

    public final String component1() {
        return this.phone;
    }

    public final boolean component10() {
        return this.bleBonded;
    }

    public final boolean component11() {
        return this.bleAuthenticated;
    }

    public final boolean component12() {
        return this.companionAssociated;
    }

    public final boolean component13() {
        return this.batteryOptIgnored;
    }

    public final String component14() {
        return this.bleLastStatus;
    }

    public final String component2() {
        return this.vin;
    }

    public final String component3() {
        return this.vehicleName;
    }

    public final String component4() {
        return this.deviceId;
    }

    public final String component5() {
        return this.deviceModel;
    }

    public final String component6() {
        return this.androidVersion;
    }

    public final String component7() {
        return this.appVersion;
    }

    public final String component8() {
        return this.event;
    }

    public final boolean component9() {
        return this.bleKeySynced;
    }

    public final LicenseReportRequest copy(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, boolean z, boolean z2, boolean z3, boolean z4, boolean z5, String str9) {
        AbstractC0280Uh.I0O(str, "phone");
        AbstractC0280Uh.I0O(str2, "vin");
        AbstractC0280Uh.I0O(str3, "vehicleName");
        AbstractC0280Uh.I0O(str4, "deviceId");
        AbstractC0280Uh.I0O(str5, "deviceModel");
        AbstractC0280Uh.I0O(str6, "androidVersion");
        AbstractC0280Uh.I0O(str7, "appVersion");
        AbstractC0280Uh.I0O(str8, "event");
        AbstractC0280Uh.I0O(str9, "bleLastStatus");
        return new LicenseReportRequest(str, str2, str3, str4, str5, str6, str7, str8, z, z2, z3, z4, z5, str9);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof LicenseReportRequest)) {
            return false;
        }
        LicenseReportRequest licenseReportRequest = (LicenseReportRequest) obj;
        return AbstractC0280Uh.I00oOIl(this.phone, licenseReportRequest.phone) && AbstractC0280Uh.I00oOIl(this.vin, licenseReportRequest.vin) && AbstractC0280Uh.I00oOIl(this.vehicleName, licenseReportRequest.vehicleName) && AbstractC0280Uh.I00oOIl(this.deviceId, licenseReportRequest.deviceId) && AbstractC0280Uh.I00oOIl(this.deviceModel, licenseReportRequest.deviceModel) && AbstractC0280Uh.I00oOIl(this.androidVersion, licenseReportRequest.androidVersion) && AbstractC0280Uh.I00oOIl(this.appVersion, licenseReportRequest.appVersion) && AbstractC0280Uh.I00oOIl(this.event, licenseReportRequest.event) && this.bleKeySynced == licenseReportRequest.bleKeySynced && this.bleBonded == licenseReportRequest.bleBonded && this.bleAuthenticated == licenseReportRequest.bleAuthenticated && this.companionAssociated == licenseReportRequest.companionAssociated && this.batteryOptIgnored == licenseReportRequest.batteryOptIgnored && AbstractC0280Uh.I00oOIl(this.bleLastStatus, licenseReportRequest.bleLastStatus);
    }

    public final String getAndroidVersion() {
        return this.androidVersion;
    }

    public final String getAppVersion() {
        return this.appVersion;
    }

    public final boolean getBatteryOptIgnored() {
        return this.batteryOptIgnored;
    }

    public final boolean getBleAuthenticated() {
        return this.bleAuthenticated;
    }

    public final boolean getBleBonded() {
        return this.bleBonded;
    }

    public final boolean getBleKeySynced() {
        return this.bleKeySynced;
    }

    public final String getBleLastStatus() {
        return this.bleLastStatus;
    }

    public final boolean getCompanionAssociated() {
        return this.companionAssociated;
    }

    public final String getDeviceId() {
        return this.deviceId;
    }

    public final String getDeviceModel() {
        return this.deviceModel;
    }

    public final String getEvent() {
        return this.event;
    }

    public final String getPhone() {
        return this.phone;
    }

    public final String getVehicleName() {
        return this.vehicleName;
    }

    public final String getVin() {
        return this.vin;
    }

    public int hashCode() {
        return this.bleLastStatus.hashCode() + AbstractC0551dy.I00l0lo(AbstractC0551dy.I00l0lo(AbstractC0551dy.I00l0lo(AbstractC0551dy.I00l0lo(AbstractC0551dy.I00l0lo(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(this.phone.hashCode() * 31, 31, this.vin), 31, this.vehicleName), 31, this.deviceId), 31, this.deviceModel), 31, this.androidVersion), 31, this.appVersion), 31, this.event), 31, this.bleKeySynced), 31, this.bleBonded), 31, this.bleAuthenticated), 31, this.companionAssociated), 31, this.batteryOptIgnored);
    }

    public String toString() {
        String str = this.phone;
        String str2 = this.vin;
        String str3 = this.vehicleName;
        String str4 = this.deviceId;
        String str5 = this.deviceModel;
        String str6 = this.androidVersion;
        String str7 = this.appVersion;
        String str8 = this.event;
        boolean z = this.bleKeySynced;
        boolean z2 = this.bleBonded;
        boolean z3 = this.bleAuthenticated;
        boolean z4 = this.companionAssociated;
        boolean z5 = this.batteryOptIgnored;
        String str9 = this.bleLastStatus;
        StringBuilder sbI0O = AbstractC0551dy.I0O("LicenseReportRequest(phone=", str, ", vin=", str2, ", vehicleName=");
        O8.I0l1oI0(sbI0O, str3, ", deviceId=", str4, ", deviceModel=");
        O8.I0l1oI0(sbI0O, str5, ", androidVersion=", str6, ", appVersion=");
        O8.I0l1oI0(sbI0O, str7, ", event=", str8, ", bleKeySynced=");
        sbI0O.append(z);
        sbI0O.append(", bleBonded=");
        sbI0O.append(z2);
        sbI0O.append(", bleAuthenticated=");
        sbI0O.append(z3);
        sbI0O.append(", companionAssociated=");
        sbI0O.append(z4);
        sbI0O.append(", batteryOptIgnored=");
        sbI0O.append(z5);
        sbI0O.append(", bleLastStatus=");
        sbI0O.append(str9);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public LicenseReportRequest(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, boolean z, boolean z2, boolean z3, boolean z4, boolean z5, String str9) {
        AbstractC0280Uh.I0O(str, "phone");
        AbstractC0280Uh.I0O(str2, "vin");
        AbstractC0280Uh.I0O(str3, "vehicleName");
        AbstractC0280Uh.I0O(str4, "deviceId");
        AbstractC0280Uh.I0O(str5, "deviceModel");
        AbstractC0280Uh.I0O(str6, "androidVersion");
        AbstractC0280Uh.I0O(str7, "appVersion");
        AbstractC0280Uh.I0O(str8, "event");
        AbstractC0280Uh.I0O(str9, "bleLastStatus");
        this.phone = str;
        this.vin = str2;
        this.vehicleName = str3;
        this.deviceId = str4;
        this.deviceModel = str5;
        this.androidVersion = str6;
        this.appVersion = str7;
        this.event = str8;
        this.bleKeySynced = z;
        this.bleBonded = z2;
        this.bleAuthenticated = z3;
        this.companionAssociated = z4;
        this.batteryOptIgnored = z5;
        this.bleLastStatus = str9;
    }

    public /* synthetic */ LicenseReportRequest(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, boolean z, boolean z2, boolean z3, boolean z4, boolean z5, String str9, int i, AbstractC0916l5 abstractC0916l5) {
        this(str, (i & 2) != 0 ? "" : str2, (i & 4) != 0 ? "" : str3, (i & 8) != 0 ? "" : str4, (i & 16) != 0 ? "" : str5, (i & 32) != 0 ? "" : str6, (i & 64) != 0 ? "" : str7, (i & 128) != 0 ? "check" : str8, (i & 256) != 0 ? false : z, (i & 512) != 0 ? false : z2, (i & 1024) != 0 ? false : z3, (i & NewHope.SENDB_BYTES) != 0 ? false : z4, (i & 4096) == 0 ? z5 : false, (i & 8192) != 0 ? "" : str9);
    }
}
