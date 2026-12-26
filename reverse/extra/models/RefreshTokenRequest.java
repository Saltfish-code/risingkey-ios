package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.HC;
import o0.IC;
import o0.P0;
import o0.Xv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class RefreshTokenRequest {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String refreshToken;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return RefreshTokenRequest$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ RefreshTokenRequest(int i, String str, IC ic) {
        if (1 == (i & 1)) {
            this.refreshToken = str;
        } else {
            Xv.I0oIo(i, 1, RefreshTokenRequest$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
    }

    public static /* synthetic */ RefreshTokenRequest copy$default(RefreshTokenRequest refreshTokenRequest, String str, int i, Object obj) {
        if ((i & 1) != 0) {
            str = refreshTokenRequest.refreshToken;
        }
        return refreshTokenRequest.copy(str);
    }

    public final String component1() {
        return this.refreshToken;
    }

    public final RefreshTokenRequest copy(String str) {
        AbstractC0280Uh.I0O(str, "refreshToken");
        return new RefreshTokenRequest(str);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        return (obj instanceof RefreshTokenRequest) && AbstractC0280Uh.I00oOIl(this.refreshToken, ((RefreshTokenRequest) obj).refreshToken);
    }

    public final String getRefreshToken() {
        return this.refreshToken;
    }

    public int hashCode() {
        return this.refreshToken.hashCode();
    }

    public String toString() {
        return P0.I0oo1o("RefreshTokenRequest(refreshToken=", this.refreshToken, ")");
    }

    public RefreshTokenRequest(String str) {
        AbstractC0280Uh.I0O(str, "refreshToken");
        this.refreshToken = str;
    }
}
