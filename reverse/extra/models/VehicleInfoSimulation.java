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
public final class VehicleInfoSimulation {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final Integer silenceLock;
    private final Long silenceLockUpdateTime;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return VehicleInfoSimulation$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    /* JADX WARN: Multi-variable type inference failed */
    public VehicleInfoSimulation() {
        this((Integer) null, (Long) (0 == true ? 1 : 0), 3, (AbstractC0916l5) (0 == true ? 1 : 0));
    }

    public static /* synthetic */ VehicleInfoSimulation copy$default(VehicleInfoSimulation vehicleInfoSimulation, Integer num, Long l, int i, Object obj) {
        if ((i & 1) != 0) {
            num = vehicleInfoSimulation.silenceLock;
        }
        if ((i & 2) != 0) {
            l = vehicleInfoSimulation.silenceLockUpdateTime;
        }
        return vehicleInfoSimulation.copy(num, l);
    }

    public static final /* synthetic */ void write$Self$app_release(VehicleInfoSimulation vehicleInfoSimulation, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || vehicleInfoSimulation.silenceLock != null) {
            i2.I0l0o(serialDescriptor, 0, C1573xh.I00, vehicleInfoSimulation.silenceLock);
        }
        if (!i2.I0OooI11(serialDescriptor) && vehicleInfoSimulation.silenceLockUpdateTime == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 1, C0147Km.I00, vehicleInfoSimulation.silenceLockUpdateTime);
    }

    public final Integer component1() {
        return this.silenceLock;
    }

    public final Long component2() {
        return this.silenceLockUpdateTime;
    }

    public final VehicleInfoSimulation copy(Integer num, Long l) {
        return new VehicleInfoSimulation(num, l);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof VehicleInfoSimulation)) {
            return false;
        }
        VehicleInfoSimulation vehicleInfoSimulation = (VehicleInfoSimulation) obj;
        return AbstractC0280Uh.I00oOIl(this.silenceLock, vehicleInfoSimulation.silenceLock) && AbstractC0280Uh.I00oOIl(this.silenceLockUpdateTime, vehicleInfoSimulation.silenceLockUpdateTime);
    }

    public final Integer getSilenceLock() {
        return this.silenceLock;
    }

    public final Long getSilenceLockUpdateTime() {
        return this.silenceLockUpdateTime;
    }

    public int hashCode() {
        Integer num = this.silenceLock;
        int iHashCode = (num == null ? 0 : num.hashCode()) * 31;
        Long l = this.silenceLockUpdateTime;
        return iHashCode + (l != null ? l.hashCode() : 0);
    }

    public String toString() {
        return "VehicleInfoSimulation(silenceLock=" + this.silenceLock + ", silenceLockUpdateTime=" + this.silenceLockUpdateTime + ")";
    }

    public /* synthetic */ VehicleInfoSimulation(int i, Integer num, Long l, IC ic) {
        if ((i & 1) == 0) {
            this.silenceLock = null;
        } else {
            this.silenceLock = num;
        }
        if ((i & 2) == 0) {
            this.silenceLockUpdateTime = null;
        } else {
            this.silenceLockUpdateTime = l;
        }
    }

    public VehicleInfoSimulation(Integer num, Long l) {
        this.silenceLock = num;
        this.silenceLockUpdateTime = l;
    }

    public /* synthetic */ VehicleInfoSimulation(Integer num, Long l, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : num, (i & 2) != 0 ? null : l);
    }

    public static /* synthetic */ void getSilenceLock$annotations() {
    }

    public static /* synthetic */ void getSilenceLockUpdateTime$annotations() {
    }
}
