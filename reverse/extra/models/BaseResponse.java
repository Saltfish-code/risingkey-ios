package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.C1087oF;
import o0.C1558xF;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.Zv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class BaseResponse<T> {
    private static final SerialDescriptor $cachedDescriptor;
    public static final int $stable = 0;
    public static final int CODE_BM_TOKEN_EXPIRED = 700641;
    public static final int CODE_SDK_LOGIN_FAILED = 350414;
    public static final int CODE_SUCCESS = 200;
    public static final int CODE_TOKEN_EXPIRED = 100003;
    public static final Companion Companion = new Companion(null);
    private final int code;
    private final T data;
    private final String message;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }

        public final <T> KSerializer serializer(KSerializer kSerializer) {
            AbstractC0280Uh.I0O(kSerializer, "typeSerial0");
            return new BaseResponse$$serializer(kSerializer);
        }

        private Companion() {
        }
    }

    static {
        Zv zv = new Zv("com.risingkey.app.data.model.BaseResponse", null, 3);
        zv.I0O("code", true);
        zv.I0O("message", true);
        zv.I0O("data", true);
        $cachedDescriptor = zv;
    }

    public BaseResponse() {
        this(0, (String) null, (Object) null, 7, (AbstractC0916l5) null);
    }

    /* JADX WARN: Multi-variable type inference failed */
    public static /* synthetic */ BaseResponse copy$default(BaseResponse baseResponse, int i, String str, Object obj, int i2, Object obj2) {
        if ((i2 & 1) != 0) {
            i = baseResponse.code;
        }
        if ((i2 & 2) != 0) {
            str = baseResponse.message;
        }
        if ((i2 & 4) != 0) {
            obj = baseResponse.data;
        }
        return baseResponse.copy(i, str, obj);
    }

    public static final /* synthetic */ void write$Self$app_release(BaseResponse baseResponse, I2 i2, SerialDescriptor serialDescriptor, KSerializer kSerializer) {
        if (i2.I0OooI11(serialDescriptor) || baseResponse.code != -1) {
            ((C1087oF) i2).I0oIIIl0(0, baseResponse.code, serialDescriptor);
        }
        if (i2.I0OooI11(serialDescriptor) || baseResponse.message != null) {
            i2.I0l0o(serialDescriptor, 1, C1558xF.I00, baseResponse.message);
        }
        if (!i2.I0OooI11(serialDescriptor) && baseResponse.data == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 2, kSerializer, baseResponse.data);
    }

    public final int component1() {
        return this.code;
    }

    public final String component2() {
        return this.message;
    }

    public final T component3() {
        return this.data;
    }

    public final BaseResponse<T> copy(int i, String str, T t) {
        return new BaseResponse<>(i, str, t);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof BaseResponse)) {
            return false;
        }
        BaseResponse baseResponse = (BaseResponse) obj;
        return this.code == baseResponse.code && AbstractC0280Uh.I00oOIl(this.message, baseResponse.message) && AbstractC0280Uh.I00oOIl(this.data, baseResponse.data);
    }

    public final int getCode() {
        return this.code;
    }

    public final T getData() {
        return this.data;
    }

    public final String getMessage() {
        return this.message;
    }

    public int hashCode() {
        int iHashCode = Integer.hashCode(this.code) * 31;
        String str = this.message;
        int iHashCode2 = (iHashCode + (str == null ? 0 : str.hashCode())) * 31;
        T t = this.data;
        return iHashCode2 + (t != null ? t.hashCode() : 0);
    }

    public final boolean isSuccess() {
        return this.code == 200;
    }

    public final boolean isTokenExpired() {
        int i = this.code;
        return i == 100003 || i == 350414;
    }

    public String toString() {
        return "BaseResponse(code=" + this.code + ", message=" + this.message + ", data=" + this.data + ")";
    }

    /* JADX WARN: Multi-variable type inference failed */
    public /* synthetic */ BaseResponse(int i, int i2, String str, Object obj, IC ic) {
        this.code = (i & 1) == 0 ? -1 : i2;
        if ((i & 2) == 0) {
            this.message = null;
        } else {
            this.message = str;
        }
        if ((i & 4) == 0) {
            this.data = null;
        } else {
            this.data = obj;
        }
    }

    public BaseResponse(int i, String str, T t) {
        this.code = i;
        this.message = str;
        this.data = t;
    }

    public /* synthetic */ BaseResponse(int i, String str, Object obj, int i2, AbstractC0916l5 abstractC0916l5) {
        this((i2 & 1) != 0 ? -1 : i, (i2 & 2) != 0 ? null : str, (i2 & 4) != 0 ? null : obj);
    }
}
