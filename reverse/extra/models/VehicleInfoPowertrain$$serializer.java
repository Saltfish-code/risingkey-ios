package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import kotlinx.serialization.encoding.Decoder;
import kotlinx.serialization.encoding.Encoder;
import o0.AbstractC0280Uh;
import o0.AbstractC1226qj;
import o0.C0143Ki;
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
public /* synthetic */ class VehicleInfoPowertrain$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final VehicleInfoPowertrain$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        VehicleInfoPowertrain$$serializer vehicleInfoPowertrain$$serializer = new VehicleInfoPowertrain$$serializer();
        INSTANCE = vehicleInfoPowertrain$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.VehicleInfoPowertrain", vehicleInfoPowertrain$$serializer, 2);
        zv.I0O("EPTReadyStatus", true);
        zv.I0O("RemoteVehStartStatus", true);
        descriptor = zv;
    }

    private VehicleInfoPowertrain$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        C1573xh c1573xh = C1573xh.I00;
        return new KSerializer[]{AbstractC1226qj.I10I101(c1573xh), AbstractC1226qj.I10I101(c1573xh)};
    }

    @Override // kotlinx.serialization.KSerializer
    public final VehicleInfoPowertrain deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        boolean z = true;
        int i = 0;
        Integer num = null;
        Integer num2 = null;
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
                num2 = (Integer) h2I00.I0OooI11(serialDescriptor, 1, C1573xh.I00, num2);
                i |= 2;
            }
        }
        h2I00.I000(serialDescriptor);
        return new VehicleInfoPowertrain(i, num, num2, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, VehicleInfoPowertrain vehicleInfoPowertrain) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(vehicleInfoPowertrain, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        VehicleInfoPowertrain.write$Self$app_release(vehicleInfoPowertrain, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
