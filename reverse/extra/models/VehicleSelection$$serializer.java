package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import kotlinx.serialization.encoding.Decoder;
import kotlinx.serialization.encoding.Encoder;
import o0.AbstractC0280Uh;
import o0.AbstractC1226qj;
import o0.C0143Ki;
import o0.C1558xF;
import o0.H2;
import o0.I2;
import o0.IC;
import o0.InterfaceC0301Wc;
import o0.InterfaceC0322Xk;
import o0.InterfaceC0409b6;
import o0.Zv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class VehicleSelection$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final VehicleSelection$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        VehicleSelection$$serializer vehicleSelection$$serializer = new VehicleSelection$$serializer();
        INSTANCE = vehicleSelection$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.VehicleSelection", vehicleSelection$$serializer, 6);
        zv.I0O("vin", false);
        zv.I0O("saleModelName", true);
        zv.I0O("licensePlate", true);
        zv.I0O("paintColor", true);
        zv.I0O("roleName", true);
        zv.I0O("source", true);
        descriptor = zv;
    }

    private VehicleSelection$$serializer() {
    }

    /* JADX WARN: Multi-variable type inference failed */
    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        InterfaceC0322Xk[] interfaceC0322XkArr = VehicleSelection.$childSerializers;
        C1558xF c1558xF = C1558xF.I00;
        return new KSerializer[]{c1558xF, AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), interfaceC0322XkArr[5].getValue()};
    }

    @Override // kotlinx.serialization.KSerializer
    public final VehicleSelection deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        InterfaceC0322Xk[] interfaceC0322XkArr = VehicleSelection.$childSerializers;
        int i = 0;
        String strI0I0OlIO = null;
        String str = null;
        String str2 = null;
        String str3 = null;
        String str4 = null;
        VehicleSelectionSource vehicleSelectionSource = null;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            switch (iI0Oo0O) {
                case -1:
                    z = false;
                    break;
                case 0:
                    strI0I0OlIO = h2I00.I0I0OlIO(serialDescriptor, 0);
                    i |= 1;
                    break;
                case 1:
                    str = (String) h2I00.I0OooI11(serialDescriptor, 1, C1558xF.I00, str);
                    i |= 2;
                    break;
                case 2:
                    str2 = (String) h2I00.I0OooI11(serialDescriptor, 2, C1558xF.I00, str2);
                    i |= 4;
                    break;
                case 3:
                    str3 = (String) h2I00.I0OooI11(serialDescriptor, 3, C1558xF.I00, str3);
                    i |= 8;
                    break;
                case 4:
                    str4 = (String) h2I00.I0OooI11(serialDescriptor, 4, C1558xF.I00, str4);
                    i |= 16;
                    break;
                case 5:
                    vehicleSelectionSource = (VehicleSelectionSource) h2I00.I0l1oI0(serialDescriptor, 5, (KSerializer) interfaceC0322XkArr[5].getValue(), vehicleSelectionSource);
                    i |= 32;
                    break;
                default:
                    throw new C0143Ki(iI0Oo0O);
            }
        }
        h2I00.I000(serialDescriptor);
        return new VehicleSelection(i, strI0I0OlIO, str, str2, str3, str4, vehicleSelectionSource, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, VehicleSelection vehicleSelection) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(vehicleSelection, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        VehicleSelection.write$Self$app_release(vehicleSelection, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
