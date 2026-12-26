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
import o0.IC;
import o0.InterfaceC0301Wc;
import o0.InterfaceC0409b6;
import o0.S6;
import o0.Zv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class ChargeSession$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final ChargeSession$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        ChargeSession$$serializer chargeSession$$serializer = new ChargeSession$$serializer();
        INSTANCE = chargeSession$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.ChargeSession", chargeSession$$serializer, 8);
        zv.I0O("id", false);
        zv.I0O("vin", false);
        zv.I0O("startTimeMs", false);
        zv.I0O("endTimeMs", false);
        zv.I0O("startSoc", false);
        zv.I0O("endSoc", false);
        zv.I0O("addedKwh", false);
        zv.I0O("chargeType", true);
        descriptor = zv;
    }

    private ChargeSession$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        C1558xF c1558xF = C1558xF.I00;
        C0147Km c0147Km = C0147Km.I00;
        S6 s6 = S6.I00;
        return new KSerializer[]{c1558xF, c1558xF, c0147Km, c0147Km, s6, s6, s6, c1558xF};
    }

    @Override // kotlinx.serialization.KSerializer
    public final ChargeSession deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        int i = 0;
        String strI0I0OlIO = null;
        String strI0I0OlIO2 = null;
        String strI0I0OlIO3 = null;
        long jI0OolO = 0;
        long jI0OolO2 = 0;
        double dI0l0o = 0.0d;
        double dI0l0o2 = 0.0d;
        double dI0l0o3 = 0.0d;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            switch (iI0Oo0O) {
                case -1:
                    z = false;
                    break;
                case 0:
                    strI0I0OlIO = h2I00.I0I0OlIO(serialDescriptor, 0);
                    i |= 1;
                    break;
                case 1:
                    strI0I0OlIO2 = h2I00.I0I0OlIO(serialDescriptor, 1);
                    i |= 2;
                    break;
                case 2:
                    jI0OolO = h2I00.I0OolO(serialDescriptor, 2);
                    i |= 4;
                    break;
                case 3:
                    jI0OolO2 = h2I00.I0OolO(serialDescriptor, 3);
                    i |= 8;
                    break;
                case 4:
                    dI0l0o = h2I00.I0l0o(serialDescriptor, 4);
                    i |= 16;
                    break;
                case 5:
                    dI0l0o2 = h2I00.I0l0o(serialDescriptor, 5);
                    i |= 32;
                    break;
                case 6:
                    dI0l0o3 = h2I00.I0l0o(serialDescriptor, 6);
                    i |= 64;
                    break;
                case 7:
                    strI0I0OlIO3 = h2I00.I0I0OlIO(serialDescriptor, 7);
                    i |= 128;
                    break;
                default:
                    throw new C0143Ki(iI0Oo0O);
            }
        }
        h2I00.I000(serialDescriptor);
        return new ChargeSession(i, strI0I0OlIO, strI0I0OlIO2, jI0OolO, jI0OolO2, dI0l0o, dI0l0o2, dI0l0o3, strI0I0OlIO3, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, ChargeSession chargeSession) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(chargeSession, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        ChargeSession.write$Self$app_release(chargeSession, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
