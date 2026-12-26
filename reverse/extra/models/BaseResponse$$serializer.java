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
public /* synthetic */ class BaseResponse$$serializer<T> implements InterfaceC0301Wc {
    public static final int $stable = 8;
    private final SerialDescriptor descriptor;
    private final /* synthetic */ KSerializer typeSerial0;

    private BaseResponse$$serializer() {
        Zv zv = new Zv("com.risingkey.app.data.model.BaseResponse", this, 3);
        zv.I0O("code", true);
        zv.I0O("message", true);
        zv.I0O("data", true);
        this.descriptor = zv;
    }

    private final /* synthetic */ KSerializer getTypeSerial0() {
        return this.typeSerial0;
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        return new KSerializer[]{C1573xh.I00, AbstractC1226qj.I10I101(C1558xF.I00), AbstractC1226qj.I10I101(this.typeSerial0)};
    }

    @Override // kotlinx.serialization.KSerializer
    public final BaseResponse<T> deserialize(Decoder decoder) {
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = this.descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        int i = 0;
        int iI0looI = 0;
        String str = null;
        Object objI0OooI11 = null;
        boolean z = true;
        while (z) {
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            if (iI0Oo0O == -1) {
                z = false;
            } else if (iI0Oo0O == 0) {
                iI0looI = h2I00.I0looI(serialDescriptor, 0);
                i |= 1;
            } else if (iI0Oo0O == 1) {
                str = (String) h2I00.I0OooI11(serialDescriptor, 1, C1558xF.I00, str);
                i |= 2;
            } else {
                if (iI0Oo0O != 2) {
                    throw new C0143Ki(iI0Oo0O);
                }
                objI0OooI11 = h2I00.I0OooI11(serialDescriptor, 2, this.typeSerial0, objI0OooI11);
                i |= 4;
            }
        }
        h2I00.I000(serialDescriptor);
        return new BaseResponse<>(i, iI0looI, str, objI0OooI11, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return this.descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, BaseResponse<T> baseResponse) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(baseResponse, "value");
        SerialDescriptor serialDescriptor = this.descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        BaseResponse.write$Self$app_release(baseResponse, i2I00, serialDescriptor, this.typeSerial0);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] typeParametersSerializers() {
        return new KSerializer[]{this.typeSerial0};
    }

    /* JADX WARN: 'this' call moved to the top of the method (can break code semantics) */
    public BaseResponse$$serializer(KSerializer kSerializer) {
        this();
        AbstractC0280Uh.I0O(kSerializer, "typeSerial0");
        this.typeSerial0 = kSerializer;
    }
}
