package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.C1558xF;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.P0;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class CommandSubmitResponse {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final String eventId;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return CommandSubmitResponse$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    /* JADX WARN: Multi-variable type inference failed */
    public CommandSubmitResponse() {
        this((String) null, 1, (AbstractC0916l5) (0 == true ? 1 : 0));
    }

    public static /* synthetic */ CommandSubmitResponse copy$default(CommandSubmitResponse commandSubmitResponse, String str, int i, Object obj) {
        if ((i & 1) != 0) {
            str = commandSubmitResponse.eventId;
        }
        return commandSubmitResponse.copy(str);
    }

    public static final /* synthetic */ void write$Self$app_release(CommandSubmitResponse commandSubmitResponse, I2 i2, SerialDescriptor serialDescriptor) {
        if (!i2.I0OooI11(serialDescriptor) && commandSubmitResponse.eventId == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 0, C1558xF.I00, commandSubmitResponse.eventId);
    }

    public final String component1() {
        return this.eventId;
    }

    public final CommandSubmitResponse copy(String str) {
        return new CommandSubmitResponse(str);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        return (obj instanceof CommandSubmitResponse) && AbstractC0280Uh.I00oOIl(this.eventId, ((CommandSubmitResponse) obj).eventId);
    }

    public final String getEventId() {
        return this.eventId;
    }

    public int hashCode() {
        String str = this.eventId;
        if (str == null) {
            return 0;
        }
        return str.hashCode();
    }

    public String toString() {
        return P0.I0oo1o("CommandSubmitResponse(eventId=", this.eventId, ")");
    }

    public /* synthetic */ CommandSubmitResponse(int i, String str, IC ic) {
        if ((i & 1) == 0) {
            this.eventId = null;
        } else {
            this.eventId = str;
        }
    }

    public CommandSubmitResponse(String str) {
        this.eventId = str;
    }

    public /* synthetic */ CommandSubmitResponse(String str, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : str);
    }
}
