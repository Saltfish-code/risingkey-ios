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

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class OcrInfoBean$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final OcrInfoBean$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        OcrInfoBean$$serializer ocrInfoBean$$serializer = new OcrInfoBean$$serializer();
        INSTANCE = ocrInfoBean$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.OcrInfoBean", ocrInfoBean$$serializer, 6);
        zv.I0O("engine", true);
        zv.I0O("owner", true);
        zv.I0O("plate", true);
        zv.I0O("registerDate", true);
        zv.I0O("usage", true);
        zv.I0O("vin", true);
        descriptor = zv;
    }

    private OcrInfoBean$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        C1558xF c1558xF = C1558xF.I00;
        return new KSerializer[]{AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF)};
    }

    @Override // kotlinx.serialization.KSerializer
    public final OcrInfoBean deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        int i = 0;
        String str = null;
        String str2 = null;
        String str3 = null;
        String str4 = null;
        String str5 = null;
        String str6 = null;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            switch (iI0Oo0O) {
                case -1:
                    z = false;
                    break;
                case 0:
                    str = (String) h2I00.I0OooI11(serialDescriptor, 0, C1558xF.I00, str);
                    i |= 1;
                    break;
                case 1:
                    str2 = (String) h2I00.I0OooI11(serialDescriptor, 1, C1558xF.I00, str2);
                    i |= 2;
                    break;
                case 2:
                    str3 = (String) h2I00.I0OooI11(serialDescriptor, 2, C1558xF.I00, str3);
                    i |= 4;
                    break;
                case 3:
                    str4 = (String) h2I00.I0OooI11(serialDescriptor, 3, C1558xF.I00, str4);
                    i |= 8;
                    break;
                case 4:
                    str5 = (String) h2I00.I0OooI11(serialDescriptor, 4, C1558xF.I00, str5);
                    i |= 16;
                    break;
                case 5:
                    str6 = (String) h2I00.I0OooI11(serialDescriptor, 5, C1558xF.I00, str6);
                    i |= 32;
                    break;
                default:
                    throw new C0143Ki(iI0Oo0O);
            }
        }
        h2I00.I000(serialDescriptor);
        return new OcrInfoBean(i, str, str2, str3, str4, str5, str6, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, OcrInfoBean ocrInfoBean) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(ocrInfoBean, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        OcrInfoBean.write$Self$app_release(ocrInfoBean, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
