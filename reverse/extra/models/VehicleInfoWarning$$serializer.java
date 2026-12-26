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
public /* synthetic */ class VehicleInfoWarning$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final VehicleInfoWarning$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        VehicleInfoWarning$$serializer vehicleInfoWarning$$serializer = new VehicleInfoWarning$$serializer();
        INSTANCE = vehicleInfoWarning$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.VehicleInfoWarning", vehicleInfoWarning$$serializer, 5);
        zv.I0O("FrontLeftTireStatus", true);
        zv.I0O("FrontRightTireStatus", true);
        zv.I0O("RearLeftTireStatus", true);
        zv.I0O("RearRightTireStatus", true);
        zv.I0O("SecurityAlarmTriggeredStatus", true);
        descriptor = zv;
    }

    private VehicleInfoWarning$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        C1573xh c1573xh = C1573xh.I00;
        return new KSerializer[]{AbstractC1226qj.I10I101(c1573xh), AbstractC1226qj.I10I101(c1573xh), AbstractC1226qj.I10I101(c1573xh), AbstractC1226qj.I10I101(c1573xh), AbstractC1226qj.I10I101(c1573xh)};
    }

    @Override // kotlinx.serialization.KSerializer
    public final VehicleInfoWarning deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        int i = 0;
        Integer num = null;
        Integer num2 = null;
        Integer num3 = null;
        Integer num4 = null;
        Integer num5 = null;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            if (iI0Oo0O == -1) {
                z = false;
            } else if (iI0Oo0O == 0) {
                num = (Integer) h2I00.I0OooI11(serialDescriptor, 0, C1573xh.I00, num);
                i |= 1;
            } else if (iI0Oo0O == 1) {
                num2 = (Integer) h2I00.I0OooI11(serialDescriptor, 1, C1573xh.I00, num2);
                i |= 2;
            } else if (iI0Oo0O == 2) {
                num3 = (Integer) h2I00.I0OooI11(serialDescriptor, 2, C1573xh.I00, num3);
                i |= 4;
            } else if (iI0Oo0O == 3) {
                num4 = (Integer) h2I00.I0OooI11(serialDescriptor, 3, C1573xh.I00, num4);
                i |= 8;
            } else {
                if (iI0Oo0O != 4) {
                    throw new C0143Ki(iI0Oo0O);
                }
                num5 = (Integer) h2I00.I0OooI11(serialDescriptor, 4, C1573xh.I00, num5);
                i |= 16;
            }
        }
        h2I00.I000(serialDescriptor);
        return new VehicleInfoWarning(i, num, num2, num3, num4, num5, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, VehicleInfoWarning vehicleInfoWarning) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(vehicleInfoWarning, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        VehicleInfoWarning.write$Self$app_release(vehicleInfoWarning, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
