package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import kotlinx.serialization.encoding.Decoder;
import kotlinx.serialization.encoding.Encoder;
import o0.AbstractC0280Uh;
import o0.AbstractC1226qj;
import o0.C0143Ki;
import o0.C0147Km;
import o0.C1573xh;
import o0.H2;
import o0.I2;
import o0.IC;
import o0.InterfaceC0301Wc;
import o0.InterfaceC0409b6;
import o0.S6;
import o0.Zv;
import org.bouncycastle.iana.AEADAlgorithm;
import org.bouncycastle.pqc.crypto.newhope.NewHope;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@InterfaceC0409b6
public /* synthetic */ class VehicleInfoPeriod$$serializer implements InterfaceC0301Wc {
    public static final int $stable;
    public static final VehicleInfoPeriod$$serializer INSTANCE;
    private static final SerialDescriptor descriptor;

    static {
        VehicleInfoPeriod$$serializer vehicleInfoPeriod$$serializer = new VehicleInfoPeriod$$serializer();
        INSTANCE = vehicleInfoPeriod$$serializer;
        $stable = 8;
        Zv zv = new Zv("com.risingkey.app.data.model.VehicleInfoPeriod", vehicleInfoPeriod$$serializer, 36);
        zv.I0O("BMSPackSOC", true);
        zv.I0O("BMSPackSOCDsp", true);
        zv.I0O("BMSPackSOH", true);
        zv.I0O("BMSPackCrnt", true);
        zv.I0O("BMSPackVol", true);
        zv.I0O("IMCUVehElecRng", true);
        zv.I0O("IMCUChrgngEstdElecRng", true);
        zv.I0O("IMCUDschrgngEstdElecRng", true);
        zv.I0O("VehOdo", true);
        zv.I0O("VehSpeed", true);
        zv.I0O("ACInCarTemperature", true);
        zv.I0O("OutsideCarTemperature", true);
        zv.I0O("FrontLeftWindowPosition", true);
        zv.I0O("FrontRightWindowPosition", true);
        zv.I0O("RearLeftWindowPosition", true);
        zv.I0O("RearRightWindowPosition", true);
        zv.I0O("FrontLeftTirePressure", true);
        zv.I0O("FrontRightTirePressure", true);
        zv.I0O("RearLeftTirePressure", true);
        zv.I0O("RearRightTirePressure", true);
        zv.I0O("FLTireTem", true);
        zv.I0O("FRTireTem", true);
        zv.I0O("RLTireTem", true);
        zv.I0O("RRTireTem", true);
        zv.I0O("ChargingRemainTime", true);
        zv.I0O("DisChargingRemainTime", true);
        zv.I0O("ChrgngAddedElecRng", true);
        zv.I0O("ElecConsumePer100Km", true);
        zv.I0O("ElecConsumeRunninig", true);
        zv.I0O("ElecConsumeRunning", true);
        zv.I0O("BattSOC", true);
        zv.I0O("BattVoltage", true);
        zv.I0O("latitude", true);
        zv.I0O("longitude", true);
        zv.I0O("CoOdntSysFmt", true);
        zv.I0O("EventTime", true);
        descriptor = zv;
    }

    private VehicleInfoPeriod$$serializer() {
    }

    @Override // o0.InterfaceC0301Wc
    public final KSerializer[] childSerializers() {
        S6 s6 = S6.I00;
        KSerializer kSerializerI10I101 = AbstractC1226qj.I10I101(s6);
        KSerializer kSerializerI10I102 = AbstractC1226qj.I10I101(s6);
        KSerializer kSerializerI10I103 = AbstractC1226qj.I10I101(s6);
        KSerializer kSerializerI10I104 = AbstractC1226qj.I10I101(s6);
        KSerializer kSerializerI10I105 = AbstractC1226qj.I10I101(s6);
        KSerializer kSerializerI10I106 = AbstractC1226qj.I10I101(s6);
        KSerializer kSerializerI10I107 = AbstractC1226qj.I10I101(s6);
        KSerializer kSerializerI10I108 = AbstractC1226qj.I10I101(s6);
        KSerializer kSerializerI10I109 = AbstractC1226qj.I10I101(s6);
        KSerializer kSerializerI10I1010 = AbstractC1226qj.I10I101(s6);
        KSerializer kSerializerI10I1011 = AbstractC1226qj.I10I101(s6);
        KSerializer kSerializerI10I1012 = AbstractC1226qj.I10I101(s6);
        KSerializer kSerializerI10I1013 = AbstractC1226qj.I10I101(s6);
        KSerializer kSerializerI10I1014 = AbstractC1226qj.I10I101(s6);
        KSerializer kSerializerI10I1015 = AbstractC1226qj.I10I101(s6);
        KSerializer kSerializerI10I1016 = AbstractC1226qj.I10I101(s6);
        C0147Km c0147Km = C0147Km.I00;
        return new KSerializer[]{kSerializerI10I101, kSerializerI10I102, kSerializerI10I103, kSerializerI10I104, kSerializerI10I105, kSerializerI10I106, kSerializerI10I107, kSerializerI10I108, kSerializerI10I109, kSerializerI10I1010, kSerializerI10I1011, kSerializerI10I1012, kSerializerI10I1013, kSerializerI10I1014, kSerializerI10I1015, kSerializerI10I1016, AbstractC1226qj.I10I101(c0147Km), AbstractC1226qj.I10I101(c0147Km), AbstractC1226qj.I10I101(c0147Km), AbstractC1226qj.I10I101(c0147Km), AbstractC1226qj.I10I101(s6), AbstractC1226qj.I10I101(s6), AbstractC1226qj.I10I101(s6), AbstractC1226qj.I10I101(s6), AbstractC1226qj.I10I101(s6), AbstractC1226qj.I10I101(s6), AbstractC1226qj.I10I101(s6), AbstractC1226qj.I10I101(s6), AbstractC1226qj.I10I101(s6), AbstractC1226qj.I10I101(s6), AbstractC1226qj.I10I101(s6), AbstractC1226qj.I10I101(s6), AbstractC1226qj.I10I101(s6), AbstractC1226qj.I10I101(s6), AbstractC1226qj.I10I101(C1573xh.I00), AbstractC1226qj.I10I101(c0147Km)};
    }

    @Override // kotlinx.serialization.KSerializer
    public final VehicleInfoPeriod deserialize(Decoder decoder) {
        int i;
        int i2;
        int i3;
        int i4;
        AbstractC0280Uh.I0O(decoder, "decoder");
        SerialDescriptor serialDescriptor = descriptor;
        H2 h2I00 = decoder.I00(serialDescriptor);
        Double d = null;
        Double d2 = null;
        Double d3 = null;
        Double d4 = null;
        Double d5 = null;
        Double d6 = null;
        Double d7 = null;
        Double d8 = null;
        Double d9 = null;
        Double d10 = null;
        Double d11 = null;
        Integer num = null;
        Long l = null;
        Double d12 = null;
        Double d13 = null;
        Double d14 = null;
        Double d15 = null;
        Double d16 = null;
        Double d17 = null;
        Double d18 = null;
        Double d19 = null;
        Double d20 = null;
        Double d21 = null;
        Double d22 = null;
        Double d23 = null;
        Double d24 = null;
        Double d25 = null;
        Double d26 = null;
        Double d27 = null;
        Long l2 = null;
        Long l3 = null;
        Long l4 = null;
        Long l5 = null;
        Double d28 = null;
        Double d29 = null;
        Double d30 = null;
        int i5 = 0;
        boolean z = true;
        int i6 = 0;
        while (z) {
            int i7 = i5;
            int iI0Oo0O = h2I00.I0Oo0O(serialDescriptor);
            switch (iI0Oo0O) {
                case -1:
                    z = false;
                    d13 = d13;
                    i = i7;
                    d12 = d12;
                    d2 = d2;
                    i5 = i;
                    d3 = d3;
                    break;
                case 0:
                    d12 = (Double) h2I00.I0OooI11(serialDescriptor, 0, S6.I00, d12);
                    d = d;
                    d13 = d13;
                    i = i7 | 1;
                    d2 = d2;
                    i5 = i;
                    d3 = d3;
                    break;
                case 1:
                    d3 = d3;
                    i = i7 | 2;
                    d14 = d14;
                    d2 = d2;
                    d13 = (Double) h2I00.I0OooI11(serialDescriptor, 1, S6.I00, d13);
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 2:
                    i2 = i7 | 4;
                    d14 = (Double) h2I00.I0OooI11(serialDescriptor, 2, S6.I00, d14);
                    i = i2;
                    d2 = d2;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 3:
                    i2 = i7 | 8;
                    d15 = (Double) h2I00.I0OooI11(serialDescriptor, 3, S6.I00, d15);
                    i = i2;
                    d2 = d2;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 4:
                    i2 = i7 | 16;
                    d16 = (Double) h2I00.I0OooI11(serialDescriptor, 4, S6.I00, d16);
                    i = i2;
                    d2 = d2;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 5:
                    i2 = i7 | 32;
                    d17 = (Double) h2I00.I0OooI11(serialDescriptor, 5, S6.I00, d17);
                    i = i2;
                    d2 = d2;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 6:
                    i2 = i7 | 64;
                    d18 = (Double) h2I00.I0OooI11(serialDescriptor, 6, S6.I00, d18);
                    i = i2;
                    d2 = d2;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 7:
                    i2 = i7 | 128;
                    d19 = (Double) h2I00.I0OooI11(serialDescriptor, 7, S6.I00, d19);
                    i = i2;
                    d2 = d2;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 8:
                    i2 = i7 | 256;
                    d20 = (Double) h2I00.I0OooI11(serialDescriptor, 8, S6.I00, d20);
                    i = i2;
                    d2 = d2;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 9:
                    i2 = i7 | 512;
                    d21 = (Double) h2I00.I0OooI11(serialDescriptor, 9, S6.I00, d21);
                    i = i2;
                    d2 = d2;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 10:
                    i2 = i7 | 1024;
                    d22 = (Double) h2I00.I0OooI11(serialDescriptor, 10, S6.I00, d22);
                    i = i2;
                    d2 = d2;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 11:
                    Double d31 = (Double) h2I00.I0OooI11(serialDescriptor, 11, S6.I00, d23);
                    i2 = i7 | NewHope.SENDB_BYTES;
                    d23 = d31;
                    i = i2;
                    d2 = d2;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 12:
                    i2 = i7 | 4096;
                    d24 = (Double) h2I00.I0OooI11(serialDescriptor, 12, S6.I00, d24);
                    i = i2;
                    d2 = d2;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 13:
                    i2 = i7 | 8192;
                    d25 = (Double) h2I00.I0OooI11(serialDescriptor, 13, S6.I00, d25);
                    i = i2;
                    d2 = d2;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 14:
                    d3 = d3;
                    i3 = i7 | 16384;
                    d26 = (Double) h2I00.I0OooI11(serialDescriptor, 14, S6.I00, d26);
                    i = i3;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case AEADAlgorithm.AEAD_AES_SIV_CMAC_256 /* 15 */:
                    d3 = d3;
                    i3 = i7 | 32768;
                    d27 = (Double) h2I00.I0OooI11(serialDescriptor, 15, S6.I00, d27);
                    i = i3;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 16:
                    d3 = d3;
                    i3 = i7 | 65536;
                    l2 = (Long) h2I00.I0OooI11(serialDescriptor, 16, C0147Km.I00, l2);
                    i = i3;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 17:
                    d3 = d3;
                    i3 = i7 | 131072;
                    l3 = (Long) h2I00.I0OooI11(serialDescriptor, 17, C0147Km.I00, l3);
                    i = i3;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 18:
                    d3 = d3;
                    i3 = i7 | 262144;
                    l4 = (Long) h2I00.I0OooI11(serialDescriptor, 18, C0147Km.I00, l4);
                    i = i3;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 19:
                    d3 = d3;
                    i3 = i7 | 524288;
                    l5 = (Long) h2I00.I0OooI11(serialDescriptor, 19, C0147Km.I00, l5);
                    i = i3;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 20:
                    d3 = d3;
                    i3 = i7 | 1048576;
                    d28 = (Double) h2I00.I0OooI11(serialDescriptor, 20, S6.I00, d28);
                    i = i3;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 21:
                    d3 = d3;
                    i3 = i7 | 2097152;
                    d29 = (Double) h2I00.I0OooI11(serialDescriptor, 21, S6.I00, d29);
                    i = i3;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 22:
                    d3 = d3;
                    i3 = i7 | 4194304;
                    d30 = (Double) h2I00.I0OooI11(serialDescriptor, 22, S6.I00, d30);
                    i = i3;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 23:
                    i3 = i7 | 8388608;
                    d3 = (Double) h2I00.I0OooI11(serialDescriptor, 23, S6.I00, d3);
                    i = i3;
                    d = d;
                    i5 = i;
                    d3 = d3;
                    break;
                case 24:
                    d3 = d3;
                    i = i7 | 16777216;
                    d4 = (Double) h2I00.I0OooI11(serialDescriptor, 24, S6.I00, d4);
                    i5 = i;
                    d3 = d3;
                    break;
                case 25:
                    d3 = d3;
                    i = i7 | 33554432;
                    d5 = (Double) h2I00.I0OooI11(serialDescriptor, 25, S6.I00, d5);
                    i5 = i;
                    d3 = d3;
                    break;
                case 26:
                    d2 = (Double) h2I00.I0OooI11(serialDescriptor, 26, S6.I00, d2);
                    i4 = 67108864;
                    i = i7 | i4;
                    i5 = i;
                    d3 = d3;
                    break;
                case 27:
                    d = (Double) h2I00.I0OooI11(serialDescriptor, 27, S6.I00, d);
                    i4 = 134217728;
                    i = i7 | i4;
                    i5 = i;
                    d3 = d3;
                    break;
                case 28:
                    d3 = d3;
                    i = i7 | 268435456;
                    d6 = (Double) h2I00.I0OooI11(serialDescriptor, 28, S6.I00, d6);
                    i5 = i;
                    d3 = d3;
                    break;
                case 29:
                    d3 = d3;
                    i = i7 | 536870912;
                    d7 = (Double) h2I00.I0OooI11(serialDescriptor, 29, S6.I00, d7);
                    i5 = i;
                    d3 = d3;
                    break;
                case 30:
                    d3 = d3;
                    i = i7 | 1073741824;
                    d8 = (Double) h2I00.I0OooI11(serialDescriptor, 30, S6.I00, d8);
                    i5 = i;
                    d3 = d3;
                    break;
                case 31:
                    d3 = d3;
                    i = i7 | Integer.MIN_VALUE;
                    d9 = (Double) h2I00.I0OooI11(serialDescriptor, 31, S6.I00, d9);
                    i5 = i;
                    d3 = d3;
                    break;
                case 32:
                    i6 |= 1;
                    d10 = (Double) h2I00.I0OooI11(serialDescriptor, 32, S6.I00, d10);
                    i = i7;
                    i5 = i;
                    d3 = d3;
                    break;
                case 33:
                    i6 |= 2;
                    d11 = (Double) h2I00.I0OooI11(serialDescriptor, 33, S6.I00, d11);
                    i = i7;
                    i5 = i;
                    d3 = d3;
                    break;
                case 34:
                    i6 |= 4;
                    num = (Integer) h2I00.I0OooI11(serialDescriptor, 34, C1573xh.I00, num);
                    i = i7;
                    i5 = i;
                    d3 = d3;
                    break;
                case 35:
                    i6 |= 8;
                    l = (Long) h2I00.I0OooI11(serialDescriptor, 35, C0147Km.I00, l);
                    i = i7;
                    i5 = i;
                    d3 = d3;
                    break;
                default:
                    throw new C0143Ki(iI0Oo0O);
            }
        }
        Double d32 = d;
        Double d33 = d2;
        Double d34 = d3;
        int i8 = i5;
        h2I00.I000(serialDescriptor);
        Double d35 = d21;
        Long l6 = l3;
        Double d36 = d5;
        return new VehicleInfoPeriod(i8, i6, d12, d13, d14, d15, d16, d17, d18, d19, d20, d35, d22, d23, d24, d25, d26, d27, l2, l6, l4, l5, d28, d29, d30, d34, d4, d36, d33, d32, d6, d7, d8, d9, d10, d11, num, l, (IC) null);
    }

    @Override // kotlinx.serialization.KSerializer
    public final SerialDescriptor getDescriptor() {
        return descriptor;
    }

    @Override // kotlinx.serialization.KSerializer
    public final void serialize(Encoder encoder, VehicleInfoPeriod vehicleInfoPeriod) {
        AbstractC0280Uh.I0O(encoder, "encoder");
        AbstractC0280Uh.I0O(vehicleInfoPeriod, "value");
        SerialDescriptor serialDescriptor = descriptor;
        I2 i2I00 = encoder.I00(serialDescriptor);
        VehicleInfoPeriod.write$Self$app_release(vehicleInfoPeriod, i2I00, serialDescriptor);
        i2I00.I000(serialDescriptor);
    }

    @Override // o0.InterfaceC0301Wc
    public /* bridge */ /* synthetic */ KSerializer[] typeParametersSerializers() {
        return AbstractC0280Uh.I0111I;
    }
}
