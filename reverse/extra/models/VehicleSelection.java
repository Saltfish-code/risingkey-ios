package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0643fo;
import o0.AbstractC0916l5;
import o0.AbstractC1608yF;
import o0.C1087oF;
import o0.C1558xF;
import o0.EnumC0438bl;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.InterfaceC0322Xk;
import o0.O8;
import o0.P0;
import o0.Xv;
import o0.oo1lO;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class VehicleSelection {
    public static final int $stable = 0;
    private final String licensePlate;
    private final String paintColor;
    private final String roleName;
    private final String saleModelName;
    private final VehicleSelectionSource source;
    private final String vin;
    public static final Companion Companion = new Companion(null);
    private static final InterfaceC0322Xk[] $childSerializers = {null, null, null, null, null, AbstractC0643fo.I0ol0(EnumC0438bl.I00I010l, new oo1lO(23))};

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return VehicleSelection$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ VehicleSelection(int i, String str, String str2, String str3, String str4, String str5, VehicleSelectionSource vehicleSelectionSource, IC ic) {
        if (1 != (i & 1)) {
            Xv.I0oIo(i, 1, VehicleSelection$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        this.vin = str;
        if ((i & 2) == 0) {
            this.saleModelName = null;
        } else {
            this.saleModelName = str2;
        }
        if ((i & 4) == 0) {
            this.licensePlate = null;
        } else {
            this.licensePlate = str3;
        }
        if ((i & 8) == 0) {
            this.paintColor = null;
        } else {
            this.paintColor = str4;
        }
        if ((i & 16) == 0) {
            this.roleName = null;
        } else {
            this.roleName = str5;
        }
        if ((i & 32) == 0) {
            this.source = VehicleSelectionSource.SERVER_LIST;
        } else {
            this.source = vehicleSelectionSource;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final /* synthetic */ KSerializer _childSerializers$_anonymous_() {
        return VehicleSelectionSource.Companion.serializer();
    }

    public static /* synthetic */ VehicleSelection copy$default(VehicleSelection vehicleSelection, String str, String str2, String str3, String str4, String str5, VehicleSelectionSource vehicleSelectionSource, int i, Object obj) {
        if ((i & 1) != 0) {
            str = vehicleSelection.vin;
        }
        if ((i & 2) != 0) {
            str2 = vehicleSelection.saleModelName;
        }
        if ((i & 4) != 0) {
            str3 = vehicleSelection.licensePlate;
        }
        if ((i & 8) != 0) {
            str4 = vehicleSelection.paintColor;
        }
        if ((i & 16) != 0) {
            str5 = vehicleSelection.roleName;
        }
        if ((i & 32) != 0) {
            vehicleSelectionSource = vehicleSelection.source;
        }
        String str6 = str5;
        VehicleSelectionSource vehicleSelectionSource2 = vehicleSelectionSource;
        return vehicleSelection.copy(str, str2, str3, str4, str6, vehicleSelectionSource2);
    }

    public static final /* synthetic */ void write$Self$app_release(VehicleSelection vehicleSelection, I2 i2, SerialDescriptor serialDescriptor) {
        InterfaceC0322Xk[] interfaceC0322XkArr = $childSerializers;
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0ol0(serialDescriptor, 0, vehicleSelection.vin);
        if (c1087oF.I0OooI11(serialDescriptor) || vehicleSelection.saleModelName != null) {
            c1087oF.I0l0o(serialDescriptor, 1, C1558xF.I00, vehicleSelection.saleModelName);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || vehicleSelection.licensePlate != null) {
            c1087oF.I0l0o(serialDescriptor, 2, C1558xF.I00, vehicleSelection.licensePlate);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || vehicleSelection.paintColor != null) {
            c1087oF.I0l0o(serialDescriptor, 3, C1558xF.I00, vehicleSelection.paintColor);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || vehicleSelection.roleName != null) {
            c1087oF.I0l0o(serialDescriptor, 4, C1558xF.I00, vehicleSelection.roleName);
        }
        if (!c1087oF.I0OooI11(serialDescriptor) && vehicleSelection.source == VehicleSelectionSource.SERVER_LIST) {
            return;
        }
        c1087oF.I0oOo00(serialDescriptor, 5, (KSerializer) interfaceC0322XkArr[5].getValue(), vehicleSelection.source);
    }

    public final String component1() {
        return this.vin;
    }

    public final String component2() {
        return this.saleModelName;
    }

    public final String component3() {
        return this.licensePlate;
    }

    public final String component4() {
        return this.paintColor;
    }

    public final String component5() {
        return this.roleName;
    }

    public final VehicleSelectionSource component6() {
        return this.source;
    }

    public final VehicleSelection copy(String str, String str2, String str3, String str4, String str5, VehicleSelectionSource vehicleSelectionSource) {
        AbstractC0280Uh.I0O(str, "vin");
        AbstractC0280Uh.I0O(vehicleSelectionSource, "source");
        return new VehicleSelection(str, str2, str3, str4, str5, vehicleSelectionSource);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof VehicleSelection)) {
            return false;
        }
        VehicleSelection vehicleSelection = (VehicleSelection) obj;
        return AbstractC0280Uh.I00oOIl(this.vin, vehicleSelection.vin) && AbstractC0280Uh.I00oOIl(this.saleModelName, vehicleSelection.saleModelName) && AbstractC0280Uh.I00oOIl(this.licensePlate, vehicleSelection.licensePlate) && AbstractC0280Uh.I00oOIl(this.paintColor, vehicleSelection.paintColor) && AbstractC0280Uh.I00oOIl(this.roleName, vehicleSelection.roleName) && this.source == vehicleSelection.source;
    }

    public final String getDisplayTitle() {
        String str = this.saleModelName;
        if (str == null) {
            return "飞凡车辆";
        }
        if (AbstractC1608yF.I1IIO1l(str)) {
            str = null;
        }
        return str == null ? "飞凡车辆" : str;
    }

    public final String getLicensePlate() {
        return this.licensePlate;
    }

    public final String getMaskedVin() {
        return this.vin.length() >= 8 ? P0.I0111I(AbstractC1608yF.I1o(4, this.vin), "****", AbstractC1608yF.I1o1O(4, this.vin)) : "****";
    }

    public final String getPaintColor() {
        return this.paintColor;
    }

    public final String getRoleName() {
        return this.roleName;
    }

    public final String getSaleModelName() {
        return this.saleModelName;
    }

    public final VehicleSelectionSource getSource() {
        return this.source;
    }

    public final String getVin() {
        return this.vin;
    }

    public int hashCode() {
        int iHashCode = this.vin.hashCode() * 31;
        String str = this.saleModelName;
        int iHashCode2 = (iHashCode + (str == null ? 0 : str.hashCode())) * 31;
        String str2 = this.licensePlate;
        int iHashCode3 = (iHashCode2 + (str2 == null ? 0 : str2.hashCode())) * 31;
        String str3 = this.paintColor;
        int iHashCode4 = (iHashCode3 + (str3 == null ? 0 : str3.hashCode())) * 31;
        String str4 = this.roleName;
        return this.source.hashCode() + ((iHashCode4 + (str4 != null ? str4.hashCode() : 0)) * 31);
    }

    public String toString() {
        String str = this.vin;
        String str2 = this.saleModelName;
        String str3 = this.licensePlate;
        String str4 = this.paintColor;
        String str5 = this.roleName;
        VehicleSelectionSource vehicleSelectionSource = this.source;
        StringBuilder sbI0O = AbstractC0551dy.I0O("VehicleSelection(vin=", str, ", saleModelName=", str2, ", licensePlate=");
        O8.I0l1oI0(sbI0O, str3, ", paintColor=", str4, ", roleName=");
        sbI0O.append(str5);
        sbI0O.append(", source=");
        sbI0O.append(vehicleSelectionSource);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public VehicleSelection(String str, String str2, String str3, String str4, String str5, VehicleSelectionSource vehicleSelectionSource) {
        AbstractC0280Uh.I0O(str, "vin");
        AbstractC0280Uh.I0O(vehicleSelectionSource, "source");
        this.vin = str;
        this.saleModelName = str2;
        this.licensePlate = str3;
        this.paintColor = str4;
        this.roleName = str5;
        this.source = vehicleSelectionSource;
    }

    public /* synthetic */ VehicleSelection(String str, String str2, String str3, String str4, String str5, VehicleSelectionSource vehicleSelectionSource, int i, AbstractC0916l5 abstractC0916l5) {
        this(str, (i & 2) != 0 ? null : str2, (i & 4) != 0 ? null : str3, (i & 8) != 0 ? null : str4, (i & 16) != 0 ? null : str5, (i & 32) != 0 ? VehicleSelectionSource.SERVER_LIST : vehicleSelectionSource);
    }
}
