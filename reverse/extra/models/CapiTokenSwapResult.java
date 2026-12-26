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

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class CapiTokenSwapResult {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String saicUserId;
    private final String swapToken;
    private final String zebraOpenId;
    private final String zebraToken;
    private final String zoneToken;
    private final String zoneUserId;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return CapiTokenSwapResult$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public CapiTokenSwapResult() {
        this((String) null, (String) null, (String) null, (String) null, (String) null, (String) null, 63, (AbstractC0916l5) null);
    }

    public static /* synthetic */ CapiTokenSwapResult copy$default(CapiTokenSwapResult capiTokenSwapResult, String str, String str2, String str3, String str4, String str5, String str6, int i, Object obj) {
        if ((i & 1) != 0) {
            str = capiTokenSwapResult.zoneToken;
        }
        if ((i & 2) != 0) {
            str2 = capiTokenSwapResult.zoneUserId;
        }
        if ((i & 4) != 0) {
            str3 = capiTokenSwapResult.swapToken;
        }
        if ((i & 8) != 0) {
            str4 = capiTokenSwapResult.saicUserId;
        }
        if ((i & 16) != 0) {
            str5 = capiTokenSwapResult.zebraToken;
        }
        if ((i & 32) != 0) {
            str6 = capiTokenSwapResult.zebraOpenId;
        }
        String str7 = str5;
        String str8 = str6;
        return capiTokenSwapResult.copy(str, str2, str3, str4, str7, str8);
    }

    public static final /* synthetic */ void write$Self$app_release(CapiTokenSwapResult capiTokenSwapResult, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || capiTokenSwapResult.zoneToken != null) {
            i2.I0l0o(serialDescriptor, 0, C1558xF.I00, capiTokenSwapResult.zoneToken);
        }
        if (i2.I0OooI11(serialDescriptor) || capiTokenSwapResult.zoneUserId != null) {
            i2.I0l0o(serialDescriptor, 1, C1558xF.I00, capiTokenSwapResult.zoneUserId);
        }
        if (i2.I0OooI11(serialDescriptor) || capiTokenSwapResult.swapToken != null) {
            i2.I0l0o(serialDescriptor, 2, C1558xF.I00, capiTokenSwapResult.swapToken);
        }
        if (i2.I0OooI11(serialDescriptor) || capiTokenSwapResult.saicUserId != null) {
            i2.I0l0o(serialDescriptor, 3, C1558xF.I00, capiTokenSwapResult.saicUserId);
        }
        if (i2.I0OooI11(serialDescriptor) || capiTokenSwapResult.zebraToken != null) {
            i2.I0l0o(serialDescriptor, 4, C1558xF.I00, capiTokenSwapResult.zebraToken);
        }
        if (!i2.I0OooI11(serialDescriptor) && capiTokenSwapResult.zebraOpenId == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 5, C1558xF.I00, capiTokenSwapResult.zebraOpenId);
    }

    public final String component1() {
        return this.zoneToken;
    }

    public final String component2() {
        return this.zoneUserId;
    }

    public final String component3() {
        return this.swapToken;
    }

    public final String component4() {
        return this.saicUserId;
    }

    public final String component5() {
        return this.zebraToken;
    }

    public final String component6() {
        return this.zebraOpenId;
    }

    public final CapiTokenSwapResult copy(String str, String str2, String str3, String str4, String str5, String str6) {
        return new CapiTokenSwapResult(str, str2, str3, str4, str5, str6);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof CapiTokenSwapResult)) {
            return false;
        }
        CapiTokenSwapResult capiTokenSwapResult = (CapiTokenSwapResult) obj;
        return AbstractC0280Uh.I00oOIl(this.zoneToken, capiTokenSwapResult.zoneToken) && AbstractC0280Uh.I00oOIl(this.zoneUserId, capiTokenSwapResult.zoneUserId) && AbstractC0280Uh.I00oOIl(this.swapToken, capiTokenSwapResult.swapToken) && AbstractC0280Uh.I00oOIl(this.saicUserId, capiTokenSwapResult.saicUserId) && AbstractC0280Uh.I00oOIl(this.zebraToken, capiTokenSwapResult.zebraToken) && AbstractC0280Uh.I00oOIl(this.zebraOpenId, capiTokenSwapResult.zebraOpenId);
    }

    public final String getSaicUserId() {
        return this.saicUserId;
    }

    public final String getSwapToken() {
        return this.swapToken;
    }

    public final String getZebraOpenId() {
        return this.zebraOpenId;
    }

    public final String getZebraToken() {
        return this.zebraToken;
    }

    public final String getZoneToken() {
        return this.zoneToken;
    }

    public final String getZoneUserId() {
        return this.zoneUserId;
    }

    public int hashCode() {
        String str = this.zoneToken;
        int iHashCode = (str == null ? 0 : str.hashCode()) * 31;
        String str2 = this.zoneUserId;
        int iHashCode2 = (iHashCode + (str2 == null ? 0 : str2.hashCode())) * 31;
        String str3 = this.swapToken;
        int iHashCode3 = (iHashCode2 + (str3 == null ? 0 : str3.hashCode())) * 31;
        String str4 = this.saicUserId;
        int iHashCode4 = (iHashCode3 + (str4 == null ? 0 : str4.hashCode())) * 31;
        String str5 = this.zebraToken;
        int iHashCode5 = (iHashCode4 + (str5 == null ? 0 : str5.hashCode())) * 31;
        String str6 = this.zebraOpenId;
        return iHashCode5 + (str6 != null ? str6.hashCode() : 0);
    }

    public String toString() {
        String str = this.zoneToken;
        String str2 = this.zoneUserId;
        String str3 = this.swapToken;
        String str4 = this.saicUserId;
        String str5 = this.zebraToken;
        String str6 = this.zebraOpenId;
        StringBuilder sbI0O = AbstractC0551dy.I0O("CapiTokenSwapResult(zoneToken=", str, ", zoneUserId=", str2, ", swapToken=");
        O8.I0l1oI0(sbI0O, str3, ", saicUserId=", str4, ", zebraToken=");
        sbI0O.append(str5);
        sbI0O.append(", zebraOpenId=");
        sbI0O.append(str6);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public /* synthetic */ CapiTokenSwapResult(int i, String str, String str2, String str3, String str4, String str5, String str6, IC ic) {
        if ((i & 1) == 0) {
            this.zoneToken = null;
        } else {
            this.zoneToken = str;
        }
        if ((i & 2) == 0) {
            this.zoneUserId = null;
        } else {
            this.zoneUserId = str2;
        }
        if ((i & 4) == 0) {
            this.swapToken = null;
        } else {
            this.swapToken = str3;
        }
        if ((i & 8) == 0) {
            this.saicUserId = null;
        } else {
            this.saicUserId = str4;
        }
        if ((i & 16) == 0) {
            this.zebraToken = null;
        } else {
            this.zebraToken = str5;
        }
        if ((i & 32) == 0) {
            this.zebraOpenId = null;
        } else {
            this.zebraOpenId = str6;
        }
    }

    public CapiTokenSwapResult(String str, String str2, String str3, String str4, String str5, String str6) {
        this.zoneToken = str;
        this.zoneUserId = str2;
        this.swapToken = str3;
        this.saicUserId = str4;
        this.zebraToken = str5;
        this.zebraOpenId = str6;
    }

    public /* synthetic */ CapiTokenSwapResult(String str, String str2, String str3, String str4, String str5, String str6, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : str, (i & 2) != 0 ? null : str2, (i & 4) != 0 ? null : str3, (i & 8) != 0 ? null : str4, (i & 16) != 0 ? null : str5, (i & 32) != 0 ? null : str6);
    }
}
