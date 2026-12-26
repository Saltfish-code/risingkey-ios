package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.C1087oF;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.Xv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class SceneActionRequest {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final long sceneId;
    private final String vin;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return SceneActionRequest$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ SceneActionRequest(int i, long j, String str, IC ic) {
        if (3 != (i & 3)) {
            Xv.I0oIo(i, 3, SceneActionRequest$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        this.sceneId = j;
        this.vin = str;
    }

    public static /* synthetic */ SceneActionRequest copy$default(SceneActionRequest sceneActionRequest, long j, String str, int i, Object obj) {
        if ((i & 1) != 0) {
            j = sceneActionRequest.sceneId;
        }
        if ((i & 2) != 0) {
            str = sceneActionRequest.vin;
        }
        return sceneActionRequest.copy(j, str);
    }

    public static final /* synthetic */ void write$Self$app_release(SceneActionRequest sceneActionRequest, I2 i2, SerialDescriptor serialDescriptor) {
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0oIo(serialDescriptor, 0, sceneActionRequest.sceneId);
        c1087oF.I0ol0(serialDescriptor, 1, sceneActionRequest.vin);
    }

    public final long component1() {
        return this.sceneId;
    }

    public final String component2() {
        return this.vin;
    }

    public final SceneActionRequest copy(long j, String str) {
        AbstractC0280Uh.I0O(str, "vin");
        return new SceneActionRequest(j, str);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof SceneActionRequest)) {
            return false;
        }
        SceneActionRequest sceneActionRequest = (SceneActionRequest) obj;
        return this.sceneId == sceneActionRequest.sceneId && AbstractC0280Uh.I00oOIl(this.vin, sceneActionRequest.vin);
    }

    public final long getSceneId() {
        return this.sceneId;
    }

    public final String getVin() {
        return this.vin;
    }

    public int hashCode() {
        return this.vin.hashCode() + (Long.hashCode(this.sceneId) * 31);
    }

    public String toString() {
        return "SceneActionRequest(sceneId=" + this.sceneId + ", vin=" + this.vin + ")";
    }

    public SceneActionRequest(long j, String str) {
        AbstractC0280Uh.I0O(str, "vin");
        this.sceneId = j;
        this.vin = str;
    }
}
