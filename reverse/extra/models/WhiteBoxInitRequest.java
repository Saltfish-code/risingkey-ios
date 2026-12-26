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

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class WhiteBoxInitRequest {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String deviceId;
    private final String dkFrameworkVersion;
    private final String osType;
    private final String osVersion;
    private final String phoneBrand;
    private final String phoneModel;
    private final String sdkVersion;
    private final String udid;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return WhiteBoxInitRequest$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ WhiteBoxInitRequest(int i, String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, IC ic) {
        if (111 != (i & 111)) {
            Xv.I0oIo(i, 111, WhiteBoxInitRequest$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        this.deviceId = str;
        this.phoneBrand = str2;
        this.phoneModel = str3;
        this.udid = str4;
        if ((i & 16) == 0) {
            this.osType = "android";
        } else {
            this.osType = str5;
        }
        this.osVersion = str6;
        this.sdkVersion = str7;
        if ((i & 128) == 0) {
            this.dkFrameworkVersion = "v0.0";
        } else {
            this.dkFrameworkVersion = str8;
        }
    }

    public static /* synthetic */ WhiteBoxInitRequest copy$default(WhiteBoxInitRequest whiteBoxInitRequest, String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, int i, Object obj) {
        if ((i & 1) != 0) {
            str = whiteBoxInitRequest.deviceId;
        }
        if ((i & 2) != 0) {
            str2 = whiteBoxInitRequest.phoneBrand;
        }
        if ((i & 4) != 0) {
            str3 = whiteBoxInitRequest.phoneModel;
        }
        if ((i & 8) != 0) {
            str4 = whiteBoxInitRequest.udid;
        }
        if ((i & 16) != 0) {
            str5 = whiteBoxInitRequest.osType;
        }
        if ((i & 32) != 0) {
            str6 = whiteBoxInitRequest.osVersion;
        }
        if ((i & 64) != 0) {
            str7 = whiteBoxInitRequest.sdkVersion;
        }
        if ((i & 128) != 0) {
            str8 = whiteBoxInitRequest.dkFrameworkVersion;
        }
        String str9 = str7;
        String str10 = str8;
        String str11 = str5;
        String str12 = str6;
        return whiteBoxInitRequest.copy(str, str2, str3, str4, str11, str12, str9, str10);
    }

    public static final /* synthetic */ void write$Self$app_release(WhiteBoxInitRequest whiteBoxInitRequest, I2 i2, SerialDescriptor serialDescriptor) {
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0ol0(serialDescriptor, 0, whiteBoxInitRequest.deviceId);
        c1087oF.I0ol0(serialDescriptor, 1, whiteBoxInitRequest.phoneBrand);
        c1087oF.I0ol0(serialDescriptor, 2, whiteBoxInitRequest.phoneModel);
        c1087oF.I0ol0(serialDescriptor, 3, whiteBoxInitRequest.udid);
        if (c1087oF.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(whiteBoxInitRequest.osType, "android")) {
            c1087oF.I0ol0(serialDescriptor, 4, whiteBoxInitRequest.osType);
        }
        c1087oF.I0ol0(serialDescriptor, 5, whiteBoxInitRequest.osVersion);
        c1087oF.I0ol0(serialDescriptor, 6, whiteBoxInitRequest.sdkVersion);
        if (!c1087oF.I0OooI11(serialDescriptor) && AbstractC0280Uh.I00oOIl(whiteBoxInitRequest.dkFrameworkVersion, "v0.0")) {
            return;
        }
        c1087oF.I0ol0(serialDescriptor, 7, whiteBoxInitRequest.dkFrameworkVersion);
    }

    public final String component1() {
        return this.deviceId;
    }

    public final String component2() {
        return this.phoneBrand;
    }

    public final String component3() {
        return this.phoneModel;
    }

    public final String component4() {
        return this.udid;
    }

    public final String component5() {
        return this.osType;
    }

    public final String component6() {
        return this.osVersion;
    }

    public final String component7() {
        return this.sdkVersion;
    }

    public final String component8() {
        return this.dkFrameworkVersion;
    }

    public final WhiteBoxInitRequest copy(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8) {
        AbstractC0280Uh.I0O(str, "deviceId");
        AbstractC0280Uh.I0O(str2, "phoneBrand");
        AbstractC0280Uh.I0O(str3, "phoneModel");
        AbstractC0280Uh.I0O(str4, "udid");
        AbstractC0280Uh.I0O(str5, "osType");
        AbstractC0280Uh.I0O(str6, "osVersion");
        AbstractC0280Uh.I0O(str7, "sdkVersion");
        AbstractC0280Uh.I0O(str8, "dkFrameworkVersion");
        return new WhiteBoxInitRequest(str, str2, str3, str4, str5, str6, str7, str8);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof WhiteBoxInitRequest)) {
            return false;
        }
        WhiteBoxInitRequest whiteBoxInitRequest = (WhiteBoxInitRequest) obj;
        return AbstractC0280Uh.I00oOIl(this.deviceId, whiteBoxInitRequest.deviceId) && AbstractC0280Uh.I00oOIl(this.phoneBrand, whiteBoxInitRequest.phoneBrand) && AbstractC0280Uh.I00oOIl(this.phoneModel, whiteBoxInitRequest.phoneModel) && AbstractC0280Uh.I00oOIl(this.udid, whiteBoxInitRequest.udid) && AbstractC0280Uh.I00oOIl(this.osType, whiteBoxInitRequest.osType) && AbstractC0280Uh.I00oOIl(this.osVersion, whiteBoxInitRequest.osVersion) && AbstractC0280Uh.I00oOIl(this.sdkVersion, whiteBoxInitRequest.sdkVersion) && AbstractC0280Uh.I00oOIl(this.dkFrameworkVersion, whiteBoxInitRequest.dkFrameworkVersion);
    }

    public final String getDeviceId() {
        return this.deviceId;
    }

    public final String getDkFrameworkVersion() {
        return this.dkFrameworkVersion;
    }

    public final String getOsType() {
        return this.osType;
    }

    public final String getOsVersion() {
        return this.osVersion;
    }

    public final String getPhoneBrand() {
        return this.phoneBrand;
    }

    public final String getPhoneModel() {
        return this.phoneModel;
    }

    public final String getSdkVersion() {
        return this.sdkVersion;
    }

    public final String getUdid() {
        return this.udid;
    }

    public int hashCode() {
        return this.dkFrameworkVersion.hashCode() + AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(this.deviceId.hashCode() * 31, 31, this.phoneBrand), 31, this.phoneModel), 31, this.udid), 31, this.osType), 31, this.osVersion), 31, this.sdkVersion);
    }

    public String toString() {
        String str = this.deviceId;
        String str2 = this.phoneBrand;
        String str3 = this.phoneModel;
        String str4 = this.udid;
        String str5 = this.osType;
        String str6 = this.osVersion;
        String str7 = this.sdkVersion;
        String str8 = this.dkFrameworkVersion;
        StringBuilder sbI0O = AbstractC0551dy.I0O("WhiteBoxInitRequest(deviceId=", str, ", phoneBrand=", str2, ", phoneModel=");
        O8.I0l1oI0(sbI0O, str3, ", udid=", str4, ", osType=");
        O8.I0l1oI0(sbI0O, str5, ", osVersion=", str6, ", sdkVersion=");
        sbI0O.append(str7);
        sbI0O.append(", dkFrameworkVersion=");
        sbI0O.append(str8);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public WhiteBoxInitRequest(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8) {
        AbstractC0280Uh.I0O(str, "deviceId");
        AbstractC0280Uh.I0O(str2, "phoneBrand");
        AbstractC0280Uh.I0O(str3, "phoneModel");
        AbstractC0280Uh.I0O(str4, "udid");
        AbstractC0280Uh.I0O(str5, "osType");
        AbstractC0280Uh.I0O(str6, "osVersion");
        AbstractC0280Uh.I0O(str7, "sdkVersion");
        AbstractC0280Uh.I0O(str8, "dkFrameworkVersion");
        this.deviceId = str;
        this.phoneBrand = str2;
        this.phoneModel = str3;
        this.udid = str4;
        this.osType = str5;
        this.osVersion = str6;
        this.sdkVersion = str7;
        this.dkFrameworkVersion = str8;
    }

    public /* synthetic */ WhiteBoxInitRequest(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, int i, AbstractC0916l5 abstractC0916l5) {
        this(str, str2, str3, str4, (i & 16) != 0 ? "android" : str5, str6, str7, (i & 128) != 0 ? "v0.0" : str8);
    }
}
