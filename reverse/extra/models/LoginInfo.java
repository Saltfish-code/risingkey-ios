package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0916l5;
import o0.C1558xF;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.O8;
import org.bouncycastle.pqc.crypto.rainbow.util.GF2Field;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class LoginInfo {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String accessToken;
    private final String encryptKey;
    private final String keyId;
    private final String keyTime;
    private final String refreshToken;
    private final String tenantCode;
    private final String tenantPhone;
    private final String userId;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return LoginInfo$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public LoginInfo() {
        this((String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, GF2Field.MASK, (AbstractC0916l5) null);
    }

    public static /* synthetic */ LoginInfo copy$default(LoginInfo loginInfo, String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, int i, Object obj) {
        if ((i & 1) != 0) {
            str = loginInfo.encryptKey;
        }
        if ((i & 2) != 0) {
            str2 = loginInfo.keyId;
        }
        if ((i & 4) != 0) {
            str3 = loginInfo.keyTime;
        }
        if ((i & 8) != 0) {
            str4 = loginInfo.accessToken;
        }
        if ((i & 16) != 0) {
            str5 = loginInfo.refreshToken;
        }
        if ((i & 32) != 0) {
            str6 = loginInfo.userId;
        }
        if ((i & 64) != 0) {
            str7 = loginInfo.tenantPhone;
        }
        if ((i & 128) != 0) {
            str8 = loginInfo.tenantCode;
        }
        String str9 = str7;
        String str10 = str8;
        String str11 = str5;
        String str12 = str6;
        return loginInfo.copy(str, str2, str3, str4, str11, str12, str9, str10);
    }

    public static final /* synthetic */ void write$Self$app_release(LoginInfo loginInfo, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || loginInfo.encryptKey != null) {
            i2.I0l0o(serialDescriptor, 0, C1558xF.I00, loginInfo.encryptKey);
        }
        if (i2.I0OooI11(serialDescriptor) || loginInfo.keyId != null) {
            i2.I0l0o(serialDescriptor, 1, C1558xF.I00, loginInfo.keyId);
        }
        if (i2.I0OooI11(serialDescriptor) || loginInfo.keyTime != null) {
            i2.I0l0o(serialDescriptor, 2, C1558xF.I00, loginInfo.keyTime);
        }
        if (i2.I0OooI11(serialDescriptor) || loginInfo.accessToken != null) {
            i2.I0l0o(serialDescriptor, 3, C1558xF.I00, loginInfo.accessToken);
        }
        if (i2.I0OooI11(serialDescriptor) || loginInfo.refreshToken != null) {
            i2.I0l0o(serialDescriptor, 4, C1558xF.I00, loginInfo.refreshToken);
        }
        if (i2.I0OooI11(serialDescriptor) || loginInfo.userId != null) {
            i2.I0l0o(serialDescriptor, 5, C1558xF.I00, loginInfo.userId);
        }
        if (i2.I0OooI11(serialDescriptor) || loginInfo.tenantPhone != null) {
            i2.I0l0o(serialDescriptor, 6, C1558xF.I00, loginInfo.tenantPhone);
        }
        if (!i2.I0OooI11(serialDescriptor) && loginInfo.tenantCode == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 7, C1558xF.I00, loginInfo.tenantCode);
    }

    public final String component1() {
        return this.encryptKey;
    }

    public final String component2() {
        return this.keyId;
    }

    public final String component3() {
        return this.keyTime;
    }

    public final String component4() {
        return this.accessToken;
    }

    public final String component5() {
        return this.refreshToken;
    }

    public final String component6() {
        return this.userId;
    }

    public final String component7() {
        return this.tenantPhone;
    }

    public final String component8() {
        return this.tenantCode;
    }

    public final LoginInfo copy(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8) {
        return new LoginInfo(str, str2, str3, str4, str5, str6, str7, str8);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof LoginInfo)) {
            return false;
        }
        LoginInfo loginInfo = (LoginInfo) obj;
        return AbstractC0280Uh.I00oOIl(this.encryptKey, loginInfo.encryptKey) && AbstractC0280Uh.I00oOIl(this.keyId, loginInfo.keyId) && AbstractC0280Uh.I00oOIl(this.keyTime, loginInfo.keyTime) && AbstractC0280Uh.I00oOIl(this.accessToken, loginInfo.accessToken) && AbstractC0280Uh.I00oOIl(this.refreshToken, loginInfo.refreshToken) && AbstractC0280Uh.I00oOIl(this.userId, loginInfo.userId) && AbstractC0280Uh.I00oOIl(this.tenantPhone, loginInfo.tenantPhone) && AbstractC0280Uh.I00oOIl(this.tenantCode, loginInfo.tenantCode);
    }

    public final String getAccessToken() {
        return this.accessToken;
    }

    public final String getEncryptKey() {
        return this.encryptKey;
    }

    public final String getKeyId() {
        return this.keyId;
    }

    public final String getKeyTime() {
        return this.keyTime;
    }

    public final String getRefreshToken() {
        return this.refreshToken;
    }

    public final String getTenantCode() {
        return this.tenantCode;
    }

    public final String getTenantPhone() {
        return this.tenantPhone;
    }

    public final String getUserId() {
        return this.userId;
    }

    public int hashCode() {
        String str = this.encryptKey;
        int iHashCode = (str == null ? 0 : str.hashCode()) * 31;
        String str2 = this.keyId;
        int iHashCode2 = (iHashCode + (str2 == null ? 0 : str2.hashCode())) * 31;
        String str3 = this.keyTime;
        int iHashCode3 = (iHashCode2 + (str3 == null ? 0 : str3.hashCode())) * 31;
        String str4 = this.accessToken;
        int iHashCode4 = (iHashCode3 + (str4 == null ? 0 : str4.hashCode())) * 31;
        String str5 = this.refreshToken;
        int iHashCode5 = (iHashCode4 + (str5 == null ? 0 : str5.hashCode())) * 31;
        String str6 = this.userId;
        int iHashCode6 = (iHashCode5 + (str6 == null ? 0 : str6.hashCode())) * 31;
        String str7 = this.tenantPhone;
        int iHashCode7 = (iHashCode6 + (str7 == null ? 0 : str7.hashCode())) * 31;
        String str8 = this.tenantCode;
        return iHashCode7 + (str8 != null ? str8.hashCode() : 0);
    }

    public String toString() {
        String str = this.encryptKey;
        String str2 = this.keyId;
        String str3 = this.keyTime;
        String str4 = this.accessToken;
        String str5 = this.refreshToken;
        String str6 = this.userId;
        String str7 = this.tenantPhone;
        String str8 = this.tenantCode;
        StringBuilder sbI0O = AbstractC0551dy.I0O("LoginInfo(encryptKey=", str, ", keyId=", str2, ", keyTime=");
        O8.I0l1oI0(sbI0O, str3, ", accessToken=", str4, ", refreshToken=");
        O8.I0l1oI0(sbI0O, str5, ", userId=", str6, ", tenantPhone=");
        sbI0O.append(str7);
        sbI0O.append(", tenantCode=");
        sbI0O.append(str8);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public /* synthetic */ LoginInfo(int i, String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, IC ic) {
        if ((i & 1) == 0) {
            this.encryptKey = null;
        } else {
            this.encryptKey = str;
        }
        if ((i & 2) == 0) {
            this.keyId = null;
        } else {
            this.keyId = str2;
        }
        if ((i & 4) == 0) {
            this.keyTime = null;
        } else {
            this.keyTime = str3;
        }
        if ((i & 8) == 0) {
            this.accessToken = null;
        } else {
            this.accessToken = str4;
        }
        if ((i & 16) == 0) {
            this.refreshToken = null;
        } else {
            this.refreshToken = str5;
        }
        if ((i & 32) == 0) {
            this.userId = null;
        } else {
            this.userId = str6;
        }
        if ((i & 64) == 0) {
            this.tenantPhone = null;
        } else {
            this.tenantPhone = str7;
        }
        if ((i & 128) == 0) {
            this.tenantCode = null;
        } else {
            this.tenantCode = str8;
        }
    }

    public LoginInfo(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8) {
        this.encryptKey = str;
        this.keyId = str2;
        this.keyTime = str3;
        this.accessToken = str4;
        this.refreshToken = str5;
        this.userId = str6;
        this.tenantPhone = str7;
        this.tenantCode = str8;
    }

    public /* synthetic */ LoginInfo(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : str, (i & 2) != 0 ? null : str2, (i & 4) != 0 ? null : str3, (i & 8) != 0 ? null : str4, (i & 16) != 0 ? null : str5, (i & 32) != 0 ? null : str6, (i & 64) != 0 ? null : str7, (i & 128) != 0 ? null : str8);
    }
}
