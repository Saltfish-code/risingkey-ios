package com.risingkey.app.data.model;

import o0.AbstractC0280Uh;
import o0.InterfaceC0614f9;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public enum MileagePeriod {
    DAY("按天"),
    WEEK("按周"),
    MONTH("按月");

    private static final /* synthetic */ InterfaceC0614f9 $ENTRIES = AbstractC0280Uh.I0l1ol1I(values());
    private final String label;

    MileagePeriod(String str) {
        this.label = str;
    }

    public static InterfaceC0614f9 getEntries() {
        return $ENTRIES;
    }

    public final String getLabel() {
        return this.label;
    }
}
