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
import org.bouncycastle.pqc.crypto.newhope.NewHope;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class CalibrationAuxiliaryItem$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final CalibrationAuxiliaryItem$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        CalibrationAuxiliaryItem$$serializer calibrationAuxiliaryItem$$serializer = new CalibrationAuxiliaryItem$$serializer();
        INSTANCE = calibrationAuxiliaryItem$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.CalibrationAuxiliaryItem", calibrationAuxiliaryItem$$serializer, 12);
        zv.I0O("bleMac", true);
        zv.I0O("cardAtc", true);
        zv.I0O("signature", true);
        zv.I0O("auxiliaryInfoHex", true);
        zv.I0O("calibrationData", true);
        zv.I0O("calibrationLen", true);
        zv.I0O("personalizedData", true);
        zv.I0O("phoneModel", true);
        zv.I0O("phoneBrand", true);
        zv.I0O("calibrationDataSupp", true);
        zv.I0O("signatureSupp", true);
        zv.I0O("sensitivityLevel", true);
        descriptor = zv;
    }

    private CalibrationAuxiliaryItem$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        C1558xF c1558xF = C1558xF.I00;
        return new KSerializer[]{AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF)};
    }

    @Override // kotlinx.serialization.KSerializer
    public final CalibrationAuxiliaryItem deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        String str = null;
        String str2 = null;
        String str3 = null;
        String str4 = null;
        String str5 = null;
        String str6 = null;
        String str7 = null;
        String str8 = null;
        String str9 = null;
        String str10 = null;
        String str11 = null;
        String str12 = null;
        int i = 0;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            switch (iI0Oo0O) {
                case -1:
                    z = false;
                    i = i;
                    continue;
                case 0:
                    str4 = (String) h2I00.I0OooI11(serialDescriptor, 0, C1558xF.I00, str4);
                    i |= 1;
                    continue;
                case 1:
                    str5 = (String) h2I00.I0OooI11(serialDescriptor, 1, C1558xF.I00, str5);
                    i |= 2;
                    break;
                case 2:
                    str6 = (String) h2I00.I0OooI11(serialDescriptor, 2, C1558xF.I00, str6);
                    i |= 4;
                    break;
                case 3:
                    str7 = (String) h2I00.I0OooI11(serialDescriptor, 3, C1558xF.I00, str7);
                    i |= 8;
                    break;
                case 4:
                    str8 = (String) h2I00.I0OooI11(serialDescriptor, 4, C1558xF.I00, str8);
                    i |= 16;
                    break;
                case 5:
                    str9 = (String) h2I00.I0OooI11(serialDescriptor, 5, C1558xF.I00, str9);
                    i |= 32;
                    break;
                case 6:
                    str10 = (String) h2I00.I0OooI11(serialDescriptor, 6, C1558xF.I00, str10);
                    i |= 64;
                    break;
                case 7:
                    str11 = (String) h2I00.I0OooI11(serialDescriptor, 7, C1558xF.I00, str11);
                    i |= 128;
                    break;
                case 8:
                    str12 = (String) h2I00.I0OooI11(serialDescriptor, 8, C1558xF.I00, str12);
                    i |= 256;
                    break;
                case 9:
                    str = (String) h2I00.I0OooI11(serialDescriptor, 9, C1558xF.I00, str);
                    i |= 512;
                    break;
                case 10:
                    str2 = (String) h2I00.I0OooI11(serialDescriptor, 10, C1558xF.I00, str2);
                    i |= 1024;
                    break;
                case 11:
                    str3 = (String) h2I00.I0OooI11(serialDescriptor, 11, C1558xF.I00, str3);
                    i |= NewHope.SENDB_BYTES;
                    break;
                default:
                    throw new C0143Ki(iI0Oo0O);
            }
            str4 = str4;
        }
        h2I00.I000(serialDescriptor);
        return new CalibrationAuxiliaryItem(i, str4, str5, str6, str7, str8, str9, str10, str11, str12, str, str2, str3, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, CalibrationAuxiliaryItem calibrationAuxiliaryItem) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(calibrationAuxiliaryItem, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        CalibrationAuxiliaryItem.write$Self$app_release(calibrationAuxiliaryItem, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
