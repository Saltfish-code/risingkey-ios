package com.uaes.key.core.daemon;

import android.os.Parcel;
import android.os.Parcelable;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class DaemonConfigBean implements Parcelable {
    public static final Parcelable.Creator<DaemonConfigBean> CREATOR = new Parcelable.Creator<DaemonConfigBean>() { // from class: com.uaes.key.core.daemon.DaemonConfigBean.1
        /* JADX WARN: Can't rename method to resolve collision */
        @Override // android.os.Parcelable.Creator
        public DaemonConfigBean createFromParcel(Parcel parcel) {
            return new DaemonConfigBean(parcel);
        }

        /* JADX WARN: Can't rename method to resolve collision */
        @Override // android.os.Parcelable.Creator
        public DaemonConfigBean[] newArray(int i) {
            return new DaemonConfigBean[i];
        }
    };
    public static final String DEFAULT_UUID = "0000fff0-0000-1000-8000-00805f9b34fb";
    public static final String PHONE_TYPE_HUAWEI = "huawei";
    public static final String PHONE_TYPE_OPPO = "oppo";
    public static final String PHONE_TYPE_VIVO = "vivo";
    public static final String PHONE_TYPE_XIAOMI = "xiaomi";
    public MIUIConfig miuiConfig;
    public String phoneType;
    public VivoBleConfig vivoBleConfig;

    public DaemonConfigBean() {
    }

    @Override // android.os.Parcelable
    public int describeContents() {
        return 0;
    }

    public String toString() {
        return "DaemonConfigBean{phoneType='" + this.phoneType + "', miuiConfig=" + this.miuiConfig + ", vivoBleConfig=" + this.vivoBleConfig + '}';
    }

    @Override // android.os.Parcelable
    public void writeToParcel(Parcel parcel, int i) {
        parcel.writeString(this.phoneType);
        parcel.writeParcelable(this.miuiConfig, i);
        parcel.writeParcelable(this.vivoBleConfig, i);
    }

    public DaemonConfigBean(Parcel parcel) {
        this.phoneType = parcel.readString();
        this.miuiConfig = (MIUIConfig) parcel.readParcelable(MIUIConfig.class.getClassLoader());
        this.vivoBleConfig = (VivoBleConfig) parcel.readParcelable(VivoBleConfig.class.getClassLoader());
    }
}
