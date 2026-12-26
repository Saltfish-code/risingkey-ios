package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import kotlinx.serialization.encoding.Decoder;
import kotlinx.serialization.encoding.Encoder;
import o0.AbstractC0280Uh;
import o0.AbstractC1226qj;
import o0.C0143Ki;
import o0.C0147Km;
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
public /* synthetic */ class SceneParamNew$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final SceneParamNew$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        SceneParamNew$$serializer sceneParamNew$$serializer = new SceneParamNew$$serializer();
        INSTANCE = sceneParamNew$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.SceneParamNew", sceneParamNew$$serializer, 8);
        zv.I0O("paramId", true);
        zv.I0O("paramCode", true);
        zv.I0O("name", true);
        zv.I0O("paramType", true);
        zv.I0O("paramVal", true);
        zv.I0O("paramValRange", true);
        zv.I0O("unit", true);
        zv.I0O("remark", true);
        descriptor = zv;
    }

    private SceneParamNew$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        C1558xF c1558xF = C1558xF.I00;
        return new KSerializer[]{C0147Km.I00, c1558xF, c1558xF, c1558xF, c1558xF, AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF)};
    }

    @Override // kotlinx.serialization.KSerializer
    public final SceneParamNew deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        String str = null;
        long jI0OolO = 0;
        String str2 = null;
        String strI0I0OlIO = null;
        String strI0I0OlIO2 = null;
        String strI0I0OlIO3 = null;
        String strI0I0OlIO4 = null;
        String str3 = null;
        int i = 0;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            switch (iI0Oo0O) {
                case -1:
                    z = false;
                    break;
                case 0:
                    jI0OolO = h2I00.I0OolO(serialDescriptor, 0);
                    i |= 1;
                    break;
                case 1:
                    strI0I0OlIO = h2I00.I0I0OlIO(serialDescriptor, 1);
                    i |= 2;
                    break;
                case 2:
                    strI0I0OlIO2 = h2I00.I0I0OlIO(serialDescriptor, 2);
                    i |= 4;
                    break;
                case 3:
                    strI0I0OlIO3 = h2I00.I0I0OlIO(serialDescriptor, 3);
                    i |= 8;
                    break;
                case 4:
                    strI0I0OlIO4 = h2I00.I0I0OlIO(serialDescriptor, 4);
                    i |= 16;
                    break;
                case 5:
                    str3 = (String) h2I00.I0OooI11(serialDescriptor, 5, C1558xF.I00, str3);
                    i |= 32;
                    break;
                case 6:
                    str = (String) h2I00.I0OooI11(serialDescriptor, 6, C1558xF.I00, str);
                    i |= 64;
                    break;
                case 7:
                    str2 = (String) h2I00.I0OooI11(serialDescriptor, 7, C1558xF.I00, str2);
                    i |= 128;
                    break;
                default:
                    throw new C0143Ki(iI0Oo0O);
            }
        }
        h2I00.I000(serialDescriptor);
        return new SceneParamNew(i, jI0OolO, strI0I0OlIO, strI0I0OlIO2, strI0I0OlIO3, strI0I0OlIO4, str3, str, str2, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, SceneParamNew sceneParamNew) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(sceneParamNew, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        SceneParamNew.write$Self$app_release(sceneParamNew, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
