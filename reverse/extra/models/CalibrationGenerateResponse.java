package com.risingkey.app.data.model;

import java.util.List;
import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0643fo;
import o0.AbstractC0916l5;
import o0.C1558xF;
import o0.EnumC0438bl;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.InterfaceC0322Xk;
import o0.O8;
import o0.lOll01;
import o0.oo1lO;
import org.bouncycastle.pqc.crypto.newhope.NewHope;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class CalibrationGenerateResponse {
    private final String auxiliaryInfoHex;
    private final String bleMac;
    private final String calibrationData;
    private final String calibrationDataSupp;
    private final String calibrationLen;
    private final String cardAtc;
    private final List<CalibrationAuxiliaryItem> commonCalibrationData;
    private final String personalizedData;
    private final String phoneBrand;
    private final String phoneModel;
    private final String signature;
    private final String signatureSupp;
    public static final Companion Companion = new Companion(null);
    public static final int $stable = 8;
    private static final InterfaceC0322Xk[] $childSerializers = {null, null, null, null, null, null, null, null, null, null, null, AbstractC0643fo.I0ol0(EnumC0438bl.I00I010l, new oo1lO(0))};

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return CalibrationGenerateResponse$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public CalibrationGenerateResponse() {
        this((String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (List) null, 4095, (AbstractC0916l5) null);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final /* synthetic */ KSerializer _childSerializers$_anonymous_() {
        return new lOll01(CalibrationAuxiliaryItem$$serializer.INSTANCE, 0);
    }

    /* JADX WARN: Multi-variable type inference failed */
    public static /* synthetic */ CalibrationGenerateResponse copy$default(CalibrationGenerateResponse calibrationGenerateResponse, String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, List list, int i, Object obj) {
        if ((i & 1) != 0) {
            str = calibrationGenerateResponse.bleMac;
        }
        if ((i & 2) != 0) {
            str2 = calibrationGenerateResponse.cardAtc;
        }
        if ((i & 4) != 0) {
            str3 = calibrationGenerateResponse.signature;
        }
        if ((i & 8) != 0) {
            str4 = calibrationGenerateResponse.auxiliaryInfoHex;
        }
        if ((i & 16) != 0) {
            str5 = calibrationGenerateResponse.calibrationData;
        }
        if ((i & 32) != 0) {
            str6 = calibrationGenerateResponse.calibrationLen;
        }
        if ((i & 64) != 0) {
            str7 = calibrationGenerateResponse.personalizedData;
        }
        if ((i & 128) != 0) {
            str8 = calibrationGenerateResponse.phoneModel;
        }
        if ((i & 256) != 0) {
            str9 = calibrationGenerateResponse.phoneBrand;
        }
        if ((i & 512) != 0) {
            str10 = calibrationGenerateResponse.calibrationDataSupp;
        }
        if ((i & 1024) != 0) {
            str11 = calibrationGenerateResponse.signatureSupp;
        }
        if ((i & NewHope.SENDB_BYTES) != 0) {
            list = calibrationGenerateResponse.commonCalibrationData;
        }
        String str12 = str11;
        List list2 = list;
        String str13 = str9;
        String str14 = str10;
        String str15 = str7;
        String str16 = str8;
        String str17 = str5;
        String str18 = str6;
        return calibrationGenerateResponse.copy(str, str2, str3, str4, str17, str18, str15, str16, str13, str14, str12, list2);
    }

    public static final /* synthetic */ void write$Self$app_release(CalibrationGenerateResponse calibrationGenerateResponse, I2 i2, SerialDescriptor serialDescriptor) {
        InterfaceC0322Xk[] interfaceC0322XkArr = $childSerializers;
        if (i2.I0OooI11(serialDescriptor) || calibrationGenerateResponse.bleMac != null) {
            i2.I0l0o(serialDescriptor, 0, C1558xF.I00, calibrationGenerateResponse.bleMac);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationGenerateResponse.cardAtc != null) {
            i2.I0l0o(serialDescriptor, 1, C1558xF.I00, calibrationGenerateResponse.cardAtc);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationGenerateResponse.signature != null) {
            i2.I0l0o(serialDescriptor, 2, C1558xF.I00, calibrationGenerateResponse.signature);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationGenerateResponse.auxiliaryInfoHex != null) {
            i2.I0l0o(serialDescriptor, 3, C1558xF.I00, calibrationGenerateResponse.auxiliaryInfoHex);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationGenerateResponse.calibrationData != null) {
            i2.I0l0o(serialDescriptor, 4, C1558xF.I00, calibrationGenerateResponse.calibrationData);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationGenerateResponse.calibrationLen != null) {
            i2.I0l0o(serialDescriptor, 5, C1558xF.I00, calibrationGenerateResponse.calibrationLen);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationGenerateResponse.personalizedData != null) {
            i2.I0l0o(serialDescriptor, 6, C1558xF.I00, calibrationGenerateResponse.personalizedData);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationGenerateResponse.phoneModel != null) {
            i2.I0l0o(serialDescriptor, 7, C1558xF.I00, calibrationGenerateResponse.phoneModel);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationGenerateResponse.phoneBrand != null) {
            i2.I0l0o(serialDescriptor, 8, C1558xF.I00, calibrationGenerateResponse.phoneBrand);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationGenerateResponse.calibrationDataSupp != null) {
            i2.I0l0o(serialDescriptor, 9, C1558xF.I00, calibrationGenerateResponse.calibrationDataSupp);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationGenerateResponse.signatureSupp != null) {
            i2.I0l0o(serialDescriptor, 10, C1558xF.I00, calibrationGenerateResponse.signatureSupp);
        }
        if (!i2.I0OooI11(serialDescriptor) && calibrationGenerateResponse.commonCalibrationData == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 11, (KSerializer) interfaceC0322XkArr[11].getValue(), calibrationGenerateResponse.commonCalibrationData);
    }

    public final String component1() {
        return this.bleMac;
    }

    public final String component10() {
        return this.calibrationDataSupp;
    }

    public final String component11() {
        return this.signatureSupp;
    }

    public final List<CalibrationAuxiliaryItem> component12() {
        return this.commonCalibrationData;
    }

    public final String component2() {
        return this.cardAtc;
    }

    public final String component3() {
        return this.signature;
    }

    public final String component4() {
        return this.auxiliaryInfoHex;
    }

    public final String component5() {
        return this.calibrationData;
    }

    public final String component6() {
        return this.calibrationLen;
    }

    public final String component7() {
        return this.personalizedData;
    }

    public final String component8() {
        return this.phoneModel;
    }

    public final String component9() {
        return this.phoneBrand;
    }

    public final CalibrationGenerateResponse copy(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, List<CalibrationAuxiliaryItem> list) {
        return new CalibrationGenerateResponse(str, str2, str3, str4, str5, str6, str7, str8, str9, str10, str11, list);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof CalibrationGenerateResponse)) {
            return false;
        }
        CalibrationGenerateResponse calibrationGenerateResponse = (CalibrationGenerateResponse) obj;
        return AbstractC0280Uh.I00oOIl(this.bleMac, calibrationGenerateResponse.bleMac) && AbstractC0280Uh.I00oOIl(this.cardAtc, calibrationGenerateResponse.cardAtc) && AbstractC0280Uh.I00oOIl(this.signature, calibrationGenerateResponse.signature) && AbstractC0280Uh.I00oOIl(this.auxiliaryInfoHex, calibrationGenerateResponse.auxiliaryInfoHex) && AbstractC0280Uh.I00oOIl(this.calibrationData, calibrationGenerateResponse.calibrationData) && AbstractC0280Uh.I00oOIl(this.calibrationLen, calibrationGenerateResponse.calibrationLen) && AbstractC0280Uh.I00oOIl(this.personalizedData, calibrationGenerateResponse.personalizedData) && AbstractC0280Uh.I00oOIl(this.phoneModel, calibrationGenerateResponse.phoneModel) && AbstractC0280Uh.I00oOIl(this.phoneBrand, calibrationGenerateResponse.phoneBrand) && AbstractC0280Uh.I00oOIl(this.calibrationDataSupp, calibrationGenerateResponse.calibrationDataSupp) && AbstractC0280Uh.I00oOIl(this.signatureSupp, calibrationGenerateResponse.signatureSupp) && AbstractC0280Uh.I00oOIl(this.commonCalibrationData, calibrationGenerateResponse.commonCalibrationData);
    }

    public final String getAuxiliaryInfoHex() {
        return this.auxiliaryInfoHex;
    }

    public final String getBleMac() {
        return this.bleMac;
    }

    public final String getCalibrationData() {
        return this.calibrationData;
    }

    public final String getCalibrationDataSupp() {
        return this.calibrationDataSupp;
    }

    public final String getCalibrationLen() {
        return this.calibrationLen;
    }

    public final String getCardAtc() {
        return this.cardAtc;
    }

    public final List<CalibrationAuxiliaryItem> getCommonCalibrationData() {
        return this.commonCalibrationData;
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

    public final String getSignature() {
        return this.signature;
    }

    public final String getSignatureSupp() {
        return this.signatureSupp;
    }

    public int hashCode() {
        String str = this.bleMac;
        int iHashCode = (str == null ? 0 : str.hashCode()) * 31;
        String str2 = this.cardAtc;
        int iHashCode2 = (iHashCode + (str2 == null ? 0 : str2.hashCode())) * 31;
        String str3 = this.signature;
        int iHashCode3 = (iHashCode2 + (str3 == null ? 0 : str3.hashCode())) * 31;
        String str4 = this.auxiliaryInfoHex;
        int iHashCode4 = (iHashCode3 + (str4 == null ? 0 : str4.hashCode())) * 31;
        String str5 = this.calibrationData;
        int iHashCode5 = (iHashCode4 + (str5 == null ? 0 : str5.hashCode())) * 31;
        String str6 = this.calibrationLen;
        int iHashCode6 = (iHashCode5 + (str6 == null ? 0 : str6.hashCode())) * 31;
        String str7 = this.personalizedData;
        int iHashCode7 = (iHashCode6 + (str7 == null ? 0 : str7.hashCode())) * 31;
        String str8 = this.phoneModel;
        int iHashCode8 = (iHashCode7 + (str8 == null ? 0 : str8.hashCode())) * 31;
        String str9 = this.phoneBrand;
        int iHashCode9 = (iHashCode8 + (str9 == null ? 0 : str9.hashCode())) * 31;
        String str10 = this.calibrationDataSupp;
        int iHashCode10 = (iHashCode9 + (str10 == null ? 0 : str10.hashCode())) * 31;
        String str11 = this.signatureSupp;
        int iHashCode11 = (iHashCode10 + (str11 == null ? 0 : str11.hashCode())) * 31;
        List<CalibrationAuxiliaryItem> list = this.commonCalibrationData;
        return iHashCode11 + (list != null ? list.hashCode() : 0);
    }

    public String toString() {
        String str = this.bleMac;
        String str2 = this.cardAtc;
        String str3 = this.signature;
        String str4 = this.auxiliaryInfoHex;
        String str5 = this.calibrationData;
        String str6 = this.calibrationLen;
        String str7 = this.personalizedData;
        String str8 = this.phoneModel;
        String str9 = this.phoneBrand;
        String str10 = this.calibrationDataSupp;
        String str11 = this.signatureSupp;
        List<CalibrationAuxiliaryItem> list = this.commonCalibrationData;
        StringBuilder sbI0O = AbstractC0551dy.I0O("CalibrationGenerateResponse(bleMac=", str, ", cardAtc=", str2, ", signature=");
        O8.I0l1oI0(sbI0O, str3, ", auxiliaryInfoHex=", str4, ", calibrationData=");
        O8.I0l1oI0(sbI0O, str5, ", calibrationLen=", str6, ", personalizedData=");
        O8.I0l1oI0(sbI0O, str7, ", phoneModel=", str8, ", phoneBrand=");
        O8.I0l1oI0(sbI0O, str9, ", calibrationDataSupp=", str10, ", signatureSupp=");
        sbI0O.append(str11);
        sbI0O.append(", commonCalibrationData=");
        sbI0O.append(list);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public /* synthetic */ CalibrationGenerateResponse(int i, String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, List list, IC ic) {
        if ((i & 1) == 0) {
            this.bleMac = null;
        } else {
            this.bleMac = str;
        }
        if ((i & 2) == 0) {
            this.cardAtc = null;
        } else {
            this.cardAtc = str2;
        }
        if ((i & 4) == 0) {
            this.signature = null;
        } else {
            this.signature = str3;
        }
        if ((i & 8) == 0) {
            this.auxiliaryInfoHex = null;
        } else {
            this.auxiliaryInfoHex = str4;
        }
        if ((i & 16) == 0) {
            this.calibrationData = null;
        } else {
            this.calibrationData = str5;
        }
        if ((i & 32) == 0) {
            this.calibrationLen = null;
        } else {
            this.calibrationLen = str6;
        }
        if ((i & 64) == 0) {
            this.personalizedData = null;
        } else {
            this.personalizedData = str7;
        }
        if ((i & 128) == 0) {
            this.phoneModel = null;
        } else {
            this.phoneModel = str8;
        }
        if ((i & 256) == 0) {
            this.phoneBrand = null;
        } else {
            this.phoneBrand = str9;
        }
        if ((i & 512) == 0) {
            this.calibrationDataSupp = null;
        } else {
            this.calibrationDataSupp = str10;
        }
        if ((i & 1024) == 0) {
            this.signatureSupp = null;
        } else {
            this.signatureSupp = str11;
        }
        if ((i & NewHope.SENDB_BYTES) == 0) {
            this.commonCalibrationData = null;
        } else {
            this.commonCalibrationData = list;
        }
    }

    public CalibrationGenerateResponse(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, List<CalibrationAuxiliaryItem> list) {
        this.bleMac = str;
        this.cardAtc = str2;
        this.signature = str3;
        this.auxiliaryInfoHex = str4;
        this.calibrationData = str5;
        this.calibrationLen = str6;
        this.personalizedData = str7;
        this.phoneModel = str8;
        this.phoneBrand = str9;
        this.calibrationDataSupp = str10;
        this.signatureSupp = str11;
        this.commonCalibrationData = list;
    }

    public /* synthetic */ CalibrationGenerateResponse(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, List list, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : str, (i & 2) != 0 ? null : str2, (i & 4) != 0 ? null : str3, (i & 8) != 0 ? null : str4, (i & 16) != 0 ? null : str5, (i & 32) != 0 ? null : str6, (i & 64) != 0 ? null : str7, (i & 128) != 0 ? null : str8, (i & 256) != 0 ? null : str9, (i & 512) != 0 ? null : str10, (i & 1024) != 0 ? null : str11, (i & NewHope.SENDB_BYTES) != 0 ? null : list);
    }
}
