package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import o0.AbstractC0280Uh;
import o0.AbstractC0643fo;
import o0.AbstractC0916l5;
import o0.C0716h9;
import o0.EnumC0438bl;
import o0.HC;
import o0.InterfaceC0322Xk;
import o0.InterfaceC0614f9;
import o0.oo1lO;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public enum VehicleSelectionSource {
    SERVER_LIST,
    MANUAL_FALLBACK;

    private static final /* synthetic */ InterfaceC0614f9 $ENTRIES = AbstractC0280Uh.I0l1ol1I(values());
    public static final Companion Companion = new Companion(null);
    private static final InterfaceC0322Xk $cachedSerializer$delegate = AbstractC0643fo.I0ol0(EnumC0438bl.I00I010l, new oo1lO(24));

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        private final /* synthetic */ KSerializer get$cachedSerializer() {
            return (KSerializer) VehicleSelectionSource.$cachedSerializer$delegate.getValue();
        }

        public final KSerializer serializer() {
            return get$cachedSerializer();
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final KSerializer _init_$_anonymous_() {
        VehicleSelectionSource[] vehicleSelectionSourceArrValues = values();
        AbstractC0280Uh.I0O(vehicleSelectionSourceArrValues, "values");
        return new C0716h9("com.risingkey.app.data.model.VehicleSelectionSource", vehicleSelectionSourceArrValues);
    }

    public static InterfaceC0614f9 getEntries() {
        return $ENTRIES;
    }
}
