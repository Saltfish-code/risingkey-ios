package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0916l5;
import o0.C1087oF;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.O8;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class ClimatePreset {
    public static final int $stable = 0;
    private final boolean acOn;
    private final int driverHeat;
    private final int driverVent;
    private final int passengerHeat;
    private final int passengerVent;
    private final boolean rearDefrost;
    private final int targetTemp;
    public static final Companion Companion = new Companion(null);
    private static final ClimatePreset DEFAULT_WINTER = new ClimatePreset(true, 26, 2, 0, 0, 0, true);
    private static final ClimatePreset DEFAULT_SUMMER = new ClimatePreset(true, 20, 0, 3, 0, 0, false);

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }

        public final ClimatePreset getDEFAULT_SUMMER() {
            return ClimatePreset.DEFAULT_SUMMER;
        }

        public final ClimatePreset getDEFAULT_WINTER() {
            return ClimatePreset.DEFAULT_WINTER;
        }

        public final KSerializer serializer() {
            return ClimatePreset$$serializer.INSTANCE;
        }

        private Companion() {
        }
    }

    public ClimatePreset() {
        this(false, 0, 0, 0, 0, 0, false, 127, (AbstractC0916l5) null);
    }

    public static /* synthetic */ ClimatePreset copy$default(ClimatePreset climatePreset, boolean z, int i, int i2, int i3, int i4, int i5, boolean z2, int i6, Object obj) {
        if ((i6 & 1) != 0) {
            z = climatePreset.acOn;
        }
        if ((i6 & 2) != 0) {
            i = climatePreset.targetTemp;
        }
        if ((i6 & 4) != 0) {
            i2 = climatePreset.driverHeat;
        }
        if ((i6 & 8) != 0) {
            i3 = climatePreset.driverVent;
        }
        if ((i6 & 16) != 0) {
            i4 = climatePreset.passengerHeat;
        }
        if ((i6 & 32) != 0) {
            i5 = climatePreset.passengerVent;
        }
        if ((i6 & 64) != 0) {
            z2 = climatePreset.rearDefrost;
        }
        int i7 = i5;
        boolean z3 = z2;
        int i8 = i4;
        int i9 = i2;
        return climatePreset.copy(z, i, i9, i3, i8, i7, z3);
    }

    public static final /* synthetic */ void write$Self$app_release(ClimatePreset climatePreset, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || !climatePreset.acOn) {
            ((C1087oF) i2).I0l1OIo0(serialDescriptor, 0, climatePreset.acOn);
        }
        if (i2.I0OooI11(serialDescriptor) || climatePreset.targetTemp != 24) {
            ((C1087oF) i2).I0oIIIl0(1, climatePreset.targetTemp, serialDescriptor);
        }
        if (i2.I0OooI11(serialDescriptor) || climatePreset.driverHeat != 0) {
            ((C1087oF) i2).I0oIIIl0(2, climatePreset.driverHeat, serialDescriptor);
        }
        if (i2.I0OooI11(serialDescriptor) || climatePreset.driverVent != 0) {
            ((C1087oF) i2).I0oIIIl0(3, climatePreset.driverVent, serialDescriptor);
        }
        if (i2.I0OooI11(serialDescriptor) || climatePreset.passengerHeat != 0) {
            ((C1087oF) i2).I0oIIIl0(4, climatePreset.passengerHeat, serialDescriptor);
        }
        if (i2.I0OooI11(serialDescriptor) || climatePreset.passengerVent != 0) {
            ((C1087oF) i2).I0oIIIl0(5, climatePreset.passengerVent, serialDescriptor);
        }
        if (i2.I0OooI11(serialDescriptor) || climatePreset.rearDefrost) {
            ((C1087oF) i2).I0l1OIo0(serialDescriptor, 6, climatePreset.rearDefrost);
        }
    }

    public final boolean component1() {
        return this.acOn;
    }

    public final int component2() {
        return this.targetTemp;
    }

    public final int component3() {
        return this.driverHeat;
    }

    public final int component4() {
        return this.driverVent;
    }

    public final int component5() {
        return this.passengerHeat;
    }

    public final int component6() {
        return this.passengerVent;
    }

    public final boolean component7() {
        return this.rearDefrost;
    }

    public final ClimatePreset copy(boolean z, int i, int i2, int i3, int i4, int i5, boolean z2) {
        return new ClimatePreset(z, i, i2, i3, i4, i5, z2);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof ClimatePreset)) {
            return false;
        }
        ClimatePreset climatePreset = (ClimatePreset) obj;
        return this.acOn == climatePreset.acOn && this.targetTemp == climatePreset.targetTemp && this.driverHeat == climatePreset.driverHeat && this.driverVent == climatePreset.driverVent && this.passengerHeat == climatePreset.passengerHeat && this.passengerVent == climatePreset.passengerVent && this.rearDefrost == climatePreset.rearDefrost;
    }

    public final boolean getAcOn() {
        return this.acOn;
    }

    public final int getDriverHeat() {
        return this.driverHeat;
    }

    public final int getDriverVent() {
        return this.driverVent;
    }

    public final int getPassengerHeat() {
        return this.passengerHeat;
    }

    public final int getPassengerVent() {
        return this.passengerVent;
    }

    public final boolean getRearDefrost() {
        return this.rearDefrost;
    }

    public final int getTargetTemp() {
        return this.targetTemp;
    }

    public int hashCode() {
        return Boolean.hashCode(this.rearDefrost) + O8.I000(this.passengerVent, O8.I000(this.passengerHeat, O8.I000(this.driverVent, O8.I000(this.driverHeat, O8.I000(this.targetTemp, Boolean.hashCode(this.acOn) * 31, 31), 31), 31), 31), 31);
    }

    public String toString() {
        return "ClimatePreset(acOn=" + this.acOn + ", targetTemp=" + this.targetTemp + ", driverHeat=" + this.driverHeat + ", driverVent=" + this.driverVent + ", passengerHeat=" + this.passengerHeat + ", passengerVent=" + this.passengerVent + ", rearDefrost=" + this.rearDefrost + ")";
    }

    public /* synthetic */ ClimatePreset(int i, boolean z, int i2, int i3, int i4, int i5, int i6, boolean z2, IC ic) {
        this.acOn = (i & 1) == 0 ? true : z;
        if ((i & 2) == 0) {
            this.targetTemp = 24;
        } else {
            this.targetTemp = i2;
        }
        if ((i & 4) == 0) {
            this.driverHeat = 0;
        } else {
            this.driverHeat = i3;
        }
        if ((i & 8) == 0) {
            this.driverVent = 0;
        } else {
            this.driverVent = i4;
        }
        if ((i & 16) == 0) {
            this.passengerHeat = 0;
        } else {
            this.passengerHeat = i5;
        }
        if ((i & 32) == 0) {
            this.passengerVent = 0;
        } else {
            this.passengerVent = i6;
        }
        if ((i & 64) == 0) {
            this.rearDefrost = false;
        } else {
            this.rearDefrost = z2;
        }
    }

    public ClimatePreset(boolean z, int i, int i2, int i3, int i4, int i5, boolean z2) {
        this.acOn = z;
        this.targetTemp = i;
        this.driverHeat = i2;
        this.driverVent = i3;
        this.passengerHeat = i4;
        this.passengerVent = i5;
        this.rearDefrost = z2;
    }

    public /* synthetic */ ClimatePreset(boolean z, int i, int i2, int i3, int i4, int i5, boolean z2, int i6, AbstractC0916l5 abstractC0916l5) {
        this((i6 & 1) != 0 ? true : z, (i6 & 2) != 0 ? 24 : i, (i6 & 4) != 0 ? 0 : i2, (i6 & 8) != 0 ? 0 : i3, (i6 & 16) != 0 ? 0 : i4, (i6 & 32) != 0 ? 0 : i5, (i6 & 64) != 0 ? false : z2);
    }
}
