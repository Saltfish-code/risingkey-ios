package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.C1087oF;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.Xv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class AuthCodeReq {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final int bussiness;
    private final String phone;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return AuthCodeReq$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ AuthCodeReq(int i, String str, int i2, IC ic) {
        if (1 != (i & 1)) {
            Xv.I0oIo(i, 1, AuthCodeReq$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        this.phone = str;
        if ((i & 2) == 0) {
            this.bussiness = 1;
        } else {
            this.bussiness = i2;
        }
    }

    public static /* synthetic */ AuthCodeReq copy$default(AuthCodeReq authCodeReq, String str, int i, int i2, Object obj) {
        if ((i2 & 1) != 0) {
            str = authCodeReq.phone;
        }
        if ((i2 & 2) != 0) {
            i = authCodeReq.bussiness;
        }
        return authCodeReq.copy(str, i);
    }

    public static final /* synthetic */ void write$Self$app_release(AuthCodeReq authCodeReq, I2 i2, SerialDescriptor serialDescriptor) {
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0ol0(serialDescriptor, 0, authCodeReq.phone);
        if (!c1087oF.I0OooI11(serialDescriptor) && authCodeReq.bussiness == 1) {
            return;
        }
        c1087oF.I0oIIIl0(1, authCodeReq.bussiness, serialDescriptor);
    }

    public final String component1() {
        return this.phone;
    }

    public final int component2() {
        return this.bussiness;
    }

    public final AuthCodeReq copy(String str, int i) {
        AbstractC0280Uh.I0O(str, "phone");
        return new AuthCodeReq(str, i);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof AuthCodeReq)) {
            return false;
        }
        AuthCodeReq authCodeReq = (AuthCodeReq) obj;
        return AbstractC0280Uh.I00oOIl(this.phone, authCodeReq.phone) && this.bussiness == authCodeReq.bussiness;
    }

    public final int getBussiness() {
        return this.bussiness;
    }

    public final String getPhone() {
        return this.phone;
    }

    public int hashCode() {
        return Integer.hashCode(this.bussiness) + (this.phone.hashCode() * 31);
    }

    public String toString() {
        return "AuthCodeReq(phone=" + this.phone + ", bussiness=" + this.bussiness + ")";
    }

    public AuthCodeReq(String str, int i) {
        AbstractC0280Uh.I0O(str, "phone");
        this.phone = str;
        this.bussiness = i;
    }

    public /* synthetic */ AuthCodeReq(String str, int i, int i2, AbstractC0916l5 abstractC0916l5) {
        this(str, (i2 & 2) != 0 ? 1 : i);
    }
}
