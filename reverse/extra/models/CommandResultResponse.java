package com.risingkey.app.data.model;

import java.util.List;
import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0643fo;
import o0.AbstractC0916l5;
import o0.C1558xF;
import o0.C1573xh;
import o0.EnumC0438bl;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.InterfaceC0322Xk;
import o0.O8;
import o0.lOll01;
import o0.oo1lO;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class CommandResultResponse {
    private final String application;
    private final String channelId;
    private final String clientId;
    private final String eventId;
    private final CommandState status;
    private final List<Integer> unionStates;
    public static final Companion Companion = new Companion(null);
    public static final int $stable = 8;
    private static final InterfaceC0322Xk[] $childSerializers = {null, null, null, null, null, AbstractC0643fo.I0ol0(EnumC0438bl.I00I010l, new oo1lO(3))};

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return CommandResultResponse$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public CommandResultResponse() {
        this((String) null, (String) null, (String) null, (String) null, (CommandState) null, (List) null, 63, (AbstractC0916l5) null);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final /* synthetic */ KSerializer _childSerializers$_anonymous_() {
        return new lOll01(C1573xh.I00, 0);
    }

    /* JADX WARN: Multi-variable type inference failed */
    public static /* synthetic */ CommandResultResponse copy$default(CommandResultResponse commandResultResponse, String str, String str2, String str3, String str4, CommandState commandState, List list, int i, Object obj) {
        if ((i & 1) != 0) {
            str = commandResultResponse.application;
        }
        if ((i & 2) != 0) {
            str2 = commandResultResponse.channelId;
        }
        if ((i & 4) != 0) {
            str3 = commandResultResponse.clientId;
        }
        if ((i & 8) != 0) {
            str4 = commandResultResponse.eventId;
        }
        if ((i & 16) != 0) {
            commandState = commandResultResponse.status;
        }
        if ((i & 32) != 0) {
            list = commandResultResponse.unionStates;
        }
        CommandState commandState2 = commandState;
        List list2 = list;
        return commandResultResponse.copy(str, str2, str3, str4, commandState2, list2);
    }

    public static final /* synthetic */ void write$Self$app_release(CommandResultResponse commandResultResponse, I2 i2, SerialDescriptor serialDescriptor) {
        InterfaceC0322Xk[] interfaceC0322XkArr = $childSerializers;
        if (i2.I0OooI11(serialDescriptor) || commandResultResponse.application != null) {
            i2.I0l0o(serialDescriptor, 0, C1558xF.I00, commandResultResponse.application);
        }
        if (i2.I0OooI11(serialDescriptor) || commandResultResponse.channelId != null) {
            i2.I0l0o(serialDescriptor, 1, C1558xF.I00, commandResultResponse.channelId);
        }
        if (i2.I0OooI11(serialDescriptor) || commandResultResponse.clientId != null) {
            i2.I0l0o(serialDescriptor, 2, C1558xF.I00, commandResultResponse.clientId);
        }
        if (i2.I0OooI11(serialDescriptor) || commandResultResponse.eventId != null) {
            i2.I0l0o(serialDescriptor, 3, C1558xF.I00, commandResultResponse.eventId);
        }
        if (i2.I0OooI11(serialDescriptor) || commandResultResponse.status != null) {
            i2.I0l0o(serialDescriptor, 4, CommandState$$serializer.INSTANCE, commandResultResponse.status);
        }
        if (!i2.I0OooI11(serialDescriptor) && commandResultResponse.unionStates == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 5, (KSerializer) interfaceC0322XkArr[5].getValue(), commandResultResponse.unionStates);
    }

    public final String component1() {
        return this.application;
    }

    public final String component2() {
        return this.channelId;
    }

    public final String component3() {
        return this.clientId;
    }

    public final String component4() {
        return this.eventId;
    }

    public final CommandState component5() {
        return this.status;
    }

    public final List<Integer> component6() {
        return this.unionStates;
    }

    public final CommandResultResponse copy(String str, String str2, String str3, String str4, CommandState commandState, List<Integer> list) {
        return new CommandResultResponse(str, str2, str3, str4, commandState, list);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof CommandResultResponse)) {
            return false;
        }
        CommandResultResponse commandResultResponse = (CommandResultResponse) obj;
        return AbstractC0280Uh.I00oOIl(this.application, commandResultResponse.application) && AbstractC0280Uh.I00oOIl(this.channelId, commandResultResponse.channelId) && AbstractC0280Uh.I00oOIl(this.clientId, commandResultResponse.clientId) && AbstractC0280Uh.I00oOIl(this.eventId, commandResultResponse.eventId) && AbstractC0280Uh.I00oOIl(this.status, commandResultResponse.status) && AbstractC0280Uh.I00oOIl(this.unionStates, commandResultResponse.unionStates);
    }

    public final String getApplication() {
        return this.application;
    }

    public final String getChannelId() {
        return this.channelId;
    }

    public final String getClientId() {
        return this.clientId;
    }

    public final String getEventId() {
        return this.eventId;
    }

    public final CommandState getStatus() {
        return this.status;
    }

    public final List<Integer> getUnionStates() {
        return this.unionStates;
    }

    public int hashCode() {
        String str = this.application;
        int iHashCode = (str == null ? 0 : str.hashCode()) * 31;
        String str2 = this.channelId;
        int iHashCode2 = (iHashCode + (str2 == null ? 0 : str2.hashCode())) * 31;
        String str3 = this.clientId;
        int iHashCode3 = (iHashCode2 + (str3 == null ? 0 : str3.hashCode())) * 31;
        String str4 = this.eventId;
        int iHashCode4 = (iHashCode3 + (str4 == null ? 0 : str4.hashCode())) * 31;
        CommandState commandState = this.status;
        int iHashCode5 = (iHashCode4 + (commandState == null ? 0 : commandState.hashCode())) * 31;
        List<Integer> list = this.unionStates;
        return iHashCode5 + (list != null ? list.hashCode() : 0);
    }

    public String toString() {
        String str = this.application;
        String str2 = this.channelId;
        String str3 = this.clientId;
        String str4 = this.eventId;
        CommandState commandState = this.status;
        List<Integer> list = this.unionStates;
        StringBuilder sbI0O = AbstractC0551dy.I0O("CommandResultResponse(application=", str, ", channelId=", str2, ", clientId=");
        O8.I0l1oI0(sbI0O, str3, ", eventId=", str4, ", status=");
        sbI0O.append(commandState);
        sbI0O.append(", unionStates=");
        sbI0O.append(list);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public /* synthetic */ CommandResultResponse(int i, String str, String str2, String str3, String str4, CommandState commandState, List list, IC ic) {
        if ((i & 1) == 0) {
            this.application = null;
        } else {
            this.application = str;
        }
        if ((i & 2) == 0) {
            this.channelId = null;
        } else {
            this.channelId = str2;
        }
        if ((i & 4) == 0) {
            this.clientId = null;
        } else {
            this.clientId = str3;
        }
        if ((i & 8) == 0) {
            this.eventId = null;
        } else {
            this.eventId = str4;
        }
        if ((i & 16) == 0) {
            this.status = null;
        } else {
            this.status = commandState;
        }
        if ((i & 32) == 0) {
            this.unionStates = null;
        } else {
            this.unionStates = list;
        }
    }

    public CommandResultResponse(String str, String str2, String str3, String str4, CommandState commandState, List<Integer> list) {
        this.application = str;
        this.channelId = str2;
        this.clientId = str3;
        this.eventId = str4;
        this.status = commandState;
        this.unionStates = list;
    }

    public /* synthetic */ CommandResultResponse(String str, String str2, String str3, String str4, CommandState commandState, List list, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : str, (i & 2) != 0 ? null : str2, (i & 4) != 0 ? null : str3, (i & 8) != 0 ? null : str4, (i & 16) != 0 ? null : commandState, (i & 32) != 0 ? null : list);
    }
}
