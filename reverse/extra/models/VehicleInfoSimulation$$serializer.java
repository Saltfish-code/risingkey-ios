package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import kotlinx.serialization.encoding.Decoder;
import kotlinx.serialization.encoding.Encoder;
import o0.AbstractC0280Uh;
import o0.AbstractC1226qj;
import o0.C0143Ki;
import o0.C0147Km;
import o0.C1573xh;
import o0.H2;
import o0.I2;
import o0.IC;
import o0.InterfaceC0301Wc;
import o0.InterfaceC0409b6;
import o0.Zv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class VehicleInfoSimulation$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final VehicleInfoSimulation$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        VehicleInfoSimulation$$serializer vehicleInfoSimulation$$serializer = new VehicleInfoSimulation$$serializer();
        INSTANCE = vehicleInfoSimulation$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.VehicleInfoSimulation", vehicleInfoSimulation$$serializer, 2);
        zv.I0O("SilenceLock", true);
        zv.I0O("SilenceLock_updateTime", true);
        descriptor = zv;
    }

    private VehicleInfoSimulation$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        return new KSerializer[]{AbstractC1226qj.I10I101(C1573xh.I00), AbstractC1226qj.I10I101(C0147Km.I00)};
    }

    @Override // kotlinx.serialization.KSerializer
    public final VehicleInfoSimulation deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        boolean z = true;
        int i = 0;
        Integer num = null;
        Long l = null;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            if (iI0Oo0O == -1) {
                z = false;
            } else if (iI0Oo0O == 0) {
                num = (Integer) h2I00.I0OooI11(serialDescriptor, 0, C1573xh.I00, num);
                i |= 1;
            } else {
                if (iI0Oo0O != 1) {
                    throw new C0143Ki(iI0Oo0O);
                }
                l = (Long) h2I00.I0OooI11(serialDescriptor, 1, C0147Km.I00, l);
                i |= 2;
            }
        }
        h2I00.I000(serialDescriptor);
        return new VehicleInfoSimulation(i, num, l, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, VehicleInfoSimulation vehicleInfoSimulation) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(vehicleInfoSimulation, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        VehicleInfoSimulation.write$Self$app_release(vehicleInfoSimulation, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
