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
import o0.S6;
import o0.Zv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class MileageSnapshot$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final MileageSnapshot$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        MileageSnapshot$$serializer mileageSnapshot$$serializer = new MileageSnapshot$$serializer();
        INSTANCE = mileageSnapshot$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.MileageSnapshot", mileageSnapshot$$serializer, 5);
        zv.I0O("timestampMs", false);
        zv.I0O("vin", false);
        zv.I0O("odometerKm", false);
        zv.I0O("socPercent", true);
        zv.I0O("rangeKm", true);
        descriptor = zv;
    }

    private MileageSnapshot$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        S6 s6 = S6.I00;
        return new KSerializer[]{C0147Km.I00, C1558xF.I00, s6, AbstractC1226qj.I10I101(s6), AbstractC1226qj.I10I101(s6)};
    }

    @Override // kotlinx.serialization.KSerializer
    public final MileageSnapshot deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        Double d = null;
        int i = 0;
        long jI0OolO = 0;
        Double d2 = null;
        String strI0I0OlIO = null;
        double dI0l0o = 0.0d;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            if (iI0Oo0O == -1) {
                z = false;
            } else if (iI0Oo0O == 0) {
                jI0OolO = h2I00.I0OolO(serialDescriptor, 0);
                i |= 1;
            } else if (iI0Oo0O == 1) {
                strI0I0OlIO = h2I00.I0I0OlIO(serialDescriptor, 1);
                i |= 2;
            } else if (iI0Oo0O == 2) {
                dI0l0o = h2I00.I0l0o(serialDescriptor, 2);
                i |= 4;
            } else if (iI0Oo0O == 3) {
                d = (Double) h2I00.I0OooI11(serialDescriptor, 3, S6.I00, d);
                i |= 8;
            } else {
                if (iI0Oo0O != 4) {
                    throw new C0143Ki(iI0Oo0O);
                }
                d2 = (Double) h2I00.I0OooI11(serialDescriptor, 4, S6.I00, d2);
                i |= 16;
            }
        }
        h2I00.I000(serialDescriptor);
        return new MileageSnapshot(i, jI0OolO, strI0I0OlIO, dI0l0o, d, d2, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, MileageSnapshot mileageSnapshot) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(mileageSnapshot, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        MileageSnapshot.write$Self$app_release(mileageSnapshot, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
