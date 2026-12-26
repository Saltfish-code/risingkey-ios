package com.risingkey.app.data.model;

import java.util.List;
import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import kotlinx.serialization.encoding.Decoder;
import kotlinx.serialization.encoding.Encoder;
import o0.AbstractC0280Uh;
import o0.C0143Ki;
import o0.C1087oF;
import o0.H2;
import o0.I2;
import o0.InterfaceC0301Wc;
import o0.InterfaceC0322Xk;
import o0.InterfaceC0409b6;
import o0.Zv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class CapiVehicleStatusRequest$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final CapiVehicleStatusRequest$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        CapiVehicleStatusRequest$$serializer capiVehicleStatusRequest$$serializer = new CapiVehicleStatusRequest$$serializer();
        INSTANCE = capiVehicleStatusRequest$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.CapiVehicleStatusRequest", capiVehicleStatusRequest$$serializer, 1);
        zv.I0O("vin", false);
        descriptor = zv;
    }

    private CapiVehicleStatusRequest$$serializer() {
    }

    /* JADX WARN: Multi-variable type inference failed */
    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        return new KSerializer[]{CapiVehicleStatusRequest.$childSerializers[0].getValue()};
    }

    @Override // kotlinx.serialization.KSerializer
    public final CapiVehicleStatusRequest deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        InterfaceC0322Xk[] interfaceC0322XkArr = CapiVehicleStatusRequest.$childSerializers;
        boolean z = true;
        int i = 0;
        List list = null;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            if (iI0Oo0O == -1) {
                z = false;
            } else {
                if (iI0Oo0O != 0) {
                    throw new C0143Ki(iI0Oo0O);
                }
                list = (List) h2I00.I0l1oI0(serialDescriptor, 0, (KSerializer) interfaceC0322XkArr[0].getValue(), list);
                i = 1;
            }
        }
        h2I00.I000(serialDescriptor);
        return new CapiVehicleStatusRequest(i, list, null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, CapiVehicleStatusRequest capiVehicleStatusRequest) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(capiVehicleStatusRequest, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        ((C1087oF) i2I00).I0oOo00(serialDescriptor, 0, (KSerializer) CapiVehicleStatusRequest.$childSerializers[0].getValue(), capiVehicleStatusRequest.vin);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
