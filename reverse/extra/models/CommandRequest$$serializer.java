package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import kotlinx.serialization.encoding.Decoder;
import kotlinx.serialization.encoding.Encoder;
import kotlinx.serialization.json.I001oI;
import o0.AbstractC0280Uh;
import o0.C0143Ki;
import o0.C0147Km;
import o0.C0255Si;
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
public /* synthetic */ class CommandRequest$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final CommandRequest$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        CommandRequest$$serializer commandRequest$$serializer = new CommandRequest$$serializer();
        INSTANCE = commandRequest$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.CommandRequest", commandRequest$$serializer, 4);
        zv.I0O("clientId", false);
        zv.I0O("timestamp", false);
        zv.I0O("application", false);
        zv.I0O("needSendMsg", true);
        descriptor = zv;
    }

    private CommandRequest$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        return new KSerializer[]{C1558xF.I00, C0147Km.I00, C0255Si.I00, C1573xh.I00};
    }

    @Override // kotlinx.serialization.KSerializer
    public final CommandRequest deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        int i = 0;
        int iI0looI = 0;
        String strI0I0OlIO = null;
        I001oI i001oI = null;
        long jI0OolO = 0;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            if (iI0Oo0O == -1) {
                z = false;
            } else if (iI0Oo0O == 0) {
                strI0I0OlIO = h2I00.I0I0OlIO(serialDescriptor, 0);
                i |= 1;
            } else if (iI0Oo0O == 1) {
                jI0OolO = h2I00.I0OolO(serialDescriptor, 1);
                i |= 2;
            } else if (iI0Oo0O == 2) {
                i001oI = (I001oI) h2I00.I0l1oI0(serialDescriptor, 2, C0255Si.I00, i001oI);
                i |= 4;
            } else {
                if (iI0Oo0O != 3) {
                    throw new C0143Ki(iI0Oo0O);
                }
                iI0looI = h2I00.I0looI(serialDescriptor, 3);
                i |= 8;
            }
        }
        h2I00.I000(serialDescriptor);
        return new CommandRequest(i, strI0I0OlIO, jI0OolO, i001oI, iI0looI, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, CommandRequest commandRequest) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(commandRequest, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        CommandRequest.write$Self$app_release(commandRequest, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
