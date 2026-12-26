package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0916l5;
import o0.C1558xF;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.O8;
import org.bouncycastle.pqc.crypto.newhope.NewHope;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class CalibrationAuxiliaryItem {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String auxiliaryInfoHex;
    private final String bleMac;
    private final String calibrationData;
    private final String calibrationDataSupp;
    private final String calibrationLen;
    private final String cardAtc;
    private final String personalizedData;
    private final String phoneBrand;
    private final String phoneModel;
    private final String sensitivityLevel;
    private final String signature;
    private final String signatureSupp;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return CalibrationAuxiliaryItem$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public CalibrationAuxiliaryItem() {
        this((String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, 4095, (AbstractC0916l5) null);
    }

    public static /* synthetic */ CalibrationAuxiliaryItem copy$default(CalibrationAuxiliaryItem calibrationAuxiliaryItem, String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, String str12, int i, Object obj) {
        if ((i & 1) != 0) {
            str = calibrationAuxiliaryItem.bleMac;
        }
        if ((i & 2) != 0) {
            str2 = calibrationAuxiliaryItem.cardAtc;
        }
        if ((i & 4) != 0) {
            str3 = calibrationAuxiliaryItem.signature;
        }
        if ((i & 8) != 0) {
            str4 = calibrationAuxiliaryItem.auxiliaryInfoHex;
        }
        if ((i & 16) != 0) {
            str5 = calibrationAuxiliaryItem.calibrationData;
        }
        if ((i & 32) != 0) {
            str6 = calibrationAuxiliaryItem.calibrationLen;
        }
        if ((i & 64) != 0) {
            str7 = calibrationAuxiliaryItem.personalizedData;
        }
        if ((i & 128) != 0) {
            str8 = calibrationAuxiliaryItem.phoneModel;
        }
        if ((i & 256) != 0) {
            str9 = calibrationAuxiliaryItem.phoneBrand;
        }
        if ((i & 512) != 0) {
            str10 = calibrationAuxiliaryItem.calibrationDataSupp;
        }
        if ((i & 1024) != 0) {
            str11 = calibrationAuxiliaryItem.signatureSupp;
        }
        if ((i & NewHope.SENDB_BYTES) != 0) {
            str12 = calibrationAuxiliaryItem.sensitivityLevel;
        }
        String str13 = str11;
        String str14 = str12;
        String str15 = str9;
        String str16 = str10;
        String str17 = str7;
        String str18 = str8;
        String str19 = str5;
        String str20 = str6;
        return calibrationAuxiliaryItem.copy(str, str2, str3, str4, str19, str20, str17, str18, str15, str16, str13, str14);
    }

    public static final /* synthetic */ void write$Self$app_release(CalibrationAuxiliaryItem calibrationAuxiliaryItem, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || calibrationAuxiliaryItem.bleMac != null) {
            i2.I0l0o(serialDescriptor, 0, C1558xF.I00, calibrationAuxiliaryItem.bleMac);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationAuxiliaryItem.cardAtc != null) {
            i2.I0l0o(serialDescriptor, 1, C1558xF.I00, calibrationAuxiliaryItem.cardAtc);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationAuxiliaryItem.signature != null) {
            i2.I0l0o(serialDescriptor, 2, C1558xF.I00, calibrationAuxiliaryItem.signature);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationAuxiliaryItem.auxiliaryInfoHex != null) {
            i2.I0l0o(serialDescriptor, 3, C1558xF.I00, calibrationAuxiliaryItem.auxiliaryInfoHex);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationAuxiliaryItem.calibrationData != null) {
            i2.I0l0o(serialDescriptor, 4, C1558xF.I00, calibrationAuxiliaryItem.calibrationData);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationAuxiliaryItem.calibrationLen != null) {
            i2.I0l0o(serialDescriptor, 5, C1558xF.I00, calibrationAuxiliaryItem.calibrationLen);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationAuxiliaryItem.personalizedData != null) {
            i2.I0l0o(serialDescriptor, 6, C1558xF.I00, calibrationAuxiliaryItem.personalizedData);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationAuxiliaryItem.phoneModel != null) {
            i2.I0l0o(serialDescriptor, 7, C1558xF.I00, calibrationAuxiliaryItem.phoneModel);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationAuxiliaryItem.phoneBrand != null) {
            i2.I0l0o(serialDescriptor, 8, C1558xF.I00, calibrationAuxiliaryItem.phoneBrand);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationAuxiliaryItem.calibrationDataSupp != null) {
            i2.I0l0o(serialDescriptor, 9, C1558xF.I00, calibrationAuxiliaryItem.calibrationDataSupp);
        }
        if (i2.I0OooI11(serialDescriptor) || calibrationAuxiliaryItem.signatureSupp != null) {
            i2.I0l0o(serialDescriptor, 10, C1558xF.I00, calibrationAuxiliaryItem.signatureSupp);
        }
        if (!i2.I0OooI11(serialDescriptor) && calibrationAuxiliaryItem.sensitivityLevel == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 11, C1558xF.I00, calibrationAuxiliaryItem.sensitivityLevel);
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

    public final String component12() {
        return this.sensitivityLevel;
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

    public final CalibrationAuxiliaryItem copy(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, String str12) {
        return new CalibrationAuxiliaryItem(str, str2, str3, str4, str5, str6, str7, str8, str9, str10, str11, str12);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof CalibrationAuxiliaryItem)) {
            return false;
        }
        CalibrationAuxiliaryItem calibrationAuxiliaryItem = (CalibrationAuxiliaryItem) obj;
        return AbstractC0280Uh.I00oOIl(this.bleMac, calibrationAuxiliaryItem.bleMac) && AbstractC0280Uh.I00oOIl(this.cardAtc, calibrationAuxiliaryItem.cardAtc) && AbstractC0280Uh.I00oOIl(this.signature, calibrationAuxiliaryItem.signature) && AbstractC0280Uh.I00oOIl(this.auxiliaryInfoHex, calibrationAuxiliaryItem.auxiliaryInfoHex) && AbstractC0280Uh.I00oOIl(this.calibrationData, calibrationAuxiliaryItem.calibrationData) && AbstractC0280Uh.I00oOIl(this.calibrationLen, calibrationAuxiliaryItem.calibrationLen) && AbstractC0280Uh.I00oOIl(this.personalizedData, calibrationAuxiliaryItem.personalizedData) && AbstractC0280Uh.I00oOIl(this.phoneModel, calibrationAuxiliaryItem.phoneModel) && AbstractC0280Uh.I00oOIl(this.phoneBrand, calibrationAuxiliaryItem.phoneBrand) && AbstractC0280Uh.I00oOIl(this.calibrationDataSupp, calibrationAuxiliaryItem.calibrationDataSupp) && AbstractC0280Uh.I00oOIl(this.signatureSupp, calibrationAuxiliaryItem.signatureSupp) && AbstractC0280Uh.I00oOIl(this.sensitivityLevel, calibrationAuxiliaryItem.sensitivityLevel);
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

    public final String getPersonalizedData() {
        return this.personalizedData;
    }

    public final String getPhoneBrand() {
        return this.phoneBrand;
    }

    public final String getPhoneModel() {
        return this.phoneModel;
    }

    public final String getSensitivityLevel() {
        return this.sensitivityLevel;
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
        String str12 = this.sensitivityLevel;
        return iHashCode11 + (str12 != null ? str12.hashCode() : 0);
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
        String str12 = this.sensitivityLevel;
        StringBuilder sbI0O = AbstractC0551dy.I0O("CalibrationAuxiliaryItem(bleMac=", str, ", cardAtc=", str2, ", signature=");
        O8.I0l1oI0(sbI0O, str3, ", auxiliaryInfoHex=", str4, ", calibrationData=");
        O8.I0l1oI0(sbI0O, str5, ", calibrationLen=", str6, ", personalizedData=");
        O8.I0l1oI0(sbI0O, str7, ", phoneModel=", str8, ", phoneBrand=");
        O8.I0l1oI0(sbI0O, str9, ", calibrationDataSupp=", str10, ", signatureSupp=");
        sbI0O.append(str11);
        sbI0O.append(", sensitivityLevel=");
        sbI0O.append(str12);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public /* synthetic */ CalibrationAuxiliaryItem(int i, String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, String str12, IC ic) {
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
            this.sensitivityLevel = null;
        } else {
            this.sensitivityLevel = str12;
        }
    }

    public CalibrationAuxiliaryItem(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, String str12) {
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
        this.sensitivityLevel = str12;
    }

    public /* synthetic */ CalibrationAuxiliaryItem(String str, String str2, String str3, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, String str12, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : str, (i & 2) != 0 ? null : str2, (i & 4) != 0 ? null : str3, (i & 8) != 0 ? null : str4, (i & 16) != 0 ? null : str5, (i & 32) != 0 ? null : str6, (i & 64) != 0 ? null : str7, (i & 128) != 0 ? null : str8, (i & 256) != 0 ? null : str9, (i & 512) != 0 ? null : str10, (i & 1024) != 0 ? null : str11, (i & NewHope.SENDB_BYTES) != 0 ? null : str12);
    }
}
