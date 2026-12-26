package com.risingkey.app.data.model;

import java.util.List;
import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0643fo;
import o0.AbstractC0916l5;
import o0.C1087oF;
import o0.C1573xh;
import o0.D8;
import o0.EnumC0438bl;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.InterfaceC0322Xk;
import o0.lOll01;
import o0.oo1lO;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class SceneNew {
    private static final InterfaceC0322Xk[] $childSerializers;
    private final Integer executeDuration;
    private final List<SceneFunctionNew> functionArray;
    private final List<PeriodVO> periodList;
    private final long sceneId;
    private final String sceneName;
    public static final Companion Companion = new Companion(null);
    public static final int $stable = 8;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return SceneNew$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    static {
        EnumC0438bl enumC0438bl = EnumC0438bl.I00I010l;
        $childSerializers = new InterfaceC0322Xk[]{null, null, null, AbstractC0643fo.I0ol0(enumC0438bl, new oo1lO(20)), AbstractC0643fo.I0ol0(enumC0438bl, new oo1lO(21))};
    }

    public SceneNew() {
        this(0L, (String) null, (Integer) null, (List) null, (List) null, 31, (AbstractC0916l5) null);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final /* synthetic */ KSerializer _childSerializers$_anonymous_() {
        return new lOll01(SceneFunctionNew$$serializer.INSTANCE, 0);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final /* synthetic */ KSerializer _childSerializers$_anonymous_$0() {
        return new lOll01(PeriodVO$$serializer.INSTANCE, 0);
    }

    /* JADX WARN: Multi-variable type inference failed */
    public static /* synthetic */ SceneNew copy$default(SceneNew sceneNew, long j, String str, Integer num, List list, List list2, int i, Object obj) {
        if ((i & 1) != 0) {
            j = sceneNew.sceneId;
        }
        long j2 = j;
        if ((i & 2) != 0) {
            str = sceneNew.sceneName;
        }
        String str2 = str;
        if ((i & 4) != 0) {
            num = sceneNew.executeDuration;
        }
        Integer num2 = num;
        if ((i & 8) != 0) {
            list = sceneNew.functionArray;
        }
        List list3 = list;
        if ((i & 16) != 0) {
            list2 = sceneNew.periodList;
        }
        return sceneNew.copy(j2, str2, num2, list3, list2);
    }

    public static final /* synthetic */ void write$Self$app_release(SceneNew sceneNew, I2 i2, SerialDescriptor serialDescriptor) {
        InterfaceC0322Xk[] interfaceC0322XkArr = $childSerializers;
        if (i2.I0OooI11(serialDescriptor) || sceneNew.sceneId != 0) {
            ((C1087oF) i2).I0oIo(serialDescriptor, 0, sceneNew.sceneId);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(sceneNew.sceneName, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 1, sceneNew.sceneName);
        }
        if (i2.I0OooI11(serialDescriptor) || sceneNew.executeDuration != null) {
            i2.I0l0o(serialDescriptor, 2, C1573xh.I00, sceneNew.executeDuration);
        }
        boolean zI0OooI11 = i2.I0OooI11(serialDescriptor);
        D8 d8 = D8.I00I010l;
        if (zI0OooI11 || !AbstractC0280Uh.I00oOIl(sceneNew.functionArray, d8)) {
            ((C1087oF) i2).I0oOo00(serialDescriptor, 3, (KSerializer) interfaceC0322XkArr[3].getValue(), sceneNew.functionArray);
        }
        if (!i2.I0OooI11(serialDescriptor) && AbstractC0280Uh.I00oOIl(sceneNew.periodList, d8)) {
            return;
        }
        ((C1087oF) i2).I0oOo00(serialDescriptor, 4, (KSerializer) interfaceC0322XkArr[4].getValue(), sceneNew.periodList);
    }

    public final long component1() {
        return this.sceneId;
    }

    public final String component2() {
        return this.sceneName;
    }

    public final Integer component3() {
        return this.executeDuration;
    }

    public final List<SceneFunctionNew> component4() {
        return this.functionArray;
    }

    public final List<PeriodVO> component5() {
        return this.periodList;
    }

    public final SceneNew copy(long j, String str, Integer num, List<SceneFunctionNew> list, List<PeriodVO> list2) {
        AbstractC0280Uh.I0O(str, "sceneName");
        AbstractC0280Uh.I0O(list, "functionArray");
        AbstractC0280Uh.I0O(list2, "periodList");
        return new SceneNew(j, str, num, list, list2);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof SceneNew)) {
            return false;
        }
        SceneNew sceneNew = (SceneNew) obj;
        return this.sceneId == sceneNew.sceneId && AbstractC0280Uh.I00oOIl(this.sceneName, sceneNew.sceneName) && AbstractC0280Uh.I00oOIl(this.executeDuration, sceneNew.executeDuration) && AbstractC0280Uh.I00oOIl(this.functionArray, sceneNew.functionArray) && AbstractC0280Uh.I00oOIl(this.periodList, sceneNew.periodList);
    }

    public final Integer getExecuteDuration() {
        return this.executeDuration;
    }

    public final List<SceneFunctionNew> getFunctionArray() {
        return this.functionArray;
    }

    public final List<PeriodVO> getPeriodList() {
        return this.periodList;
    }

    public final long getSceneId() {
        return this.sceneId;
    }

    public final String getSceneName() {
        return this.sceneName;
    }

    public int hashCode() {
        int iI00I010l = AbstractC0551dy.I00I010l(Long.hashCode(this.sceneId) * 31, 31, this.sceneName);
        Integer num = this.executeDuration;
        return this.periodList.hashCode() + ((this.functionArray.hashCode() + ((iI00I010l + (num == null ? 0 : num.hashCode())) * 31)) * 31);
    }

    public String toString() {
        return "SceneNew(sceneId=" + this.sceneId + ", sceneName=" + this.sceneName + ", executeDuration=" + this.executeDuration + ", functionArray=" + this.functionArray + ", periodList=" + this.periodList + ")";
    }

    public /* synthetic */ SceneNew(int i, long j, String str, Integer num, List list, List list2, IC ic) {
        this.sceneId = (i & 1) == 0 ? 0L : j;
        if ((i & 2) == 0) {
            this.sceneName = "";
        } else {
            this.sceneName = str;
        }
        if ((i & 4) == 0) {
            this.executeDuration = null;
        } else {
            this.executeDuration = num;
        }
        int i2 = i & 8;
        D8 d8 = D8.I00I010l;
        if (i2 == 0) {
            this.functionArray = d8;
        } else {
            this.functionArray = list;
        }
        if ((i & 16) == 0) {
            this.periodList = d8;
        } else {
            this.periodList = list2;
        }
    }

    public SceneNew(long j, String str, Integer num, List<SceneFunctionNew> list, List<PeriodVO> list2) {
        AbstractC0280Uh.I0O(str, "sceneName");
        AbstractC0280Uh.I0O(list, "functionArray");
        AbstractC0280Uh.I0O(list2, "periodList");
        this.sceneId = j;
        this.sceneName = str;
        this.executeDuration = num;
        this.functionArray = list;
        this.periodList = list2;
    }

    /* JADX WARN: Illegal instructions before constructor call */
    public /* synthetic */ SceneNew(long j, String str, Integer num, List list, List list2, int i, AbstractC0916l5 abstractC0916l5) {
        long j2 = (i & 1) != 0 ? 0L : j;
        String str2 = (i & 2) != 0 ? "" : str;
        Integer num2 = (i & 4) != 0 ? null : num;
        int i2 = i & 8;
        D8 d8 = D8.I00I010l;
        this(j2, str2, num2, i2 != 0 ? d8 : list, (i & 16) != 0 ? d8 : list2);
    }
}
