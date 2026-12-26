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
import o0.Xv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class QueryKeyRequest {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String deviceId;
    private final String phoneBrand;
    private final String phoneModel;
    private final String vin;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return QueryKeyRequest$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ QueryKeyRequest(int i, String str, String str2, String str3, String str4, IC ic) {
        if (15 != (i & 15)) {
            Xv.I0oIo(i, 15, QueryKeyRequest$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        this.vin = str;
        this.deviceId = str2;
        this.phoneBrand = str3;
        this.phoneModel = str4;
    }

    public static /* synthetic */ QueryKeyRequest copy$default(QueryKeyRequest queryKeyRequest, String str, String str2, String str3, String str4, int i, Object obj) {
        if ((i & 1) != 0) {
            str = queryKeyRequest.vin;
        }
        if ((i & 2) != 0) {
            str2 = queryKeyRequest.deviceId;
        }
        if ((i & 4) != 0) {
            str3 = queryKeyRequest.phoneBrand;
        }
        if ((i & 8) != 0) {
            str4 = queryKeyRequest.phoneModel;
        }
        return queryKeyRequest.copy(str, str2, str3, str4);
    }

    public static final /* synthetic */ void write$Self$app_release(QueryKeyRequest queryKeyRequest, I2 i2, SerialDescriptor serialDescriptor) {
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0ol0(serialDescriptor, 0, queryKeyRequest.vin);
        c1087oF.I0ol0(serialDescriptor, 1, queryKeyRequest.deviceId);
        c1087oF.I0ol0(serialDescriptor, 2, queryKeyRequest.phoneBrand);
        c1087oF.I0ol0(serialDescriptor, 3, queryKeyRequest.phoneModel);
    }

    public final String component1() {
        return this.vin;
    }

    public final String component2() {
        return this.deviceId;
    }

    public final String component3() {
        return this.phoneBrand;
    }

    public final String component4() {
        return this.phoneModel;
    }

    public final QueryKeyRequest copy(String str, String str2, String str3, String str4) {
        AbstractC0280Uh.I0O(str, "vin");
        AbstractC0280Uh.I0O(str2, "deviceId");
        AbstractC0280Uh.I0O(str3, "phoneBrand");
        AbstractC0280Uh.I0O(str4, "phoneModel");
        return new QueryKeyRequest(str, str2, str3, str4);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof QueryKeyRequest)) {
            return false;
        }
        QueryKeyRequest queryKeyRequest = (QueryKeyRequest) obj;
        return AbstractC0280Uh.I00oOIl(this.vin, queryKeyRequest.vin) && AbstractC0280Uh.I00oOIl(this.deviceId, queryKeyRequest.deviceId) && AbstractC0280Uh.I00oOIl(this.phoneBrand, queryKeyRequest.phoneBrand) && AbstractC0280Uh.I00oOIl(this.phoneModel, queryKeyRequest.phoneModel);
    }

    public final String getDeviceId() {
        return this.deviceId;
    }

    public final String getPhoneBrand() {
        return this.phoneBrand;
    }

    public final String getPhoneModel() {
        return this.phoneModel;
    }

    public final String getVin() {
        return this.vin;
    }

    public int hashCode() {
        return this.phoneModel.hashCode() + AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(this.vin.hashCode() * 31, 31, this.deviceId), 31, this.phoneBrand);
    }

    public String toString() {
        String str = this.vin;
        String str2 = this.deviceId;
        String str3 = this.phoneBrand;
        String str4 = this.phoneModel;
        StringBuilder sbI0O = AbstractC0551dy.I0O("QueryKeyRequest(vin=", str, ", deviceId=", str2, ", phoneBrand=");
        sbI0O.append(str3);
        sbI0O.append(", phoneModel=");
        sbI0O.append(str4);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public QueryKeyRequest(String str, String str2, String str3, String str4) {
        AbstractC0280Uh.I0O(str, "vin");
        AbstractC0280Uh.I0O(str2, "deviceId");
        AbstractC0280Uh.I0O(str3, "phoneBrand");
        AbstractC0280Uh.I0O(str4, "phoneModel");
        this.vin = str;
        this.deviceId = str2;
        this.phoneBrand = str3;
        this.phoneModel = str4;
    }
}
