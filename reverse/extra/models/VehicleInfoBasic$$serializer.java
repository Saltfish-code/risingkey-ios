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
public /* synthetic */ class VehicleInfoBasic$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final VehicleInfoBasic$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        VehicleInfoBasic$$serializer vehicleInfoBasic$$serializer = new VehicleInfoBasic$$serializer();
        INSTANCE = vehicleInfoBasic$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.VehicleInfoBasic", vehicleInfoBasic$$serializer, 4);
        zv.I0O("EventTime", true);
        zv.I0O("FOTAStatus", true);
        zv.I0O("ShifterPosition", true);
        zv.I0O("SysPwrMd", true);
        descriptor = zv;
    }

    private VehicleInfoBasic$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        KSerializer kSerializerI10I101 = AbstractC1226qj.I10I101(C0147Km.I00);
        C1573xh c1573xh = C1573xh.I00;
        return new KSerializer[]{kSerializerI10I101, AbstractC1226qj.I10I101(c1573xh), AbstractC1226qj.I10I101(c1573xh), AbstractC1226qj.I10I101(c1573xh)};
    }

    @Override // kotlinx.serialization.KSerializer
    public final VehicleInfoBasic deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        int i = 0;
        Long l = null;
        Integer num = null;
        Integer num2 = null;
        Integer num3 = null;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            if (iI0Oo0O == -1) {
                z = false;
            } else if (iI0Oo0O == 0) {
                l = (Long) h2I00.I0OooI11(serialDescriptor, 0, C0147Km.I00, l);
                i |= 1;
            } else if (iI0Oo0O == 1) {
                num = (Integer) h2I00.I0OooI11(serialDescriptor, 1, C1573xh.I00, num);
                i |= 2;
            } else if (iI0Oo0O == 2) {
                num2 = (Integer) h2I00.I0OooI11(serialDescriptor, 2, C1573xh.I00, num2);
                i |= 4;
            } else {
                if (iI0Oo0O != 3) {
                    throw new C0143Ki(iI0Oo0O);
                }
                num3 = (Integer) h2I00.I0OooI11(serialDescriptor, 3, C1573xh.I00, num3);
                i |= 8;
            }
        }
        h2I00.I000(serialDescriptor);
        return new VehicleInfoBasic(i, l, num, num2, num3, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, VehicleInfoBasic vehicleInfoBasic) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(vehicleInfoBasic, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        VehicleInfoBasic.write$Self$app_release(vehicleInfoBasic, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
