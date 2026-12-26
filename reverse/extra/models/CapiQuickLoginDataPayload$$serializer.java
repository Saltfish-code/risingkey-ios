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
import org.bouncycastle.pqc.crypto.newhope.NewHope;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class CapiQuickLoginDataPayload$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final CapiQuickLoginDataPayload$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        CapiQuickLoginDataPayload$$serializer capiQuickLoginDataPayload$$serializer = new CapiQuickLoginDataPayload$$serializer();
        INSTANCE = capiQuickLoginDataPayload$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.CapiQuickLoginDataPayload", capiQuickLoginDataPayload$$serializer, 14);
        zv.I0O("appPlatform", true);
        zv.I0O("appType", true);
        zv.I0O("app_version", true);
        zv.I0O("deviceId", false);
        zv.I0O("mobile_brand", false);
        zv.I0O("mobile_type", false);
        zv.I0O("os_version", false);
        zv.I0O("phone", false);
        zv.I0O("phoneName", false);
        zv.I0O("platformType", true);
        zv.I0O("sid", true);
        zv.I0O("userInfo", true);
        zv.I0O("uuid", false);
        zv.I0O("vcode", false);
        descriptor = zv;
    }

    private CapiQuickLoginDataPayload$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        C1558xF c1558xF = C1558xF.I00;
        return new KSerializer[]{c1558xF, c1558xF, c1558xF, c1558xF, c1558xF, c1558xF, c1558xF, c1558xF, c1558xF, c1558xF, c1558xF, c1558xF, c1558xF, c1558xF};
    }

    @Override // kotlinx.serialization.KSerializer
    public final CapiQuickLoginDataPayload deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        int i = 0;
        String strI0I0OlIO = null;
        String strI0I0OlIO2 = null;
        String strI0I0OlIO3 = null;
        String strI0I0OlIO4 = null;
        String strI0I0OlIO5 = null;
        String strI0I0OlIO6 = null;
        String strI0I0OlIO7 = null;
        String strI0I0OlIO8 = null;
        String strI0I0OlIO9 = null;
        String strI0I0OlIO10 = null;
        String strI0I0OlIO11 = null;
        String strI0I0OlIO12 = null;
        String strI0I0OlIO13 = null;
        String strI0I0OlIO14 = null;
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
                    strI0I0OlIO3 = h2I00.I0I0OlIO(serialDescriptor, 2);
                    i |= 4;
                    break;
                case 3:
                    strI0I0OlIO4 = h2I00.I0I0OlIO(serialDescriptor, 3);
                    i |= 8;
                    break;
                case 4:
                    strI0I0OlIO5 = h2I00.I0I0OlIO(serialDescriptor, 4);
                    i |= 16;
                    break;
                case 5:
                    strI0I0OlIO6 = h2I00.I0I0OlIO(serialDescriptor, 5);
                    i |= 32;
                    break;
                case 6:
                    strI0I0OlIO7 = h2I00.I0I0OlIO(serialDescriptor, 6);
                    i |= 64;
                    break;
                case 7:
                    strI0I0OlIO8 = h2I00.I0I0OlIO(serialDescriptor, 7);
                    i |= 128;
                    break;
                case 8:
                    strI0I0OlIO9 = h2I00.I0I0OlIO(serialDescriptor, 8);
                    i |= 256;
                    break;
                case 9:
                    strI0I0OlIO10 = h2I00.I0I0OlIO(serialDescriptor, 9);
                    i |= 512;
                    break;
                case 10:
                    strI0I0OlIO11 = h2I00.I0I0OlIO(serialDescriptor, 10);
                    i |= 1024;
                    break;
                case 11:
                    strI0I0OlIO12 = h2I00.I0I0OlIO(serialDescriptor, 11);
                    i |= NewHope.SENDB_BYTES;
                    break;
                case 12:
                    strI0I0OlIO13 = h2I00.I0I0OlIO(serialDescriptor, 12);
                    i |= 4096;
                    break;
                case 13:
                    strI0I0OlIO14 = h2I00.I0I0OlIO(serialDescriptor, 13);
                    i |= 8192;
                    break;
                default:
                    throw new C0143Ki(iI0Oo0O);
            }
        }
        h2I00.I000(serialDescriptor);
        return new CapiQuickLoginDataPayload(i, strI0I0OlIO, strI0I0OlIO2, strI0I0OlIO3, strI0I0OlIO4, strI0I0OlIO5, strI0I0OlIO6, strI0I0OlIO7, strI0I0OlIO8, strI0I0OlIO9, strI0I0OlIO10, strI0I0OlIO11, strI0I0OlIO12, strI0I0OlIO13, strI0I0OlIO14, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, CapiQuickLoginDataPayload capiQuickLoginDataPayload) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(capiQuickLoginDataPayload, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        CapiQuickLoginDataPayload.write$Self$app_release(capiQuickLoginDataPayload, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
