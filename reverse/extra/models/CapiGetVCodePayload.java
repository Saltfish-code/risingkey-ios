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
public final class CapiGetVCodePayload {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    public static final String DEFAULT_NETEASE_CAPTCHA_ID = "bac27f5655674a3ebf31d61ad02a2a3a";
    private final String captchaId;
    private final String mobilePhone;
    private final String neCaptchaValidate;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }

        public final KSerializer serializer() {
            return CapiGetVCodePayload$$serializer.INSTANCE;
        }

        private Companion() {
        }
    }

    public /* synthetic */ CapiGetVCodePayload(int i, String str, String str2, String str3, IC ic) {
        if (6 != (i & 6)) {
            Xv.I0oIo(i, 6, CapiGetVCodePayload$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        if ((i & 1) == 0) {
            this.captchaId = DEFAULT_NETEASE_CAPTCHA_ID;
        } else {
            this.captchaId = str;
        }
        this.mobilePhone = str2;
        this.neCaptchaValidate = str3;
    }

    public static /* synthetic */ CapiGetVCodePayload copy$default(CapiGetVCodePayload capiGetVCodePayload, String str, String str2, String str3, int i, Object obj) {
        if ((i & 1) != 0) {
            str = capiGetVCodePayload.captchaId;
        }
        if ((i & 2) != 0) {
            str2 = capiGetVCodePayload.mobilePhone;
        }
        if ((i & 4) != 0) {
            str3 = capiGetVCodePayload.neCaptchaValidate;
        }
        return capiGetVCodePayload.copy(str, str2, str3);
    }

    public static final /* synthetic */ void write$Self$app_release(CapiGetVCodePayload capiGetVCodePayload, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(capiGetVCodePayload.captchaId, DEFAULT_NETEASE_CAPTCHA_ID)) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 0, capiGetVCodePayload.captchaId);
        }
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0ol0(serialDescriptor, 1, capiGetVCodePayload.mobilePhone);
        c1087oF.I0ol0(serialDescriptor, 2, capiGetVCodePayload.neCaptchaValidate);
    }

    public final String component1() {
        return this.captchaId;
    }

    public final String component2() {
        return this.mobilePhone;
    }

    public final String component3() {
        return this.neCaptchaValidate;
    }

    public final CapiGetVCodePayload copy(String str, String str2, String str3) {
        AbstractC0280Uh.I0O(str, "captchaId");
        AbstractC0280Uh.I0O(str2, "mobilePhone");
        AbstractC0280Uh.I0O(str3, "neCaptchaValidate");
        return new CapiGetVCodePayload(str, str2, str3);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof CapiGetVCodePayload)) {
            return false;
        }
        CapiGetVCodePayload capiGetVCodePayload = (CapiGetVCodePayload) obj;
        return AbstractC0280Uh.I00oOIl(this.captchaId, capiGetVCodePayload.captchaId) && AbstractC0280Uh.I00oOIl(this.mobilePhone, capiGetVCodePayload.mobilePhone) && AbstractC0280Uh.I00oOIl(this.neCaptchaValidate, capiGetVCodePayload.neCaptchaValidate);
    }

    public final String getCaptchaId() {
        return this.captchaId;
    }

    public final String getMobilePhone() {
        return this.mobilePhone;
    }

    public final String getNeCaptchaValidate() {
        return this.neCaptchaValidate;
    }

    public int hashCode() {
        return this.neCaptchaValidate.hashCode() + AbstractC0551dy.I00I010l(this.captchaId.hashCode() * 31, 31, this.mobilePhone);
    }

    public String toString() {
        String str = this.captchaId;
        String str2 = this.mobilePhone;
        return P0.I0OOo01(AbstractC0551dy.I0O("CapiGetVCodePayload(captchaId=", str, ", mobilePhone=", str2, ", neCaptchaValidate="), this.neCaptchaValidate, ")");
    }

    public CapiGetVCodePayload(String str, String str2, String str3) {
        AbstractC0280Uh.I0O(str, "captchaId");
        AbstractC0280Uh.I0O(str2, "mobilePhone");
        AbstractC0280Uh.I0O(str3, "neCaptchaValidate");
        this.captchaId = str;
        this.mobilePhone = str2;
        this.neCaptchaValidate = str3;
    }

    public /* synthetic */ CapiGetVCodePayload(String str, String str2, String str3, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? DEFAULT_NETEASE_CAPTCHA_ID : str, str2, str3);
    }

    public static /* synthetic */ void getNeCaptchaValidate$annotations() {
    }
}
