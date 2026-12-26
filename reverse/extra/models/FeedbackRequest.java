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
import o0.P0;
import o0.Xv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class FeedbackRequest {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String androidVersion;
    private final String appVersion;
    private final String deviceId;
    private final String deviceModel;
    private final String message;
    private final String phone;
    private final String vin;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return FeedbackRequest$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ FeedbackRequest(int i, String str, String str2, String str3, String str4, String str5, String str6, String str7, IC ic) {
        if (64 != (i & 64)) {
            Xv.I0oIo(i, 64, FeedbackRequest$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        if ((i & 1) == 0) {
            this.phone = "";
        } else {
            this.phone = str;
        }
        if ((i & 2) == 0) {
            this.vin = "";
        } else {
            this.vin = str2;
        }
        if ((i & 4) == 0) {
            this.deviceId = "";
        } else {
            this.deviceId = str3;
        }
        if ((i & 8) == 0) {
            this.deviceModel = "";
        } else {
            this.deviceModel = str4;
        }
        if ((i & 16) == 0) {
            this.androidVersion = "";
        } else {
            this.androidVersion = str5;
        }
        if ((i & 32) == 0) {
            this.appVersion = "";
        } else {
            this.appVersion = str6;
        }
        this.message = str7;
    }

    public static /* synthetic */ FeedbackRequest copy$default(FeedbackRequest feedbackRequest, String str, String str2, String str3, String str4, String str5, String str6, String str7, int i, Object obj) {
        if ((i & 1) != 0) {
            str = feedbackRequest.phone;
        }
        if ((i & 2) != 0) {
            str2 = feedbackRequest.vin;
        }
        if ((i & 4) != 0) {
            str3 = feedbackRequest.deviceId;
        }
        if ((i & 8) != 0) {
            str4 = feedbackRequest.deviceModel;
        }
        if ((i & 16) != 0) {
            str5 = feedbackRequest.androidVersion;
        }
        if ((i & 32) != 0) {
            str6 = feedbackRequest.appVersion;
        }
        if ((i & 64) != 0) {
            str7 = feedbackRequest.message;
        }
        String str8 = str6;
        String str9 = str7;
        String str10 = str5;
        String str11 = str3;
        return feedbackRequest.copy(str, str2, str11, str4, str10, str8, str9);
    }

    public static final /* synthetic */ void write$Self$app_release(FeedbackRequest feedbackRequest, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(feedbackRequest.phone, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 0, feedbackRequest.phone);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(feedbackRequest.vin, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 1, feedbackRequest.vin);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(feedbackRequest.deviceId, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 2, feedbackRequest.deviceId);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(feedbackRequest.deviceModel, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 3, feedbackRequest.deviceModel);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(feedbackRequest.androidVersion, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 4, feedbackRequest.androidVersion);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(feedbackRequest.appVersion, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 5, feedbackRequest.appVersion);
        }
        ((C1087oF) i2).I0ol0(serialDescriptor, 6, feedbackRequest.message);
    }

    public final String component1() {
        return this.phone;
    }

    public final String component2() {
        return this.vin;
    }

    public final String component3() {
        return this.deviceId;
    }

    public final String component4() {
        return this.deviceModel;
    }

    public final String component5() {
        return this.androidVersion;
    }

    public final String component6() {
        return this.appVersion;
    }

    public final String component7() {
        return this.message;
    }

    public final FeedbackRequest copy(String str, String str2, String str3, String str4, String str5, String str6, String str7) {
        AbstractC0280Uh.I0O(str, "phone");
        AbstractC0280Uh.I0O(str2, "vin");
        AbstractC0280Uh.I0O(str3, "deviceId");
        AbstractC0280Uh.I0O(str4, "deviceModel");
        AbstractC0280Uh.I0O(str5, "androidVersion");
        AbstractC0280Uh.I0O(str6, "appVersion");
        AbstractC0280Uh.I0O(str7, "message");
        return new FeedbackRequest(str, str2, str3, str4, str5, str6, str7);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof FeedbackRequest)) {
            return false;
        }
        FeedbackRequest feedbackRequest = (FeedbackRequest) obj;
        return AbstractC0280Uh.I00oOIl(this.phone, feedbackRequest.phone) && AbstractC0280Uh.I00oOIl(this.vin, feedbackRequest.vin) && AbstractC0280Uh.I00oOIl(this.deviceId, feedbackRequest.deviceId) && AbstractC0280Uh.I00oOIl(this.deviceModel, feedbackRequest.deviceModel) && AbstractC0280Uh.I00oOIl(this.androidVersion, feedbackRequest.androidVersion) && AbstractC0280Uh.I00oOIl(this.appVersion, feedbackRequest.appVersion) && AbstractC0280Uh.I00oOIl(this.message, feedbackRequest.message);
    }

    public final String getAndroidVersion() {
        return this.androidVersion;
    }

    public final String getAppVersion() {
        return this.appVersion;
    }

    public final String getDeviceId() {
        return this.deviceId;
    }

    public final String getDeviceModel() {
        return this.deviceModel;
    }

    public final String getMessage() {
        return this.message;
    }

    public final String getPhone() {
        return this.phone;
    }

    public final String getVin() {
        return this.vin;
    }

    public int hashCode() {
        return this.message.hashCode() + AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(this.phone.hashCode() * 31, 31, this.vin), 31, this.deviceId), 31, this.deviceModel), 31, this.androidVersion), 31, this.appVersion);
    }

    public String toString() {
        String str = this.phone;
        String str2 = this.vin;
        String str3 = this.deviceId;
        String str4 = this.deviceModel;
        String str5 = this.androidVersion;
        String str6 = this.appVersion;
        String str7 = this.message;
        StringBuilder sbI0O = AbstractC0551dy.I0O("FeedbackRequest(phone=", str, ", vin=", str2, ", deviceId=");
        O8.I0l1oI0(sbI0O, str3, ", deviceModel=", str4, ", androidVersion=");
        O8.I0l1oI0(sbI0O, str5, ", appVersion=", str6, ", message=");
        return P0.I0OOo01(sbI0O, str7, ")");
    }

    public FeedbackRequest(String str, String str2, String str3, String str4, String str5, String str6, String str7) {
        AbstractC0280Uh.I0O(str, "phone");
        AbstractC0280Uh.I0O(str2, "vin");
        AbstractC0280Uh.I0O(str3, "deviceId");
        AbstractC0280Uh.I0O(str4, "deviceModel");
        AbstractC0280Uh.I0O(str5, "androidVersion");
        AbstractC0280Uh.I0O(str6, "appVersion");
        AbstractC0280Uh.I0O(str7, "message");
        this.phone = str;
        this.vin = str2;
        this.deviceId = str3;
        this.deviceModel = str4;
        this.androidVersion = str5;
        this.appVersion = str6;
        this.message = str7;
    }

    public /* synthetic */ FeedbackRequest(String str, String str2, String str3, String str4, String str5, String str6, String str7, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? "" : str, (i & 2) != 0 ? "" : str2, (i & 4) != 0 ? "" : str3, (i & 8) != 0 ? "" : str4, (i & 16) != 0 ? "" : str5, (i & 32) != 0 ? "" : str6, str7);
    }
}
