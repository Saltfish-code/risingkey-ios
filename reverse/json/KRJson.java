package com.uaes.key.data.json;

import com.google.gson.annotations.SerializedName;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class KRJson {

    @SerializedName("deviceId")
    public String deviceId;

    @SerializedName("endTime")
    public String endTime;

    @SerializedName("irr")
    public String irr;

    @SerializedName("keyId")
    public String keyId;

    @SerializedName("keySqe")
    public String keySqe;

    @SerializedName("kpre")
    public String kpre;

    @SerializedName("offlineTimes")
    public String offlineTimes;

    @SerializedName("parentKeyId")
    public String parentKeyId;

    @SerializedName("startTime")
    public String startTime;

    @SerializedName("style")
    public String style;

    @SerializedName("userId")
    public String userId;

    @SerializedName("vin")
    public String vin;

    public String toString() {
        return "KRJson{irr='" + this.irr + "', keyId='" + this.keyId + "', kpre='" + this.kpre + "', userId='" + this.userId + "', deviceId='" + this.deviceId + "', parentKeyId='" + this.parentKeyId + "', keySqe='" + this.keySqe + "', offlineTimes='" + this.offlineTimes + "', startTime='" + this.startTime + "', vin='" + this.vin + "', style='" + this.style + "', endTime='" + this.endTime + "'}";
    }
}
