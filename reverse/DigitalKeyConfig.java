package com.uaes.key.config;

import android.os.Parcel;
import android.os.Parcelable;
import com.uaes.key.ble.DigitalKeyService;
import com.uaes.key.callback.CommonCallBack;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class DigitalKeyConfig implements Parcelable {
    public static final Parcelable.Creator<DigitalKeyConfig> CREATOR = new Parcelable.Creator<DigitalKeyConfig>() { // from class: com.uaes.key.config.DigitalKeyConfig.1
        /* JADX WARN: Can't rename method to resolve collision */
        @Override // android.os.Parcelable.Creator
        public DigitalKeyConfig createFromParcel(Parcel parcel) {
            return new DigitalKeyConfig(parcel);
        }

        /* JADX WARN: Can't rename method to resolve collision */
        @Override // android.os.Parcelable.Creator
        public DigitalKeyConfig[] newArray(int i) {
            return new DigitalKeyConfig[i];
        }
    };
    public String DaemonService;
    public String NOTIFICATION_CHANNEL_ID;
    public int NOTIFICATION_ID;
    public long bluetoothStabilityTestPeriod;
    public CommonCallBack callBack;
    public long delayMillis;
    public long eccDelayMillis;
    public boolean enableTimeoutRetryStrategy;
    public long heartBeatTimeOut;
    public String packageName;
    public long periodicReportingAppStatusDuration;
    public int retryCount;
    public long rkeTimeOut;
    public long rtcTimeoutDelay;
    public long scanTime;

    public DigitalKeyConfig() {
        this.rkeTimeOut = 3000L;
        this.heartBeatTimeOut = 6500L;
        this.periodicReportingAppStatusDuration = 5000L;
        this.packageName = "com.saicmotor.r";
        this.DaemonService = "com.saicmotor.digitalkey.base.DKDaemonService";
        this.delayMillis = 1000L;
        this.eccDelayMillis = 1000L;
        this.retryCount = 3;
        this.bluetoothStabilityTestPeriod = 500L;
        this.rtcTimeoutDelay = 1800000L;
        this.scanTime = 45000L;
        this.NOTIFICATION_CHANNEL_ID = DigitalKeyService.H;
        this.NOTIFICATION_ID = 100;
    }

    @Override // android.os.Parcelable
    public int describeContents() {
        return 0;
    }

    @Override // android.os.Parcelable
    public void writeToParcel(Parcel parcel, int i) {
        parcel.writeLong(this.rkeTimeOut);
        parcel.writeLong(this.heartBeatTimeOut);
        parcel.writeLong(this.periodicReportingAppStatusDuration);
        parcel.writeString(this.packageName);
        parcel.writeString(this.DaemonService);
        parcel.writeByte(this.enableTimeoutRetryStrategy ? (byte) 1 : (byte) 0);
        parcel.writeLong(this.delayMillis);
        parcel.writeLong(this.eccDelayMillis);
        parcel.writeLong(this.scanTime);
        parcel.writeInt(this.retryCount);
        parcel.writeInt(this.NOTIFICATION_ID);
        parcel.writeLong(this.bluetoothStabilityTestPeriod);
        parcel.writeLong(this.rtcTimeoutDelay);
    }

    public DigitalKeyConfig(Parcel parcel) {
        this.rkeTimeOut = 3000L;
        this.heartBeatTimeOut = 6500L;
        this.periodicReportingAppStatusDuration = 5000L;
        this.packageName = "com.saicmotor.r";
        this.DaemonService = "com.saicmotor.digitalkey.base.DKDaemonService";
        this.delayMillis = 1000L;
        this.eccDelayMillis = 1000L;
        this.retryCount = 3;
        this.bluetoothStabilityTestPeriod = 500L;
        this.rtcTimeoutDelay = 1800000L;
        this.scanTime = 45000L;
        this.NOTIFICATION_CHANNEL_ID = DigitalKeyService.H;
        this.NOTIFICATION_ID = 100;
        this.rkeTimeOut = parcel.readLong();
        this.heartBeatTimeOut = parcel.readLong();
        this.periodicReportingAppStatusDuration = parcel.readLong();
        this.packageName = parcel.readString();
        this.DaemonService = parcel.readString();
        this.enableTimeoutRetryStrategy = parcel.readByte() != 0;
        this.delayMillis = parcel.readLong();
        this.eccDelayMillis = parcel.readLong();
        this.scanTime = parcel.readLong();
        this.retryCount = parcel.readInt();
        this.bluetoothStabilityTestPeriod = parcel.readLong();
        this.rtcTimeoutDelay = parcel.readLong();
        this.NOTIFICATION_ID = parcel.readInt();
    }
}
