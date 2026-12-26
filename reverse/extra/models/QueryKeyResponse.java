package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0916l5;
import o0.C1558xF;
import o0.C1573xh;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.O8;
import o0.P0;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class QueryKeyResponse {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String deviceId;
    private final String endTime;
    private final String keyId;
    private final String kpre;
    private final String startTime;
    private final Integer status;
    private final Integer style;
    private final String userId;
    private final String vin;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return QueryKeyResponse$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public QueryKeyResponse() {
        this((String) null, (String) null, (String) null, (String) null, (String) null, (Integer) null, (Integer) null, (String) null, (String) null, 511, (AbstractC0916l5) null);
    }

    public static /* synthetic */ QueryKeyResponse copy$default(QueryKeyResponse queryKeyResponse, String str, String str2, String str3, String str4, String str5, Integer num, Integer num2, String str6, String str7, int i, Object obj) {
        if ((i & 1) != 0) {
            str = queryKeyResponse.deviceId;
        }
        if ((i & 2) != 0) {
            str2 = queryKeyResponse.endTime;
        }
        if ((i & 4) != 0) {
            str3 = queryKeyResponse.keyId;
        }
        if ((i & 8) != 0) {
            str4 = queryKeyResponse.kpre;
        }
        if ((i & 16) != 0) {
            str5 = queryKeyResponse.startTime;
        }
        if ((i & 32) != 0) {
            num = queryKeyResponse.status;
        }
        if ((i & 64) != 0) {
            num2 = queryKeyResponse.style;
        }
        if ((i & 128) != 0) {
            str6 = queryKeyResponse.userId;
        }
        if ((i & 256) != 0) {
            str7 = queryKeyResponse.vin;
        }
        String str8 = str6;
        String str9 = str7;
        Integer num3 = num;
        Integer num4 = num2;
        String str10 = str5;
        String str11 = str3;
        return queryKeyResponse.copy(str, str2, str11, str4, str10, num3, num4, str8, str9);
    }

    public static final /* synthetic */ void write$Self$app_release(QueryKeyResponse queryKeyResponse, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || queryKeyResponse.deviceId != null) {
            i2.I0l0o(serialDescriptor, 0, C1558xF.I00, queryKeyResponse.deviceId);
        }
        if (i2.I0OooI11(serialDescriptor) || queryKeyResponse.endTime != null) {
            i2.I0l0o(serialDescriptor, 1, C1558xF.I00, queryKeyResponse.endTime);
        }
        if (i2.I0OooI11(serialDescriptor) || queryKeyResponse.keyId != null) {
            i2.I0l0o(serialDescriptor, 2, C1558xF.I00, queryKeyResponse.keyId);
        }
        if (i2.I0OooI11(serialDescriptor) || queryKeyResponse.kpre != null) {
            i2.I0l0o(serialDescriptor, 3, C1558xF.I00, queryKeyResponse.kpre);
        }
        if (i2.I0OooI11(serialDescriptor) || queryKeyResponse.startTime != null) {
            i2.I0l0o(serialDescriptor, 4, C1558xF.I00, queryKeyResponse.startTime);
        }
        if (i2.I0OooI11(serialDescriptor) || queryKeyResponse.status != null) {
            i2.I0l0o(serialDescriptor, 5, C1573xh.I00, queryKeyResponse.status);
        }
        if (i2.I0OooI11(serialDescriptor) || queryKeyResponse.style != null) {
            i2.I0l0o(serialDescriptor, 6, C1573xh.I00, queryKeyResponse.style);
        }
        if (i2.I0OooI11(serialDescriptor) || queryKeyResponse.userId != null) {
            i2.I0l0o(serialDescriptor, 7, C1558xF.I00, queryKeyResponse.userId);
        }
        if (!i2.I0OooI11(serialDescriptor) && queryKeyResponse.vin == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 8, C1558xF.I00, queryKeyResponse.vin);
    }

    public final String component1() {
        return this.deviceId;
    }

    public final String component2() {
        return this.endTime;
    }

    public final String component3() {
        return this.keyId;
    }

    public final String component4() {
        return this.kpre;
    }

    public final String component5() {
        return this.startTime;
    }

    public final Integer component6() {
        return this.status;
    }

    public final Integer component7() {
        return this.style;
    }

    public final String component8() {
        return this.userId;
    }

    public final String component9() {
        return this.vin;
    }

    public final QueryKeyResponse copy(String str, String str2, String str3, String str4, String str5, Integer num, Integer num2, String str6, String str7) {
        return new QueryKeyResponse(str, str2, str3, str4, str5, num, num2, str6, str7);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof QueryKeyResponse)) {
            return false;
        }
        QueryKeyResponse queryKeyResponse = (QueryKeyResponse) obj;
        return AbstractC0280Uh.I00oOIl(this.deviceId, queryKeyResponse.deviceId) && AbstractC0280Uh.I00oOIl(this.endTime, queryKeyResponse.endTime) && AbstractC0280Uh.I00oOIl(this.keyId, queryKeyResponse.keyId) && AbstractC0280Uh.I00oOIl(this.kpre, queryKeyResponse.kpre) && AbstractC0280Uh.I00oOIl(this.startTime, queryKeyResponse.startTime) && AbstractC0280Uh.I00oOIl(this.status, queryKeyResponse.status) && AbstractC0280Uh.I00oOIl(this.style, queryKeyResponse.style) && AbstractC0280Uh.I00oOIl(this.userId, queryKeyResponse.userId) && AbstractC0280Uh.I00oOIl(this.vin, queryKeyResponse.vin);
    }

    public final String getDeviceId() {
        return this.deviceId;
    }

    public final String getEndTime() {
        return this.endTime;
    }

    public final String getKeyId() {
        return this.keyId;
    }

    public final String getKpre() {
        return this.kpre;
    }

    public final String getStartTime() {
        return this.startTime;
    }

    public final Integer getStatus() {
        return this.status;
    }

    public final Integer getStyle() {
        return this.style;
    }

    public final String getUserId() {
        return this.userId;
    }

    public final String getVin() {
        return this.vin;
    }

    public int hashCode() {
        String str = this.deviceId;
        int iHashCode = (str == null ? 0 : str.hashCode()) * 31;
        String str2 = this.endTime;
        int iHashCode2 = (iHashCode + (str2 == null ? 0 : str2.hashCode())) * 31;
        String str3 = this.keyId;
        int iHashCode3 = (iHashCode2 + (str3 == null ? 0 : str3.hashCode())) * 31;
        String str4 = this.kpre;
        int iHashCode4 = (iHashCode3 + (str4 == null ? 0 : str4.hashCode())) * 31;
        String str5 = this.startTime;
        int iHashCode5 = (iHashCode4 + (str5 == null ? 0 : str5.hashCode())) * 31;
        Integer num = this.status;
        int iHashCode6 = (iHashCode5 + (num == null ? 0 : num.hashCode())) * 31;
        Integer num2 = this.style;
        int iHashCode7 = (iHashCode6 + (num2 == null ? 0 : num2.hashCode())) * 31;
        String str6 = this.userId;
        int iHashCode8 = (iHashCode7 + (str6 == null ? 0 : str6.hashCode())) * 31;
        String str7 = this.vin;
        return iHashCode8 + (str7 != null ? str7.hashCode() : 0);
    }

    public String toString() {
        String str = this.deviceId;
        String str2 = this.endTime;
        String str3 = this.keyId;
        String str4 = this.kpre;
        String str5 = this.startTime;
        Integer num = this.status;
        Integer num2 = this.style;
        String str6 = this.userId;
        String str7 = this.vin;
        StringBuilder sbI0O = AbstractC0551dy.I0O("QueryKeyResponse(deviceId=", str, ", endTime=", str2, ", keyId=");
        O8.I0l1oI0(sbI0O, str3, ", kpre=", str4, ", startTime=");
        sbI0O.append(str5);
        sbI0O.append(", status=");
        sbI0O.append(num);
        sbI0O.append(", style=");
        sbI0O.append(num2);
        sbI0O.append(", userId=");
        sbI0O.append(str6);
        sbI0O.append(", vin=");
        return P0.I0OOo01(sbI0O, str7, ")");
    }

    public /* synthetic */ QueryKeyResponse(int i, String str, String str2, String str3, String str4, String str5, Integer num, Integer num2, String str6, String str7, IC ic) {
        if ((i & 1) == 0) {
            this.deviceId = null;
        } else {
            this.deviceId = str;
        }
        if ((i & 2) == 0) {
            this.endTime = null;
        } else {
            this.endTime = str2;
        }
        if ((i & 4) == 0) {
            this.keyId = null;
        } else {
            this.keyId = str3;
        }
        if ((i & 8) == 0) {
            this.kpre = null;
        } else {
            this.kpre = str4;
        }
        if ((i & 16) == 0) {
            this.startTime = null;
        } else {
            this.startTime = str5;
        }
        if ((i & 32) == 0) {
            this.status = null;
        } else {
            this.status = num;
        }
        if ((i & 64) == 0) {
            this.style = null;
        } else {
            this.style = num2;
        }
        if ((i & 128) == 0) {
            this.userId = null;
        } else {
            this.userId = str6;
        }
        if ((i & 256) == 0) {
            this.vin = null;
        } else {
            this.vin = str7;
        }
    }

    public QueryKeyResponse(String str, String str2, String str3, String str4, String str5, Integer num, Integer num2, String str6, String str7) {
        this.deviceId = str;
        this.endTime = str2;
        this.keyId = str3;
        this.kpre = str4;
        this.startTime = str5;
        this.status = num;
        this.style = num2;
        this.userId = str6;
        this.vin = str7;
    }

    public /* synthetic */ QueryKeyResponse(String str, String str2, String str3, String str4, String str5, Integer num, Integer num2, String str6, String str7, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : str, (i & 2) != 0 ? null : str2, (i & 4) != 0 ? null : str3, (i & 8) != 0 ? null : str4, (i & 16) != 0 ? null : str5, (i & 32) != 0 ? null : num, (i & 64) != 0 ? null : num2, (i & 128) != 0 ? null : str6, (i & 256) != 0 ? null : str7);
    }
}
