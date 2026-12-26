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
import o0.Xv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class ChargeSession {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final double addedKwh;
    private final String chargeType;
    private final double endSoc;
    private final long endTimeMs;
    private final String id;
    private final double startSoc;
    private final long startTimeMs;
    private final String vin;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return ChargeSession$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ ChargeSession(int i, String str, String str2, long j, long j2, double d, double d2, double d3, String str3, IC ic) {
        if (127 != (i & 127)) {
            Xv.I0oIo(i, 127, ChargeSession$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        this.id = str;
        this.vin = str2;
        this.startTimeMs = j;
        this.endTimeMs = j2;
        this.startSoc = d;
        this.endSoc = d2;
        this.addedKwh = d3;
        this.chargeType = (i & 128) == 0 ? "充电" : str3;
    }

    public static /* synthetic */ ChargeSession copy$default(ChargeSession chargeSession, String str, String str2, long j, long j2, double d, double d2, double d3, String str3, int i, Object obj) {
        if ((i & 1) != 0) {
            str = chargeSession.id;
        }
        return chargeSession.copy(str, (i & 2) != 0 ? chargeSession.vin : str2, (i & 4) != 0 ? chargeSession.startTimeMs : j, (i & 8) != 0 ? chargeSession.endTimeMs : j2, (i & 16) != 0 ? chargeSession.startSoc : d, (i & 32) != 0 ? chargeSession.endSoc : d2, (i & 64) != 0 ? chargeSession.addedKwh : d3, (i & 128) != 0 ? chargeSession.chargeType : str3);
    }

    public static final /* synthetic */ void write$Self$app_release(ChargeSession chargeSession, I2 i2, SerialDescriptor serialDescriptor) {
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0ol0(serialDescriptor, 0, chargeSession.id);
        c1087oF.I0ol0(serialDescriptor, 1, chargeSession.vin);
        c1087oF.I0oIo(serialDescriptor, 2, chargeSession.startTimeMs);
        c1087oF.I0oIo(serialDescriptor, 3, chargeSession.endTimeMs);
        c1087oF.I0l1oI0(serialDescriptor, 4, chargeSession.startSoc);
        c1087oF.I0l1oI0(serialDescriptor, 5, chargeSession.endSoc);
        c1087oF.I0l1oI0(serialDescriptor, 6, chargeSession.addedKwh);
        if (!c1087oF.I0OooI11(serialDescriptor) && AbstractC0280Uh.I00oOIl(chargeSession.chargeType, "充电")) {
            return;
        }
        c1087oF.I0ol0(serialDescriptor, 7, chargeSession.chargeType);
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
        return this.startSoc;
    }

    public final double component6() {
        return this.endSoc;
    }

    public final double component7() {
        return this.addedKwh;
    }

    public final String component8() {
        return this.chargeType;
    }

    public final ChargeSession copy(String str, String str2, long j, long j2, double d, double d2, double d3, String str3) {
        AbstractC0280Uh.I0O(str, "id");
        AbstractC0280Uh.I0O(str2, "vin");
        AbstractC0280Uh.I0O(str3, "chargeType");
        return new ChargeSession(str, str2, j, j2, d, d2, d3, str3);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof ChargeSession)) {
            return false;
        }
        ChargeSession chargeSession = (ChargeSession) obj;
        return AbstractC0280Uh.I00oOIl(this.id, chargeSession.id) && AbstractC0280Uh.I00oOIl(this.vin, chargeSession.vin) && this.startTimeMs == chargeSession.startTimeMs && this.endTimeMs == chargeSession.endTimeMs && Double.compare(this.startSoc, chargeSession.startSoc) == 0 && Double.compare(this.endSoc, chargeSession.endSoc) == 0 && Double.compare(this.addedKwh, chargeSession.addedKwh) == 0 && AbstractC0280Uh.I00oOIl(this.chargeType, chargeSession.chargeType);
    }

    public final double getAddedKwh() {
        return this.addedKwh;
    }

    public final String getChargeType() {
        return this.chargeType;
    }

    public final double getEndSoc() {
        return this.endSoc;
    }

    public final long getEndTimeMs() {
        return this.endTimeMs;
    }

    public final String getId() {
        return this.id;
    }

    public final double getStartSoc() {
        return this.startSoc;
    }

    public final long getStartTimeMs() {
        return this.startTimeMs;
    }

    public final String getVin() {
        return this.vin;
    }

    public int hashCode() {
        return this.chargeType.hashCode() + AbstractC0551dy.I001oI(this.addedKwh, AbstractC0551dy.I001oI(this.endSoc, AbstractC0551dy.I001oI(this.startSoc, P0.I00(this.endTimeMs, P0.I00(this.startTimeMs, AbstractC0551dy.I00I010l(this.id.hashCode() * 31, 31, this.vin), 31), 31), 31), 31), 31);
    }

    public String toString() {
        String str = this.id;
        String str2 = this.vin;
        long j = this.startTimeMs;
        long j2 = this.endTimeMs;
        double d = this.startSoc;
        double d2 = this.endSoc;
        double d3 = this.addedKwh;
        String str3 = this.chargeType;
        StringBuilder sbI0O = AbstractC0551dy.I0O("ChargeSession(id=", str, ", vin=", str2, ", startTimeMs=");
        sbI0O.append(j);
        sbI0O.append(", endTimeMs=");
        sbI0O.append(j2);
        sbI0O.append(", startSoc=");
        sbI0O.append(d);
        sbI0O.append(", endSoc=");
        sbI0O.append(d2);
        sbI0O.append(", addedKwh=");
        sbI0O.append(d3);
        sbI0O.append(", chargeType=");
        sbI0O.append(str3);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public ChargeSession(String str, String str2, long j, long j2, double d, double d2, double d3, String str3) {
        AbstractC0280Uh.I0O(str, "id");
        AbstractC0280Uh.I0O(str2, "vin");
        AbstractC0280Uh.I0O(str3, "chargeType");
        this.id = str;
        this.vin = str2;
        this.startTimeMs = j;
        this.endTimeMs = j2;
        this.startSoc = d;
        this.endSoc = d2;
        this.addedKwh = d3;
        this.chargeType = str3;
    }

    public /* synthetic */ ChargeSession(String str, String str2, long j, long j2, double d, double d2, double d3, String str3, int i, AbstractC0916l5 abstractC0916l5) {
        this(str, str2, j, j2, d, d2, d3, (i & 128) != 0 ? "充电" : str3);
    }
}
