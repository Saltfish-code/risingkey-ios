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
public final class EncryptedEnvelope {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String data;
    private final String enc;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return EncryptedEnvelope$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ EncryptedEnvelope(int i, String str, String str2, IC ic) {
        if (2 != (i & 2)) {
            Xv.I0oIo(i, 2, EncryptedEnvelope$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        if ((i & 1) == 0) {
            this.enc = "v1";
        } else {
            this.enc = str;
        }
        this.data = str2;
    }

    public static /* synthetic */ EncryptedEnvelope copy$default(EncryptedEnvelope encryptedEnvelope, String str, String str2, int i, Object obj) {
        if ((i & 1) != 0) {
            str = encryptedEnvelope.enc;
        }
        if ((i & 2) != 0) {
            str2 = encryptedEnvelope.data;
        }
        return encryptedEnvelope.copy(str, str2);
    }

    public static final /* synthetic */ void write$Self$app_release(EncryptedEnvelope encryptedEnvelope, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(encryptedEnvelope.enc, "v1")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 0, encryptedEnvelope.enc);
        }
        ((C1087oF) i2).I0ol0(serialDescriptor, 1, encryptedEnvelope.data);
    }

    public final String component1() {
        return this.enc;
    }

    public final String component2() {
        return this.data;
    }

    public final EncryptedEnvelope copy(String str, String str2) {
        AbstractC0280Uh.I0O(str, "enc");
        AbstractC0280Uh.I0O(str2, "data");
        return new EncryptedEnvelope(str, str2);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof EncryptedEnvelope)) {
            return false;
        }
        EncryptedEnvelope encryptedEnvelope = (EncryptedEnvelope) obj;
        return AbstractC0280Uh.I00oOIl(this.enc, encryptedEnvelope.enc) && AbstractC0280Uh.I00oOIl(this.data, encryptedEnvelope.data);
    }

    public final String getData() {
        return this.data;
    }

    public final String getEnc() {
        return this.enc;
    }

    public int hashCode() {
        return this.data.hashCode() + (this.enc.hashCode() * 31);
    }

    public String toString() {
        return "EncryptedEnvelope(enc=" + this.enc + ", data=" + this.data + ")";
    }

    public EncryptedEnvelope(String str, String str2) {
        AbstractC0280Uh.I0O(str, "enc");
        AbstractC0280Uh.I0O(str2, "data");
        this.enc = str;
        this.data = str2;
    }

    public /* synthetic */ EncryptedEnvelope(String str, String str2, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? "v1" : str, str2);
    }
}
