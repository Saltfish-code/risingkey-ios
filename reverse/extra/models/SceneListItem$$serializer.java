package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import kotlinx.serialization.encoding.Decoder;
import kotlinx.serialization.encoding.Encoder;
import kotlinx.serialization.json.I00I010l;
import o0.AbstractC0280Uh;
import o0.AbstractC1226qj;
import o0.C0143Ki;
import o0.C0147Km;
import o0.C0281Ui;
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
public /* synthetic */ class SceneListItem$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final SceneListItem$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        SceneListItem$$serializer sceneListItem$$serializer = new SceneListItem$$serializer();
        INSTANCE = sceneListItem$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.SceneListItem", sceneListItem$$serializer, 8);
        zv.I0O("sceneId", true);
        zv.I0O("sceneCode", true);
        zv.I0O("sceneName", true);
        zv.I0O("appointmentSwitch", true);
        zv.I0O("periodCount", true);
        zv.I0O("status", true);
        zv.I0O("executeDuration", true);
        zv.I0O("startTime", true);
        descriptor = zv;
    }

    private SceneListItem$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        C0147Km c0147Km = C0147Km.I00;
        KSerializer kSerializerI10I101 = AbstractC1226qj.I10I101(C0281Ui.I00);
        C1573xh c1573xh = C1573xh.I00;
        KSerializer kSerializerI10I102 = AbstractC1226qj.I10I101(c1573xh);
        KSerializer kSerializerI10I103 = AbstractC1226qj.I10I101(c1573xh);
        KSerializer kSerializerI10I104 = AbstractC1226qj.I10I101(c1573xh);
        KSerializer kSerializerI10I105 = AbstractC1226qj.I10I101(c0147Km);
        C1558xF c1558xF = C1558xF.I00;
        return new KSerializer[]{c0147Km, c1558xF, c1558xF, kSerializerI10I101, kSerializerI10I102, kSerializerI10I103, kSerializerI10I104, kSerializerI10I105};
    }

    @Override // kotlinx.serialization.KSerializer
    public final SceneListItem deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        Integer num = null;
        long jI0OolO = 0;
        Long l = null;
        String strI0I0OlIO = null;
        String strI0I0OlIO2 = null;
        I00I010l i00I010l = null;
        Integer num2 = null;
        Integer num3 = null;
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
                    i00I010l = (I00I010l) h2I00.I0OooI11(serialDescriptor, 3, C0281Ui.I00, i00I010l);
                    i |= 8;
                    break;
                case 4:
                    num2 = (Integer) h2I00.I0OooI11(serialDescriptor, 4, C1573xh.I00, num2);
                    i |= 16;
                    break;
                case 5:
                    num3 = (Integer) h2I00.I0OooI11(serialDescriptor, 5, C1573xh.I00, num3);
                    i |= 32;
                    break;
                case 6:
                    num = (Integer) h2I00.I0OooI11(serialDescriptor, 6, C1573xh.I00, num);
                    i |= 64;
                    break;
                case 7:
                    l = (Long) h2I00.I0OooI11(serialDescriptor, 7, C0147Km.I00, l);
                    i |= 128;
                    break;
                default:
                    throw new C0143Ki(iI0Oo0O);
            }
        }
        h2I00.I000(serialDescriptor);
        return new SceneListItem(i, jI0OolO, strI0I0OlIO, strI0I0OlIO2, i00I010l, num2, num3, num, l, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, SceneListItem sceneListItem) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(sceneListItem, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        SceneListItem.write$Self$app_release(sceneListItem, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
