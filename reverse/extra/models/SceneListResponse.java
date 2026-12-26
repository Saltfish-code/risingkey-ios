package com.risingkey.app.data.model;

import java.util.List;
import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0643fo;
import o0.AbstractC0916l5;
import o0.C1087oF;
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
public final class SceneListResponse {
    private final List<SceneListItem> list;
    public static final Companion Companion = new Companion(null);
    public static final int $stable = 8;
    private static final InterfaceC0322Xk[] $childSerializers = {AbstractC0643fo.I0ol0(EnumC0438bl.I00I010l, new oo1lO(19))};

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return SceneListResponse$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    /* JADX WARN: Multi-variable type inference failed */
    public SceneListResponse() {
        this((List) null, 1, (AbstractC0916l5) (0 == true ? 1 : 0));
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final /* synthetic */ KSerializer _childSerializers$_anonymous_() {
        return new lOll01(SceneListItem$$serializer.INSTANCE, 0);
    }

    /* JADX WARN: Multi-variable type inference failed */
    public static /* synthetic */ SceneListResponse copy$default(SceneListResponse sceneListResponse, List list, int i, Object obj) {
        if ((i & 1) != 0) {
            list = sceneListResponse.list;
        }
        return sceneListResponse.copy(list);
    }

    public static final /* synthetic */ void write$Self$app_release(SceneListResponse sceneListResponse, I2 i2, SerialDescriptor serialDescriptor) {
        InterfaceC0322Xk[] interfaceC0322XkArr = $childSerializers;
        if (!i2.I0OooI11(serialDescriptor) && AbstractC0280Uh.I00oOIl(sceneListResponse.list, D8.I00I010l)) {
            return;
        }
        ((C1087oF) i2).I0oOo00(serialDescriptor, 0, (KSerializer) interfaceC0322XkArr[0].getValue(), sceneListResponse.list);
    }

    public final List<SceneListItem> component1() {
        return this.list;
    }

    public final SceneListResponse copy(List<SceneListItem> list) {
        AbstractC0280Uh.I0O(list, "list");
        return new SceneListResponse(list);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        return (obj instanceof SceneListResponse) && AbstractC0280Uh.I00oOIl(this.list, ((SceneListResponse) obj).list);
    }

    public final List<SceneListItem> getList() {
        return this.list;
    }

    public int hashCode() {
        return this.list.hashCode();
    }

    public String toString() {
        return "SceneListResponse(list=" + this.list + ")";
    }

    public /* synthetic */ SceneListResponse(int i, List list, IC ic) {
        if ((i & 1) == 0) {
            this.list = D8.I00I010l;
        } else {
            this.list = list;
        }
    }

    public SceneListResponse(List<SceneListItem> list) {
        AbstractC0280Uh.I0O(list, "list");
        this.list = list;
    }

    public /* synthetic */ SceneListResponse(List list, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? D8.I00I010l : list);
    }
}
