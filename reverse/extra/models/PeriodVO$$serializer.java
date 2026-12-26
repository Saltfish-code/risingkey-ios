package com.risingkey.app.data.model;

import java.util.List;
import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import kotlinx.serialization.encoding.Decoder;
import kotlinx.serialization.encoding.Encoder;
import o0.AbstractC0280Uh;
import o0.AbstractC1226qj;
import o0.C0143Ki;
import o0.C1573xh;
import o0.H2;
import o0.I2;
import o0.IC;
import o0.InterfaceC0301Wc;
import o0.InterfaceC0322Xk;
import o0.InterfaceC0409b6;
import o0.Zv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class PeriodVO$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final PeriodVO$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        PeriodVO$$serializer periodVO$$serializer = new PeriodVO$$serializer();
        INSTANCE = periodVO$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.PeriodVO", periodVO$$serializer, 4);
        zv.I0O("appointmentSwitch", true);
        zv.I0O("travelHour", true);
        zv.I0O("travelMinutes", true);
        zv.I0O("travelPeriod", true);
        descriptor = zv;
    }

    private PeriodVO$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        KSerializer kSerializerI10I101 = AbstractC1226qj.I10I101((KSerializer) PeriodVO.$childSerializers[3].getValue());
        C1573xh c1573xh = C1573xh.I00;
        return new KSerializer[]{c1573xh, c1573xh, c1573xh, kSerializerI10I101};
    }

    @Override // kotlinx.serialization.KSerializer
    public final PeriodVO deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        InterfaceC0322Xk[] interfaceC0322XkArr = PeriodVO.$childSerializers;
        int i = 0;
        int iI0looI = 0;
        int iI0looI2 = 0;
        int iI0looI3 = 0;
        List list = null;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            if (iI0Oo0O == -1) {
                z = false;
            } else if (iI0Oo0O == 0) {
                iI0looI = h2I00.I0looI(serialDescriptor, 0);
                i |= 1;
            } else if (iI0Oo0O == 1) {
                iI0looI2 = h2I00.I0looI(serialDescriptor, 1);
                i |= 2;
            } else if (iI0Oo0O == 2) {
                iI0looI3 = h2I00.I0looI(serialDescriptor, 2);
                i |= 4;
            } else {
                if (iI0Oo0O != 3) {
                    throw new C0143Ki(iI0Oo0O);
                }
                list = (List) h2I00.I0OooI11(serialDescriptor, 3, (KSerializer) interfaceC0322XkArr[3].getValue(), list);
                i |= 8;
            }
        }
        h2I00.I000(serialDescriptor);
        return new PeriodVO(i, iI0looI, iI0looI2, iI0looI3, list, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, PeriodVO periodVO) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(periodVO, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        PeriodVO.write$Self$app_release(periodVO, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
