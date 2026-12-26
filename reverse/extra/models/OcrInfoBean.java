package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0916l5;
import o0.C1558xF;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.O8;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class OcrInfoBean {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String engine;
    private final String owner;
    private final String plate;
    private final String registerDate;
    private final String usage;
    private final String vin;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return OcrInfoBean$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public OcrInfoBean() {
        this((String) null, (String) null, (String) null, (String) null, (String) null, (String) null, 63, (AbstractC0916l5) null);
    }

    public static /* synthetic */ OcrInfoBean copy$default(OcrInfoBean ocrInfoBean, String str, String str2, String str3, String str4, String str5, String str6, int i, Object obj) {
        if ((i & 1) != 0) {
            str = ocrInfoBean.engine;
        }
        if ((i & 2) != 0) {
            str2 = ocrInfoBean.owner;
        }
        if ((i & 4) != 0) {
            str3 = ocrInfoBean.plate;
        }
        if ((i & 8) != 0) {
            str4 = ocrInfoBean.registerDate;
        }
        if ((i & 16) != 0) {
            str5 = ocrInfoBean.usage;
        }
        if ((i & 32) != 0) {
            str6 = ocrInfoBean.vin;
        }
        String str7 = str5;
        String str8 = str6;
        return ocrInfoBean.copy(str, str2, str3, str4, str7, str8);
    }

    public static final /* synthetic */ void write$Self$app_release(OcrInfoBean ocrInfoBean, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || ocrInfoBean.engine != null) {
            i2.I0l0o(serialDescriptor, 0, C1558xF.I00, ocrInfoBean.engine);
        }
        if (i2.I0OooI11(serialDescriptor) || ocrInfoBean.owner != null) {
            i2.I0l0o(serialDescriptor, 1, C1558xF.I00, ocrInfoBean.owner);
        }
        if (i2.I0OooI11(serialDescriptor) || ocrInfoBean.plate != null) {
            i2.I0l0o(serialDescriptor, 2, C1558xF.I00, ocrInfoBean.plate);
        }
        if (i2.I0OooI11(serialDescriptor) || ocrInfoBean.registerDate != null) {
            i2.I0l0o(serialDescriptor, 3, C1558xF.I00, ocrInfoBean.registerDate);
        }
        if (i2.I0OooI11(serialDescriptor) || ocrInfoBean.usage != null) {
            i2.I0l0o(serialDescriptor, 4, C1558xF.I00, ocrInfoBean.usage);
        }
        if (!i2.I0OooI11(serialDescriptor) && ocrInfoBean.vin == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 5, C1558xF.I00, ocrInfoBean.vin);
    }

    public final String component1() {
        return this.engine;
    }

    public final String component2() {
        return this.owner;
    }

    public final String component3() {
        return this.plate;
    }

    public final String component4() {
        return this.registerDate;
    }

    public final String component5() {
        return this.usage;
    }

    public final String component6() {
        return this.vin;
    }

    public final OcrInfoBean copy(String str, String str2, String str3, String str4, String str5, String str6) {
        return new OcrInfoBean(str, str2, str3, str4, str5, str6);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof OcrInfoBean)) {
            return false;
        }
        OcrInfoBean ocrInfoBean = (OcrInfoBean) obj;
        return AbstractC0280Uh.I00oOIl(this.engine, ocrInfoBean.engine) && AbstractC0280Uh.I00oOIl(this.owner, ocrInfoBean.owner) && AbstractC0280Uh.I00oOIl(this.plate, ocrInfoBean.plate) && AbstractC0280Uh.I00oOIl(this.registerDate, ocrInfoBean.registerDate) && AbstractC0280Uh.I00oOIl(this.usage, ocrInfoBean.usage) && AbstractC0280Uh.I00oOIl(this.vin, ocrInfoBean.vin);
    }

    public final String getEngine() {
        return this.engine;
    }

    public final String getOwner() {
        return this.owner;
    }

    public final String getPlate() {
        return this.plate;
    }

    public final String getRegisterDate() {
        return this.registerDate;
    }

    public final String getUsage() {
        return this.usage;
    }

    public final String getVin() {
        return this.vin;
    }

    public int hashCode() {
        String str = this.engine;
        int iHashCode = (str == null ? 0 : str.hashCode()) * 31;
        String str2 = this.owner;
        int iHashCode2 = (iHashCode + (str2 == null ? 0 : str2.hashCode())) * 31;
        String str3 = this.plate;
        int iHashCode3 = (iHashCode2 + (str3 == null ? 0 : str3.hashCode())) * 31;
        String str4 = this.registerDate;
        int iHashCode4 = (iHashCode3 + (str4 == null ? 0 : str4.hashCode())) * 31;
        String str5 = this.usage;
        int iHashCode5 = (iHashCode4 + (str5 == null ? 0 : str5.hashCode())) * 31;
        String str6 = this.vin;
        return iHashCode5 + (str6 != null ? str6.hashCode() : 0);
    }

    public String toString() {
        String str = this.engine;
        String str2 = this.owner;
        String str3 = this.plate;
        String str4 = this.registerDate;
        String str5 = this.usage;
        String str6 = this.vin;
        StringBuilder sbI0O = AbstractC0551dy.I0O("OcrInfoBean(engine=", str, ", owner=", str2, ", plate=");
        O8.I0l1oI0(sbI0O, str3, ", registerDate=", str4, ", usage=");
        sbI0O.append(str5);
        sbI0O.append(", vin=");
        sbI0O.append(str6);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public /* synthetic */ OcrInfoBean(int i, String str, String str2, String str3, String str4, String str5, String str6, IC ic) {
        if ((i & 1) == 0) {
            this.engine = null;
        } else {
            this.engine = str;
        }
        if ((i & 2) == 0) {
            this.owner = null;
        } else {
            this.owner = str2;
        }
        if ((i & 4) == 0) {
            this.plate = null;
        } else {
            this.plate = str3;
        }
        if ((i & 8) == 0) {
            this.registerDate = null;
        } else {
            this.registerDate = str4;
        }
        if ((i & 16) == 0) {
            this.usage = null;
        } else {
            this.usage = str5;
        }
        if ((i & 32) == 0) {
            this.vin = null;
        } else {
            this.vin = str6;
        }
    }

    public OcrInfoBean(String str, String str2, String str3, String str4, String str5, String str6) {
        this.engine = str;
        this.owner = str2;
        this.plate = str3;
        this.registerDate = str4;
        this.usage = str5;
        this.vin = str6;
    }

    public /* synthetic */ OcrInfoBean(String str, String str2, String str3, String str4, String str5, String str6, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : str, (i & 2) != 0 ? null : str2, (i & 4) != 0 ? null : str3, (i & 8) != 0 ? null : str4, (i & 16) != 0 ? null : str5, (i & 32) != 0 ? null : str6);
    }
}
