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
public final class PasswordLoginRequest {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String password;
    private final String phone;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return PasswordLoginRequest$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ PasswordLoginRequest(int i, String str, String str2, IC ic) {
        if (3 != (i & 3)) {
            Xv.I0oIo(i, 3, PasswordLoginRequest$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        this.phone = str;
        this.password = str2;
    }

    public static /* synthetic */ PasswordLoginRequest copy$default(PasswordLoginRequest passwordLoginRequest, String str, String str2, int i, Object obj) {
        if ((i & 1) != 0) {
            str = passwordLoginRequest.phone;
        }
        if ((i & 2) != 0) {
            str2 = passwordLoginRequest.password;
        }
        return passwordLoginRequest.copy(str, str2);
    }

    public static final /* synthetic */ void write$Self$app_release(PasswordLoginRequest passwordLoginRequest, I2 i2, SerialDescriptor serialDescriptor) {
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0ol0(serialDescriptor, 0, passwordLoginRequest.phone);
        c1087oF.I0ol0(serialDescriptor, 1, passwordLoginRequest.password);
    }

    public final String component1() {
        return this.phone;
    }

    public final String component2() {
        return this.password;
    }

    public final PasswordLoginRequest copy(String str, String str2) {
        AbstractC0280Uh.I0O(str, "phone");
        AbstractC0280Uh.I0O(str2, "password");
        return new PasswordLoginRequest(str, str2);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof PasswordLoginRequest)) {
            return false;
        }
        PasswordLoginRequest passwordLoginRequest = (PasswordLoginRequest) obj;
        return AbstractC0280Uh.I00oOIl(this.phone, passwordLoginRequest.phone) && AbstractC0280Uh.I00oOIl(this.password, passwordLoginRequest.password);
    }

    public final String getPassword() {
        return this.password;
    }

    public final String getPhone() {
        return this.phone;
    }

    public int hashCode() {
        return this.password.hashCode() + (this.phone.hashCode() * 31);
    }

    public String toString() {
        return "PasswordLoginRequest(phone=" + this.phone + ", password=" + this.password + ")";
    }

    public PasswordLoginRequest(String str, String str2) {
        AbstractC0280Uh.I0O(str, "phone");
        AbstractC0280Uh.I0O(str2, "password");
        this.phone = str;
        this.password = str2;
    }
}
