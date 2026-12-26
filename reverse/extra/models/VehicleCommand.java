package com.risingkey.app.data.model;

import java.util.ArrayList;
import java.util.Iterator;
import java.util.LinkedHashMap;
import java.util.List;
import kotlinx.serialization.json.I001oI;
import o0.AbstractC0073Fi;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.AbstractC1388tw;
import o0.C0141Kg;
import o0.C0182Ni;
import o0.D0;
import o0.InterfaceC0614f9;
import o0.O8;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public abstract class VehicleCommand {
    public static final int $stable = 0;
    private final String commandType;
    private final String displayName;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class AcSwitch extends VehicleCommand {
        public static final int $stable = 0;
        private final boolean turnOn;

        public AcSwitch(boolean z) {
            super("acSwitch", z ? "开启空调" : "关闭空调", null);
            this.turnOn = z;
        }

        public static /* synthetic */ AcSwitch copy$default(AcSwitch acSwitch, boolean z, int i, Object obj) {
            if ((i & 1) != 0) {
                z = acSwitch.turnOn;
            }
            return acSwitch.copy(z);
        }

        @Override // com.risingkey.app.data.model.VehicleCommand
        public I001oI buildApplication() {
            LinkedHashMap linkedHashMap = new LinkedHashMap();
            Integer numValueOf = Integer.valueOf(this.turnOn ? 2 : 0);
            C0141Kg c0141Kg = AbstractC0073Fi.I00;
            return new I001oI(linkedHashMap);
        }

        public final boolean component1() {
            return this.turnOn;
        }

        public final AcSwitch copy(boolean z) {
            return new AcSwitch(z);
        }

        public boolean equals(Object obj) {
            if (this == obj) {
                return true;
            }
            return (obj instanceof AcSwitch) && this.turnOn == ((AcSwitch) obj).turnOn;
        }

        public final boolean getTurnOn() {
            return this.turnOn;
        }

        public int hashCode() {
            return Boolean.hashCode(this.turnOn);
        }

        public String toString() {
            return "AcSwitch(turnOn=" + this.turnOn + ")";
        }
    }

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class AcTargetTemp extends VehicleCommand {
        public static final int $stable = 0;
        private final int temperature;

        public AcTargetTemp(int i) {
            super("acTarget", O8.I00oOIl("设定空调 ", i, "℃"), null);
            this.temperature = i;
        }

        public static /* synthetic */ AcTargetTemp copy$default(AcTargetTemp acTargetTemp, int i, int i2, Object obj) {
            if ((i2 & 1) != 0) {
                i = acTargetTemp.temperature;
            }
            return acTargetTemp.copy(i);
        }

        @Override // com.risingkey.app.data.model.VehicleCommand
        public I001oI buildApplication() {
            LinkedHashMap linkedHashMap = new LinkedHashMap();
            Integer numValueOf = Integer.valueOf(AbstractC1388tw.I00l0lo(this.temperature, 18, 32));
            C0141Kg c0141Kg = AbstractC0073Fi.I00;
            return new I001oI(linkedHashMap);
        }

        public final int component1() {
            return this.temperature;
        }

        public final AcTargetTemp copy(int i) {
            return new AcTargetTemp(i);
        }

        public boolean equals(Object obj) {
            if (this == obj) {
                return true;
            }
            return (obj instanceof AcTargetTemp) && this.temperature == ((AcTargetTemp) obj).temperature;
        }

        public final int getTemperature() {
            return this.temperature;
        }

        public int hashCode() {
            return Integer.hashCode(this.temperature);
        }

        public String toString() {
            return O8.I00oOIl("AcTargetTemp(temperature=", this.temperature, ")");
        }
    }

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Lock extends VehicleCommand {
        public static final int $stable = 0;
        public static final Lock INSTANCE = new Lock();

        private Lock() {
            super("lock", "锁车", null);
        }

        @Override // com.risingkey.app.data.model.VehicleCommand
        public I001oI buildApplication() {
            LinkedHashMap linkedHashMap = new LinkedHashMap();
            C0141Kg c0141Kg = AbstractC0073Fi.I00;
            return new I001oI(linkedHashMap);
        }

        public boolean equals(Object obj) {
            return this == obj || (obj instanceof Lock);
        }

        public int hashCode() {
            return -970914016;
        }

        public String toString() {
            return "Lock";
        }
    }

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class RearWindowHeat extends VehicleCommand {
        public static final int $stable = 0;
        private final boolean turnOn;

        public RearWindowHeat(boolean z) {
            super("acHtdRrWnd", z ? "开启后窗加热" : "关闭后窗加热", null);
            this.turnOn = z;
        }

        public static /* synthetic */ RearWindowHeat copy$default(RearWindowHeat rearWindowHeat, boolean z, int i, Object obj) {
            if ((i & 1) != 0) {
                z = rearWindowHeat.turnOn;
            }
            return rearWindowHeat.copy(z);
        }

        @Override // com.risingkey.app.data.model.VehicleCommand
        public I001oI buildApplication() {
            LinkedHashMap linkedHashMap = new LinkedHashMap();
            Integer numValueOf = Integer.valueOf(this.turnOn ? 1 : 0);
            C0141Kg c0141Kg = AbstractC0073Fi.I00;
            return new I001oI(linkedHashMap);
        }

        public final boolean component1() {
            return this.turnOn;
        }

        public final RearWindowHeat copy(boolean z) {
            return new RearWindowHeat(z);
        }

        public boolean equals(Object obj) {
            if (this == obj) {
                return true;
            }
            return (obj instanceof RearWindowHeat) && this.turnOn == ((RearWindowHeat) obj).turnOn;
        }

        public final boolean getTurnOn() {
            return this.turnOn;
        }

        public int hashCode() {
            return Boolean.hashCode(this.turnOn);
        }

        public String toString() {
            return "RearWindowHeat(turnOn=" + this.turnOn + ")";
        }
    }

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class SeatHeating extends VehicleCommand {
        public static final int $stable = 8;
        private final int level;
        private final List<SeatPosition> seats;

        /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
        /* JADX WARN: Multi-variable type inference failed */
        public SeatHeating(int i, List<? extends SeatPosition> list) {
            super("seatHeating", i == 4 ? "关闭座椅加热" : O8.I00oOIl("座椅加热 ", i, " 档"), null);
            AbstractC0280Uh.I0O(list, "seats");
            this.level = i;
            this.seats = list;
        }

        /* JADX WARN: Multi-variable type inference failed */
        public static /* synthetic */ SeatHeating copy$default(SeatHeating seatHeating, int i, List list, int i2, Object obj) {
            if ((i2 & 1) != 0) {
                i = seatHeating.level;
            }
            if ((i2 & 2) != 0) {
                list = seatHeating.seats;
            }
            return seatHeating.copy(i, list);
        }

        @Override // com.risingkey.app.data.model.VehicleCommand
        public I001oI buildApplication() {
            LinkedHashMap linkedHashMap = new LinkedHashMap();
            Integer numValueOf = Integer.valueOf(this.level);
            C0141Kg c0141Kg = AbstractC0073Fi.I00;
            List<SeatPosition> list = this.seats;
            ArrayList arrayList = new ArrayList(D0.IIIlI(list, 10));
            Iterator<T> it = list.iterator();
            while (it.hasNext()) {
                arrayList.add(new C0182Ni(Integer.valueOf(((SeatPosition) it.next()).getId()), false));
            }
            return new I001oI(linkedHashMap);
        }

        public final int component1() {
            return this.level;
        }

        public final List<SeatPosition> component2() {
            return this.seats;
        }

        public final SeatHeating copy(int i, List<? extends SeatPosition> list) {
            AbstractC0280Uh.I0O(list, "seats");
            return new SeatHeating(i, list);
        }

        public boolean equals(Object obj) {
            if (this == obj) {
                return true;
            }
            if (!(obj instanceof SeatHeating)) {
                return false;
            }
            SeatHeating seatHeating = (SeatHeating) obj;
            return this.level == seatHeating.level && AbstractC0280Uh.I00oOIl(this.seats, seatHeating.seats);
        }

        public final int getLevel() {
            return this.level;
        }

        public final List<SeatPosition> getSeats() {
            return this.seats;
        }

        public int hashCode() {
            return this.seats.hashCode() + (Integer.hashCode(this.level) * 31);
        }

        public String toString() {
            return "SeatHeating(level=" + this.level + ", seats=" + this.seats + ")";
        }
    }

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class SeatVent extends VehicleCommand {
        public static final int $stable = 8;
        private final int level;
        private final List<SeatPosition> seats;

        /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
        /* JADX WARN: Multi-variable type inference failed */
        public SeatVent(int i, List<? extends SeatPosition> list) {
            super("seatVent", i == 4 ? "关闭座椅通风" : O8.I00oOIl("座椅通风 ", i, " 档"), null);
            AbstractC0280Uh.I0O(list, "seats");
            this.level = i;
            this.seats = list;
        }

        /* JADX WARN: Multi-variable type inference failed */
        public static /* synthetic */ SeatVent copy$default(SeatVent seatVent, int i, List list, int i2, Object obj) {
            if ((i2 & 1) != 0) {
                i = seatVent.level;
            }
            if ((i2 & 2) != 0) {
                list = seatVent.seats;
            }
            return seatVent.copy(i, list);
        }

        @Override // com.risingkey.app.data.model.VehicleCommand
        public I001oI buildApplication() {
            LinkedHashMap linkedHashMap = new LinkedHashMap();
            Integer numValueOf = Integer.valueOf(this.level);
            C0141Kg c0141Kg = AbstractC0073Fi.I00;
            List<SeatPosition> list = this.seats;
            ArrayList arrayList = new ArrayList(D0.IIIlI(list, 10));
            Iterator<T> it = list.iterator();
            while (it.hasNext()) {
                arrayList.add(new C0182Ni(Integer.valueOf(((SeatPosition) it.next()).getId()), false));
            }
            return new I001oI(linkedHashMap);
        }

        public final int component1() {
            return this.level;
        }

        public final List<SeatPosition> component2() {
            return this.seats;
        }

        public final SeatVent copy(int i, List<? extends SeatPosition> list) {
            AbstractC0280Uh.I0O(list, "seats");
            return new SeatVent(i, list);
        }

        public boolean equals(Object obj) {
            if (this == obj) {
                return true;
            }
            if (!(obj instanceof SeatVent)) {
                return false;
            }
            SeatVent seatVent = (SeatVent) obj;
            return this.level == seatVent.level && AbstractC0280Uh.I00oOIl(this.seats, seatVent.seats);
        }

        public final int getLevel() {
            return this.level;
        }

        public final List<SeatPosition> getSeats() {
            return this.seats;
        }

        public int hashCode() {
            return this.seats.hashCode() + (Integer.hashCode(this.level) * 31);
        }

        public String toString() {
            return "SeatVent(level=" + this.level + ", seats=" + this.seats + ")";
        }
    }

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Seek extends VehicleCommand {
        public static final int $stable = 0;
        private final int durationSeconds;
        private final boolean start;

        /* JADX WARN: Multi-variable type inference failed */
        public Seek() {
            this(false, 0 == true ? 1 : 0, 3, null);
        }

        public static /* synthetic */ Seek copy$default(Seek seek, boolean z, int i, int i2, Object obj) {
            if ((i2 & 1) != 0) {
                z = seek.start;
            }
            if ((i2 & 2) != 0) {
                i = seek.durationSeconds;
            }
            return seek.copy(z, i);
        }

        @Override // com.risingkey.app.data.model.VehicleCommand
        public I001oI buildApplication() {
            LinkedHashMap linkedHashMap = new LinkedHashMap();
            Integer numValueOf = Integer.valueOf(this.start ? 1 : 0);
            C0141Kg c0141Kg = AbstractC0073Fi.I00;
            Integer numValueOf2 = Integer.valueOf(this.durationSeconds);
            C0141Kg c0141Kg2 = AbstractC0073Fi.I00;
            return new I001oI(linkedHashMap);
        }

        public final boolean component1() {
            return this.start;
        }

        public final int component2() {
            return this.durationSeconds;
        }

        public final Seek copy(boolean z, int i) {
            return new Seek(z, i);
        }

        public boolean equals(Object obj) {
            if (this == obj) {
                return true;
            }
            if (!(obj instanceof Seek)) {
                return false;
            }
            Seek seek = (Seek) obj;
            return this.start == seek.start && this.durationSeconds == seek.durationSeconds;
        }

        public final int getDurationSeconds() {
            return this.durationSeconds;
        }

        public final boolean getStart() {
            return this.start;
        }

        public int hashCode() {
            return Integer.hashCode(this.durationSeconds) + (Boolean.hashCode(this.start) * 31);
        }

        public String toString() {
            return "Seek(start=" + this.start + ", durationSeconds=" + this.durationSeconds + ")";
        }

        public /* synthetic */ Seek(boolean z, int i, int i2, AbstractC0916l5 abstractC0916l5) {
            this((i2 & 1) != 0 ? true : z, (i2 & 2) != 0 ? 30 : i);
        }

        public Seek(boolean z, int i) {
            super("seek", z ? "闪灯鸣笛寻车" : "停止寻车", null);
            this.start = z;
            this.durationSeconds = i;
        }
    }

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class SilentUnlockTrunk extends VehicleCommand {
        public static final int $stable = 0;
        private final int value;

        public SilentUnlockTrunk() {
            this(0, 1, null);
        }

        public static /* synthetic */ SilentUnlockTrunk copy$default(SilentUnlockTrunk silentUnlockTrunk, int i, int i2, Object obj) {
            if ((i2 & 1) != 0) {
                i = silentUnlockTrunk.value;
            }
            return silentUnlockTrunk.copy(i);
        }

        @Override // com.risingkey.app.data.model.VehicleCommand
        public I001oI buildApplication() {
            LinkedHashMap linkedHashMap = new LinkedHashMap();
            Integer numValueOf = Integer.valueOf(AbstractC1388tw.I00l0lo(this.value, 1, 15));
            C0141Kg c0141Kg = AbstractC0073Fi.I00;
            return new I001oI(linkedHashMap);
        }

        public final int component1() {
            return this.value;
        }

        public final SilentUnlockTrunk copy(int i) {
            return new SilentUnlockTrunk(i);
        }

        public boolean equals(Object obj) {
            if (this == obj) {
                return true;
            }
            return (obj instanceof SilentUnlockTrunk) && this.value == ((SilentUnlockTrunk) obj).value;
        }

        public final int getValue() {
            return this.value;
        }

        public int hashCode() {
            return Integer.hashCode(this.value);
        }

        public String toString() {
            return O8.I00oOIl("SilentUnlockTrunk(value=", this.value, ")");
        }

        public SilentUnlockTrunk(int i) {
            super("silentUnlck", "开启后备箱", null);
            this.value = i;
        }

        public /* synthetic */ SilentUnlockTrunk(int i, int i2, AbstractC0916l5 abstractC0916l5) {
            this((i2 & 1) != 0 ? 15 : i);
        }
    }

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class SunShade extends VehicleCommand {
        public static final int $stable = 0;
        private final boolean open;

        public SunShade(boolean z) {
            super("sunShade", z ? "打开遮阳帘" : "关闭遮阳帘", null);
            this.open = z;
        }

        public static /* synthetic */ SunShade copy$default(SunShade sunShade, boolean z, int i, Object obj) {
            if ((i & 1) != 0) {
                z = sunShade.open;
            }
            return sunShade.copy(z);
        }

        @Override // com.risingkey.app.data.model.VehicleCommand
        public I001oI buildApplication() {
            LinkedHashMap linkedHashMap = new LinkedHashMap();
            Integer numValueOf = Integer.valueOf(this.open ? 100 : 0);
            C0141Kg c0141Kg = AbstractC0073Fi.I00;
            return new I001oI(linkedHashMap);
        }

        public final boolean component1() {
            return this.open;
        }

        public final SunShade copy(boolean z) {
            return new SunShade(z);
        }

        public boolean equals(Object obj) {
            if (this == obj) {
                return true;
            }
            return (obj instanceof SunShade) && this.open == ((SunShade) obj).open;
        }

        public final boolean getOpen() {
            return this.open;
        }

        public int hashCode() {
            return Boolean.hashCode(this.open);
        }

        public String toString() {
            return "SunShade(open=" + this.open + ")";
        }
    }

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Unlock extends VehicleCommand {
        public static final int $stable = 0;
        public static final Unlock INSTANCE = new Unlock();

        private Unlock() {
            super("lock", "解锁", null);
        }

        @Override // com.risingkey.app.data.model.VehicleCommand
        public I001oI buildApplication() {
            LinkedHashMap linkedHashMap = new LinkedHashMap();
            C0141Kg c0141Kg = AbstractC0073Fi.I00;
            return new I001oI(linkedHashMap);
        }

        public boolean equals(Object obj) {
            return this == obj || (obj instanceof Unlock);
        }

        public int hashCode() {
            return -783452167;
        }

        public String toString() {
            return "Unlock";
        }
    }

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Window extends VehicleCommand {
        public static final int $stable = 0;
        private final WindowAction action;

        /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
        public Window(WindowAction windowAction) {
            super("window", windowAction.getLabel(), null);
            AbstractC0280Uh.I0O(windowAction, "action");
            this.action = windowAction;
        }

        public static /* synthetic */ Window copy$default(Window window, WindowAction windowAction, int i, Object obj) {
            if ((i & 1) != 0) {
                windowAction = window.action;
            }
            return window.copy(windowAction);
        }

        @Override // com.risingkey.app.data.model.VehicleCommand
        public I001oI buildApplication() {
            LinkedHashMap linkedHashMap = new LinkedHashMap();
            Integer numValueOf = Integer.valueOf(this.action.getValue());
            C0141Kg c0141Kg = AbstractC0073Fi.I00;
            return new I001oI(linkedHashMap);
        }

        public final WindowAction component1() {
            return this.action;
        }

        public final Window copy(WindowAction windowAction) {
            AbstractC0280Uh.I0O(windowAction, "action");
            return new Window(windowAction);
        }

        public boolean equals(Object obj) {
            if (this == obj) {
                return true;
            }
            return (obj instanceof Window) && this.action == ((Window) obj).action;
        }

        public final WindowAction getAction() {
            return this.action;
        }

        public int hashCode() {
            return this.action.hashCode();
        }

        public String toString() {
            return "Window(action=" + this.action + ")";
        }
    }

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public enum WindowAction {
        CLOSE(1, "关闭车窗"),
        OPEN(2, "打开车窗"),
        VENT(3, "车窗通风");

        private static final /* synthetic */ InterfaceC0614f9 $ENTRIES = AbstractC0280Uh.I0l1ol1I(values());
        private final String label;
        private final int value;

        WindowAction(int i, String str) {
            this.value = i;
            this.label = str;
        }

        public static InterfaceC0614f9 getEntries() {
            return $ENTRIES;
        }

        public final String getLabel() {
            return this.label;
        }

        public final int getValue() {
            return this.value;
        }
    }

    public /* synthetic */ VehicleCommand(String str, String str2, AbstractC0916l5 abstractC0916l5) {
        this(str, str2);
    }

    public abstract I001oI buildApplication();

    public final String getCommandType() {
        return this.commandType;
    }

    public final String getDisplayName() {
        return this.displayName;
    }

    private VehicleCommand(String str, String str2) {
        this.commandType = str;
        this.displayName = str2;
    }
}
