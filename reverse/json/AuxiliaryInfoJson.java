package com.uaes.key.data.json;

import com.google.gson.annotations.SerializedName;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class AuxiliaryInfoJson {

    @SerializedName("auxiliaryInfoHex")
    public String auxiliaryInfoHex;

    @SerializedName("bleMac")
    public String bleMac;

    @SerializedName("calibrationData")
    public String calibrationData;

    @SerializedName("calibrationDataSupp")
    public String calibrationDataSupp;

    @SerializedName("calibrationLen")
    public String calibrationLen;

    @SerializedName("cardAtc")
    public String cardAtc;

    @SerializedName("personalizedData")
    public String personalizedData;

    @SerializedName("phoneBrand")
    public String phoneBrand;

    @SerializedName("phoneModel")
    public String phoneModel;

    @SerializedName("sensitivityLevel")
    public String sensitivityLevel;

    @SerializedName("signature")
    public String signature;

    @SerializedName("signatureSupp")
    public String signatureSupp;

    public String toString() {
        return "AuxiliaryInfoJson{bleMac='" + this.bleMac + "', cardAtc='" + this.cardAtc + "', signature='" + this.signature + "', auxiliaryInfoHex='" + this.auxiliaryInfoHex + "', calibrationData='" + this.calibrationData + "', calibrationLen='" + this.calibrationLen + "', personalizedData='" + this.personalizedData + "', phoneModel='" + this.phoneModel + "', phoneBrand='" + this.phoneBrand + "', calibrationDataSupp='" + this.calibrationDataSupp + "', signatureSupp='" + this.signatureSupp + "', sensitivityLevel='" + this.sensitivityLevel + "'}";
    }
}
