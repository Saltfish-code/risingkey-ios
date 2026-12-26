package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import kotlinx.serialization.json.I001oI;
import o0.AbstractC0280Uh;
import o0.AbstractC0916l5;
import o0.C0255Si;
import o0.C1087oF;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.P0;
import o0.Xv;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class CommandRequest {
    private final I001oI application;
    private final String clientId;
    private final int needSendMsg;
    private final long timestamp;
    public static final Companion Companion = new Companion(null);
    public static final int $stable = 8;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return CommandRequest$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ CommandRequest(int i, String str, long j, I001oI i001oI, int i2, IC ic) {
        if (7 != (i & 7)) {
            Xv.I0oIo(i, 7, CommandRequest$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        this.clientId = str;
        this.timestamp = j;
        this.application = i001oI;
        if ((i & 8) == 0) {
            this.needSendMsg = 0;
        } else {
            this.needSendMsg = i2;
        }
    }

    public static /* synthetic */ CommandRequest copy$default(CommandRequest commandRequest, String str, long j, I001oI i001oI, int i, int i2, Object obj) {
        if ((i2 & 1) != 0) {
            str = commandRequest.clientId;
        }
        if ((i2 & 2) != 0) {
            j = commandRequest.timestamp;
        }
        if ((i2 & 4) != 0) {
            i001oI = commandRequest.application;
        }
        if ((i2 & 8) != 0) {
            i = commandRequest.needSendMsg;
        }
        return commandRequest.copy(str, j, i001oI, i);
    }

    public static final /* synthetic */ void write$Self$app_release(CommandRequest commandRequest, I2 i2, SerialDescriptor serialDescriptor) {
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0ol0(serialDescriptor, 0, commandRequest.clientId);
        c1087oF.I0oIo(serialDescriptor, 1, commandRequest.timestamp);
        c1087oF.I0oOo00(serialDescriptor, 2, C0255Si.I00, commandRequest.application);
        if (!c1087oF.I0OooI11(serialDescriptor) && commandRequest.needSendMsg == 0) {
            return;
        }
        c1087oF.I0oIIIl0(3, commandRequest.needSendMsg, serialDescriptor);
    }

    public final String component1() {
        return this.clientId;
    }

    public final long component2() {
        return this.timestamp;
    }

    public final I001oI component3() {
        return this.application;
    }

    public final int component4() {
        return this.needSendMsg;
    }

    public final CommandRequest copy(String str, long j, I001oI i001oI, int i) {
        AbstractC0280Uh.I0O(str, "clientId");
        AbstractC0280Uh.I0O(i001oI, "application");
        return new CommandRequest(str, j, i001oI, i);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof CommandRequest)) {
            return false;
        }
        CommandRequest commandRequest = (CommandRequest) obj;
        return AbstractC0280Uh.I00oOIl(this.clientId, commandRequest.clientId) && this.timestamp == commandRequest.timestamp && AbstractC0280Uh.I00oOIl(this.application, commandRequest.application) && this.needSendMsg == commandRequest.needSendMsg;
    }

    public final I001oI getApplication() {
        return this.application;
    }

    public final String getClientId() {
        return this.clientId;
    }

    public final int getNeedSendMsg() {
        return this.needSendMsg;
    }

    public final long getTimestamp() {
        return this.timestamp;
    }

    public int hashCode() {
        return Integer.hashCode(this.needSendMsg) + ((this.application.I00I010l.hashCode() + P0.I00(this.timestamp, this.clientId.hashCode() * 31, 31)) * 31);
    }

    public String toString() {
        return "CommandRequest(clientId=" + this.clientId + ", timestamp=" + this.timestamp + ", application=" + this.application + ", needSendMsg=" + this.needSendMsg + ")";
    }

    public CommandRequest(String str, long j, I001oI i001oI, int i) {
        AbstractC0280Uh.I0O(str, "clientId");
        AbstractC0280Uh.I0O(i001oI, "application");
        this.clientId = str;
        this.timestamp = j;
        this.application = i001oI;
        this.needSendMsg = i;
    }

    public /* synthetic */ CommandRequest(String str, long j, I001oI i001oI, int i, int i2, AbstractC0916l5 abstractC0916l5) {
        this(str, j, i001oI, (i2 & 8) != 0 ? 0 : i);
    }
}
