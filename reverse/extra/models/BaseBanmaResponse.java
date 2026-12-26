package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.AbstractC1608yF;
import o0.C1558xF;
import o0.C1573xh;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.O8;
import o0.Zv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class BaseBanmaResponse<T> {
    private static final SerialDescriptor $cachedDescriptor;
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final Integer code;
    private final T data;
    private final String errMessage;
    private final String message;
    private final Integer resultCode;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final <T> KSerializer serializer(KSerializer kSerializer) {
            AbstractC0280Uh.I0O(kSerializer, "typeSerial0");
            return new BaseBanmaResponse$$serializer(kSerializer);
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    static {
        Zv zv = new Zv("com.risingkey.app.data.model.BaseBanmaResponse", null, 5);
        zv.I0O("code", true);
        zv.I0O("resultCode", true);
        zv.I0O("message", true);
        zv.I0O("errMessage", true);
        zv.I0O("data", true);
        $cachedDescriptor = zv;
    }

    public BaseBanmaResponse() {
        this((Integer) null, (Integer) null, (String) null, (String) null, (Object) null, 31, (AbstractC0916l5) null);
    }

    /* JADX WARN: Multi-variable type inference failed */
    public static /* synthetic */ BaseBanmaResponse copy$default(BaseBanmaResponse baseBanmaResponse, Integer num, Integer num2, String str, String str2, Object obj, int i, Object obj2) {
        if ((i & 1) != 0) {
            num = baseBanmaResponse.code;
        }
        if ((i & 2) != 0) {
            num2 = baseBanmaResponse.resultCode;
        }
        if ((i & 4) != 0) {
            str = baseBanmaResponse.message;
        }
        if ((i & 8) != 0) {
            str2 = baseBanmaResponse.errMessage;
        }
        if ((i & 16) != 0) {
            obj = baseBanmaResponse.data;
        }
        Object obj3 = obj;
        String str3 = str;
        return baseBanmaResponse.copy(num, num2, str3, str2, obj3);
    }

    public static final /* synthetic */ void write$Self$app_release(BaseBanmaResponse baseBanmaResponse, I2 i2, SerialDescriptor serialDescriptor, KSerializer kSerializer) {
        if (i2.I0OooI11(serialDescriptor) || baseBanmaResponse.code != null) {
            i2.I0l0o(serialDescriptor, 0, C1573xh.I00, baseBanmaResponse.code);
        }
        if (i2.I0OooI11(serialDescriptor) || baseBanmaResponse.resultCode != null) {
            i2.I0l0o(serialDescriptor, 1, C1573xh.I00, baseBanmaResponse.resultCode);
        }
        if (i2.I0OooI11(serialDescriptor) || baseBanmaResponse.message != null) {
            i2.I0l0o(serialDescriptor, 2, C1558xF.I00, baseBanmaResponse.message);
        }
        if (i2.I0OooI11(serialDescriptor) || baseBanmaResponse.errMessage != null) {
            i2.I0l0o(serialDescriptor, 3, C1558xF.I00, baseBanmaResponse.errMessage);
        }
        if (!i2.I0OooI11(serialDescriptor) && baseBanmaResponse.data == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 4, kSerializer, baseBanmaResponse.data);
    }

    public final Integer component1() {
        return this.code;
    }

    public final Integer component2() {
        return this.resultCode;
    }

    public final String component3() {
        return this.message;
    }

    public final String component4() {
        return this.errMessage;
    }

    public final T component5() {
        return this.data;
    }

    public final BaseBanmaResponse<T> copy(Integer num, Integer num2, String str, String str2, T t) {
        return new BaseBanmaResponse<>(num, num2, str, str2, t);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof BaseBanmaResponse)) {
            return false;
        }
        BaseBanmaResponse baseBanmaResponse = (BaseBanmaResponse) obj;
        return AbstractC0280Uh.I00oOIl(this.code, baseBanmaResponse.code) && AbstractC0280Uh.I00oOIl(this.resultCode, baseBanmaResponse.resultCode) && AbstractC0280Uh.I00oOIl(this.message, baseBanmaResponse.message) && AbstractC0280Uh.I00oOIl(this.errMessage, baseBanmaResponse.errMessage) && AbstractC0280Uh.I00oOIl(this.data, baseBanmaResponse.data);
    }

    public final Integer getCode() {
        return this.code;
    }

    public final T getData() {
        return this.data;
    }

    public final int getEffectiveCode() {
        Integer num = this.code;
        if (num != null) {
            return num.intValue();
        }
        Integer num2 = this.resultCode;
        if (num2 != null) {
            return num2.intValue();
        }
        return -1;
    }

    public final String getEffectiveMessage() {
        String str = this.message;
        if (str != null) {
            if (AbstractC1608yF.I1IIO1l(str)) {
                str = null;
            }
            if (str != null) {
                return str;
            }
        }
        String str2 = this.errMessage;
        if (str2 == null || AbstractC1608yF.I1IIO1l(str2)) {
            return null;
        }
        return str2;
    }

    public final String getErrMessage() {
        return this.errMessage;
    }

    public final String getMessage() {
        return this.message;
    }

    public final Integer getResultCode() {
        return this.resultCode;
    }

    public int hashCode() {
        Integer num = this.code;
        int iHashCode = (num == null ? 0 : num.hashCode()) * 31;
        Integer num2 = this.resultCode;
        int iHashCode2 = (iHashCode + (num2 == null ? 0 : num2.hashCode())) * 31;
        String str = this.message;
        int iHashCode3 = (iHashCode2 + (str == null ? 0 : str.hashCode())) * 31;
        String str2 = this.errMessage;
        int iHashCode4 = (iHashCode3 + (str2 == null ? 0 : str2.hashCode())) * 31;
        T t = this.data;
        return iHashCode4 + (t != null ? t.hashCode() : 0);
    }

    public final boolean isSuccess() {
        Integer num = this.code;
        if (num != null && num.intValue() == 200) {
            return true;
        }
        Integer num2 = this.code;
        if (num2 != null && num2.intValue() == 0) {
            return true;
        }
        Integer num3 = this.resultCode;
        return num3 != null && num3.intValue() == 0;
    }

    public String toString() {
        Integer num = this.code;
        Integer num2 = this.resultCode;
        String str = this.message;
        String str2 = this.errMessage;
        T t = this.data;
        StringBuilder sb = new StringBuilder("BaseBanmaResponse(code=");
        sb.append(num);
        sb.append(", resultCode=");
        sb.append(num2);
        sb.append(", message=");
        O8.I0l1oI0(sb, str, ", errMessage=", str2, ", data=");
        sb.append(t);
        sb.append(")");
        return sb.toString();
    }

    /* JADX WARN: Multi-variable type inference failed */
    public /* synthetic */ BaseBanmaResponse(int i, Integer num, Integer num2, String str, String str2, Object obj, IC ic) {
        if ((i & 1) == 0) {
            this.code = null;
        } else {
            this.code = num;
        }
        if ((i & 2) == 0) {
            this.resultCode = null;
        } else {
            this.resultCode = num2;
        }
        if ((i & 4) == 0) {
            this.message = null;
        } else {
            this.message = str;
        }
        if ((i & 8) == 0) {
            this.errMessage = null;
        } else {
            this.errMessage = str2;
        }
        if ((i & 16) == 0) {
            this.data = null;
        } else {
            this.data = obj;
        }
    }

    public BaseBanmaResponse(Integer num, Integer num2, String str, String str2, T t) {
        this.code = num;
        this.resultCode = num2;
        this.message = str;
        this.errMessage = str2;
        this.data = t;
    }

    public /* synthetic */ BaseBanmaResponse(Integer num, Integer num2, String str, String str2, Object obj, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : num, (i & 2) != 0 ? null : num2, (i & 4) != 0 ? null : str, (i & 8) != 0 ? null : str2, (i & 16) != 0 ? null : obj);
    }
}
