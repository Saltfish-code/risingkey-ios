package com.risingkey.app.data.model;

import java.util.Locale;
import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import kotlinx.serialization.json.I00I010l;
import o0.AbstractC0073Fi;
import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0916l5;
import o0.AbstractC1608yF;
import o0.C0147Km;
import o0.C0281Ui;
import o0.C1087oF;
import o0.C1573xh;
import o0.HC;
import o0.I2;
import o0.IC;
import org.apache.commons.lang3.BooleanUtils;
import org.apache.commons.lang3.concurrent.AbstractCircuitBreaker;
import org.bouncycastle.pqc.crypto.rainbow.util.GF2Field;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class SceneListItem {
    private final I00I010l appointmentSwitch;
    private final Integer executeDuration;
    private final Integer periodCount;
    private final String sceneCode;
    private final long sceneId;
    private final String sceneName;
    private final Long startTime;
    private final Integer status;
    public static final Companion Companion = new Companion(null);
    public static final int $stable = 8;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return SceneListItem$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public SceneListItem() {
        this(0L, (String) null, (String) null, (I00I010l) null, (Integer) null, (Integer) null, (Integer) null, (Long) null, GF2Field.MASK, (AbstractC0916l5) null);
    }

    public static /* synthetic */ SceneListItem copy$default(SceneListItem sceneListItem, long j, String str, String str2, I00I010l i00I010l, Integer num, Integer num2, Integer num3, Long l, int i, Object obj) {
        if ((i & 1) != 0) {
            j = sceneListItem.sceneId;
        }
        long j2 = j;
        if ((i & 2) != 0) {
            str = sceneListItem.sceneCode;
        }
        String str3 = str;
        if ((i & 4) != 0) {
            str2 = sceneListItem.sceneName;
        }
        String str4 = str2;
        if ((i & 8) != 0) {
            i00I010l = sceneListItem.appointmentSwitch;
        }
        return sceneListItem.copy(j2, str3, str4, i00I010l, (i & 16) != 0 ? sceneListItem.periodCount : num, (i & 32) != 0 ? sceneListItem.status : num2, (i & 64) != 0 ? sceneListItem.executeDuration : num3, (i & 128) != 0 ? sceneListItem.startTime : l);
    }

    public static final /* synthetic */ void write$Self$app_release(SceneListItem sceneListItem, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || sceneListItem.sceneId != 0) {
            ((C1087oF) i2).I0oIo(serialDescriptor, 0, sceneListItem.sceneId);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(sceneListItem.sceneCode, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 1, sceneListItem.sceneCode);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(sceneListItem.sceneName, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 2, sceneListItem.sceneName);
        }
        if (i2.I0OooI11(serialDescriptor) || sceneListItem.appointmentSwitch != null) {
            i2.I0l0o(serialDescriptor, 3, C0281Ui.I00, sceneListItem.appointmentSwitch);
        }
        if (i2.I0OooI11(serialDescriptor) || sceneListItem.periodCount != null) {
            i2.I0l0o(serialDescriptor, 4, C1573xh.I00, sceneListItem.periodCount);
        }
        if (i2.I0OooI11(serialDescriptor) || sceneListItem.status != null) {
            i2.I0l0o(serialDescriptor, 5, C1573xh.I00, sceneListItem.status);
        }
        if (i2.I0OooI11(serialDescriptor) || sceneListItem.executeDuration != null) {
            i2.I0l0o(serialDescriptor, 6, C1573xh.I00, sceneListItem.executeDuration);
        }
        if (!i2.I0OooI11(serialDescriptor) && sceneListItem.startTime == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 7, C0147Km.I00, sceneListItem.startTime);
    }

    public final long component1() {
        return this.sceneId;
    }

    public final String component2() {
        return this.sceneCode;
    }

    public final String component3() {
        return this.sceneName;
    }

    public final I00I010l component4() {
        return this.appointmentSwitch;
    }

    public final Integer component5() {
        return this.periodCount;
    }

    public final Integer component6() {
        return this.status;
    }

    public final Integer component7() {
        return this.executeDuration;
    }

    public final Long component8() {
        return this.startTime;
    }

    public final SceneListItem copy(long j, String str, String str2, I00I010l i00I010l, Integer num, Integer num2, Integer num3, Long l) {
        AbstractC0280Uh.I0O(str, "sceneCode");
        AbstractC0280Uh.I0O(str2, "sceneName");
        return new SceneListItem(j, str, str2, i00I010l, num, num2, num3, l);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof SceneListItem)) {
            return false;
        }
        SceneListItem sceneListItem = (SceneListItem) obj;
        return this.sceneId == sceneListItem.sceneId && AbstractC0280Uh.I00oOIl(this.sceneCode, sceneListItem.sceneCode) && AbstractC0280Uh.I00oOIl(this.sceneName, sceneListItem.sceneName) && AbstractC0280Uh.I00oOIl(this.appointmentSwitch, sceneListItem.appointmentSwitch) && AbstractC0280Uh.I00oOIl(this.periodCount, sceneListItem.periodCount) && AbstractC0280Uh.I00oOIl(this.status, sceneListItem.status) && AbstractC0280Uh.I00oOIl(this.executeDuration, sceneListItem.executeDuration) && AbstractC0280Uh.I00oOIl(this.startTime, sceneListItem.startTime);
    }

    public final I00I010l getAppointmentSwitch() {
        return this.appointmentSwitch;
    }

    public final Integer getExecuteDuration() {
        return this.executeDuration;
    }

    public final Integer getPeriodCount() {
        return this.periodCount;
    }

    public final String getSceneCode() {
        return this.sceneCode;
    }

    public final long getSceneId() {
        return this.sceneId;
    }

    public final String getSceneName() {
        return this.sceneName;
    }

    public final Long getStartTime() {
        return this.startTime;
    }

    public final Integer getStatus() {
        return this.status;
    }

    public int hashCode() {
        int iI00I010l = AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(Long.hashCode(this.sceneId) * 31, 31, this.sceneCode), 31, this.sceneName);
        I00I010l i00I010l = this.appointmentSwitch;
        int iHashCode = (iI00I010l + (i00I010l == null ? 0 : i00I010l.hashCode())) * 31;
        Integer num = this.periodCount;
        int iHashCode2 = (iHashCode + (num == null ? 0 : num.hashCode())) * 31;
        Integer num2 = this.status;
        int iHashCode3 = (iHashCode2 + (num2 == null ? 0 : num2.hashCode())) * 31;
        Integer num3 = this.executeDuration;
        int iHashCode4 = (iHashCode3 + (num3 == null ? 0 : num3.hashCode())) * 31;
        Long l = this.startTime;
        return iHashCode4 + (l != null ? l.hashCode() : 0);
    }

    public final boolean isAppointmentOn() {
        String strI000;
        String string;
        I00I010l i00I010l = this.appointmentSwitch;
        String lowerCase = null;
        Integer numI001oI = i00I010l != null ? AbstractC0073Fi.I001oI(i00I010l) : null;
        if (numI001oI != null) {
            return numI001oI.intValue() == 1;
        }
        I00I010l i00I010l2 = this.appointmentSwitch;
        if (i00I010l2 != null && (strI000 = AbstractC0073Fi.I000(i00I010l2)) != null && (string = AbstractC1608yF.I1ol1(strI000).toString()) != null) {
            lowerCase = string.toLowerCase(Locale.ROOT);
            AbstractC0280Uh.I0I1OIIo(lowerCase, "toLowerCase(...)");
        }
        return AbstractC0280Uh.I00oOIl(lowerCase, "1") || AbstractC0280Uh.I00oOIl(lowerCase, BooleanUtils.TRUE) || AbstractC0280Uh.I00oOIl(lowerCase, AbstractCircuitBreaker.PROPERTY_NAME);
    }

    public final boolean isExecuting() {
        Integer num;
        Integer num2 = this.status;
        return (num2 != null && num2.intValue() == 1) || ((num = this.status) != null && num.intValue() == 2);
    }

    public String toString() {
        return "SceneListItem(sceneId=" + this.sceneId + ", sceneCode=" + this.sceneCode + ", sceneName=" + this.sceneName + ", appointmentSwitch=" + this.appointmentSwitch + ", periodCount=" + this.periodCount + ", status=" + this.status + ", executeDuration=" + this.executeDuration + ", startTime=" + this.startTime + ")";
    }

    public /* synthetic */ SceneListItem(int i, long j, String str, String str2, I00I010l i00I010l, Integer num, Integer num2, Integer num3, Long l, IC ic) {
        this.sceneId = (i & 1) == 0 ? 0L : j;
        if ((i & 2) == 0) {
            this.sceneCode = "";
        } else {
            this.sceneCode = str;
        }
        if ((i & 4) == 0) {
            this.sceneName = "";
        } else {
            this.sceneName = str2;
        }
        if ((i & 8) == 0) {
            this.appointmentSwitch = null;
        } else {
            this.appointmentSwitch = i00I010l;
        }
        if ((i & 16) == 0) {
            this.periodCount = null;
        } else {
            this.periodCount = num;
        }
        if ((i & 32) == 0) {
            this.status = null;
        } else {
            this.status = num2;
        }
        if ((i & 64) == 0) {
            this.executeDuration = null;
        } else {
            this.executeDuration = num3;
        }
        if ((i & 128) == 0) {
            this.startTime = null;
        } else {
            this.startTime = l;
        }
    }

    public SceneListItem(long j, String str, String str2, I00I010l i00I010l, Integer num, Integer num2, Integer num3, Long l) {
        AbstractC0280Uh.I0O(str, "sceneCode");
        AbstractC0280Uh.I0O(str2, "sceneName");
        this.sceneId = j;
        this.sceneCode = str;
        this.sceneName = str2;
        this.appointmentSwitch = i00I010l;
        this.periodCount = num;
        this.status = num2;
        this.executeDuration = num3;
        this.startTime = l;
    }

    public /* synthetic */ SceneListItem(long j, String str, String str2, I00I010l i00I010l, Integer num, Integer num2, Integer num3, Long l, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? 0L : j, (i & 2) != 0 ? "" : str, (i & 4) != 0 ? "" : str2, (i & 8) != 0 ? null : i00I010l, (i & 16) != 0 ? null : num, (i & 32) != 0 ? null : num2, (i & 64) != 0 ? null : num3, (i & 128) != 0 ? null : l);
    }
}
