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
import o0.oI001Ill;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class QueryCalibrationBody$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final QueryCalibrationBody$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        QueryCalibrationBody$$serializer queryCalibrationBody$$serializer = new QueryCalibrationBody$$serializer();
        INSTANCE = queryCalibrationBody$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.QueryCalibrationBody", queryCalibrationBody$$serializer, 5);
        zv.I0O("personalizedData", true);
        zv.I0O("phoneBrand", true);
        zv.I0O("phoneModel", true);
        zv.I0O("vin", false);
        zv.I0O("commonSensitivityData", true);
        descriptor = zv;
    }

    private QueryCalibrationBody$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        C1558xF c1558xF = C1558xF.I00;
        return new KSerializer[]{c1558xF, c1558xF, c1558xF, c1558xF, oI001Ill.I00};
    }

    @Override // kotlinx.serialization.KSerializer
    public final QueryCalibrationBody deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        int i = 0;
        boolean zI00oOIl = false;
        String strI0I0OlIO = null;
        String strI0I0OlIO2 = null;
        String strI0I0OlIO3 = null;
        String strI0I0OlIO4 = null;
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
            } else if (iI0Oo0O == 2) {
                strI0I0OlIO3 = h2I00.I0I0OlIO(serialDescriptor, 2);
                i |= 4;
            } else if (iI0Oo0O == 3) {
                strI0I0OlIO4 = h2I00.I0I0OlIO(serialDescriptor, 3);
                i |= 8;
            } else {
                if (iI0Oo0O != 4) {
                    throw new C0143Ki(iI0Oo0O);
                }
                zI00oOIl = h2I00.I00oOIl(serialDescriptor, 4);
                i |= 16;
            }
        }
        h2I00.I000(serialDescriptor);
        return new QueryCalibrationBody(i, strI0I0OlIO, strI0I0OlIO2, strI0I0OlIO3, strI0I0OlIO4, zI00oOIl, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, QueryCalibrationBody queryCalibrationBody) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(queryCalibrationBody, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        QueryCalibrationBody.write$Self$app_release(queryCalibrationBody, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
