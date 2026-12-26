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
import o0.oI001Ill;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class CapiLoginUserData {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final Boolean hasVehicle;
    private final String mobile;
    private final String token;
    private final String userId;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return CapiLoginUserData$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public CapiLoginUserData() {
        this((String) null, (String) null, (String) null, (Boolean) null, 15, (AbstractC0916l5) null);
    }

    public static /* synthetic */ CapiLoginUserData copy$default(CapiLoginUserData capiLoginUserData, String str, String str2, String str3, Boolean bool, int i, Object obj) {
        if ((i & 1) != 0) {
            str = capiLoginUserData.token;
        }
        if ((i & 2) != 0) {
            str2 = capiLoginUserData.userId;
        }
        if ((i & 4) != 0) {
            str3 = capiLoginUserData.mobile;
        }
        if ((i & 8) != 0) {
            bool = capiLoginUserData.hasVehicle;
        }
        return capiLoginUserData.copy(str, str2, str3, bool);
    }

    public static final /* synthetic */ void write$Self$app_release(CapiLoginUserData capiLoginUserData, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || capiLoginUserData.token != null) {
            i2.I0l0o(serialDescriptor, 0, C1558xF.I00, capiLoginUserData.token);
        }
        if (i2.I0OooI11(serialDescriptor) || capiLoginUserData.userId != null) {
            i2.I0l0o(serialDescriptor, 1, C1558xF.I00, capiLoginUserData.userId);
        }
        if (i2.I0OooI11(serialDescriptor) || capiLoginUserData.mobile != null) {
            i2.I0l0o(serialDescriptor, 2, C1558xF.I00, capiLoginUserData.mobile);
        }
        if (!i2.I0OooI11(serialDescriptor) && capiLoginUserData.hasVehicle == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 3, oI001Ill.I00, capiLoginUserData.hasVehicle);
    }

    public final String component1() {
        return this.token;
    }

    public final String component2() {
        return this.userId;
    }

    public final String component3() {
        return this.mobile;
    }

    public final Boolean component4() {
        return this.hasVehicle;
    }

    public final CapiLoginUserData copy(String str, String str2, String str3, Boolean bool) {
        return new CapiLoginUserData(str, str2, str3, bool);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof CapiLoginUserData)) {
            return false;
        }
        CapiLoginUserData capiLoginUserData = (CapiLoginUserData) obj;
        return AbstractC0280Uh.I00oOIl(this.token, capiLoginUserData.token) && AbstractC0280Uh.I00oOIl(this.userId, capiLoginUserData.userId) && AbstractC0280Uh.I00oOIl(this.mobile, capiLoginUserData.mobile) && AbstractC0280Uh.I00oOIl(this.hasVehicle, capiLoginUserData.hasVehicle);
    }

    public final Boolean getHasVehicle() {
        return this.hasVehicle;
    }

    public final String getMobile() {
        return this.mobile;
    }

    public final String getToken() {
        return this.token;
    }

    public final String getUserId() {
        return this.userId;
    }

    public int hashCode() {
        String str = this.token;
        int iHashCode = (str == null ? 0 : str.hashCode()) * 31;
        String str2 = this.userId;
        int iHashCode2 = (iHashCode + (str2 == null ? 0 : str2.hashCode())) * 31;
        String str3 = this.mobile;
        int iHashCode3 = (iHashCode2 + (str3 == null ? 0 : str3.hashCode())) * 31;
        Boolean bool = this.hasVehicle;
        return iHashCode3 + (bool != null ? bool.hashCode() : 0);
    }

    public String toString() {
        String str = this.token;
        String str2 = this.userId;
        String str3 = this.mobile;
        Boolean bool = this.hasVehicle;
        StringBuilder sbI0O = AbstractC0551dy.I0O("CapiLoginUserData(token=", str, ", userId=", str2, ", mobile=");
        sbI0O.append(str3);
        sbI0O.append(", hasVehicle=");
        sbI0O.append(bool);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public /* synthetic */ CapiLoginUserData(int i, String str, String str2, String str3, Boolean bool, IC ic) {
        if ((i & 1) == 0) {
            this.token = null;
        } else {
            this.token = str;
        }
        if ((i & 2) == 0) {
            this.userId = null;
        } else {
            this.userId = str2;
        }
        if ((i & 4) == 0) {
            this.mobile = null;
        } else {
            this.mobile = str3;
        }
        if ((i & 8) == 0) {
            this.hasVehicle = null;
        } else {
            this.hasVehicle = bool;
        }
    }

    public CapiLoginUserData(String str, String str2, String str3, Boolean bool) {
        this.token = str;
        this.userId = str2;
        this.mobile = str3;
        this.hasVehicle = bool;
    }

    public /* synthetic */ CapiLoginUserData(String str, String str2, String str3, Boolean bool, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : str, (i & 2) != 0 ? null : str2, (i & 4) != 0 ? null : str3, (i & 8) != 0 ? null : bool);
    }

    public static /* synthetic */ void getHasVehicle$annotations() {
    }

    public static /* synthetic */ void getUserId$annotations() {
    }
}
