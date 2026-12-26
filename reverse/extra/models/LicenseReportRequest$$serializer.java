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
import org.bouncycastle.pqc.crypto.newhope.NewHope;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class LicenseReportRequest$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final LicenseReportRequest$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        LicenseReportRequest$$serializer licenseReportRequest$$serializer = new LicenseReportRequest$$serializer();
        INSTANCE = licenseReportRequest$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.LicenseReportRequest", licenseReportRequest$$serializer, 14);
        zv.I0O("phone", false);
        zv.I0O("vin", true);
        zv.I0O("vehicleName", true);
        zv.I0O("deviceId", true);
        zv.I0O("deviceModel", true);
        zv.I0O("androidVersion", true);
        zv.I0O("appVersion", true);
        zv.I0O("event", true);
        zv.I0O("bleKeySynced", true);
        zv.I0O("bleBonded", true);
        zv.I0O("bleAuthenticated", true);
        zv.I0O("companionAssociated", true);
        zv.I0O("batteryOptIgnored", true);
        zv.I0O("bleLastStatus", true);
        descriptor = zv;
    }

    private LicenseReportRequest$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        C1558xF c1558xF = C1558xF.I00;
        oI001Ill oi001ill = oI001Ill.I00;
        return new KSerializer[]{c1558xF, c1558xF, c1558xF, c1558xF, c1558xF, c1558xF, c1558xF, c1558xF, oi001ill, oi001ill, oi001ill, oi001ill, oi001ill, c1558xF};
    }

    @Override // kotlinx.serialization.KSerializer
    public final LicenseReportRequest deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        int i = 0;
        boolean zI00oOIl = false;
        boolean zI00oOIl2 = false;
        boolean zI00oOIl3 = false;
        boolean zI00oOIl4 = false;
        boolean zI00oOIl5 = false;
        String strI0I0OlIO = null;
        String strI0I0OlIO2 = null;
        String strI0I0OlIO3 = null;
        String strI0I0OlIO4 = null;
        String strI0I0OlIO5 = null;
        String strI0I0OlIO6 = null;
        String strI0I0OlIO7 = null;
        String strI0I0OlIO8 = null;
        String strI0I0OlIO9 = null;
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
                    zI00oOIl = h2I00.I00oOIl(serialDescriptor, 8);
                    i |= 256;
                    break;
                case 9:
                    zI00oOIl2 = h2I00.I00oOIl(serialDescriptor, 9);
                    i |= 512;
                    break;
                case 10:
                    zI00oOIl3 = h2I00.I00oOIl(serialDescriptor, 10);
                    i |= 1024;
                    break;
                case 11:
                    zI00oOIl4 = h2I00.I00oOIl(serialDescriptor, 11);
                    i |= NewHope.SENDB_BYTES;
                    break;
                case 12:
                    zI00oOIl5 = h2I00.I00oOIl(serialDescriptor, 12);
                    i |= 4096;
                    break;
                case 13:
                    strI0I0OlIO9 = h2I00.I0I0OlIO(serialDescriptor, 13);
                    i |= 8192;
                    break;
                default:
                    throw new C0143Ki(iI0Oo0O);
            }
        }
        h2I00.I000(serialDescriptor);
        return new LicenseReportRequest(i, strI0I0OlIO, strI0I0OlIO2, strI0I0OlIO3, strI0I0OlIO4, strI0I0OlIO5, strI0I0OlIO6, strI0I0OlIO7, strI0I0OlIO8, zI00oOIl, zI00oOIl2, zI00oOIl3, zI00oOIl4, zI00oOIl5, strI0I0OlIO9, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, LicenseReportRequest licenseReportRequest) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(licenseReportRequest, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        LicenseReportRequest.write$Self$app_release(licenseReportRequest, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
