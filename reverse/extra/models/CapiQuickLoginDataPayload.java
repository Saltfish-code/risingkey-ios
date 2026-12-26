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
public final class CapiQuickLoginDataPayload {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String appPlatform;
    private final String appType;
    private final String appVersion;
    private final String deviceId;
    private final String mobileBrand;
    private final String mobileType;
    private final String osVersion;
    private final String phone;
    private final String phoneName;
    private final String platformType;
    private final String sid;
    private final String userInfo;
    private final String uuid;
    private final String vcode;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return CapiQuickLoginDataPayload$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ CapiQuickLoginDataPayload(int i, String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, String str12, String str13, String str14, IC ic) {
        if (12792 != (i & 12792)) {
            Xv.I0oIo(i, 12792, CapiQuickLoginDataPayload$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        if ((i & 1) == 0) {
            this.appPlatform = "Android";
        } else {
            this.appPlatform = str;
        }
        if ((i & 2) == 0) {
            this.appType = "mp4NRapp";
        } else {
            this.appType = str2;
        }
        if ((i & 4) == 0) {
            this.appVersion = "飞凡汽车_4.3.0";
        } else {
            this.appVersion = str3;
        }
        this.deviceId = str4;
        this.mobileBrand = str5;
        this.mobileType = str6;
        this.osVersion = str7;
        this.phone = str8;
        this.phoneName = str9;
        if ((i & 512) == 0) {
            this.platformType = "Android";
        } else {
            this.platformType = str10;
        }
        if ((i & 1024) == 0) {
            this.sid = "";
        } else {
            this.sid = str11;
        }
        if ((i & NewHope.SENDB_BYTES) == 0) {
            this.userInfo = "";
        } else {
            this.userInfo = str12;
        }
        this.uuid = str13;
        this.vcode = str14;
    }

    public static final /* synthetic */ void write$Self$app_release(CapiQuickLoginDataPayload capiQuickLoginDataPayload, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(capiQuickLoginDataPayload.appPlatform, "Android")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 0, capiQuickLoginDataPayload.appPlatform);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(capiQuickLoginDataPayload.appType, "mp4NRapp")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 1, capiQuickLoginDataPayload.appType);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(capiQuickLoginDataPayload.appVersion, "飞凡汽车_4.3.0")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 2, capiQuickLoginDataPayload.appVersion);
        }
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0ol0(serialDescriptor, 3, capiQuickLoginDataPayload.deviceId);
        c1087oF.I0ol0(serialDescriptor, 4, capiQuickLoginDataPayload.mobileBrand);
        c1087oF.I0ol0(serialDescriptor, 5, capiQuickLoginDataPayload.mobileType);
        c1087oF.I0ol0(serialDescriptor, 6, capiQuickLoginDataPayload.osVersion);
        c1087oF.I0ol0(serialDescriptor, 7, capiQuickLoginDataPayload.phone);
        c1087oF.I0ol0(serialDescriptor, 8, capiQuickLoginDataPayload.phoneName);
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(capiQuickLoginDataPayload.platformType, "Android")) {
            c1087oF.I0ol0(serialDescriptor, 9, capiQuickLoginDataPayload.platformType);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(capiQuickLoginDataPayload.sid, "")) {
            c1087oF.I0ol0(serialDescriptor, 10, capiQuickLoginDataPayload.sid);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(capiQuickLoginDataPayload.userInfo, "")) {
            c1087oF.I0ol0(serialDescriptor, 11, capiQuickLoginDataPayload.userInfo);
        }
        c1087oF.I0ol0(serialDescriptor, 12, capiQuickLoginDataPayload.uuid);
        c1087oF.I0ol0(serialDescriptor, 13, capiQuickLoginDataPayload.vcode);
    }

    public final String component1() {
        return this.appPlatform;
    }

    public final String component10() {
        return this.platformType;
    }

    public final String component11() {
        return this.sid;
    }

    public final String component12() {
        return this.userInfo;
    }

    public final String component13() {
        return this.uuid;
    }

    public final String component14() {
        return this.vcode;
    }

    public final String component2() {
        return this.appType;
    }

    public final String component3() {
        return this.appVersion;
    }

    public final String component4() {
        return this.deviceId;
    }

    public final String component5() {
        return this.mobileBrand;
    }

    public final String component6() {
        return this.mobileType;
    }

    public final String component7() {
        return this.osVersion;
    }

    public final String component8() {
        return this.phone;
    }

    public final String component9() {
        return this.phoneName;
    }

    public final CapiQuickLoginDataPayload copy(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, String str12, String str13, String str14) {
        AbstractC0280Uh.I0O(str, "appPlatform");
        AbstractC0280Uh.I0O(str2, "appType");
        AbstractC0280Uh.I0O(str3, "appVersion");
        AbstractC0280Uh.I0O(str4, "deviceId");
        AbstractC0280Uh.I0O(str5, "mobileBrand");
        AbstractC0280Uh.I0O(str6, "mobileType");
        AbstractC0280Uh.I0O(str7, "osVersion");
        AbstractC0280Uh.I0O(str8, "phone");
        AbstractC0280Uh.I0O(str9, "phoneName");
        AbstractC0280Uh.I0O(str10, "platformType");
        AbstractC0280Uh.I0O(str11, "sid");
        AbstractC0280Uh.I0O(str12, "userInfo");
        AbstractC0280Uh.I0O(str13, "uuid");
        AbstractC0280Uh.I0O(str14, "vcode");
        return new CapiQuickLoginDataPayload(str, str2, str3, str4, str5, str6, str7, str8, str9, str10, str11, str12, str13, str14);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof CapiQuickLoginDataPayload)) {
            return false;
        }
        CapiQuickLoginDataPayload capiQuickLoginDataPayload = (CapiQuickLoginDataPayload) obj;
        return AbstractC0280Uh.I00oOIl(this.appPlatform, capiQuickLoginDataPayload.appPlatform) && AbstractC0280Uh.I00oOIl(this.appType, capiQuickLoginDataPayload.appType) && AbstractC0280Uh.I00oOIl(this.appVersion, capiQuickLoginDataPayload.appVersion) && AbstractC0280Uh.I00oOIl(this.deviceId, capiQuickLoginDataPayload.deviceId) && AbstractC0280Uh.I00oOIl(this.mobileBrand, capiQuickLoginDataPayload.mobileBrand) && AbstractC0280Uh.I00oOIl(this.mobileType, capiQuickLoginDataPayload.mobileType) && AbstractC0280Uh.I00oOIl(this.osVersion, capiQuickLoginDataPayload.osVersion) && AbstractC0280Uh.I00oOIl(this.phone, capiQuickLoginDataPayload.phone) && AbstractC0280Uh.I00oOIl(this.phoneName, capiQuickLoginDataPayload.phoneName) && AbstractC0280Uh.I00oOIl(this.platformType, capiQuickLoginDataPayload.platformType) && AbstractC0280Uh.I00oOIl(this.sid, capiQuickLoginDataPayload.sid) && AbstractC0280Uh.I00oOIl(this.userInfo, capiQuickLoginDataPayload.userInfo) && AbstractC0280Uh.I00oOIl(this.uuid, capiQuickLoginDataPayload.uuid) && AbstractC0280Uh.I00oOIl(this.vcode, capiQuickLoginDataPayload.vcode);
    }

    public final String getAppPlatform() {
        return this.appPlatform;
    }

    public final String getAppType() {
        return this.appType;
    }

    public final String getAppVersion() {
        return this.appVersion;
    }

    public final String getDeviceId() {
        return this.deviceId;
    }

    public final String getMobileBrand() {
        return this.mobileBrand;
    }

    public final String getMobileType() {
        return this.mobileType;
    }

    public final String getOsVersion() {
        return this.osVersion;
    }

    public final String getPhone() {
        return this.phone;
    }

    public final String getPhoneName() {
        return this.phoneName;
    }

    public final String getPlatformType() {
        return this.platformType;
    }

    public final String getSid() {
        return this.sid;
    }

    public final String getUserInfo() {
        return this.userInfo;
    }

    public final String getUuid() {
        return this.uuid;
    }

    public final String getVcode() {
        return this.vcode;
    }

    public int hashCode() {
        return this.vcode.hashCode() + AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(this.appPlatform.hashCode() * 31, 31, this.appType), 31, this.appVersion), 31, this.deviceId), 31, this.mobileBrand), 31, this.mobileType), 31, this.osVersion), 31, this.phone), 31, this.phoneName), 31, this.platformType), 31, this.sid), 31, this.userInfo), 31, this.uuid);
    }

    public String toString() {
        String str = this.appPlatform;
        String str2 = this.appType;
        String str3 = this.appVersion;
        String str4 = this.deviceId;
        String str5 = this.mobileBrand;
        String str6 = this.mobileType;
        String str7 = this.osVersion;
        String str8 = this.phone;
        String str9 = this.phoneName;
        String str10 = this.platformType;
        String str11 = this.sid;
        String str12 = this.userInfo;
        String str13 = this.uuid;
        String str14 = this.vcode;
        StringBuilder sbI0O = AbstractC0551dy.I0O("CapiQuickLoginDataPayload(appPlatform=", str, ", appType=", str2, ", appVersion=");
        O8.I0l1oI0(sbI0O, str3, ", deviceId=", str4, ", mobileBrand=");
        O8.I0l1oI0(sbI0O, str5, ", mobileType=", str6, ", osVersion=");
        O8.I0l1oI0(sbI0O, str7, ", phone=", str8, ", phoneName=");
        O8.I0l1oI0(sbI0O, str9, ", platformType=", str10, ", sid=");
        O8.I0l1oI0(sbI0O, str11, ", userInfo=", str12, ", uuid=");
        sbI0O.append(str13);
        sbI0O.append(", vcode=");
        sbI0O.append(str14);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public CapiQuickLoginDataPayload(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, String str12, String str13, String str14) {
        AbstractC0280Uh.I0O(str, "appPlatform");
        AbstractC0280Uh.I0O(str2, "appType");
        AbstractC0280Uh.I0O(str3, "appVersion");
        AbstractC0280Uh.I0O(str4, "deviceId");
        AbstractC0280Uh.I0O(str5, "mobileBrand");
        AbstractC0280Uh.I0O(str6, "mobileType");
        AbstractC0280Uh.I0O(str7, "osVersion");
        AbstractC0280Uh.I0O(str8, "phone");
        AbstractC0280Uh.I0O(str9, "phoneName");
        AbstractC0280Uh.I0O(str10, "platformType");
        AbstractC0280Uh.I0O(str11, "sid");
        AbstractC0280Uh.I0O(str12, "userInfo");
        AbstractC0280Uh.I0O(str13, "uuid");
        AbstractC0280Uh.I0O(str14, "vcode");
        this.appPlatform = str;
        this.appType = str2;
        this.appVersion = str3;
        this.deviceId = str4;
        this.mobileBrand = str5;
        this.mobileType = str6;
        this.osVersion = str7;
        this.phone = str8;
        this.phoneName = str9;
        this.platformType = str10;
        this.sid = str11;
        this.userInfo = str12;
        this.uuid = str13;
        this.vcode = str14;
    }

    public static /* synthetic */ void getAppVersion$annotations() {
    }

    public static /* synthetic */ void getMobileBrand$annotations() {
    }

    public static /* synthetic */ void getMobileType$annotations() {
    }

    public static /* synthetic */ void getOsVersion$annotations() {
    }

    public /* synthetic */ CapiQuickLoginDataPayload(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, String str12, String str13, String str14, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? "Android" : str, (i & 2) != 0 ? "mp4NRapp" : str2, (i & 4) != 0 ? "飞凡汽车_4.3.0" : str3, str4, str5, str6, str7, str8, str9, (i & 512) != 0 ? "Android" : str10, (i & 1024) != 0 ? "" : str11, (i & NewHope.SENDB_BYTES) != 0 ? "" : str12, str13, str14);
    }
}
