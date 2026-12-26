package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.C1558xF;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.oI001Ill;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class CapiQuickLoginResult {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final Boolean isDulp;
    private final CapiLoginUserData loginData;
    private final String mvCode;
    private final Boolean pass;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return CapiQuickLoginResult$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public CapiQuickLoginResult() {
        this((Boolean) null, (Boolean) null, (CapiLoginUserData) null, (String) null, 15, (AbstractC0916l5) null);
    }

    public static /* synthetic */ CapiQuickLoginResult copy$default(CapiQuickLoginResult capiQuickLoginResult, Boolean bool, Boolean bool2, CapiLoginUserData capiLoginUserData, String str, int i, Object obj) {
        if ((i & 1) != 0) {
            bool = capiQuickLoginResult.pass;
        }
        if ((i & 2) != 0) {
            bool2 = capiQuickLoginResult.isDulp;
        }
        if ((i & 4) != 0) {
            capiLoginUserData = capiQuickLoginResult.loginData;
        }
        if ((i & 8) != 0) {
            str = capiQuickLoginResult.mvCode;
        }
        return capiQuickLoginResult.copy(bool, bool2, capiLoginUserData, str);
    }

    public static final /* synthetic */ void write$Self$app_release(CapiQuickLoginResult capiQuickLoginResult, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || capiQuickLoginResult.pass != null) {
            i2.I0l0o(serialDescriptor, 0, oI001Ill.I00, capiQuickLoginResult.pass);
        }
        if (i2.I0OooI11(serialDescriptor) || capiQuickLoginResult.isDulp != null) {
            i2.I0l0o(serialDescriptor, 1, oI001Ill.I00, capiQuickLoginResult.isDulp);
        }
        if (i2.I0OooI11(serialDescriptor) || capiQuickLoginResult.loginData != null) {
            i2.I0l0o(serialDescriptor, 2, CapiLoginUserData$$serializer.INSTANCE, capiQuickLoginResult.loginData);
        }
        if (!i2.I0OooI11(serialDescriptor) && capiQuickLoginResult.mvCode == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 3, C1558xF.I00, capiQuickLoginResult.mvCode);
    }

    public final Boolean component1() {
        return this.pass;
    }

    public final Boolean component2() {
        return this.isDulp;
    }

    public final CapiLoginUserData component3() {
        return this.loginData;
    }

    public final String component4() {
        return this.mvCode;
    }

    public final CapiQuickLoginResult copy(Boolean bool, Boolean bool2, CapiLoginUserData capiLoginUserData, String str) {
        return new CapiQuickLoginResult(bool, bool2, capiLoginUserData, str);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof CapiQuickLoginResult)) {
            return false;
        }
        CapiQuickLoginResult capiQuickLoginResult = (CapiQuickLoginResult) obj;
        return AbstractC0280Uh.I00oOIl(this.pass, capiQuickLoginResult.pass) && AbstractC0280Uh.I00oOIl(this.isDulp, capiQuickLoginResult.isDulp) && AbstractC0280Uh.I00oOIl(this.loginData, capiQuickLoginResult.loginData) && AbstractC0280Uh.I00oOIl(this.mvCode, capiQuickLoginResult.mvCode);
    }

    public final CapiLoginUserData getLoginData() {
        return this.loginData;
    }

    public final String getMvCode() {
        return this.mvCode;
    }

    public final Boolean getPass() {
        return this.pass;
    }

    public int hashCode() {
        Boolean bool = this.pass;
        int iHashCode = (bool == null ? 0 : bool.hashCode()) * 31;
        Boolean bool2 = this.isDulp;
        int iHashCode2 = (iHashCode + (bool2 == null ? 0 : bool2.hashCode())) * 31;
        CapiLoginUserData capiLoginUserData = this.loginData;
        int iHashCode3 = (iHashCode2 + (capiLoginUserData == null ? 0 : capiLoginUserData.hashCode())) * 31;
        String str = this.mvCode;
        return iHashCode3 + (str != null ? str.hashCode() : 0);
    }

    public final Boolean isDulp() {
        return this.isDulp;
    }

    public String toString() {
        return "CapiQuickLoginResult(pass=" + this.pass + ", isDulp=" + this.isDulp + ", loginData=" + this.loginData + ", mvCode=" + this.mvCode + ")";
    }

    public /* synthetic */ CapiQuickLoginResult(int i, Boolean bool, Boolean bool2, CapiLoginUserData capiLoginUserData, String str, IC ic) {
        if ((i & 1) == 0) {
            this.pass = null;
        } else {
            this.pass = bool;
        }
        if ((i & 2) == 0) {
            this.isDulp = null;
        } else {
            this.isDulp = bool2;
        }
        if ((i & 4) == 0) {
            this.loginData = null;
        } else {
            this.loginData = capiLoginUserData;
        }
        if ((i & 8) == 0) {
            this.mvCode = null;
        } else {
            this.mvCode = str;
        }
    }

    public CapiQuickLoginResult(Boolean bool, Boolean bool2, CapiLoginUserData capiLoginUserData, String str) {
        this.pass = bool;
        this.isDulp = bool2;
        this.loginData = capiLoginUserData;
        this.mvCode = str;
    }

    public /* synthetic */ CapiQuickLoginResult(Boolean bool, Boolean bool2, CapiLoginUserData capiLoginUserData, String str, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : bool, (i & 2) != 0 ? null : bool2, (i & 4) != 0 ? null : capiLoginUserData, (i & 8) != 0 ? null : str);
    }

    public static /* synthetic */ void getMvCode$annotations() {
    }
}
