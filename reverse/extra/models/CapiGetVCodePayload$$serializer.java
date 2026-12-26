package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import kotlinx.serialization.encoding.Decoder;
import kotlinx.serialization.encoding.Encoder;
import o0.AbstractC0280Uh;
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
public /* synthetic */ class CapiGetVCodePayload$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final CapiGetVCodePayload$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        CapiGetVCodePayload$$serializer capiGetVCodePayload$$serializer = new CapiGetVCodePayload$$serializer();
        INSTANCE = capiGetVCodePayload$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.CapiGetVCodePayload", capiGetVCodePayload$$serializer, 3);
        zv.I0O("captchaId", true);
        zv.I0O("mobilePhone", false);
        zv.I0O("NECaptchaValidate", false);
        descriptor = zv;
    }

    private CapiGetVCodePayload$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        C1558xF c1558xF = C1558xF.I00;
        return new KSerializer[]{c1558xF, c1558xF, c1558xF};
    }

    @Override // kotlinx.serialization.KSerializer
    public final CapiGetVCodePayload deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        int i = 0;
        String strI0I0OlIO = null;
        String strI0I0OlIO2 = null;
        String strI0I0OlIO3 = null;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            if (iI0Oo0O == -1) {
                z = false;
            } else if (iI0Oo0O == 0) {
                strI0I0OlIO = h2I00.I0I0OlIO(serialDescriptor, 0);
                i |= 1;
            } else if (iI0Oo0O == 1) {
                strI0I0OlIO2 = h2I00.I0I0OlIO(serialDescriptor, 1);
                i |= 2;
            } else {
                if (iI0Oo0O != 2) {
                    throw new C0143Ki(iI0Oo0O);
                }
                strI0I0OlIO3 = h2I00.I0I0OlIO(serialDescriptor, 2);
                i |= 4;
            }
        }
        h2I00.I000(serialDescriptor);
        return new CapiGetVCodePayload(i, strI0I0OlIO, strI0I0OlIO2, strI0I0OlIO3, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, CapiGetVCodePayload capiGetVCodePayload) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(capiGetVCodePayload, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        CapiGetVCodePayload.write$Self$app_release(capiGetVCodePayload, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
