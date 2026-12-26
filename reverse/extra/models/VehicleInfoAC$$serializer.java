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
import o0.S6;
import o0.Zv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class VehicleInfoAC$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final VehicleInfoAC$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        VehicleInfoAC$$serializer vehicleInfoAC$$serializer = new VehicleInfoAC$$serializer();
        INSTANCE = vehicleInfoAC$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.VehicleInfoAC", vehicleInfoAC$$serializer, 10);
        zv.I0O("ACStatus", true);
        zv.I0O("ACOnOffDspCmd", true);
        zv.I0O("ACLTemDspCmd", true);
        zv.I0O("ACRTemDspCmd", true);
        zv.I0O("ACFrontBlowerSpeed", true);
        zv.I0O("ACAutoStatus", true);
        zv.I0O("ACFilterLife", true);
        zv.I0O("DfstState", true);
        zv.I0O("HtdRrWndState", true);
        zv.I0O("EventTime", true);
        descriptor = zv;
    }

    private VehicleInfoAC$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        C1573xh c1573xh = C1573xh.I00;
        KSerializer kSerializerI10I101 = AbstractC1226qj.I10I101(c1573xh);
        KSerializer kSerializerI10I102 = AbstractC1226qj.I10I101(c1573xh);
        S6 s6 = S6.I00;
        return new KSerializer[]{kSerializerI10I101, kSerializerI10I102, AbstractC1226qj.I10I101(s6), AbstractC1226qj.I10I101(s6), AbstractC1226qj.I10I101(c1573xh), AbstractC1226qj.I10I101(c1573xh), AbstractC1226qj.I10I101(c1573xh), AbstractC1226qj.I10I101(c1573xh), AbstractC1226qj.I10I101(c1573xh), AbstractC1226qj.I10I101(C0147Km.I00)};
    }

    @Override // kotlinx.serialization.KSerializer
    public final VehicleInfoAC deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        Long l = null;
        Integer num = null;
        Integer num2 = null;
        Double d = null;
        Double d2 = null;
        Integer num3 = null;
        Integer num4 = null;
        Integer num5 = null;
        Integer num6 = null;
        Integer num7 = null;
        boolean z = true;
        int i = 0;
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
                    d = (Double) h2I00.I0OooI11(serialDescriptor, 2, S6.I00, d);
                    i |= 4;
                    break;
                case 3:
                    d2 = (Double) h2I00.I0OooI11(serialDescriptor, 3, S6.I00, d2);
                    i |= 8;
                    break;
                case 4:
                    num3 = (Integer) h2I00.I0OooI11(serialDescriptor, 4, C1573xh.I00, num3);
                    i |= 16;
                    break;
                case 5:
                    num4 = (Integer) h2I00.I0OooI11(serialDescriptor, 5, C1573xh.I00, num4);
                    i |= 32;
                    break;
                case 6:
                    num5 = (Integer) h2I00.I0OooI11(serialDescriptor, 6, C1573xh.I00, num5);
                    i |= 64;
                    break;
                case 7:
                    num6 = (Integer) h2I00.I0OooI11(serialDescriptor, 7, C1573xh.I00, num6);
                    i |= 128;
                    break;
                case 8:
                    num7 = (Integer) h2I00.I0OooI11(serialDescriptor, 8, C1573xh.I00, num7);
                    i |= 256;
                    break;
                case 9:
                    l = (Long) h2I00.I0OooI11(serialDescriptor, 9, C0147Km.I00, l);
                    i |= 512;
                    break;
                default:
                    throw new C0143Ki(iI0Oo0O);
            }
        }
        h2I00.I000(serialDescriptor);
        return new VehicleInfoAC(i, num, num2, d, d2, num3, num4, num5, num6, num7, l, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, VehicleInfoAC vehicleInfoAC) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(vehicleInfoAC, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        VehicleInfoAC.write$Self$app_release(vehicleInfoAC, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
