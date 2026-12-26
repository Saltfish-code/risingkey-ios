package com.risingkey.app.data.model;

import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0916l5;
import o0.O8;
import org.bouncycastle.jcajce.util.AnnotatedPrivateKey;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class MileageBucket {
    public static final int $stable = 0;
    private final Double avgKwhPer100Km;
    private final double distanceKm;
    private final String key;
    private final String label;
    private final int tripCount;

    public MileageBucket(String str, String str2, double d, int i, Double d2) {
        AbstractC0280Uh.I0O(str, "key");
        AbstractC0280Uh.I0O(str2, AnnotatedPrivateKey.LABEL);
        this.key = str;
        this.label = str2;
        this.distanceKm = d;
        this.tripCount = i;
        this.avgKwhPer100Km = d2;
    }

    public static /* synthetic */ MileageBucket copy$default(MileageBucket mileageBucket, String str, String str2, double d, int i, Double d2, int i2, Object obj) {
        if ((i2 & 1) != 0) {
            str = mileageBucket.key;
        }
        if ((i2 & 2) != 0) {
            str2 = mileageBucket.label;
        }
        if ((i2 & 4) != 0) {
            d = mileageBucket.distanceKm;
        }
        if ((i2 & 8) != 0) {
            i = mileageBucket.tripCount;
        }
        if ((i2 & 16) != 0) {
            d2 = mileageBucket.avgKwhPer100Km;
        }
        double d3 = d;
        return mileageBucket.copy(str, str2, d3, i, d2);
    }

    public final String component1() {
        return this.key;
    }

    public final String component2() {
        return this.label;
    }

    public final double component3() {
        return this.distanceKm;
    }

    public final int component4() {
        return this.tripCount;
    }

    public final Double component5() {
        return this.avgKwhPer100Km;
    }

    public final MileageBucket copy(String str, String str2, double d, int i, Double d2) {
        AbstractC0280Uh.I0O(str, "key");
        AbstractC0280Uh.I0O(str2, AnnotatedPrivateKey.LABEL);
        return new MileageBucket(str, str2, d, i, d2);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof MileageBucket)) {
            return false;
        }
        MileageBucket mileageBucket = (MileageBucket) obj;
        return AbstractC0280Uh.I00oOIl(this.key, mileageBucket.key) && AbstractC0280Uh.I00oOIl(this.label, mileageBucket.label) && Double.compare(this.distanceKm, mileageBucket.distanceKm) == 0 && this.tripCount == mileageBucket.tripCount && AbstractC0280Uh.I00oOIl(this.avgKwhPer100Km, mileageBucket.avgKwhPer100Km);
    }

    public final Double getAvgKwhPer100Km() {
        return this.avgKwhPer100Km;
    }

    public final double getDistanceKm() {
        return this.distanceKm;
    }

    public final String getKey() {
        return this.key;
    }

    public final String getLabel() {
        return this.label;
    }

    public final int getTripCount() {
        return this.tripCount;
    }

    public int hashCode() {
        int iI000 = O8.I000(this.tripCount, AbstractC0551dy.I001oI(this.distanceKm, AbstractC0551dy.I00I010l(this.key.hashCode() * 31, 31, this.label), 31), 31);
        Double d = this.avgKwhPer100Km;
        return iI000 + (d == null ? 0 : d.hashCode());
    }

    public String toString() {
        String str = this.key;
        String str2 = this.label;
        double d = this.distanceKm;
        int i = this.tripCount;
        Double d2 = this.avgKwhPer100Km;
        StringBuilder sbI0O = AbstractC0551dy.I0O("MileageBucket(key=", str, ", label=", str2, ", distanceKm=");
        sbI0O.append(d);
        sbI0O.append(", tripCount=");
        sbI0O.append(i);
        sbI0O.append(", avgKwhPer100Km=");
        sbI0O.append(d2);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public /* synthetic */ MileageBucket(String str, String str2, double d, int i, Double d2, int i2, AbstractC0916l5 abstractC0916l5) {
        this(str, str2, d, i, (i2 & 16) != 0 ? null : d2);
    }
}
