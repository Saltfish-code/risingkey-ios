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
import o0.P0;
import o0.S6;
import o0.Xv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class TripSegment {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final double distanceKm;
    private final double endOdometerKm;
    private final Double endSoc;
    private final long endTimeMs;
    private final String id;
    private final double startOdometerKm;
    private final Double startSoc;
    private final long startTimeMs;
    private final String vin;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return TripSegment$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ TripSegment(int i, String str, String str2, long j, long j2, double d, double d2, double d3, Double d4, Double d5, IC ic) {
        if (127 != (i & 127)) {
            Xv.I0oIo(i, 127, TripSegment$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        this.id = str;
        this.vin = str2;
        this.startTimeMs = j;
        this.endTimeMs = j2;
        this.startOdometerKm = d;
        this.endOdometerKm = d2;
        this.distanceKm = d3;
        if ((i & 128) == 0) {
            this.startSoc = null;
        } else {
            this.startSoc = d4;
        }
        if ((i & 256) == 0) {
            this.endSoc = null;
        } else {
            this.endSoc = d5;
        }
    }

    public static final /* synthetic */ void write$Self$app_release(TripSegment tripSegment, I2 i2, SerialDescriptor serialDescriptor) {
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0ol0(serialDescriptor, 0, tripSegment.id);
        c1087oF.I0ol0(serialDescriptor, 1, tripSegment.vin);
        c1087oF.I0oIo(serialDescriptor, 2, tripSegment.startTimeMs);
        c1087oF.I0oIo(serialDescriptor, 3, tripSegment.endTimeMs);
        c1087oF.I0l1oI0(serialDescriptor, 4, tripSegment.startOdometerKm);
        c1087oF.I0l1oI0(serialDescriptor, 5, tripSegment.endOdometerKm);
        c1087oF.I0l1oI0(serialDescriptor, 6, tripSegment.distanceKm);
        if (c1087oF.I0OooI11(serialDescriptor) || tripSegment.startSoc != null) {
            c1087oF.I0l0o(serialDescriptor, 7, S6.I00, tripSegment.startSoc);
        }
        if (!c1087oF.I0OooI11(serialDescriptor) && tripSegment.endSoc == null) {
            return;
        }
        c1087oF.I0l0o(serialDescriptor, 8, S6.I00, tripSegment.endSoc);
    }

    public final String component1() {
        return this.id;
    }

    public final String component2() {
        return this.vin;
    }

    public final long component3() {
        return this.startTimeMs;
    }

    public final long component4() {
        return this.endTimeMs;
    }

    public final double component5() {
        return this.startOdometerKm;
    }

    public final double component6() {
        return this.endOdometerKm;
    }

    public final double component7() {
        return this.distanceKm;
    }

    public final Double component8() {
        return this.startSoc;
    }

    public final Double component9() {
        return this.endSoc;
    }

    public final TripSegment copy(String str, String str2, long j, long j2, double d, double d2, double d3, Double d4, Double d5) {
        AbstractC0280Uh.I0O(str, "id");
        AbstractC0280Uh.I0O(str2, "vin");
        return new TripSegment(str, str2, j, j2, d, d2, d3, d4, d5);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof TripSegment)) {
            return false;
        }
        TripSegment tripSegment = (TripSegment) obj;
        return AbstractC0280Uh.I00oOIl(this.id, tripSegment.id) && AbstractC0280Uh.I00oOIl(this.vin, tripSegment.vin) && this.startTimeMs == tripSegment.startTimeMs && this.endTimeMs == tripSegment.endTimeMs && Double.compare(this.startOdometerKm, tripSegment.startOdometerKm) == 0 && Double.compare(this.endOdometerKm, tripSegment.endOdometerKm) == 0 && Double.compare(this.distanceKm, tripSegment.distanceKm) == 0 && AbstractC0280Uh.I00oOIl(this.startSoc, tripSegment.startSoc) && AbstractC0280Uh.I00oOIl(this.endSoc, tripSegment.endSoc);
    }

    public final double getDistanceKm() {
        return this.distanceKm;
    }

    public final double getEndOdometerKm() {
        return this.endOdometerKm;
    }

    public final Double getEndSoc() {
        return this.endSoc;
    }

    public final long getEndTimeMs() {
        return this.endTimeMs;
    }

    public final String getId() {
        return this.id;
    }

    public final double getStartOdometerKm() {
        return this.startOdometerKm;
    }

    public final Double getStartSoc() {
        return this.startSoc;
    }

    public final long getStartTimeMs() {
        return this.startTimeMs;
    }

    public final String getVin() {
        return this.vin;
    }

    public int hashCode() {
        int iI001oI = AbstractC0551dy.I001oI(this.distanceKm, AbstractC0551dy.I001oI(this.endOdometerKm, AbstractC0551dy.I001oI(this.startOdometerKm, P0.I00(this.endTimeMs, P0.I00(this.startTimeMs, AbstractC0551dy.I00I010l(this.id.hashCode() * 31, 31, this.vin), 31), 31), 31), 31), 31);
        Double d = this.startSoc;
        int iHashCode = (iI001oI + (d == null ? 0 : d.hashCode())) * 31;
        Double d2 = this.endSoc;
        return iHashCode + (d2 != null ? d2.hashCode() : 0);
    }

    public String toString() {
        String str = this.id;
        String str2 = this.vin;
        long j = this.startTimeMs;
        long j2 = this.endTimeMs;
        double d = this.startOdometerKm;
        double d2 = this.endOdometerKm;
        double d3 = this.distanceKm;
        Double d4 = this.startSoc;
        Double d5 = this.endSoc;
        StringBuilder sbI0O = AbstractC0551dy.I0O("TripSegment(id=", str, ", vin=", str2, ", startTimeMs=");
        sbI0O.append(j);
        sbI0O.append(", endTimeMs=");
        sbI0O.append(j2);
        sbI0O.append(", startOdometerKm=");
        sbI0O.append(d);
        sbI0O.append(", endOdometerKm=");
        sbI0O.append(d2);
        sbI0O.append(", distanceKm=");
        sbI0O.append(d3);
        sbI0O.append(", startSoc=");
        sbI0O.append(d4);
        sbI0O.append(", endSoc=");
        sbI0O.append(d5);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public TripSegment(String str, String str2, long j, long j2, double d, double d2, double d3, Double d4, Double d5) {
        AbstractC0280Uh.I0O(str, "id");
        AbstractC0280Uh.I0O(str2, "vin");
        this.id = str;
        this.vin = str2;
        this.startTimeMs = j;
        this.endTimeMs = j2;
        this.startOdometerKm = d;
        this.endOdometerKm = d2;
        this.distanceKm = d3;
        this.startSoc = d4;
        this.endSoc = d5;
    }

    public /* synthetic */ TripSegment(String str, String str2, long j, long j2, double d, double d2, double d3, Double d4, Double d5, int i, AbstractC0916l5 abstractC0916l5) {
        this(str, str2, j, j2, d, d2, d3, (i & 128) != 0 ? null : d4, (i & 256) != 0 ? null : d5);
    }
}
