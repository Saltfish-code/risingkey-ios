package com.risingkey.app.data.model;

import java.util.Iterator;
import java.util.List;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.AbstractC1608yF;
import o0.D8;
import org.bouncycastle.i18n.ErrorBundle;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class SmartTravelSceneUi {
    public static final int $stable = 8;
    private final SceneNew detail;
    private final SceneListItem summary;

    public SmartTravelSceneUi(SceneListItem sceneListItem, SceneNew sceneNew) {
        AbstractC0280Uh.I0O(sceneListItem, ErrorBundle.SUMMARY_ENTRY);
        this.summary = sceneListItem;
        this.detail = sceneNew;
    }

    public static /* synthetic */ SmartTravelSceneUi copy$default(SmartTravelSceneUi smartTravelSceneUi, SceneListItem sceneListItem, SceneNew sceneNew, int i, Object obj) {
        if ((i & 1) != 0) {
            sceneListItem = smartTravelSceneUi.summary;
        }
        if ((i & 2) != 0) {
            sceneNew = smartTravelSceneUi.detail;
        }
        return smartTravelSceneUi.copy(sceneListItem, sceneNew);
    }

    public final SceneListItem component1() {
        return this.summary;
    }

    public final SceneNew component2() {
        return this.detail;
    }

    public final SmartTravelSceneUi copy(SceneListItem sceneListItem, SceneNew sceneNew) {
        AbstractC0280Uh.I0O(sceneListItem, ErrorBundle.SUMMARY_ENTRY);
        return new SmartTravelSceneUi(sceneListItem, sceneNew);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof SmartTravelSceneUi)) {
            return false;
        }
        SmartTravelSceneUi smartTravelSceneUi = (SmartTravelSceneUi) obj;
        return AbstractC0280Uh.I00oOIl(this.summary, smartTravelSceneUi.summary) && AbstractC0280Uh.I00oOIl(this.detail, smartTravelSceneUi.detail);
    }

    public final SceneNew getDetail() {
        return this.detail;
    }

    public final int getEnabledPeriodCount() {
        SceneNew sceneNew = this.detail;
        int i = 0;
        if (sceneNew != null) {
            List<PeriodVO> periodList = sceneNew.getPeriodList();
            if (periodList == null || !periodList.isEmpty()) {
                Iterator<T> it = periodList.iterator();
                while (it.hasNext()) {
                    if (((PeriodVO) it.next()).isEnabled() && (i = i + 1) < 0) {
                        throw new ArithmeticException("Count overflow has happened.");
                    }
                }
                return i;
            }
        } else if (this.summary.isAppointmentOn()) {
            Integer periodCount = this.summary.getPeriodCount();
            int iIntValue = periodCount != null ? periodCount.intValue() : 1;
            if (iIntValue < 1) {
                return 1;
            }
            return iIntValue;
        }
        return 0;
    }

    public final List<PeriodVO> getPeriods() {
        SceneNew sceneNew = this.detail;
        List<PeriodVO> periodList = sceneNew != null ? sceneNew.getPeriodList() : null;
        return periodList == null ? D8.I00I010l : periodList;
    }

    public final long getSceneId() {
        SceneNew sceneNew = this.detail;
        if (sceneNew != null) {
            Long lValueOf = Long.valueOf(sceneNew.getSceneId());
            if (lValueOf.longValue() <= 0) {
                lValueOf = null;
            }
            if (lValueOf != null) {
                return lValueOf.longValue();
            }
        }
        return this.summary.getSceneId();
    }

    public final String getSceneName() {
        String sceneName;
        SceneNew sceneNew = this.detail;
        if (sceneNew != null && (sceneName = sceneNew.getSceneName()) != null) {
            if (AbstractC1608yF.I1IIO1l(sceneName)) {
                sceneName = null;
            }
            if (sceneName != null) {
                return sceneName;
            }
        }
        String sceneName2 = this.summary.getSceneName();
        return AbstractC1608yF.I1IIO1l(sceneName2) ? "智慧出行" : sceneName2;
    }

    public final SceneListItem getSummary() {
        return this.summary;
    }

    public int hashCode() {
        int iHashCode = this.summary.hashCode() * 31;
        SceneNew sceneNew = this.detail;
        return iHashCode + (sceneNew == null ? 0 : sceneNew.hashCode());
    }

    public String toString() {
        return "SmartTravelSceneUi(summary=" + this.summary + ", detail=" + this.detail + ")";
    }

    public /* synthetic */ SmartTravelSceneUi(SceneListItem sceneListItem, SceneNew sceneNew, int i, AbstractC0916l5 abstractC0916l5) {
        this(sceneListItem, (i & 2) != 0 ? null : sceneNew);
    }
}
