package com.risingkey.app.data.model;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Iterator;
import java.util.List;
import java.util.Map;
import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0643fo;
import o0.AbstractC0916l5;
import o0.AbstractC1388tw;
import o0.B0;
import o0.C0;
import o0.C1087oF;
import o0.C1573xh;
import o0.D8;
import o0.EnumC0438bl;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.InterfaceC0322Xk;
import o0.O8;
import o0.Pt;
import o0.Yn;
import o0.lOll01;
import o0.oo1lO;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class PeriodVO {
    private final int appointmentSwitch;
    private final int travelHour;
    private final int travelMinutes;
    private final List<Integer> travelPeriod;
    public static final Companion Companion = new Companion(null);
    public static final int $stable = 8;
    private static final InterfaceC0322Xk[] $childSerializers = {null, null, null, AbstractC0643fo.I0ol0(EnumC0438bl.I00I010l, new oo1lO(17))};

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return PeriodVO$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public PeriodVO() {
        this(0, 0, 0, (List) null, 15, (AbstractC0916l5) null);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final /* synthetic */ KSerializer _childSerializers$_anonymous_() {
        return new lOll01(C1573xh.I00, 0);
    }

    /* JADX WARN: Multi-variable type inference failed */
    public static /* synthetic */ PeriodVO copy$default(PeriodVO periodVO, int i, int i2, int i3, List list, int i4, Object obj) {
        if ((i4 & 1) != 0) {
            i = periodVO.appointmentSwitch;
        }
        if ((i4 & 2) != 0) {
            i2 = periodVO.travelHour;
        }
        if ((i4 & 4) != 0) {
            i3 = periodVO.travelMinutes;
        }
        if ((i4 & 8) != 0) {
            list = periodVO.travelPeriod;
        }
        return periodVO.copy(i, i2, i3, list);
    }

    public static final /* synthetic */ void write$Self$app_release(PeriodVO periodVO, I2 i2, SerialDescriptor serialDescriptor) {
        InterfaceC0322Xk[] interfaceC0322XkArr = $childSerializers;
        if (i2.I0OooI11(serialDescriptor) || periodVO.appointmentSwitch != 1) {
            ((C1087oF) i2).I0oIIIl0(0, periodVO.appointmentSwitch, serialDescriptor);
        }
        if (i2.I0OooI11(serialDescriptor) || periodVO.travelHour != 8) {
            ((C1087oF) i2).I0oIIIl0(1, periodVO.travelHour, serialDescriptor);
        }
        if (i2.I0OooI11(serialDescriptor) || periodVO.travelMinutes != 0) {
            ((C1087oF) i2).I0oIIIl0(2, periodVO.travelMinutes, serialDescriptor);
        }
        if (!i2.I0OooI11(serialDescriptor) && periodVO.travelPeriod == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 3, (KSerializer) interfaceC0322XkArr[3].getValue(), periodVO.travelPeriod);
    }

    public final int component1() {
        return this.appointmentSwitch;
    }

    public final int component2() {
        return this.travelHour;
    }

    public final int component3() {
        return this.travelMinutes;
    }

    public final List<Integer> component4() {
        return this.travelPeriod;
    }

    public final PeriodVO copy(int i, int i2, int i3, List<Integer> list) {
        return new PeriodVO(i, i2, i3, list);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof PeriodVO)) {
            return false;
        }
        PeriodVO periodVO = (PeriodVO) obj;
        return this.appointmentSwitch == periodVO.appointmentSwitch && this.travelHour == periodVO.travelHour && this.travelMinutes == periodVO.travelMinutes && AbstractC0280Uh.I00oOIl(this.travelPeriod, periodVO.travelPeriod);
    }

    public final String formattedRepeat() {
        List list = this.travelPeriod;
        if (list == null) {
            list = D8.I00I010l;
        }
        List listIOOl0 = B0.IOOl0(B0.IIl(list));
        if (listIOOl0.isEmpty()) {
            return "仅一次";
        }
        if (listIOOl0.equals(C0.III(1, 2, 3, 4, 5, 6, 7))) {
            return "每天";
        }
        if (listIOOl0.equals(C0.III(1, 2, 3, 4, 5))) {
            return "工作日（周一至周五）";
        }
        if (listIOOl0.equals(C0.III(6, 7))) {
            return "周末（周六、周日）";
        }
        Map mapI1OlIO = Yn.I1OlIO(new Pt(1, "周一"), new Pt(2, "周二"), new Pt(3, "周三"), new Pt(4, "周四"), new Pt(5, "周五"), new Pt(6, "周六"), new Pt(7, "周日"));
        ArrayList arrayList = new ArrayList();
        Iterator it = listIOOl0.iterator();
        while (it.hasNext()) {
            String str = (String) mapI1OlIO.get(Integer.valueOf(((Number) it.next()).intValue()));
            if (str != null) {
                arrayList.add(str);
            }
        }
        return B0.IO1I(arrayList, "、", null, null, null, 62);
    }

    public final String formattedTime() {
        return String.format("%02d:%02d", Arrays.copyOf(new Object[]{Integer.valueOf(AbstractC1388tw.I00l0lo(this.travelHour, 0, 23)), Integer.valueOf(AbstractC1388tw.I00l0lo(this.travelMinutes, 0, 59))}, 2));
    }

    public final int getAppointmentSwitch() {
        return this.appointmentSwitch;
    }

    public final int getTravelHour() {
        return this.travelHour;
    }

    public final int getTravelMinutes() {
        return this.travelMinutes;
    }

    public final List<Integer> getTravelPeriod() {
        return this.travelPeriod;
    }

    public int hashCode() {
        int iI000 = O8.I000(this.travelMinutes, O8.I000(this.travelHour, Integer.hashCode(this.appointmentSwitch) * 31, 31), 31);
        List<Integer> list = this.travelPeriod;
        return iI000 + (list == null ? 0 : list.hashCode());
    }

    public final boolean isEnabled() {
        return this.appointmentSwitch == 1;
    }

    public String toString() {
        return "PeriodVO(appointmentSwitch=" + this.appointmentSwitch + ", travelHour=" + this.travelHour + ", travelMinutes=" + this.travelMinutes + ", travelPeriod=" + this.travelPeriod + ")";
    }

    public /* synthetic */ PeriodVO(int i, int i2, int i3, int i4, List list, IC ic) {
        this.appointmentSwitch = (i & 1) == 0 ? 1 : i2;
        if ((i & 2) == 0) {
            this.travelHour = 8;
        } else {
            this.travelHour = i3;
        }
        if ((i & 4) == 0) {
            this.travelMinutes = 0;
        } else {
            this.travelMinutes = i4;
        }
        if ((i & 8) == 0) {
            this.travelPeriod = null;
        } else {
            this.travelPeriod = list;
        }
    }

    public PeriodVO(int i, int i2, int i3, List<Integer> list) {
        this.appointmentSwitch = i;
        this.travelHour = i2;
        this.travelMinutes = i3;
        this.travelPeriod = list;
    }

    public /* synthetic */ PeriodVO(int i, int i2, int i3, List list, int i4, AbstractC0916l5 abstractC0916l5) {
        this((i4 & 1) != 0 ? 1 : i, (i4 & 2) != 0 ? 8 : i2, (i4 & 4) != 0 ? 0 : i3, (i4 & 8) != 0 ? null : list);
    }
}
