package com.uaes.key.data.json;

import com.google.gson.annotations.SerializedName;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class ActiveKeyJson {

    @SerializedName("auxiliaryInfo")
    public AuxiliaryInfoJson auxiliaryInfo;

    @SerializedName("kr")
    public KRJson kr;

    @SerializedName("krHex")
    public String krHex;

    @SerializedName("krId")
    public String krId;

    @SerializedName("ks")
    public String ks;

    @SerializedName("s")
    public String s;

    public String toString() {
        return "ActiveKeyJson{ks='" + this.ks + "', kr=" + this.kr + ", s='" + this.s + "', krId='" + this.krId + "', auxiliaryInfo=" + this.auxiliaryInfo + '}';
    }
}
