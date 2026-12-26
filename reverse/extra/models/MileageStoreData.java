package com.risingkey.app.data.model;

import java.util.List;
import java.util.Map;
import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0643fo;
import o0.AbstractC0916l5;
import o0.C0388am;
import o0.C1087oF;
import o0.C1558xF;
import o0.D8;
import o0.E8;
import o0.EnumC0438bl;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.InterfaceC0322Xk;
import o0.S6;
import o0.lOll01;
import o0.oo1lO;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class MileageStoreData {
    private static final InterfaceC0322Xk[] $childSerializers;
    private final Map<String, Double> batteryCapacityByVin;
    private final List<ChargeSession> chargeSessions;
    private final List<MileageSnapshot> snapshots;
    private final List<TripSegment> trips;
    public static final Companion Companion = new Companion(null);
    public static final int $stable = 8;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return MileageStoreData$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    static {
        EnumC0438bl enumC0438bl = EnumC0438bl.I00I010l;
        $childSerializers = new InterfaceC0322Xk[]{AbstractC0643fo.I0ol0(enumC0438bl, new oo1lO(11)), AbstractC0643fo.I0ol0(enumC0438bl, new oo1lO(12)), AbstractC0643fo.I0ol0(enumC0438bl, new oo1lO(13)), AbstractC0643fo.I0ol0(enumC0438bl, new oo1lO(14))};
    }

    public MileageStoreData() {
        this((List) null, (List) null, (List) null, (Map) null, 15, (AbstractC0916l5) null);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final /* synthetic */ KSerializer _childSerializers$_anonymous_() {
        return new lOll01(MileageSnapshot$$serializer.INSTANCE, 0);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final /* synthetic */ KSerializer _childSerializers$_anonymous_$0() {
        return new lOll01(TripSegment$$serializer.INSTANCE, 0);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final /* synthetic */ KSerializer _childSerializers$_anonymous_$1() {
        return new lOll01(ChargeSession$$serializer.INSTANCE, 0);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final /* synthetic */ KSerializer _childSerializers$_anonymous_$2() {
        return new C0388am(C1558xF.I00, S6.I00);
    }

    /* JADX WARN: Multi-variable type inference failed */
    public static /* synthetic */ MileageStoreData copy$default(MileageStoreData mileageStoreData, List list, List list2, List list3, Map map, int i, Object obj) {
        if ((i & 1) != 0) {
            list = mileageStoreData.snapshots;
        }
        if ((i & 2) != 0) {
            list2 = mileageStoreData.trips;
        }
        if ((i & 4) != 0) {
            list3 = mileageStoreData.chargeSessions;
        }
        if ((i & 8) != 0) {
            map = mileageStoreData.batteryCapacityByVin;
        }
        return mileageStoreData.copy(list, list2, list3, map);
    }

    public static final /* synthetic */ void write$Self$app_release(MileageStoreData mileageStoreData, I2 i2, SerialDescriptor serialDescriptor) {
        InterfaceC0322Xk[] interfaceC0322XkArr = $childSerializers;
        boolean zI0OooI11 = i2.I0OooI11(serialDescriptor);
        D8 d8 = D8.I00I010l;
        if (zI0OooI11 || !AbstractC0280Uh.I00oOIl(mileageStoreData.snapshots, d8)) {
            ((C1087oF) i2).I0oOo00(serialDescriptor, 0, (KSerializer) interfaceC0322XkArr[0].getValue(), mileageStoreData.snapshots);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(mileageStoreData.trips, d8)) {
            ((C1087oF) i2).I0oOo00(serialDescriptor, 1, (KSerializer) interfaceC0322XkArr[1].getValue(), mileageStoreData.trips);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(mileageStoreData.chargeSessions, d8)) {
            ((C1087oF) i2).I0oOo00(serialDescriptor, 2, (KSerializer) interfaceC0322XkArr[2].getValue(), mileageStoreData.chargeSessions);
        }
        if (!i2.I0OooI11(serialDescriptor) && AbstractC0280Uh.I00oOIl(mileageStoreData.batteryCapacityByVin, E8.I00I010l)) {
            return;
        }
        ((C1087oF) i2).I0oOo00(serialDescriptor, 3, (KSerializer) interfaceC0322XkArr[3].getValue(), mileageStoreData.batteryCapacityByVin);
    }

    public final List<MileageSnapshot> component1() {
        return this.snapshots;
    }

    public final List<TripSegment> component2() {
        return this.trips;
    }

    public final List<ChargeSession> component3() {
        return this.chargeSessions;
    }

    public final Map<String, Double> component4() {
        return this.batteryCapacityByVin;
    }

    public final MileageStoreData copy(List<MileageSnapshot> list, List<TripSegment> list2, List<ChargeSession> list3, Map<String, Double> map) {
        AbstractC0280Uh.I0O(list, "snapshots");
        AbstractC0280Uh.I0O(list2, "trips");
        AbstractC0280Uh.I0O(list3, "chargeSessions");
        AbstractC0280Uh.I0O(map, "batteryCapacityByVin");
        return new MileageStoreData(list, list2, list3, map);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof MileageStoreData)) {
            return false;
        }
        MileageStoreData mileageStoreData = (MileageStoreData) obj;
        return AbstractC0280Uh.I00oOIl(this.snapshots, mileageStoreData.snapshots) && AbstractC0280Uh.I00oOIl(this.trips, mileageStoreData.trips) && AbstractC0280Uh.I00oOIl(this.chargeSessions, mileageStoreData.chargeSessions) && AbstractC0280Uh.I00oOIl(this.batteryCapacityByVin, mileageStoreData.batteryCapacityByVin);
    }

    public final Map<String, Double> getBatteryCapacityByVin() {
        return this.batteryCapacityByVin;
    }

    public final List<ChargeSession> getChargeSessions() {
        return this.chargeSessions;
    }

    public final List<MileageSnapshot> getSnapshots() {
        return this.snapshots;
    }

    public final List<TripSegment> getTrips() {
        return this.trips;
    }

    public int hashCode() {
        return this.batteryCapacityByVin.hashCode() + ((this.chargeSessions.hashCode() + ((this.trips.hashCode() + (this.snapshots.hashCode() * 31)) * 31)) * 31);
    }

    public String toString() {
        return "MileageStoreData(snapshots=" + this.snapshots + ", trips=" + this.trips + ", chargeSessions=" + this.chargeSessions + ", batteryCapacityByVin=" + this.batteryCapacityByVin + ")";
    }

    public /* synthetic */ MileageStoreData(int i, List list, List list2, List list3, Map map, IC ic) {
        int i2 = i & 1;
        D8 d8 = D8.I00I010l;
        if (i2 == 0) {
            this.snapshots = d8;
        } else {
            this.snapshots = list;
        }
        if ((i & 2) == 0) {
            this.trips = d8;
        } else {
            this.trips = list2;
        }
        if ((i & 4) == 0) {
            this.chargeSessions = d8;
        } else {
            this.chargeSessions = list3;
        }
        if ((i & 8) == 0) {
            this.batteryCapacityByVin = E8.I00I010l;
        } else {
            this.batteryCapacityByVin = map;
        }
    }

    public MileageStoreData(List<MileageSnapshot> list, List<TripSegment> list2, List<ChargeSession> list3, Map<String, Double> map) {
        AbstractC0280Uh.I0O(list, "snapshots");
        AbstractC0280Uh.I0O(list2, "trips");
        AbstractC0280Uh.I0O(list3, "chargeSessions");
        AbstractC0280Uh.I0O(map, "batteryCapacityByVin");
        this.snapshots = list;
        this.trips = list2;
        this.chargeSessions = list3;
        this.batteryCapacityByVin = map;
    }

    /* JADX WARN: Illegal instructions before constructor call */
    public /* synthetic */ MileageStoreData(List list, List list2, List list3, Map map, int i, AbstractC0916l5 abstractC0916l5) {
        int i2 = i & 1;
        D8 d8 = D8.I00I010l;
        this(i2 != 0 ? d8 : list, (i & 2) != 0 ? d8 : list2, (i & 4) != 0 ? d8 : list3, (i & 8) != 0 ? E8.I00I010l : map);
    }
}
