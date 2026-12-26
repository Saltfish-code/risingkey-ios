package com.risingkey.app.data.model;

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
import o0.InterfaceC0409b6;
import o0.Zv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class CommandState$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final CommandState$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        CommandState$$serializer commandState$$serializer = new CommandState$$serializer();
        INSTANCE = commandState$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.CommandState", commandState$$serializer, 6);
        zv.I0O("identify", true);
        zv.I0O("identifyCode", true);
        zv.I0O("constraint", true);
        zv.I0O("controlResult", true);
        zv.I0O("isOnline", true);
        zv.I0O("sim", true);
        descriptor = zv;
    }

    private CommandState$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        KSerializer kSerializerI10I101 = AbstractC1226qj.I10I101(C1558xF.I00);
        KSerializer kSerializerI10I102 = AbstractC1226qj.I10I101(C1573xh.I00);
        CState$$serializer cState$$serializer = CState$$serializer.INSTANCE;
        return new KSerializer[]{kSerializerI10I101, kSerializerI10I102, AbstractC1226qj.I10I101(cState$$serializer), AbstractC1226qj.I10I101(cState$$serializer), AbstractC1226qj.I10I101(cState$$serializer), AbstractC1226qj.I10I101(cState$$serializer)};
    }

    @Override // kotlinx.serialization.KSerializer
    public final CommandState deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        int i = 0;
        String str = null;
        Integer num = null;
        CState cState = null;
        CState cState2 = null;
        CState cState3 = null;
        CState cState4 = null;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            switch (iI0Oo0O) {
                case -1:
                    z = false;
                    break;
                case 0:
                    str = (String) h2I00.I0OooI11(serialDescriptor, 0, C1558xF.I00, str);
                    i |= 1;
                    break;
                case 1:
                    num = (Integer) h2I00.I0OooI11(serialDescriptor, 1, C1573xh.I00, num);
                    i |= 2;
                    break;
                case 2:
                    cState = (CState) h2I00.I0OooI11(serialDescriptor, 2, CState$$serializer.INSTANCE, cState);
                    i |= 4;
                    break;
                case 3:
                    cState2 = (CState) h2I00.I0OooI11(serialDescriptor, 3, CState$$serializer.INSTANCE, cState2);
                    i |= 8;
                    break;
                case 4:
                    cState3 = (CState) h2I00.I0OooI11(serialDescriptor, 4, CState$$serializer.INSTANCE, cState3);
                    i |= 16;
                    break;
                case 5:
                    cState4 = (CState) h2I00.I0OooI11(serialDescriptor, 5, CState$$serializer.INSTANCE, cState4);
                    i |= 32;
                    break;
                default:
                    throw new C0143Ki(iI0Oo0O);
            }
        }
        h2I00.I000(serialDescriptor);
        return new CommandState(i, str, num, cState, cState2, cState3, cState4, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, CommandState commandState) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(commandState, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        CommandState.write$Self$app_release(commandState, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
