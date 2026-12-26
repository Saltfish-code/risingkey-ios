package com.risingkey.app.data.model;

import java.util.List;
import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import kotlinx.serialization.encoding.Decoder;
import kotlinx.serialization.encoding.Encoder;
import o0.AbstractC0280Uh;
import o0.AbstractC1226qj;
import o0.C0143Ki;
import o0.C0147Km;
import o0.C1558xF;
import o0.C1573xh;
import o0.H2;
import o0.I2;
import o0.IC;
import o0.InterfaceC0301Wc;
import o0.InterfaceC0322Xk;
import o0.InterfaceC0409b6;
import o0.Zv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class SceneFunctionNew$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final SceneFunctionNew$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        SceneFunctionNew$$serializer sceneFunctionNew$$serializer = new SceneFunctionNew$$serializer();
        INSTANCE = sceneFunctionNew$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.SceneFunctionNew", sceneFunctionNew$$serializer, 6);
        zv.I0O("userSceneFunctionId", true);
        zv.I0O("functionId", true);
        zv.I0O("functionCode", true);
        zv.I0O("functionName", true);
        zv.I0O("openStatus", true);
        zv.I0O("paramArray", true);
        descriptor = zv;
    }

    private SceneFunctionNew$$serializer() {
    }

    /* JADX WARN: Multi-variable type inference failed */
    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        InterfaceC0322Xk[] interfaceC0322XkArr = SceneFunctionNew.$childSerializers;
        C0147Km c0147Km = C0147Km.I00;
        C1558xF c1558xF = C1558xF.I00;
        return new KSerializer[]{AbstractC1226qj.I10I101(c0147Km), c0147Km, c1558xF, c1558xF, C1573xh.I00, interfaceC0322XkArr[5].getValue()};
    }

    @Override // kotlinx.serialization.KSerializer
    public final SceneFunctionNew deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        InterfaceC0322Xk[] interfaceC0322XkArr = SceneFunctionNew.$childSerializers;
        List list = null;
        int i = 0;
        int iI0looI = 0;
        Long l = null;
        String strI0I0OlIO = null;
        String strI0I0OlIO2 = null;
        long jI0OolO = 0;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            switch (iI0Oo0O) {
                case -1:
                    z = false;
                    break;
                case 0:
                    l = (Long) h2I00.I0OooI11(serialDescriptor, 0, C0147Km.I00, l);
                    i |= 1;
                    break;
                case 1:
                    jI0OolO = h2I00.I0OolO(serialDescriptor, 1);
                    i |= 2;
                    break;
                case 2:
                    strI0I0OlIO = h2I00.I0I0OlIO(serialDescriptor, 2);
                    i |= 4;
                    break;
                case 3:
                    strI0I0OlIO2 = h2I00.I0I0OlIO(serialDescriptor, 3);
                    i |= 8;
                    break;
                case 4:
                    iI0looI = h2I00.I0looI(serialDescriptor, 4);
                    i |= 16;
                    break;
                case 5:
                    list = (List) h2I00.I0l1oI0(serialDescriptor, 5, (KSerializer) interfaceC0322XkArr[5].getValue(), list);
                    i |= 32;
                    break;
                default:
                    throw new C0143Ki(iI0Oo0O);
            }
        }
        h2I00.I000(serialDescriptor);
        return new SceneFunctionNew(i, l, jI0OolO, strI0I0OlIO, strI0I0OlIO2, iI0looI, list, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, SceneFunctionNew sceneFunctionNew) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(sceneFunctionNew, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        SceneFunctionNew.write$Self$app_release(sceneFunctionNew, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
