package com.risingkey.app.data.model;

import o0.AbstractC0280Uh;
import o0.InterfaceC0614f9;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public enum SeatPosition {
    DRIVER(1, "主驾"),
    PASSENGER(2, "副驾"),
    REAR_LEFT(4, "二排左"),
    REAR_RIGHT(8, "二排右");

    private static final /* synthetic */ InterfaceC0614f9 $ENTRIES = AbstractC0280Uh.I0l1ol1I(values());
    private final int id;
    private final String label;

    SeatPosition(int i, String str) {
        this.id = i;
        this.label = str;
    }

    public static InterfaceC0614f9 getEntries() {
        return $ENTRIES;
    }

    public final int getId() {
        return this.id;
    }

    public final String getLabel() {
        return this.label;
    }
}
