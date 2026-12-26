package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.C0147Km;
import o0.C1573xh;
import o0.HC;
import o0.I2;
import o0.IC;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class VehicleInfoLock {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final Long eventTime;
    private final Integer vehLockingState;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return VehicleInfoLock$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    /* JADX WARN: Multi-variable type inference failed */
    public VehicleInfoLock() {
        this((Integer) null, (Long) (0 == true ? 1 : 0), 3, (AbstractC0916l5) (0 == true ? 1 : 0));
    }

    public static /* synthetic */ VehicleInfoLock copy$default(VehicleInfoLock vehicleInfoLock, Integer num, Long l, int i, Object obj) {
        if ((i & 1) != 0) {
            num = vehicleInfoLock.vehLockingState;
        }
        if ((i & 2) != 0) {
            l = vehicleInfoLock.eventTime;
        }
        return vehicleInfoLock.copy(num, l);
    }

    public static final /* synthetic */ void write$Self$app_release(VehicleInfoLock vehicleInfoLock, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoLock.vehLockingState != null) {
            i2.I0l0o(serialDescriptor, 0, C1573xh.I00, vehicleInfoLock.vehLockingState);
        }
        if (!i2.I0OooI11(serialDescriptor) && vehicleInfoLock.eventTime == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 1, C0147Km.I00, vehicleInfoLock.eventTime);
    }

    public final Integer component1() {
        return this.vehLockingState;
    }

    public final Long component2() {
        return this.eventTime;
    }

    public final VehicleInfoLock copy(Integer num, Long l) {
        return new VehicleInfoLock(num, l);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof VehicleInfoLock)) {
            return false;
        }
        VehicleInfoLock vehicleInfoLock = (VehicleInfoLock) obj;
        return AbstractC0280Uh.I00oOIl(this.vehLockingState, vehicleInfoLock.vehLockingState) && AbstractC0280Uh.I00oOIl(this.eventTime, vehicleInfoLock.eventTime);
    }

    public final Long getEventTime() {
        return this.eventTime;
    }

    public final Integer getVehLockingState() {
        return this.vehLockingState;
    }

    public int hashCode() {
        Integer num = this.vehLockingState;
        int iHashCode = (num == null ? 0 : num.hashCode()) * 31;
        Long l = this.eventTime;
        return iHashCode + (l != null ? l.hashCode() : 0);
    }

    public String toString() {
        return "VehicleInfoLock(vehLockingState=" + this.vehLockingState + ", eventTime=" + this.eventTime + ")";
    }

    public /* synthetic */ VehicleInfoLock(int i, Integer num, Long l, IC ic) {
        if ((i & 1) == 0) {
            this.vehLockingState = null;
        } else {
            this.vehLockingState = num;
        }
        if ((i & 2) == 0) {
            this.eventTime = null;
        } else {
            this.eventTime = l;
        }
    }

    public VehicleInfoLock(Integer num, Long l) {
        this.vehLockingState = num;
        this.eventTime = l;
    }

    public /* synthetic */ VehicleInfoLock(Integer num, Long l, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : num, (i & 2) != 0 ? null : l);
    }

    public static /* synthetic */ void getEventTime$annotations() {
    }

    public static /* synthetic */ void getVehLockingState$annotations() {
    }
}
