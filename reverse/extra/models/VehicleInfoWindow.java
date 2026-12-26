package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.C1573xh;
import o0.HC;
import o0.I2;
import o0.IC;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class VehicleInfoWindow {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final Integer ssdOpenPosSts;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return VehicleInfoWindow$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    /* JADX WARN: Multi-variable type inference failed */
    public VehicleInfoWindow() {
        this((Integer) null, 1, (AbstractC0916l5) (0 == true ? 1 : 0));
    }

    public static /* synthetic */ VehicleInfoWindow copy$default(VehicleInfoWindow vehicleInfoWindow, Integer num, int i, Object obj) {
        if ((i & 1) != 0) {
            num = vehicleInfoWindow.ssdOpenPosSts;
        }
        return vehicleInfoWindow.copy(num);
    }

    public static final /* synthetic */ void write$Self$app_release(VehicleInfoWindow vehicleInfoWindow, I2 i2, SerialDescriptor serialDescriptor) {
        if (!i2.I0OooI11(serialDescriptor) && vehicleInfoWindow.ssdOpenPosSts == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 0, C1573xh.I00, vehicleInfoWindow.ssdOpenPosSts);
    }

    public final Integer component1() {
        return this.ssdOpenPosSts;
    }

    public final VehicleInfoWindow copy(Integer num) {
        return new VehicleInfoWindow(num);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        return (obj instanceof VehicleInfoWindow) && AbstractC0280Uh.I00oOIl(this.ssdOpenPosSts, ((VehicleInfoWindow) obj).ssdOpenPosSts);
    }

    public final Integer getSsdOpenPosSts() {
        return this.ssdOpenPosSts;
    }

    public int hashCode() {
        Integer num = this.ssdOpenPosSts;
        if (num == null) {
            return 0;
        }
        return num.hashCode();
    }

    public String toString() {
        return "VehicleInfoWindow(ssdOpenPosSts=" + this.ssdOpenPosSts + ")";
    }

    public /* synthetic */ VehicleInfoWindow(int i, Integer num, IC ic) {
        if ((i & 1) == 0) {
            this.ssdOpenPosSts = null;
        } else {
            this.ssdOpenPosSts = num;
        }
    }

    public VehicleInfoWindow(Integer num) {
        this.ssdOpenPosSts = num;
    }

    public /* synthetic */ VehicleInfoWindow(Integer num, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : num);
    }

    public static /* synthetic */ void getSsdOpenPosSts$annotations() {
    }
}
