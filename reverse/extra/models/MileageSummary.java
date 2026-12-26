package com.risingkey.app.data.model;

import java.util.List;
import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0916l5;
import o0.D8;
import o0.O8;
import org.bouncycastle.pqc.crypto.newhope.NewHope;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class MileageSummary {
    public static final int $stable = 8;
    private final double batteryCapacityKwh;
    private final List<MileageBucket> dailyBuckets;
    private final Double estimatedKwhPer100Km;
    private final Double latestOdometerKm;
    private final Double monthAvgKwhPer100Km;
    private final double monthChargeKwh;
    private final double monthKm;
    private final List<MileageBucket> monthlyBuckets;
    private final List<ChargeSession> recentChargeSessions;
    private final List<TripSegment> recentTrips;
    private final Double todayAvgKwhPer100Km;
    private final double todayChargeKwh;
    private final double todayKm;
    private final int totalChargeCount;
    private final double totalChargeKwh;
    private final Double weekAvgKwhPer100Km;
    private final double weekChargeKwh;
    private final double weekKm;
    private final List<MileageBucket> weeklyBuckets;

    public MileageSummary() {
        this(0.0d, 0.0d, 0.0d, null, null, null, null, null, 0.0d, null, null, null, null, 0.0d, 0.0d, 0.0d, 0.0d, 0, null, 524287, null);
    }

    /* JADX WARN: Multi-variable type inference failed */
    public static /* synthetic */ MileageSummary copy$default(MileageSummary mileageSummary, double d, double d2, double d3, Double d4, Double d5, Double d6, Double d7, Double d8, double d9, List list, List list2, List list3, List list4, double d10, double d11, double d12, double d13, int i, List list5, int i2, Object obj) {
        List list6;
        double d14;
        double d15 = (i2 & 1) != 0 ? mileageSummary.todayKm : d;
        double d16 = (i2 & 2) != 0 ? mileageSummary.weekKm : d2;
        double d17 = (i2 & 4) != 0 ? mileageSummary.monthKm : d3;
        Double d18 = (i2 & 8) != 0 ? mileageSummary.todayAvgKwhPer100Km : d4;
        Double d19 = (i2 & 16) != 0 ? mileageSummary.weekAvgKwhPer100Km : d5;
        Double d20 = (i2 & 32) != 0 ? mileageSummary.monthAvgKwhPer100Km : d6;
        Double d21 = (i2 & 64) != 0 ? mileageSummary.latestOdometerKm : d7;
        Double d22 = (i2 & 128) != 0 ? mileageSummary.estimatedKwhPer100Km : d8;
        double d23 = (i2 & 256) != 0 ? mileageSummary.batteryCapacityKwh : d9;
        List list7 = (i2 & 512) != 0 ? mileageSummary.dailyBuckets : list;
        double d24 = d15;
        List list8 = (i2 & 1024) != 0 ? mileageSummary.weeklyBuckets : list2;
        List list9 = (i2 & NewHope.SENDB_BYTES) != 0 ? mileageSummary.monthlyBuckets : list3;
        List list10 = list8;
        List list11 = (i2 & 4096) != 0 ? mileageSummary.recentTrips : list4;
        List list12 = list9;
        double d25 = (i2 & 8192) != 0 ? mileageSummary.todayChargeKwh : d10;
        double d26 = (i2 & 16384) != 0 ? mileageSummary.weekChargeKwh : d11;
        double d27 = (i2 & 32768) != 0 ? mileageSummary.monthChargeKwh : d12;
        double d28 = (i2 & 65536) != 0 ? mileageSummary.totalChargeKwh : d13;
        int i3 = (i2 & 131072) != 0 ? mileageSummary.totalChargeCount : i;
        if ((i2 & 262144) != 0) {
            d14 = d28;
            list6 = mileageSummary.recentChargeSessions;
        } else {
            list6 = list5;
            d14 = d28;
        }
        return mileageSummary.copy(d24, d16, d17, d18, d19, d20, d21, d22, d23, list7, list10, list12, list11, d25, d26, d27, d14, i3, list6);
    }

    public final double component1() {
        return this.todayKm;
    }

    public final List<MileageBucket> component10() {
        return this.dailyBuckets;
    }

    public final List<MileageBucket> component11() {
        return this.weeklyBuckets;
    }

    public final List<MileageBucket> component12() {
        return this.monthlyBuckets;
    }

    public final List<TripSegment> component13() {
        return this.recentTrips;
    }

    public final double component14() {
        return this.todayChargeKwh;
    }

    public final double component15() {
        return this.weekChargeKwh;
    }

    public final double component16() {
        return this.monthChargeKwh;
    }

    public final double component17() {
        return this.totalChargeKwh;
    }

    public final int component18() {
        return this.totalChargeCount;
    }

    public final List<ChargeSession> component19() {
        return this.recentChargeSessions;
    }

    public final double component2() {
        return this.weekKm;
    }

    public final double component3() {
        return this.monthKm;
    }

    public final Double component4() {
        return this.todayAvgKwhPer100Km;
    }

    public final Double component5() {
        return this.weekAvgKwhPer100Km;
    }

    public final Double component6() {
        return this.monthAvgKwhPer100Km;
    }

    public final Double component7() {
        return this.latestOdometerKm;
    }

    public final Double component8() {
        return this.estimatedKwhPer100Km;
    }

    public final double component9() {
        return this.batteryCapacityKwh;
    }

    public final MileageSummary copy(double d, double d2, double d3, Double d4, Double d5, Double d6, Double d7, Double d8, double d9, List<MileageBucket> list, List<MileageBucket> list2, List<MileageBucket> list3, List<TripSegment> list4, double d10, double d11, double d12, double d13, int i, List<ChargeSession> list5) {
        AbstractC0280Uh.I0O(list, "dailyBuckets");
        AbstractC0280Uh.I0O(list2, "weeklyBuckets");
        AbstractC0280Uh.I0O(list3, "monthlyBuckets");
        AbstractC0280Uh.I0O(list4, "recentTrips");
        AbstractC0280Uh.I0O(list5, "recentChargeSessions");
        return new MileageSummary(d, d2, d3, d4, d5, d6, d7, d8, d9, list, list2, list3, list4, d10, d11, d12, d13, i, list5);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof MileageSummary)) {
            return false;
        }
        MileageSummary mileageSummary = (MileageSummary) obj;
        return Double.compare(this.todayKm, mileageSummary.todayKm) == 0 && Double.compare(this.weekKm, mileageSummary.weekKm) == 0 && Double.compare(this.monthKm, mileageSummary.monthKm) == 0 && AbstractC0280Uh.I00oOIl(this.todayAvgKwhPer100Km, mileageSummary.todayAvgKwhPer100Km) && AbstractC0280Uh.I00oOIl(this.weekAvgKwhPer100Km, mileageSummary.weekAvgKwhPer100Km) && AbstractC0280Uh.I00oOIl(this.monthAvgKwhPer100Km, mileageSummary.monthAvgKwhPer100Km) && AbstractC0280Uh.I00oOIl(this.latestOdometerKm, mileageSummary.latestOdometerKm) && AbstractC0280Uh.I00oOIl(this.estimatedKwhPer100Km, mileageSummary.estimatedKwhPer100Km) && Double.compare(this.batteryCapacityKwh, mileageSummary.batteryCapacityKwh) == 0 && AbstractC0280Uh.I00oOIl(this.dailyBuckets, mileageSummary.dailyBuckets) && AbstractC0280Uh.I00oOIl(this.weeklyBuckets, mileageSummary.weeklyBuckets) && AbstractC0280Uh.I00oOIl(this.monthlyBuckets, mileageSummary.monthlyBuckets) && AbstractC0280Uh.I00oOIl(this.recentTrips, mileageSummary.recentTrips) && Double.compare(this.todayChargeKwh, mileageSummary.todayChargeKwh) == 0 && Double.compare(this.weekChargeKwh, mileageSummary.weekChargeKwh) == 0 && Double.compare(this.monthChargeKwh, mileageSummary.monthChargeKwh) == 0 && Double.compare(this.totalChargeKwh, mileageSummary.totalChargeKwh) == 0 && this.totalChargeCount == mileageSummary.totalChargeCount && AbstractC0280Uh.I00oOIl(this.recentChargeSessions, mileageSummary.recentChargeSessions);
    }

    public final double getBatteryCapacityKwh() {
        return this.batteryCapacityKwh;
    }

    public final List<MileageBucket> getDailyBuckets() {
        return this.dailyBuckets;
    }

    public final Double getEstimatedKwhPer100Km() {
        return this.estimatedKwhPer100Km;
    }

    public final Double getLatestOdometerKm() {
        return this.latestOdometerKm;
    }

    public final Double getMonthAvgKwhPer100Km() {
        return this.monthAvgKwhPer100Km;
    }

    public final double getMonthChargeKwh() {
        return this.monthChargeKwh;
    }

    public final double getMonthKm() {
        return this.monthKm;
    }

    public final List<MileageBucket> getMonthlyBuckets() {
        return this.monthlyBuckets;
    }

    public final List<ChargeSession> getRecentChargeSessions() {
        return this.recentChargeSessions;
    }

    public final List<TripSegment> getRecentTrips() {
        return this.recentTrips;
    }

    public final Double getTodayAvgKwhPer100Km() {
        return this.todayAvgKwhPer100Km;
    }

    public final double getTodayChargeKwh() {
        return this.todayChargeKwh;
    }

    public final double getTodayKm() {
        return this.todayKm;
    }

    public final int getTotalChargeCount() {
        return this.totalChargeCount;
    }

    public final double getTotalChargeKwh() {
        return this.totalChargeKwh;
    }

    public final Double getWeekAvgKwhPer100Km() {
        return this.weekAvgKwhPer100Km;
    }

    public final double getWeekChargeKwh() {
        return this.weekChargeKwh;
    }

    public final double getWeekKm() {
        return this.weekKm;
    }

    public final List<MileageBucket> getWeeklyBuckets() {
        return this.weeklyBuckets;
    }

    public int hashCode() {
        int iI001oI = AbstractC0551dy.I001oI(this.monthKm, AbstractC0551dy.I001oI(this.weekKm, Double.hashCode(this.todayKm) * 31, 31), 31);
        Double d = this.todayAvgKwhPer100Km;
        int iHashCode = (iI001oI + (d == null ? 0 : d.hashCode())) * 31;
        Double d2 = this.weekAvgKwhPer100Km;
        int iHashCode2 = (iHashCode + (d2 == null ? 0 : d2.hashCode())) * 31;
        Double d3 = this.monthAvgKwhPer100Km;
        int iHashCode3 = (iHashCode2 + (d3 == null ? 0 : d3.hashCode())) * 31;
        Double d4 = this.latestOdometerKm;
        int iHashCode4 = (iHashCode3 + (d4 == null ? 0 : d4.hashCode())) * 31;
        Double d5 = this.estimatedKwhPer100Km;
        return this.recentChargeSessions.hashCode() + O8.I000(this.totalChargeCount, AbstractC0551dy.I001oI(this.totalChargeKwh, AbstractC0551dy.I001oI(this.monthChargeKwh, AbstractC0551dy.I001oI(this.weekChargeKwh, AbstractC0551dy.I001oI(this.todayChargeKwh, (this.recentTrips.hashCode() + ((this.monthlyBuckets.hashCode() + ((this.weeklyBuckets.hashCode() + ((this.dailyBuckets.hashCode() + AbstractC0551dy.I001oI(this.batteryCapacityKwh, (iHashCode4 + (d5 != null ? d5.hashCode() : 0)) * 31, 31)) * 31)) * 31)) * 31)) * 31, 31), 31), 31), 31), 31);
    }

    public String toString() {
        return "MileageSummary(todayKm=" + this.todayKm + ", weekKm=" + this.weekKm + ", monthKm=" + this.monthKm + ", todayAvgKwhPer100Km=" + this.todayAvgKwhPer100Km + ", weekAvgKwhPer100Km=" + this.weekAvgKwhPer100Km + ", monthAvgKwhPer100Km=" + this.monthAvgKwhPer100Km + ", latestOdometerKm=" + this.latestOdometerKm + ", estimatedKwhPer100Km=" + this.estimatedKwhPer100Km + ", batteryCapacityKwh=" + this.batteryCapacityKwh + ", dailyBuckets=" + this.dailyBuckets + ", weeklyBuckets=" + this.weeklyBuckets + ", monthlyBuckets=" + this.monthlyBuckets + ", recentTrips=" + this.recentTrips + ", todayChargeKwh=" + this.todayChargeKwh + ", weekChargeKwh=" + this.weekChargeKwh + ", monthChargeKwh=" + this.monthChargeKwh + ", totalChargeKwh=" + this.totalChargeKwh + ", totalChargeCount=" + this.totalChargeCount + ", recentChargeSessions=" + this.recentChargeSessions + ")";
    }

    public MileageSummary(double d, double d2, double d3, Double d4, Double d5, Double d6, Double d7, Double d8, double d9, List<MileageBucket> list, List<MileageBucket> list2, List<MileageBucket> list3, List<TripSegment> list4, double d10, double d11, double d12, double d13, int i, List<ChargeSession> list5) {
        AbstractC0280Uh.I0O(list, "dailyBuckets");
        AbstractC0280Uh.I0O(list2, "weeklyBuckets");
        AbstractC0280Uh.I0O(list3, "monthlyBuckets");
        AbstractC0280Uh.I0O(list4, "recentTrips");
        AbstractC0280Uh.I0O(list5, "recentChargeSessions");
        this.todayKm = d;
        this.weekKm = d2;
        this.monthKm = d3;
        this.todayAvgKwhPer100Km = d4;
        this.weekAvgKwhPer100Km = d5;
        this.monthAvgKwhPer100Km = d6;
        this.latestOdometerKm = d7;
        this.estimatedKwhPer100Km = d8;
        this.batteryCapacityKwh = d9;
        this.dailyBuckets = list;
        this.weeklyBuckets = list2;
        this.monthlyBuckets = list3;
        this.recentTrips = list4;
        this.todayChargeKwh = d10;
        this.weekChargeKwh = d11;
        this.monthChargeKwh = d12;
        this.totalChargeKwh = d13;
        this.totalChargeCount = i;
        this.recentChargeSessions = list5;
    }

    /* JADX WARN: Illegal instructions before constructor call */
    public /* synthetic */ MileageSummary(double d, double d2, double d3, Double d4, Double d5, Double d6, Double d7, Double d8, double d9, List list, List list2, List list3, List list4, double d10, double d11, double d12, double d13, int i, List list5, int i2, AbstractC0916l5 abstractC0916l5) {
        double d14 = (i2 & 1) != 0 ? 0.0d : d;
        double d15 = (i2 & 2) != 0 ? 0.0d : d2;
        double d16 = (i2 & 4) != 0 ? 0.0d : d3;
        Double d17 = (i2 & 8) != 0 ? null : d4;
        Double d18 = (i2 & 16) != 0 ? null : d5;
        Double d19 = (i2 & 32) != 0 ? null : d6;
        Double d20 = (i2 & 64) != 0 ? null : d7;
        Double d21 = (i2 & 128) == 0 ? d8 : null;
        double d22 = (i2 & 256) != 0 ? 77.0d : d9;
        int i3 = i2 & 512;
        D8 d23 = D8.I00I010l;
        this(d14, d15, d16, d17, d18, d19, d20, d21, d22, i3 != 0 ? d23 : list, (i2 & 1024) != 0 ? d23 : list2, (i2 & NewHope.SENDB_BYTES) != 0 ? d23 : list3, (i2 & 4096) != 0 ? d23 : list4, (i2 & 8192) != 0 ? 0.0d : d10, (i2 & 16384) != 0 ? 0.0d : d11, (32768 & i2) != 0 ? 0.0d : d12, (65536 & i2) != 0 ? 0.0d : d13, (131072 & i2) != 0 ? 0 : i, (i2 & 262144) != 0 ? d23 : list5);
    }
}
