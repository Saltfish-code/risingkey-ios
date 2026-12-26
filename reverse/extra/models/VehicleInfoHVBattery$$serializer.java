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
public /* synthetic */ class VehicleInfoHVBattery$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final VehicleInfoHVBattery$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        VehicleInfoHVBattery$$serializer vehicleInfoHVBattery$$serializer = new VehicleInfoHVBattery$$serializer();
        INSTANCE = vehicleInfoHVBattery$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.VehicleInfoHVBattery", vehicleInfoHVBattery$$serializer, 6);
        zv.I0O("BMSChargeStatus", true);
        zv.I0O("BMSChrgSpRsn", true);
        zv.I0O("BMSFastPlugOn", true);
        zv.I0O("BMSSlowPlugOn", true);
        zv.I0O("BMSOnboardChargeTargetSOC", true);
        zv.I0O("EventTime", true);
        descriptor = zv;
    }

    private VehicleInfoHVBattery$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        C1573xh c1573xh = C1573xh.I00;
        return new KSerializer[]{AbstractC1226qj.I10I101(c1573xh), AbstractC1226qj.I10I101(c1573xh), AbstractC1226qj.I10I101(c1573xh), AbstractC1226qj.I10I101(c1573xh), AbstractC1226qj.I10I101(c1573xh), AbstractC1226qj.I10I101(C0147Km.I00)};
    }

    @Override // kotlinx.serialization.KSerializer
    public final VehicleInfoHVBattery deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        int i = 0;
        Integer num = null;
        Integer num2 = null;
        Integer num3 = null;
        Integer num4 = null;
        Integer num5 = null;
        Long l = null;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            switch (iI0Oo0O) {
                case -1:
                    z = false;
                    break;
                case 0:
                    num = (Integer) h2I00.I0OooI11(serialDescriptor, 0, C1573xh.I00, num);
                    i |= 1;
                    break;
                case 1:
                    num2 = (Integer) h2I00.I0OooI11(serialDescriptor, 1, C1573xh.I00, num2);
                    i |= 2;
                    break;
                case 2:
                    num3 = (Integer) h2I00.I0OooI11(serialDescriptor, 2, C1573xh.I00, num3);
                    i |= 4;
                    break;
                case 3:
                    num4 = (Integer) h2I00.I0OooI11(serialDescriptor, 3, C1573xh.I00, num4);
                    i |= 8;
                    break;
                case 4:
                    num5 = (Integer) h2I00.I0OooI11(serialDescriptor, 4, C1573xh.I00, num5);
                    i |= 16;
                    break;
                case 5:
                    l = (Long) h2I00.I0OooI11(serialDescriptor, 5, C0147Km.I00, l);
                    i |= 32;
                    break;
                default:
                    throw new C0143Ki(iI0Oo0O);
            }
        }
        h2I00.I000(serialDescriptor);
        return new VehicleInfoHVBattery(i, num, num2, num3, num4, num5, l, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, VehicleInfoHVBattery vehicleInfoHVBattery) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(vehicleInfoHVBattery, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        VehicleInfoHVBattery.write$Self$app_release(vehicleInfoHVBattery, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
