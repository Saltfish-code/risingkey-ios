package com.risingkey.app.data.model;

import java.util.Locale;
import o0.AbstractC0280Uh;
import o0.AbstractC1608yF;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class VehicleListModelsKt {
    public static final VehicleSelection toSelection(VehicleInfo vehicleInfo, VehicleSelectionSource vehicleSelectionSource) {
        String string;
        String plate;
        AbstractC0280Uh.I0O(vehicleInfo, "<this>");
        AbstractC0280Uh.I0O(vehicleSelectionSource, "source");
        String vin = vehicleInfo.getVin();
        if (vin == null || (string = AbstractC1608yF.I1ol1(vin).toString()) == null) {
            return null;
        }
        String upperCase = string.toUpperCase(Locale.ROOT);
        AbstractC0280Uh.I0I1OIIo(upperCase, "toUpperCase(...)");
        if (AbstractC1608yF.I1IIO1l(upperCase)) {
            return null;
        }
        String saleModelName = vehicleInfo.getSaleModelName();
        String licensePlate = vehicleInfo.getLicensePlate();
        if (licensePlate == null) {
            OcrInfoBean license = vehicleInfo.getLicense();
            plate = license != null ? license.getPlate() : null;
        } else {
            plate = licensePlate;
        }
        return new VehicleSelection(upperCase, saleModelName, plate, vehicleInfo.getPaintColor(), vehicleInfo.getRoleName(), vehicleSelectionSource);
    }

    public static /* synthetic */ VehicleSelection toSelection$default(VehicleInfo vehicleInfo, VehicleSelectionSource vehicleSelectionSource, int i, Object obj) {
        if ((i & 1) != 0) {
            vehicleSelectionSource = VehicleSelectionSource.SERVER_LIST;
        }
        return toSelection(vehicleInfo, vehicleSelectionSource);
    }
}
