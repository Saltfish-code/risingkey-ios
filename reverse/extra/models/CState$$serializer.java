package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import kotlinx.serialization.encoding.Decoder;
import kotlinx.serialization.encoding.Encoder;
import o0.AbstractC0280Uh;
import o0.AbstractC1226qj;
import o0.C0143Ki;
import o0.C1558xF;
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
public /* synthetic */ class CState$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final CState$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        CState$$serializer cState$$serializer = new CState$$serializer();
        INSTANCE = cState$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.CState", cState$$serializer, 3);
        zv.I0O("state", true);
        zv.I0O("message", true);
        zv.I0O("extendMessage", true);
        descriptor = zv;
    }

    private CState$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        KSerializer kSerializerI10I101 = AbstractC1226qj.I10I101(C1573xh.I00);
        C1558xF c1558xF = C1558xF.I00;
        return new KSerializer[]{kSerializerI10I101, AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF)};
    }

    @Override // kotlinx.serialization.KSerializer
    public final CState deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        int i = 0;
        Integer num = null;
        String str = null;
        String str2 = null;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            if (iI0Oo0O == -1) {
                z = false;
            } else if (iI0Oo0O == 0) {
                num = (Integer) h2I00.I0OooI11(serialDescriptor, 0, C1573xh.I00, num);
                i |= 1;
            } else if (iI0Oo0O == 1) {
                str = (String) h2I00.I0OooI11(serialDescriptor, 1, C1558xF.I00, str);
                i |= 2;
            } else {
                if (iI0Oo0O != 2) {
                    throw new C0143Ki(iI0Oo0O);
                }
                str2 = (String) h2I00.I0OooI11(serialDescriptor, 2, C1558xF.I00, str2);
                i |= 4;
            }
        }
        h2I00.I000(serialDescriptor);
        return new CState(i, num, str, str2, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, CState cState) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(cState, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        CState.write$Self$app_release(cState, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
