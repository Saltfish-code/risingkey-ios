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
import o0.P0;
import o0.Xv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class ClaimBonusRequest {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String phone;
    private final String tier;
    private final String vin;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return ClaimBonusRequest$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ ClaimBonusRequest(int i, String str, String str2, String str3, IC ic) {
        if (3 != (i & 3)) {
            Xv.I0oIo(i, 3, ClaimBonusRequest$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        this.phone = str;
        this.vin = str2;
        if ((i & 4) == 0) {
            this.tier = "5d";
        } else {
            this.tier = str3;
        }
    }

    public static /* synthetic */ ClaimBonusRequest copy$default(ClaimBonusRequest claimBonusRequest, String str, String str2, String str3, int i, Object obj) {
        if ((i & 1) != 0) {
            str = claimBonusRequest.phone;
        }
        if ((i & 2) != 0) {
            str2 = claimBonusRequest.vin;
        }
        if ((i & 4) != 0) {
            str3 = claimBonusRequest.tier;
        }
        return claimBonusRequest.copy(str, str2, str3);
    }

    public static final /* synthetic */ void write$Self$app_release(ClaimBonusRequest claimBonusRequest, I2 i2, SerialDescriptor serialDescriptor) {
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0ol0(serialDescriptor, 0, claimBonusRequest.phone);
        c1087oF.I0ol0(serialDescriptor, 1, claimBonusRequest.vin);
        if (!c1087oF.I0OooI11(serialDescriptor) && AbstractC0280Uh.I00oOIl(claimBonusRequest.tier, "5d")) {
            return;
        }
        c1087oF.I0ol0(serialDescriptor, 2, claimBonusRequest.tier);
    }

    public final String component1() {
        return this.phone;
    }

    public final String component2() {
        return this.vin;
    }

    public final String component3() {
        return this.tier;
    }

    public final ClaimBonusRequest copy(String str, String str2, String str3) {
        AbstractC0280Uh.I0O(str, "phone");
        AbstractC0280Uh.I0O(str2, "vin");
        AbstractC0280Uh.I0O(str3, "tier");
        return new ClaimBonusRequest(str, str2, str3);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof ClaimBonusRequest)) {
            return false;
        }
        ClaimBonusRequest claimBonusRequest = (ClaimBonusRequest) obj;
        return AbstractC0280Uh.I00oOIl(this.phone, claimBonusRequest.phone) && AbstractC0280Uh.I00oOIl(this.vin, claimBonusRequest.vin) && AbstractC0280Uh.I00oOIl(this.tier, claimBonusRequest.tier);
    }

    public final String getPhone() {
        return this.phone;
    }

    public final String getTier() {
        return this.tier;
    }

    public final String getVin() {
        return this.vin;
    }

    public int hashCode() {
        return this.tier.hashCode() + AbstractC0551dy.I00I010l(this.phone.hashCode() * 31, 31, this.vin);
    }

    public String toString() {
        String str = this.phone;
        String str2 = this.vin;
        return P0.I0OOo01(AbstractC0551dy.I0O("ClaimBonusRequest(phone=", str, ", vin=", str2, ", tier="), this.tier, ")");
    }

    public ClaimBonusRequest(String str, String str2, String str3) {
        AbstractC0280Uh.I0O(str, "phone");
        AbstractC0280Uh.I0O(str2, "vin");
        AbstractC0280Uh.I0O(str3, "tier");
        this.phone = str;
        this.vin = str2;
        this.tier = str3;
    }

    public /* synthetic */ ClaimBonusRequest(String str, String str2, String str3, int i, AbstractC0916l5 abstractC0916l5) {
        this(str, str2, (i & 4) != 0 ? "5d" : str3);
    }
}
