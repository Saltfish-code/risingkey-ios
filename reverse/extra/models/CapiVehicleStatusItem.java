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
import o0.P0;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class CapiVehicleStatusItem {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String licensePlate;
    private final String remainingMileage;
    private final String soc;
    private final String totalMileage;
    private final String vin;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return CapiVehicleStatusItem$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public CapiVehicleStatusItem() {
        this((String) null, (String) null, (String) null, (String) null, (String) null, 31, (AbstractC0916l5) null);
    }

    public static /* synthetic */ CapiVehicleStatusItem copy$default(CapiVehicleStatusItem capiVehicleStatusItem, String str, String str2, String str3, String str4, String str5, int i, Object obj) {
        if ((i & 1) != 0) {
            str = capiVehicleStatusItem.vin;
        }
        if ((i & 2) != 0) {
            str2 = capiVehicleStatusItem.licensePlate;
        }
        if ((i & 4) != 0) {
            str3 = capiVehicleStatusItem.soc;
        }
        if ((i & 8) != 0) {
            str4 = capiVehicleStatusItem.remainingMileage;
        }
        if ((i & 16) != 0) {
            str5 = capiVehicleStatusItem.totalMileage;
        }
        String str6 = str5;
        String str7 = str3;
        return capiVehicleStatusItem.copy(str, str2, str7, str4, str6);
    }

    public static final /* synthetic */ void write$Self$app_release(CapiVehicleStatusItem capiVehicleStatusItem, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || capiVehicleStatusItem.vin != null) {
            i2.I0l0o(serialDescriptor, 0, C1558xF.I00, capiVehicleStatusItem.vin);
        }
        if (i2.I0OooI11(serialDescriptor) || capiVehicleStatusItem.licensePlate != null) {
            i2.I0l0o(serialDescriptor, 1, C1558xF.I00, capiVehicleStatusItem.licensePlate);
        }
        if (i2.I0OooI11(serialDescriptor) || capiVehicleStatusItem.soc != null) {
            i2.I0l0o(serialDescriptor, 2, C1558xF.I00, capiVehicleStatusItem.soc);
        }
        if (i2.I0OooI11(serialDescriptor) || capiVehicleStatusItem.remainingMileage != null) {
            i2.I0l0o(serialDescriptor, 3, C1558xF.I00, capiVehicleStatusItem.remainingMileage);
        }
        if (!i2.I0OooI11(serialDescriptor) && capiVehicleStatusItem.totalMileage == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 4, C1558xF.I00, capiVehicleStatusItem.totalMileage);
    }

    public final String component1() {
        return this.vin;
    }

    public final String component2() {
        return this.licensePlate;
    }

    public final String component3() {
        return this.soc;
    }

    public final String component4() {
        return this.remainingMileage;
    }

    public final String component5() {
        return this.totalMileage;
    }

    public final CapiVehicleStatusItem copy(String str, String str2, String str3, String str4, String str5) {
        return new CapiVehicleStatusItem(str, str2, str3, str4, str5);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof CapiVehicleStatusItem)) {
            return false;
        }
        CapiVehicleStatusItem capiVehicleStatusItem = (CapiVehicleStatusItem) obj;
        return AbstractC0280Uh.I00oOIl(this.vin, capiVehicleStatusItem.vin) && AbstractC0280Uh.I00oOIl(this.licensePlate, capiVehicleStatusItem.licensePlate) && AbstractC0280Uh.I00oOIl(this.soc, capiVehicleStatusItem.soc) && AbstractC0280Uh.I00oOIl(this.remainingMileage, capiVehicleStatusItem.remainingMileage) && AbstractC0280Uh.I00oOIl(this.totalMileage, capiVehicleStatusItem.totalMileage);
    }

    public final String getLicensePlate() {
        return this.licensePlate;
    }

    public final String getRemainingMileage() {
        return this.remainingMileage;
    }

    public final String getSoc() {
        return this.soc;
    }

    public final String getTotalMileage() {
        return this.totalMileage;
    }

    public final String getVin() {
        return this.vin;
    }

    public int hashCode() {
        String str = this.vin;
        int iHashCode = (str == null ? 0 : str.hashCode()) * 31;
        String str2 = this.licensePlate;
        int iHashCode2 = (iHashCode + (str2 == null ? 0 : str2.hashCode())) * 31;
        String str3 = this.soc;
        int iHashCode3 = (iHashCode2 + (str3 == null ? 0 : str3.hashCode())) * 31;
        String str4 = this.remainingMileage;
        int iHashCode4 = (iHashCode3 + (str4 == null ? 0 : str4.hashCode())) * 31;
        String str5 = this.totalMileage;
        return iHashCode4 + (str5 != null ? str5.hashCode() : 0);
    }

    public String toString() {
        String str = this.vin;
        String str2 = this.licensePlate;
        String str3 = this.soc;
        String str4 = this.remainingMileage;
        String str5 = this.totalMileage;
        StringBuilder sbI0O = AbstractC0551dy.I0O("CapiVehicleStatusItem(vin=", str, ", licensePlate=", str2, ", soc=");
        O8.I0l1oI0(sbI0O, str3, ", remainingMileage=", str4, ", totalMileage=");
        return P0.I0OOo01(sbI0O, str5, ")");
    }

    public /* synthetic */ CapiVehicleStatusItem(int i, String str, String str2, String str3, String str4, String str5, IC ic) {
        if ((i & 1) == 0) {
            this.vin = null;
        } else {
            this.vin = str;
        }
        if ((i & 2) == 0) {
            this.licensePlate = null;
        } else {
            this.licensePlate = str2;
        }
        if ((i & 4) == 0) {
            this.soc = null;
        } else {
            this.soc = str3;
        }
        if ((i & 8) == 0) {
            this.remainingMileage = null;
        } else {
            this.remainingMileage = str4;
        }
        if ((i & 16) == 0) {
            this.totalMileage = null;
        } else {
            this.totalMileage = str5;
        }
    }

    public CapiVehicleStatusItem(String str, String str2, String str3, String str4, String str5) {
        this.vin = str;
        this.licensePlate = str2;
        this.soc = str3;
        this.remainingMileage = str4;
        this.totalMileage = str5;
    }

    public /* synthetic */ CapiVehicleStatusItem(String str, String str2, String str3, String str4, String str5, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : str, (i & 2) != 0 ? null : str2, (i & 4) != 0 ? null : str3, (i & 8) != 0 ? null : str4, (i & 16) != 0 ? null : str5);
    }
}
