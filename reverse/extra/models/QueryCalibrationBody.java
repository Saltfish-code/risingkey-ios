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
import o0.O8;
import o0.Xv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class QueryCalibrationBody {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final boolean commonSensitivityData;
    private final String personalizedData;
    private final String phoneBrand;
    private final String phoneModel;
    private final String vin;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return QueryCalibrationBody$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ QueryCalibrationBody(int i, String str, String str2, String str3, String str4, boolean z, IC ic) {
        if (8 != (i & 8)) {
            Xv.I0oIo(i, 8, QueryCalibrationBody$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        this.personalizedData = (i & 1) == 0 ? "00100111" : str;
        if ((i & 2) == 0) {
            this.phoneBrand = "iPhone";
        } else {
            this.phoneBrand = str2;
        }
        if ((i & 4) == 0) {
            this.phoneModel = "iPhone16,1";
        } else {
            this.phoneModel = str3;
        }
        this.vin = str4;
        if ((i & 16) == 0) {
            this.commonSensitivityData = true;
        } else {
            this.commonSensitivityData = z;
        }
    }

    public static /* synthetic */ QueryCalibrationBody copy$default(QueryCalibrationBody queryCalibrationBody, String str, String str2, String str3, String str4, boolean z, int i, Object obj) {
        if ((i & 1) != 0) {
            str = queryCalibrationBody.personalizedData;
        }
        if ((i & 2) != 0) {
            str2 = queryCalibrationBody.phoneBrand;
        }
        if ((i & 4) != 0) {
            str3 = queryCalibrationBody.phoneModel;
        }
        if ((i & 8) != 0) {
            str4 = queryCalibrationBody.vin;
        }
        if ((i & 16) != 0) {
            z = queryCalibrationBody.commonSensitivityData;
        }
        boolean z2 = z;
        String str5 = str3;
        return queryCalibrationBody.copy(str, str2, str5, str4, z2);
    }

    public static final /* synthetic */ void write$Self$app_release(QueryCalibrationBody queryCalibrationBody, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(queryCalibrationBody.personalizedData, "00100111")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 0, queryCalibrationBody.personalizedData);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(queryCalibrationBody.phoneBrand, "iPhone")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 1, queryCalibrationBody.phoneBrand);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(queryCalibrationBody.phoneModel, "iPhone16,1")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 2, queryCalibrationBody.phoneModel);
        }
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0ol0(serialDescriptor, 3, queryCalibrationBody.vin);
        if (!i2.I0OooI11(serialDescriptor) && queryCalibrationBody.commonSensitivityData) {
            return;
        }
        c1087oF.I0l1OIo0(serialDescriptor, 4, queryCalibrationBody.commonSensitivityData);
    }

    public final String component1() {
        return this.personalizedData;
    }

    public final String component2() {
        return this.phoneBrand;
    }

    public final String component3() {
        return this.phoneModel;
    }

    public final String component4() {
        return this.vin;
    }

    public final boolean component5() {
        return this.commonSensitivityData;
    }

    public final QueryCalibrationBody copy(String str, String str2, String str3, String str4, boolean z) {
        AbstractC0280Uh.I0O(str, "personalizedData");
        AbstractC0280Uh.I0O(str2, "phoneBrand");
        AbstractC0280Uh.I0O(str3, "phoneModel");
        AbstractC0280Uh.I0O(str4, "vin");
        return new QueryCalibrationBody(str, str2, str3, str4, z);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof QueryCalibrationBody)) {
            return false;
        }
        QueryCalibrationBody queryCalibrationBody = (QueryCalibrationBody) obj;
        return AbstractC0280Uh.I00oOIl(this.personalizedData, queryCalibrationBody.personalizedData) && AbstractC0280Uh.I00oOIl(this.phoneBrand, queryCalibrationBody.phoneBrand) && AbstractC0280Uh.I00oOIl(this.phoneModel, queryCalibrationBody.phoneModel) && AbstractC0280Uh.I00oOIl(this.vin, queryCalibrationBody.vin) && this.commonSensitivityData == queryCalibrationBody.commonSensitivityData;
    }

    public final boolean getCommonSensitivityData() {
        return this.commonSensitivityData;
    }

    public final String getPersonalizedData() {
        return this.personalizedData;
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
        return Boolean.hashCode(this.commonSensitivityData) + AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(this.personalizedData.hashCode() * 31, 31, this.phoneBrand), 31, this.phoneModel), 31, this.vin);
    }

    public String toString() {
        String str = this.personalizedData;
        String str2 = this.phoneBrand;
        String str3 = this.phoneModel;
        String str4 = this.vin;
        boolean z = this.commonSensitivityData;
        StringBuilder sbI0O = AbstractC0551dy.I0O("QueryCalibrationBody(personalizedData=", str, ", phoneBrand=", str2, ", phoneModel=");
        O8.I0l1oI0(sbI0O, str3, ", vin=", str4, ", commonSensitivityData=");
        sbI0O.append(z);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public QueryCalibrationBody(String str, String str2, String str3, String str4, boolean z) {
        AbstractC0280Uh.I0O(str, "personalizedData");
        AbstractC0280Uh.I0O(str2, "phoneBrand");
        AbstractC0280Uh.I0O(str3, "phoneModel");
        AbstractC0280Uh.I0O(str4, "vin");
        this.personalizedData = str;
        this.phoneBrand = str2;
        this.phoneModel = str3;
        this.vin = str4;
        this.commonSensitivityData = z;
    }

    public /* synthetic */ QueryCalibrationBody(String str, String str2, String str3, String str4, boolean z, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? "00100111" : str, (i & 2) != 0 ? "iPhone" : str2, (i & 4) != 0 ? "iPhone16,1" : str3, str4, (i & 16) != 0 ? true : z);
    }
}
