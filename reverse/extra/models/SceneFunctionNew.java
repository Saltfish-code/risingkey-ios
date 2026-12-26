package com.risingkey.app.data.model;

import java.util.List;
import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0643fo;
import o0.AbstractC0916l5;
import o0.C0147Km;
import o0.C1087oF;
import o0.D8;
import o0.EnumC0438bl;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.InterfaceC0322Xk;
import o0.O8;
import o0.P0;
import o0.lOll01;
import o0.oo1lO;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class SceneFunctionNew {
    private final String functionCode;
    private final long functionId;
    private final String functionName;
    private final int openStatus;
    private final List<SceneParamNew> paramArray;
    private final Long userSceneFunctionId;
    public static final Companion Companion = new Companion(null);
    public static final int $stable = 8;
    private static final InterfaceC0322Xk[] $childSerializers = {null, null, null, null, null, AbstractC0643fo.I0ol0(EnumC0438bl.I00I010l, new oo1lO(18))};

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return SceneFunctionNew$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public SceneFunctionNew() {
        this((Long) null, 0L, (String) null, (String) null, 0, (List) null, 63, (AbstractC0916l5) null);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final /* synthetic */ KSerializer _childSerializers$_anonymous_() {
        return new lOll01(SceneParamNew$$serializer.INSTANCE, 0);
    }

    /* JADX WARN: Multi-variable type inference failed */
    public static /* synthetic */ SceneFunctionNew copy$default(SceneFunctionNew sceneFunctionNew, Long l, long j, String str, String str2, int i, List list, int i2, Object obj) {
        if ((i2 & 1) != 0) {
            l = sceneFunctionNew.userSceneFunctionId;
        }
        if ((i2 & 2) != 0) {
            j = sceneFunctionNew.functionId;
        }
        if ((i2 & 4) != 0) {
            str = sceneFunctionNew.functionCode;
        }
        if ((i2 & 8) != 0) {
            str2 = sceneFunctionNew.functionName;
        }
        if ((i2 & 16) != 0) {
            i = sceneFunctionNew.openStatus;
        }
        if ((i2 & 32) != 0) {
            list = sceneFunctionNew.paramArray;
        }
        return sceneFunctionNew.copy(l, j, str, str2, i, list);
    }

    public static final /* synthetic */ void write$Self$app_release(SceneFunctionNew sceneFunctionNew, I2 i2, SerialDescriptor serialDescriptor) {
        InterfaceC0322Xk[] interfaceC0322XkArr = $childSerializers;
        if (i2.I0OooI11(serialDescriptor) || sceneFunctionNew.userSceneFunctionId != null) {
            i2.I0l0o(serialDescriptor, 0, C0147Km.I00, sceneFunctionNew.userSceneFunctionId);
        }
        if (i2.I0OooI11(serialDescriptor) || sceneFunctionNew.functionId != 0) {
            ((C1087oF) i2).I0oIo(serialDescriptor, 1, sceneFunctionNew.functionId);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(sceneFunctionNew.functionCode, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 2, sceneFunctionNew.functionCode);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(sceneFunctionNew.functionName, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 3, sceneFunctionNew.functionName);
        }
        if (i2.I0OooI11(serialDescriptor) || sceneFunctionNew.openStatus != 0) {
            ((C1087oF) i2).I0oIIIl0(4, sceneFunctionNew.openStatus, serialDescriptor);
        }
        if (!i2.I0OooI11(serialDescriptor) && AbstractC0280Uh.I00oOIl(sceneFunctionNew.paramArray, D8.I00I010l)) {
            return;
        }
        ((C1087oF) i2).I0oOo00(serialDescriptor, 5, (KSerializer) interfaceC0322XkArr[5].getValue(), sceneFunctionNew.paramArray);
    }

    public final Long component1() {
        return this.userSceneFunctionId;
    }

    public final long component2() {
        return this.functionId;
    }

    public final String component3() {
        return this.functionCode;
    }

    public final String component4() {
        return this.functionName;
    }

    public final int component5() {
        return this.openStatus;
    }

    public final List<SceneParamNew> component6() {
        return this.paramArray;
    }

    public final SceneFunctionNew copy(Long l, long j, String str, String str2, int i, List<SceneParamNew> list) {
        AbstractC0280Uh.I0O(str, "functionCode");
        AbstractC0280Uh.I0O(str2, "functionName");
        AbstractC0280Uh.I0O(list, "paramArray");
        return new SceneFunctionNew(l, j, str, str2, i, list);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof SceneFunctionNew)) {
            return false;
        }
        SceneFunctionNew sceneFunctionNew = (SceneFunctionNew) obj;
        return AbstractC0280Uh.I00oOIl(this.userSceneFunctionId, sceneFunctionNew.userSceneFunctionId) && this.functionId == sceneFunctionNew.functionId && AbstractC0280Uh.I00oOIl(this.functionCode, sceneFunctionNew.functionCode) && AbstractC0280Uh.I00oOIl(this.functionName, sceneFunctionNew.functionName) && this.openStatus == sceneFunctionNew.openStatus && AbstractC0280Uh.I00oOIl(this.paramArray, sceneFunctionNew.paramArray);
    }

    public final String getFunctionCode() {
        return this.functionCode;
    }

    public final long getFunctionId() {
        return this.functionId;
    }

    public final String getFunctionName() {
        return this.functionName;
    }

    public final int getOpenStatus() {
        return this.openStatus;
    }

    public final List<SceneParamNew> getParamArray() {
        return this.paramArray;
    }

    public final Long getUserSceneFunctionId() {
        return this.userSceneFunctionId;
    }

    public int hashCode() {
        Long l = this.userSceneFunctionId;
        return this.paramArray.hashCode() + O8.I000(this.openStatus, AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(P0.I00(this.functionId, (l == null ? 0 : l.hashCode()) * 31, 31), 31, this.functionCode), 31, this.functionName), 31);
    }

    public String toString() {
        Long l = this.userSceneFunctionId;
        long j = this.functionId;
        String str = this.functionCode;
        String str2 = this.functionName;
        int i = this.openStatus;
        List<SceneParamNew> list = this.paramArray;
        StringBuilder sb = new StringBuilder("SceneFunctionNew(userSceneFunctionId=");
        sb.append(l);
        sb.append(", functionId=");
        sb.append(j);
        O8.I0l1oI0(sb, ", functionCode=", str, ", functionName=", str2);
        sb.append(", openStatus=");
        sb.append(i);
        sb.append(", paramArray=");
        sb.append(list);
        sb.append(")");
        return sb.toString();
    }

    public /* synthetic */ SceneFunctionNew(int i, Long l, long j, String str, String str2, int i2, List list, IC ic) {
        this.userSceneFunctionId = (i & 1) == 0 ? null : l;
        if ((i & 2) == 0) {
            this.functionId = 0L;
        } else {
            this.functionId = j;
        }
        if ((i & 4) == 0) {
            this.functionCode = "";
        } else {
            this.functionCode = str;
        }
        if ((i & 8) == 0) {
            this.functionName = "";
        } else {
            this.functionName = str2;
        }
        if ((i & 16) == 0) {
            this.openStatus = 0;
        } else {
            this.openStatus = i2;
        }
        if ((i & 32) == 0) {
            this.paramArray = D8.I00I010l;
        } else {
            this.paramArray = list;
        }
    }

    public SceneFunctionNew(Long l, long j, String str, String str2, int i, List<SceneParamNew> list) {
        AbstractC0280Uh.I0O(str, "functionCode");
        AbstractC0280Uh.I0O(str2, "functionName");
        AbstractC0280Uh.I0O(list, "paramArray");
        this.userSceneFunctionId = l;
        this.functionId = j;
        this.functionCode = str;
        this.functionName = str2;
        this.openStatus = i;
        this.paramArray = list;
    }

    public /* synthetic */ SceneFunctionNew(Long l, long j, String str, String str2, int i, List list, int i2, AbstractC0916l5 abstractC0916l5) {
        this((i2 & 1) != 0 ? null : l, (i2 & 2) != 0 ? 0L : j, (i2 & 4) != 0 ? "" : str, (i2 & 8) != 0 ? "" : str2, (i2 & 16) != 0 ? 0 : i, (i2 & 32) != 0 ? D8.I00I010l : list);
    }
}
