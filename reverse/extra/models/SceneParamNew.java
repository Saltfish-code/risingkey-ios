package com.risingkey.app.data.model;

import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0499cw;
import o0.AbstractC0551dy;
import o0.AbstractC0916l5;
import o0.AbstractC1608yF;
import o0.C0441bo;
import o0.C0491co;
import o0.C1087oF;
import o0.C1547x4;
import o0.C1558xF;
import o0.CC;
import o0.D8;
import o0.FF;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.InterfaceC0390ao;
import o0.O8;
import o0.Pt;
import o0.Sy;
import o0.W5;
import org.bouncycastle.pqc.crypto.rainbow.util.GF2Field;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class SceneParamNew {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String name;
    private final String paramCode;
    private final long paramId;
    private final String paramType;
    private final String paramVal;
    private final String paramValRange;
    private final String remark;
    private final String unit;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return SceneParamNew$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public SceneParamNew() {
        this(0L, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, GF2Field.MASK, (AbstractC0916l5) null);
    }

    public static /* synthetic */ SceneParamNew copy$default(SceneParamNew sceneParamNew, long j, String str, String str2, String str3, String str4, String str5, String str6, String str7, int i, Object obj) {
        if ((i & 1) != 0) {
            j = sceneParamNew.paramId;
        }
        long j2 = j;
        if ((i & 2) != 0) {
            str = sceneParamNew.paramCode;
        }
        String str8 = str;
        if ((i & 4) != 0) {
            str2 = sceneParamNew.name;
        }
        String str9 = str2;
        if ((i & 8) != 0) {
            str3 = sceneParamNew.paramType;
        }
        return sceneParamNew.copy(j2, str8, str9, str3, (i & 16) != 0 ? sceneParamNew.paramVal : str4, (i & 32) != 0 ? sceneParamNew.paramValRange : str5, (i & 64) != 0 ? sceneParamNew.unit : str6, (i & 128) != 0 ? sceneParamNew.remark : str7);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final Pt enumOptions$lambda$0(InterfaceC0390ao interfaceC0390ao) {
        AbstractC0280Uh.I0O(interfaceC0390ao, "it");
        C0491co c0491co = (C0491co) interfaceC0390ao;
        return new Pt(((C0441bo) c0491co.I00()).get(1), ((C0441bo) c0491co.I00()).get(2));
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final Pt enumOptions$lambda$1(InterfaceC0390ao interfaceC0390ao) {
        AbstractC0280Uh.I0O(interfaceC0390ao, "it");
        C0491co c0491co = (C0491co) interfaceC0390ao;
        return new Pt(((C0441bo) c0491co.I00()).get(2), ((C0441bo) c0491co.I00()).get(1));
    }

    public static final /* synthetic */ void write$Self$app_release(SceneParamNew sceneParamNew, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || sceneParamNew.paramId != 0) {
            ((C1087oF) i2).I0oIo(serialDescriptor, 0, sceneParamNew.paramId);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(sceneParamNew.paramCode, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 1, sceneParamNew.paramCode);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(sceneParamNew.name, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 2, sceneParamNew.name);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(sceneParamNew.paramType, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 3, sceneParamNew.paramType);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(sceneParamNew.paramVal, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 4, sceneParamNew.paramVal);
        }
        if (i2.I0OooI11(serialDescriptor) || sceneParamNew.paramValRange != null) {
            i2.I0l0o(serialDescriptor, 5, C1558xF.I00, sceneParamNew.paramValRange);
        }
        if (i2.I0OooI11(serialDescriptor) || sceneParamNew.unit != null) {
            i2.I0l0o(serialDescriptor, 6, C1558xF.I00, sceneParamNew.unit);
        }
        if (!i2.I0OooI11(serialDescriptor) && sceneParamNew.remark == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 7, C1558xF.I00, sceneParamNew.remark);
    }

    public final long component1() {
        return this.paramId;
    }

    public final String component2() {
        return this.paramCode;
    }

    public final String component3() {
        return this.name;
    }

    public final String component4() {
        return this.paramType;
    }

    public final String component5() {
        return this.paramVal;
    }

    public final String component6() {
        return this.paramValRange;
    }

    public final String component7() {
        return this.unit;
    }

    public final String component8() {
        return this.remark;
    }

    public final SceneParamNew copy(long j, String str, String str2, String str3, String str4, String str5, String str6, String str7) {
        AbstractC0280Uh.I0O(str, "paramCode");
        AbstractC0280Uh.I0O(str2, "name");
        AbstractC0280Uh.I0O(str3, "paramType");
        AbstractC0280Uh.I0O(str4, "paramVal");
        return new SceneParamNew(j, str, str2, str3, str4, str5, str6, str7);
    }

    public final List<Pt> enumOptions() {
        String str = this.paramValRange;
        String string = str != null ? AbstractC1608yF.I1ol1(str).toString() : null;
        if (string == null) {
            string = "";
        }
        if (!FF.I10I101(string, "[", false)) {
            return D8.I00I010l;
        }
        List<Pt> listI0oIo = CC.I0oIo(new W5(Sy.I00(new Sy("\"key\"\\s*:\\s*\"([^\"]*)\"\\s*,\\s*\"value\"\\s*:\\s*\"([^\"]*)\""), string), new C1547x4(9), 3));
        return !listI0oIo.isEmpty() ? listI0oIo : CC.I0oIo(new W5(Sy.I00(new Sy("\"value\"\\s*:\\s*\"([^\"]*)\"\\s*,\\s*\"key\"\\s*:\\s*\"([^\"]*)\""), string), new C1547x4(10), 3));
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof SceneParamNew)) {
            return false;
        }
        SceneParamNew sceneParamNew = (SceneParamNew) obj;
        return this.paramId == sceneParamNew.paramId && AbstractC0280Uh.I00oOIl(this.paramCode, sceneParamNew.paramCode) && AbstractC0280Uh.I00oOIl(this.name, sceneParamNew.name) && AbstractC0280Uh.I00oOIl(this.paramType, sceneParamNew.paramType) && AbstractC0280Uh.I00oOIl(this.paramVal, sceneParamNew.paramVal) && AbstractC0280Uh.I00oOIl(this.paramValRange, sceneParamNew.paramValRange) && AbstractC0280Uh.I00oOIl(this.unit, sceneParamNew.unit) && AbstractC0280Uh.I00oOIl(this.remark, sceneParamNew.remark);
    }

    public final String getName() {
        return this.name;
    }

    public final String getParamCode() {
        return this.paramCode;
    }

    public final long getParamId() {
        return this.paramId;
    }

    public final String getParamType() {
        return this.paramType;
    }

    public final String getParamVal() {
        return this.paramVal;
    }

    public final String getParamValRange() {
        return this.paramValRange;
    }

    public final String getRemark() {
        return this.remark;
    }

    public final String getUnit() {
        return this.unit;
    }

    public int hashCode() {
        int iI00I010l = AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(Long.hashCode(this.paramId) * 31, 31, this.paramCode), 31, this.name), 31, this.paramType), 31, this.paramVal);
        String str = this.paramValRange;
        int iHashCode = (iI00I010l + (str == null ? 0 : str.hashCode())) * 31;
        String str2 = this.unit;
        int iHashCode2 = (iHashCode + (str2 == null ? 0 : str2.hashCode())) * 31;
        String str3 = this.remark;
        return iHashCode2 + (str3 != null ? str3.hashCode() : 0);
    }

    public final Pt numericRange() {
        Integer numI10IOl;
        String str = this.paramValRange;
        String string = str != null ? AbstractC1608yF.I1ol1(str).toString() : null;
        if (string == null) {
            string = "";
        }
        if (AbstractC1608yF.I1IIO1l(string)) {
            return null;
        }
        Pattern patternCompile = Pattern.compile("(-?\\d+)\\s*[～~\\-－]\\s*(-?\\d+)");
        AbstractC0280Uh.I0I1OIIo(patternCompile, "compile(...)");
        Matcher matcher = patternCompile.matcher(string);
        AbstractC0280Uh.I0I1OIIo(matcher, "matcher(...)");
        C0491co c0491coI000 = AbstractC0499cw.I000(matcher, 0, string);
        if (c0491coI000 == null || (numI10IOl = FF.I10IOl((String) ((C0441bo) c0491coI000.I00()).get(1))) == null) {
            return null;
        }
        int iIntValue = numI10IOl.intValue();
        Integer numI10IOl2 = FF.I10IOl((String) ((C0441bo) c0491coI000.I00()).get(2));
        if (numI10IOl2 != null) {
            return iIntValue <= numI10IOl2.intValue() ? new Pt(numI10IOl, numI10IOl2) : new Pt(numI10IOl2, numI10IOl);
        }
        return null;
    }

    public String toString() {
        long j = this.paramId;
        String str = this.paramCode;
        String str2 = this.name;
        String str3 = this.paramType;
        String str4 = this.paramVal;
        String str5 = this.paramValRange;
        String str6 = this.unit;
        String str7 = this.remark;
        StringBuilder sb = new StringBuilder("SceneParamNew(paramId=");
        sb.append(j);
        sb.append(", paramCode=");
        sb.append(str);
        O8.I0l1oI0(sb, ", name=", str2, ", paramType=", str3);
        O8.I0l1oI0(sb, ", paramVal=", str4, ", paramValRange=", str5);
        O8.I0l1oI0(sb, ", unit=", str6, ", remark=", str7);
        sb.append(")");
        return sb.toString();
    }

    public /* synthetic */ SceneParamNew(int i, long j, String str, String str2, String str3, String str4, String str5, String str6, String str7, IC ic) {
        this.paramId = (i & 1) == 0 ? 0L : j;
        if ((i & 2) == 0) {
            this.paramCode = "";
        } else {
            this.paramCode = str;
        }
        if ((i & 4) == 0) {
            this.name = "";
        } else {
            this.name = str2;
        }
        if ((i & 8) == 0) {
            this.paramType = "";
        } else {
            this.paramType = str3;
        }
        if ((i & 16) == 0) {
            this.paramVal = "";
        } else {
            this.paramVal = str4;
        }
        if ((i & 32) == 0) {
            this.paramValRange = null;
        } else {
            this.paramValRange = str5;
        }
        if ((i & 64) == 0) {
            this.unit = null;
        } else {
            this.unit = str6;
        }
        if ((i & 128) == 0) {
            this.remark = null;
        } else {
            this.remark = str7;
        }
    }

    public SceneParamNew(long j, String str, String str2, String str3, String str4, String str5, String str6, String str7) {
        AbstractC0280Uh.I0O(str, "paramCode");
        AbstractC0280Uh.I0O(str2, "name");
        AbstractC0280Uh.I0O(str3, "paramType");
        AbstractC0280Uh.I0O(str4, "paramVal");
        this.paramId = j;
        this.paramCode = str;
        this.name = str2;
        this.paramType = str3;
        this.paramVal = str4;
        this.paramValRange = str5;
        this.unit = str6;
        this.remark = str7;
    }

    public /* synthetic */ SceneParamNew(long j, String str, String str2, String str3, String str4, String str5, String str6, String str7, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? 0L : j, (i & 2) != 0 ? "" : str, (i & 4) != 0 ? "" : str2, (i & 8) != 0 ? "" : str3, (i & 16) != 0 ? "" : str4, (i & 32) != 0 ? null : str5, (i & 64) != 0 ? null : str6, (i & 128) != 0 ? null : str7);
    }
}
