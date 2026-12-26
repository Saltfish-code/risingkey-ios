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
public final class DiagLogRequest {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String androidVersion;
    private final String appVersion;
    private final boolean batteryOptIgnored;
    private final boolean bleAuthenticated;
    private final boolean bleBonded;
    private final boolean bleKeySynced;
    private final boolean companionAssociated;
    private final String deviceId;
    private final String deviceModel;
    private final String logText;
    private final String phone;
    private final String statusSummary;
    private final String trigger;
    private final String vin;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return DiagLogRequest$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ DiagLogRequest(int i, String str, String str2, String str3, String str4, String str5, String str6, String str7, boolean z, boolean z2, boolean z3, boolean z4, boolean z5, String str8, String str9, IC ic) {
        if (1 != (i & 1)) {
            Xv.I0oIo(i, 1, DiagLogRequest$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        this.phone = str;
        if ((i & 2) == 0) {
            this.vin = "";
        } else {
            this.vin = str2;
        }
        if ((i & 4) == 0) {
            this.deviceId = "";
        } else {
            this.deviceId = str3;
        }
        if ((i & 8) == 0) {
            this.deviceModel = "";
        } else {
            this.deviceModel = str4;
        }
        if ((i & 16) == 0) {
            this.androidVersion = "";
        } else {
            this.androidVersion = str5;
        }
        if ((i & 32) == 0) {
            this.appVersion = "";
        } else {
            this.appVersion = str6;
        }
        if ((i & 64) == 0) {
            this.trigger = "manual";
        } else {
            this.trigger = str7;
        }
        if ((i & 128) == 0) {
            this.bleKeySynced = false;
        } else {
            this.bleKeySynced = z;
        }
        if ((i & 256) == 0) {
            this.bleBonded = false;
        } else {
            this.bleBonded = z2;
        }
        if ((i & 512) == 0) {
            this.bleAuthenticated = false;
        } else {
            this.bleAuthenticated = z3;
        }
        if ((i & 1024) == 0) {
            this.companionAssociated = false;
        } else {
            this.companionAssociated = z4;
        }
        if ((i & NewHope.SENDB_BYTES) == 0) {
            this.batteryOptIgnored = false;
        } else {
            this.batteryOptIgnored = z5;
        }
        if ((i & 4096) == 0) {
            this.statusSummary = "";
        } else {
            this.statusSummary = str8;
        }
        if ((i & 8192) == 0) {
            this.logText = "";
        } else {
            this.logText = str9;
        }
    }

    public static final /* synthetic */ void write$Self$app_release(DiagLogRequest diagLogRequest, I2 i2, SerialDescriptor serialDescriptor) {
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0ol0(serialDescriptor, 0, diagLogRequest.phone);
        if (c1087oF.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(diagLogRequest.vin, "")) {
            c1087oF.I0ol0(serialDescriptor, 1, diagLogRequest.vin);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(diagLogRequest.deviceId, "")) {
            c1087oF.I0ol0(serialDescriptor, 2, diagLogRequest.deviceId);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(diagLogRequest.deviceModel, "")) {
            c1087oF.I0ol0(serialDescriptor, 3, diagLogRequest.deviceModel);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(diagLogRequest.androidVersion, "")) {
            c1087oF.I0ol0(serialDescriptor, 4, diagLogRequest.androidVersion);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(diagLogRequest.appVersion, "")) {
            c1087oF.I0ol0(serialDescriptor, 5, diagLogRequest.appVersion);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(diagLogRequest.trigger, "manual")) {
            c1087oF.I0ol0(serialDescriptor, 6, diagLogRequest.trigger);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || diagLogRequest.bleKeySynced) {
            c1087oF.I0l1OIo0(serialDescriptor, 7, diagLogRequest.bleKeySynced);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || diagLogRequest.bleBonded) {
            c1087oF.I0l1OIo0(serialDescriptor, 8, diagLogRequest.bleBonded);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || diagLogRequest.bleAuthenticated) {
            c1087oF.I0l1OIo0(serialDescriptor, 9, diagLogRequest.bleAuthenticated);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || diagLogRequest.companionAssociated) {
            c1087oF.I0l1OIo0(serialDescriptor, 10, diagLogRequest.companionAssociated);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || diagLogRequest.batteryOptIgnored) {
            c1087oF.I0l1OIo0(serialDescriptor, 11, diagLogRequest.batteryOptIgnored);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(diagLogRequest.statusSummary, "")) {
            c1087oF.I0ol0(serialDescriptor, 12, diagLogRequest.statusSummary);
        }
        if (!c1087oF.I0OooI11(serialDescriptor) && AbstractC0280Uh.I00oOIl(diagLogRequest.logText, "")) {
            return;
        }
        c1087oF.I0ol0(serialDescriptor, 13, diagLogRequest.logText);
    }

    public final String component1() {
        return this.phone;
    }

    public final boolean component10() {
        return this.bleAuthenticated;
    }

    public final boolean component11() {
        return this.companionAssociated;
    }

    public final boolean component12() {
        return this.batteryOptIgnored;
    }

    public final String component13() {
        return this.statusSummary;
    }

    public final String component14() {
        return this.logText;
    }

    public final String component2() {
        return this.vin;
    }

    public final String component3() {
        return this.deviceId;
    }

    public final String component4() {
        return this.deviceModel;
    }

    public final String component5() {
        return this.androidVersion;
    }

    public final String component6() {
        return this.appVersion;
    }

    public final String component7() {
        return this.trigger;
    }

    public final boolean component8() {
        return this.bleKeySynced;
    }

    public final boolean component9() {
        return this.bleBonded;
    }

    public final DiagLogRequest copy(String str, String str2, String str3, String str4, String str5, String str6, String str7, boolean z, boolean z2, boolean z3, boolean z4, boolean z5, String str8, String str9) {
        AbstractC0280Uh.I0O(str, "phone");
        AbstractC0280Uh.I0O(str2, "vin");
        AbstractC0280Uh.I0O(str3, "deviceId");
        AbstractC0280Uh.I0O(str4, "deviceModel");
        AbstractC0280Uh.I0O(str5, "androidVersion");
        AbstractC0280Uh.I0O(str6, "appVersion");
        AbstractC0280Uh.I0O(str7, "trigger");
        AbstractC0280Uh.I0O(str8, "statusSummary");
        AbstractC0280Uh.I0O(str9, "logText");
        return new DiagLogRequest(str, str2, str3, str4, str5, str6, str7, z, z2, z3, z4, z5, str8, str9);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof DiagLogRequest)) {
            return false;
        }
        DiagLogRequest diagLogRequest = (DiagLogRequest) obj;
        return AbstractC0280Uh.I00oOIl(this.phone, diagLogRequest.phone) && AbstractC0280Uh.I00oOIl(this.vin, diagLogRequest.vin) && AbstractC0280Uh.I00oOIl(this.deviceId, diagLogRequest.deviceId) && AbstractC0280Uh.I00oOIl(this.deviceModel, diagLogRequest.deviceModel) && AbstractC0280Uh.I00oOIl(this.androidVersion, diagLogRequest.androidVersion) && AbstractC0280Uh.I00oOIl(this.appVersion, diagLogRequest.appVersion) && AbstractC0280Uh.I00oOIl(this.trigger, diagLogRequest.trigger) && this.bleKeySynced == diagLogRequest.bleKeySynced && this.bleBonded == diagLogRequest.bleBonded && this.bleAuthenticated == diagLogRequest.bleAuthenticated && this.companionAssociated == diagLogRequest.companionAssociated && this.batteryOptIgnored == diagLogRequest.batteryOptIgnored && AbstractC0280Uh.I00oOIl(this.statusSummary, diagLogRequest.statusSummary) && AbstractC0280Uh.I00oOIl(this.logText, diagLogRequest.logText);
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

    public final boolean getCompanionAssociated() {
        return this.companionAssociated;
    }

    public final String getDeviceId() {
        return this.deviceId;
    }

    public final String getDeviceModel() {
        return this.deviceModel;
    }

    public final String getLogText() {
        return this.logText;
    }

    public final String getPhone() {
        return this.phone;
    }

    public final String getStatusSummary() {
        return this.statusSummary;
    }

    public final String getTrigger() {
        return this.trigger;
    }

    public final String getVin() {
        return this.vin;
    }

    public int hashCode() {
        return this.logText.hashCode() + AbstractC0551dy.I00I010l(AbstractC0551dy.I00l0lo(AbstractC0551dy.I00l0lo(AbstractC0551dy.I00l0lo(AbstractC0551dy.I00l0lo(AbstractC0551dy.I00l0lo(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(this.phone.hashCode() * 31, 31, this.vin), 31, this.deviceId), 31, this.deviceModel), 31, this.androidVersion), 31, this.appVersion), 31, this.trigger), 31, this.bleKeySynced), 31, this.bleBonded), 31, this.bleAuthenticated), 31, this.companionAssociated), 31, this.batteryOptIgnored), 31, this.statusSummary);
    }

    public String toString() {
        String str = this.phone;
        String str2 = this.vin;
        String str3 = this.deviceId;
        String str4 = this.deviceModel;
        String str5 = this.androidVersion;
        String str6 = this.appVersion;
        String str7 = this.trigger;
        boolean z = this.bleKeySynced;
        boolean z2 = this.bleBonded;
        boolean z3 = this.bleAuthenticated;
        boolean z4 = this.companionAssociated;
        boolean z5 = this.batteryOptIgnored;
        String str8 = this.statusSummary;
        String str9 = this.logText;
        StringBuilder sbI0O = AbstractC0551dy.I0O("DiagLogRequest(phone=", str, ", vin=", str2, ", deviceId=");
        O8.I0l1oI0(sbI0O, str3, ", deviceModel=", str4, ", androidVersion=");
        O8.I0l1oI0(sbI0O, str5, ", appVersion=", str6, ", trigger=");
        sbI0O.append(str7);
        sbI0O.append(", bleKeySynced=");
        sbI0O.append(z);
        sbI0O.append(", bleBonded=");
        sbI0O.append(z2);
        sbI0O.append(", bleAuthenticated=");
        sbI0O.append(z3);
        sbI0O.append(", companionAssociated=");
        sbI0O.append(z4);
        sbI0O.append(", batteryOptIgnored=");
        sbI0O.append(z5);
        sbI0O.append(", statusSummary=");
        sbI0O.append(str8);
        sbI0O.append(", logText=");
        sbI0O.append(str9);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public DiagLogRequest(String str, String str2, String str3, String str4, String str5, String str6, String str7, boolean z, boolean z2, boolean z3, boolean z4, boolean z5, String str8, String str9) {
        AbstractC0280Uh.I0O(str, "phone");
        AbstractC0280Uh.I0O(str2, "vin");
        AbstractC0280Uh.I0O(str3, "deviceId");
        AbstractC0280Uh.I0O(str4, "deviceModel");
        AbstractC0280Uh.I0O(str5, "androidVersion");
        AbstractC0280Uh.I0O(str6, "appVersion");
        AbstractC0280Uh.I0O(str7, "trigger");
        AbstractC0280Uh.I0O(str8, "statusSummary");
        AbstractC0280Uh.I0O(str9, "logText");
        this.phone = str;
        this.vin = str2;
        this.deviceId = str3;
        this.deviceModel = str4;
        this.androidVersion = str5;
        this.appVersion = str6;
        this.trigger = str7;
        this.bleKeySynced = z;
        this.bleBonded = z2;
        this.bleAuthenticated = z3;
        this.companionAssociated = z4;
        this.batteryOptIgnored = z5;
        this.statusSummary = str8;
        this.logText = str9;
    }

    public /* synthetic */ DiagLogRequest(String str, String str2, String str3, String str4, String str5, String str6, String str7, boolean z, boolean z2, boolean z3, boolean z4, boolean z5, String str8, String str9, int i, AbstractC0916l5 abstractC0916l5) {
        this(str, (i & 2) != 0 ? "" : str2, (i & 4) != 0 ? "" : str3, (i & 8) != 0 ? "" : str4, (i & 16) != 0 ? "" : str5, (i & 32) != 0 ? "" : str6, (i & 64) != 0 ? "manual" : str7, (i & 128) != 0 ? false : z, (i & 256) != 0 ? false : z2, (i & 512) != 0 ? false : z3, (i & 1024) != 0 ? false : z4, (i & NewHope.SENDB_BYTES) == 0 ? z5 : false, (i & 4096) != 0 ? "" : str8, (i & 8192) != 0 ? "" : str9);
    }
}
