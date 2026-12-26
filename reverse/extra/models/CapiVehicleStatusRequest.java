package com.risingkey.app.data.model;

import java.util.List;
import kotlinx.serialization.KSerializer;
import o0.AbstractC0280Uh;
import o0.AbstractC0643fo;
import o0.AbstractC0916l5;
import o0.C1558xF;
import o0.EnumC0438bl;
import o0.HC;
import o0.IC;
import o0.InterfaceC0322Xk;
import o0.Xv;
import o0.lOll01;
import o0.oo1lO;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class CapiVehicleStatusRequest {
    private final List<String> vin;
    public static final Companion Companion = new Companion(null);
    public static final int $stable = 8;
    private static final InterfaceC0322Xk[] $childSerializers = {AbstractC0643fo.I0ol0(EnumC0438bl.I00I010l, new oo1lO(1))};

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return CapiVehicleStatusRequest$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ CapiVehicleStatusRequest(int i, List list, IC ic) {
        if (1 == (i & 1)) {
            this.vin = list;
        } else {
            Xv.I0oIo(i, 1, CapiVehicleStatusRequest$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final /* synthetic */ KSerializer _childSerializers$_anonymous_() {
        return new lOll01(C1558xF.I00, 0);
    }

    /* JADX WARN: Multi-variable type inference failed */
    public static /* synthetic */ CapiVehicleStatusRequest copy$default(CapiVehicleStatusRequest capiVehicleStatusRequest, List list, int i, Object obj) {
        if ((i & 1) != 0) {
            list = capiVehicleStatusRequest.vin;
        }
        return capiVehicleStatusRequest.copy(list);
    }

    public final List<String> component1() {
        return this.vin;
    }

    public final CapiVehicleStatusRequest copy(List<String> list) {
        AbstractC0280Uh.I0O(list, "vin");
        return new CapiVehicleStatusRequest(list);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        return (obj instanceof CapiVehicleStatusRequest) && AbstractC0280Uh.I00oOIl(this.vin, ((CapiVehicleStatusRequest) obj).vin);
    }

    public final List<String> getVin() {
        return this.vin;
    }

    public int hashCode() {
        return this.vin.hashCode();
    }

    public String toString() {
        return "CapiVehicleStatusRequest(vin=" + this.vin + ")";
    }

    public CapiVehicleStatusRequest(List<String> list) {
        AbstractC0280Uh.I0O(list, "vin");
        this.vin = list;
    }
}
