package com.risingkey.app.data.model;

import java.util.List;
import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import kotlinx.serialization.encoding.Decoder;
import kotlinx.serialization.encoding.Encoder;
import o0.AbstractC0280Uh;
import o0.AbstractC1226qj;
import o0.C0143Ki;
import o0.C1558xF;
import o0.C1573xh;
import o0.H2;
import o0.I2;
import o0.IC;
import o0.InterfaceC0301Wc;
import o0.InterfaceC0322Xk;
import o0.InterfaceC0409b6;
import o0.Zv;
import o0.oI001Ill;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class SecurityVerifyReq$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final SecurityVerifyReq$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        SecurityVerifyReq$$serializer securityVerifyReq$$serializer = new SecurityVerifyReq$$serializer();
        INSTANCE = securityVerifyReq$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.SecurityVerifyReq", securityVerifyReq$$serializer, 7);
        zv.I0O("phone", false);
        zv.I0O("smsCode", false);
        zv.I0O("loginPath", true);
        zv.I0O("policyCodeList", true);
        zv.I0O("checked", true);
        zv.I0O("tenantUid", true);
        zv.I0O("vin", true);
        descriptor = zv;
    }

    private SecurityVerifyReq$$serializer() {
    }

    /* JADX WARN: Multi-variable type inference failed */
    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        InterfaceC0322Xk[] interfaceC0322XkArr = SecurityVerifyReq.$childSerializers;
        C1558xF c1558xF = C1558xF.I00;
        return new KSerializer[]{c1558xF, c1558xF, C1573xh.I00, interfaceC0322XkArr[3].getValue(), oI001Ill.I00, AbstractC1226qj.I10I101(c1558xF), AbstractC1226qj.I10I101(c1558xF)};
    }

    @Override // kotlinx.serialization.KSerializer
    public final SecurityVerifyReq deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        InterfaceC0322Xk[] interfaceC0322XkArr = SecurityVerifyReq.$childSerializers;
        int i = 0;
        int iI0looI = 0;
        boolean zI00oOIl = false;
        String strI0I0OlIO = null;
        String strI0I0OlIO2 = null;
        List list = null;
        String str = null;
        String str2 = null;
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
                    iI0looI = h2I00.I0looI(serialDescriptor, 2);
                    i |= 4;
                    break;
                case 3:
                    list = (List) h2I00.I0l1oI0(serialDescriptor, 3, (KSerializer) interfaceC0322XkArr[3].getValue(), list);
                    i |= 8;
                    break;
                case 4:
                    zI00oOIl = h2I00.I00oOIl(serialDescriptor, 4);
                    i |= 16;
                    break;
                case 5:
                    str = (String) h2I00.I0OooI11(serialDescriptor, 5, C1558xF.I00, str);
                    i |= 32;
                    break;
                case 6:
                    str2 = (String) h2I00.I0OooI11(serialDescriptor, 6, C1558xF.I00, str2);
                    i |= 64;
                    break;
                default:
                    throw new C0143Ki(iI0Oo0O);
            }
        }
        h2I00.I000(serialDescriptor);
        return new SecurityVerifyReq(i, strI0I0OlIO, strI0I0OlIO2, iI0looI, list, zI00oOIl, str, str2, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, SecurityVerifyReq securityVerifyReq) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(securityVerifyReq, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        SecurityVerifyReq.write$Self$app_release(securityVerifyReq, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
