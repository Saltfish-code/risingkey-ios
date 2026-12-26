package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0916l5;
import o0.C1087oF;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.S6;
import o0.Xv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class MileageSnapshot {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final double odometerKm;
    private final Double rangeKm;
    private final Double socPercent;
    private final long timestampMs;
    private final String vin;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return MileageSnapshot$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ MileageSnapshot(int i, long j, String str, double d, Double d2, Double d3, IC ic) {
        if (7 != (i & 7)) {
            Xv.I0oIo(i, 7, MileageSnapshot$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        this.timestampMs = j;
        this.vin = str;
        this.odometerKm = d;
        if ((i & 8) == 0) {
            this.socPercent = null;
        } else {
            this.socPercent = d2;
        }
        if ((i & 16) == 0) {
            this.rangeKm = null;
        } else {
            this.rangeKm = d3;
        }
    }

    public static /* synthetic */ MileageSnapshot copy$default(MileageSnapshot mileageSnapshot, long j, String str, double d, Double d2, Double d3, int i, Object obj) {
        if ((i & 1) != 0) {
            j = mileageSnapshot.timestampMs;
        }
        long j2 = j;
        if ((i & 2) != 0) {
            str = mileageSnapshot.vin;
        }
        String str2 = str;
        if ((i & 4) != 0) {
            d = mileageSnapshot.odometerKm;
        }
        double d4 = d;
        if ((i & 8) != 0) {
            d2 = mileageSnapshot.socPercent;
        }
        Double d5 = d2;
        if ((i & 16) != 0) {
            d3 = mileageSnapshot.rangeKm;
        }
        return mileageSnapshot.copy(j2, str2, d4, d5, d3);
    }

    public static final /* synthetic */ void write$Self$app_release(MileageSnapshot mileageSnapshot, I2 i2, SerialDescriptor serialDescriptor) {
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0oIo(serialDescriptor, 0, mileageSnapshot.timestampMs);
        c1087oF.I0ol0(serialDescriptor, 1, mileageSnapshot.vin);
        c1087oF.I0l1oI0(serialDescriptor, 2, mileageSnapshot.odometerKm);
        if (c1087oF.I0OooI11(serialDescriptor) || mileageSnapshot.socPercent != null) {
            c1087oF.I0l0o(serialDescriptor, 3, S6.I00, mileageSnapshot.socPercent);
        }
        if (!c1087oF.I0OooI11(serialDescriptor) && mileageSnapshot.rangeKm == null) {
            return;
        }
        c1087oF.I0l0o(serialDescriptor, 4, S6.I00, mileageSnapshot.rangeKm);
    }

    public final long component1() {
        return this.timestampMs;
    }

    public final String component2() {
        return this.vin;
    }

    public final double component3() {
        return this.odometerKm;
    }

    public final Double component4() {
        return this.socPercent;
    }

    public final Double component5() {
        return this.rangeKm;
    }

    public final MileageSnapshot copy(long j, String str, double d, Double d2, Double d3) {
        AbstractC0280Uh.I0O(str, "vin");
        return new MileageSnapshot(j, str, d, d2, d3);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof MileageSnapshot)) {
            return false;
        }
        MileageSnapshot mileageSnapshot = (MileageSnapshot) obj;
        return this.timestampMs == mileageSnapshot.timestampMs && AbstractC0280Uh.I00oOIl(this.vin, mileageSnapshot.vin) && Double.compare(this.odometerKm, mileageSnapshot.odometerKm) == 0 && AbstractC0280Uh.I00oOIl(this.socPercent, mileageSnapshot.socPercent) && AbstractC0280Uh.I00oOIl(this.rangeKm, mileageSnapshot.rangeKm);
    }

    public final double getOdometerKm() {
        return this.odometerKm;
    }

    public final Double getRangeKm() {
        return this.rangeKm;
    }

    public final Double getSocPercent() {
        return this.socPercent;
    }

    public final long getTimestampMs() {
        return this.timestampMs;
    }

    public final String getVin() {
        return this.vin;
    }

    public int hashCode() {
        int iI001oI = AbstractC0551dy.I001oI(this.odometerKm, AbstractC0551dy.I00I010l(Long.hashCode(this.timestampMs) * 31, 31, this.vin), 31);
        Double d = this.socPercent;
        int iHashCode = (iI001oI + (d == null ? 0 : d.hashCode())) * 31;
        Double d2 = this.rangeKm;
        return iHashCode + (d2 != null ? d2.hashCode() : 0);
    }

    public String toString() {
        return "MileageSnapshot(timestampMs=" + this.timestampMs + ", vin=" + this.vin + ", odometerKm=" + this.odometerKm + ", socPercent=" + this.socPercent + ", rangeKm=" + this.rangeKm + ")";
    }

    public MileageSnapshot(long j, String str, double d, Double d2, Double d3) {
        AbstractC0280Uh.I0O(str, "vin");
        this.timestampMs = j;
        this.vin = str;
        this.odometerKm = d;
        this.socPercent = d2;
        this.rangeKm = d3;
    }

    public /* synthetic */ MileageSnapshot(long j, String str, double d, Double d2, Double d3, int i, AbstractC0916l5 abstractC0916l5) {
        this(j, str, d, (i & 8) != 0 ? null : d2, (i & 16) != 0 ? null : d3);
    }
}
