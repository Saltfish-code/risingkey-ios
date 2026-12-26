package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import kotlinx.serialization.encoding.Decoder;
import kotlinx.serialization.encoding.Encoder;
import o0.AbstractC0280Uh;
import o0.C0143Ki;
import o0.C0147Km;
import o0.C1558xF;
import o0.H2;
import o0.I2;
import o0.InterfaceC0301Wc;
import o0.InterfaceC0409b6;
import o0.Zv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class SceneActionRequest$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final SceneActionRequest$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        SceneActionRequest$$serializer sceneActionRequest$$serializer = new SceneActionRequest$$serializer();
        INSTANCE = sceneActionRequest$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.SceneActionRequest", sceneActionRequest$$serializer, 2);
        zv.I0O("sceneId", false);
        zv.I0O("vin", false);
        descriptor = zv;
    }

    private SceneActionRequest$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        return new KSerializer[]{C0147Km.I00, C1558xF.I00};
    }

    @Override // kotlinx.serialization.KSerializer
    public final SceneActionRequest deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        int i = 0;
        long jI0OolO = 0;
        String strI0I0OlIO = null;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            if (iI0Oo0O == -1) {
                z = false;
            } else if (iI0Oo0O == 0) {
                jI0OolO = h2I00.I0OolO(serialDescriptor, 0);
                i |= 1;
            } else {
                if (iI0Oo0O != 1) {
                    throw new C0143Ki(iI0Oo0O);
                }
                strI0I0OlIO = h2I00.I0I0OlIO(serialDescriptor, 1);
                i |= 2;
            }
        }
        h2I00.I000(serialDescriptor);
        return new SceneActionRequest(i, jI0OolO, strI0I0OlIO, null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, SceneActionRequest sceneActionRequest) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(sceneActionRequest, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        SceneActionRequest.write$Self$app_release(sceneActionRequest, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
