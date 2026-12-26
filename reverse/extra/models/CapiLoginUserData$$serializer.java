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
import o0.InterfaceC0409b6;
import o0.Zv;
import o0.oI001Ill;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class CapiLoginUserData$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final CapiLoginUserData$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        CapiLoginUserData$$serializer capiLoginUserData$$serializer = new CapiLoginUserData$$serializer();
        INSTANCE = capiLoginUserData$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.CapiLoginUserData", capiLoginUserData$$serializer, 4);
        zv.I0O("token", true);
        zv.I0O("user_id", true);
        zv.I0O("mobile", true);
        zv.I0O("has_vehicle", true);
        descriptor = zv;
    }

    private CapiLoginUserData$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        C1558xF c1558xF = C1558xF.I00;
        return new KSerializer[]{AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(oI001Ill.I00)};
    }

    @Override // kotlinx.serialization.KSerializer
    public final CapiLoginUserData deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        int i = 0;
        String str = null;
        String str2 = null;
        String str3 = null;
        Boolean bool = null;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            if (iI0Oo0O == -1) {
                z = false;
            } else if (iI0Oo0O == 0) {
                str = (String) h2I00.I0OooI11(serialDescriptor, 0, C1558xF.I00, str);
                i |= 1;
            } else if (iI0Oo0O == 1) {
                str2 = (String) h2I00.I0OooI11(serialDescriptor, 1, C1558xF.I00, str2);
                i |= 2;
            } else if (iI0Oo0O == 2) {
                str3 = (String) h2I00.I0OooI11(serialDescriptor, 2, C1558xF.I00, str3);
                i |= 4;
            } else {
                if (iI0Oo0O != 3) {
                    throw new C0143Ki(iI0Oo0O);
                }
                bool = (Boolean) h2I00.I0OooI11(serialDescriptor, 3, oI001Ill.I00, bool);
                i |= 8;
            }
        }
        h2I00.I000(serialDescriptor);
        return new CapiLoginUserData(i, str, str2, str3, bool, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, CapiLoginUserData capiLoginUserData) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(capiLoginUserData, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        CapiLoginUserData.write$Self$app_release(capiLoginUserData, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
