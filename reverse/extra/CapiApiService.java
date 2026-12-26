package com.risingkey.app.core.network;

import com.risingkey.app.data.model.CapiVehicleStatusRequest;
import kotlinx.serialization.json.I001oI;
import o0.Gt;
import o0.InterfaceC0002Ac;
import o0.InterfaceC0052Ea;
import o0.InterfaceC0068Fd;
import o0.InterfaceC0125Jd;
import o0.InterfaceC0223Qc;
import o0.R3;
import o0.Yx;
import o0.o1o0Io0;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public interface CapiApiService {
    @InterfaceC0223Qc("app-mp/vowner/1.0/getUserVehiclesV2")
    Object getUserVehiclesV2(@Yx("data") String str, @Yx("brandCode") String str2, R3<? super I001oI> r3);

    @Gt("api/tsp-ba/v1/Vehicle/getVehicleStatus")
    Object getVehicleStatus(@o1o0Io0 CapiVehicleStatusRequest capiVehicleStatusRequest, R3<? super I001oI> r3);

    @InterfaceC0002Ac
    @InterfaceC0125Jd({"watch-man-id: watchManLoginApi"})
    @Gt("app-mp/uais/1.1/graphicVerificationV2")
    Object graphicVerificationV2(@InterfaceC0068Fd("watch-man-mobile") String str, @Yx("brandCode") String str2, @InterfaceC0052Ea("data") String str3, @InterfaceC0052Ea("brandCode") String str4, @InterfaceC0052Ea("timestamp") String str5, R3<? super I001oI> r3);

    @InterfaceC0002Ac
    @InterfaceC0125Jd({"watch-man-id: watchManLoginApi"})
    @Gt("app-mp/uais/1.0/quickLoginByVcodeV3")
    Object quickLoginByVcodeV3(@InterfaceC0068Fd("watch-man-mobile") String str, @Yx("brandCode") String str2, @InterfaceC0052Ea("data") String str3, @InterfaceC0052Ea("brandCode") String str4, @InterfaceC0052Ea("timestamp") String str5, R3<? super I001oI> r3);

    @InterfaceC0223Qc("api/validation/toc/token/swap")
    Object swapToken(@Yx("types") String str, @Yx("deviceId") String str2, R3<? super I001oI> r3);
}
