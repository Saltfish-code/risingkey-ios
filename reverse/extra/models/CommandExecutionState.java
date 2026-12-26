package com.risingkey.app.data.model;

import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0916l5;
import o0.P0;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public interface CommandExecutionState {

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Idle implements CommandExecutionState {
        public static final int $stable = 0;
        public static final Idle INSTANCE = new Idle();

        private Idle() {
        }

        public boolean equals(Object obj) {
            return this == obj || (obj instanceof Idle);
        }

        public int hashCode() {
            return 1125569688;
        }

        public String toString() {
            return "Idle";
        }
    }

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Polling implements CommandExecutionState {
        public static final int $stable = 0;
        private final int attempt;
        private final String commandName;

        public Polling(String str, int i) {
            AbstractC0280Uh.I0O(str, "commandName");
            this.commandName = str;
            this.attempt = i;
        }

        public static /* synthetic */ Polling copy$default(Polling polling, String str, int i, int i2, Object obj) {
            if ((i2 & 1) != 0) {
                str = polling.commandName;
            }
            if ((i2 & 2) != 0) {
                i = polling.attempt;
            }
            return polling.copy(str, i);
        }

        public final String component1() {
            return this.commandName;
        }

        public final int component2() {
            return this.attempt;
        }

        public final Polling copy(String str, int i) {
            AbstractC0280Uh.I0O(str, "commandName");
            return new Polling(str, i);
        }

        public boolean equals(Object obj) {
            if (this == obj) {
                return true;
            }
            if (!(obj instanceof Polling)) {
                return false;
            }
            Polling polling = (Polling) obj;
            return AbstractC0280Uh.I00oOIl(this.commandName, polling.commandName) && this.attempt == polling.attempt;
        }

        public final int getAttempt() {
            return this.attempt;
        }

        public final String getCommandName() {
            return this.commandName;
        }

        public int hashCode() {
            return Integer.hashCode(this.attempt) + (this.commandName.hashCode() * 31);
        }

        public String toString() {
            return "Polling(commandName=" + this.commandName + ", attempt=" + this.attempt + ")";
        }
    }

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Submitting implements CommandExecutionState {
        public static final int $stable = 0;
        private final String commandName;

        public Submitting(String str) {
            AbstractC0280Uh.I0O(str, "commandName");
            this.commandName = str;
        }

        public static /* synthetic */ Submitting copy$default(Submitting submitting, String str, int i, Object obj) {
            if ((i & 1) != 0) {
                str = submitting.commandName;
            }
            return submitting.copy(str);
        }

        public final String component1() {
            return this.commandName;
        }

        public final Submitting copy(String str) {
            AbstractC0280Uh.I0O(str, "commandName");
            return new Submitting(str);
        }

        public boolean equals(Object obj) {
            if (this == obj) {
                return true;
            }
            return (obj instanceof Submitting) && AbstractC0280Uh.I00oOIl(this.commandName, ((Submitting) obj).commandName);
        }

        public final String getCommandName() {
            return this.commandName;
        }

        public int hashCode() {
            return this.commandName.hashCode();
        }

        public String toString() {
            return P0.I0oo1o("Submitting(commandName=", this.commandName, ")");
        }
    }

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Success implements CommandExecutionState {
        public static final int $stable = 0;
        private final String commandName;
        private final String message;

        public Success(String str, String str2) {
            AbstractC0280Uh.I0O(str, "commandName");
            AbstractC0280Uh.I0O(str2, "message");
            this.commandName = str;
            this.message = str2;
        }

        public static /* synthetic */ Success copy$default(Success success, String str, String str2, int i, Object obj) {
            if ((i & 1) != 0) {
                str = success.commandName;
            }
            if ((i & 2) != 0) {
                str2 = success.message;
            }
            return success.copy(str, str2);
        }

        public final String component1() {
            return this.commandName;
        }

        public final String component2() {
            return this.message;
        }

        public final Success copy(String str, String str2) {
            AbstractC0280Uh.I0O(str, "commandName");
            AbstractC0280Uh.I0O(str2, "message");
            return new Success(str, str2);
        }

        public boolean equals(Object obj) {
            if (this == obj) {
                return true;
            }
            if (!(obj instanceof Success)) {
                return false;
            }
            Success success = (Success) obj;
            return AbstractC0280Uh.I00oOIl(this.commandName, success.commandName) && AbstractC0280Uh.I00oOIl(this.message, success.message);
        }

        public final String getCommandName() {
            return this.commandName;
        }

        public final String getMessage() {
            return this.message;
        }

        public int hashCode() {
            return this.message.hashCode() + (this.commandName.hashCode() * 31);
        }

        public String toString() {
            return "Success(commandName=" + this.commandName + ", message=" + this.message + ")";
        }

        public /* synthetic */ Success(String str, String str2, int i, AbstractC0916l5 abstractC0916l5) {
            this(str, (i & 2) != 0 ? "指令执行成功" : str2);
        }
    }

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Failure implements CommandExecutionState {
        public static final int $stable = 0;
        private final String commandName;
        private final boolean isVehicleOffline;
        private final String reason;

        public Failure(String str, String str2, boolean z) {
            AbstractC0280Uh.I0O(str, "commandName");
            AbstractC0280Uh.I0O(str2, "reason");
            this.commandName = str;
            this.reason = str2;
            this.isVehicleOffline = z;
        }

        public static /* synthetic */ Failure copy$default(Failure failure, String str, String str2, boolean z, int i, Object obj) {
            if ((i & 1) != 0) {
                str = failure.commandName;
            }
            if ((i & 2) != 0) {
                str2 = failure.reason;
            }
            if ((i & 4) != 0) {
                z = failure.isVehicleOffline;
            }
            return failure.copy(str, str2, z);
        }

        public final String component1() {
            return this.commandName;
        }

        public final String component2() {
            return this.reason;
        }

        public final boolean component3() {
            return this.isVehicleOffline;
        }

        public final Failure copy(String str, String str2, boolean z) {
            AbstractC0280Uh.I0O(str, "commandName");
            AbstractC0280Uh.I0O(str2, "reason");
            return new Failure(str, str2, z);
        }

        public boolean equals(Object obj) {
            if (this == obj) {
                return true;
            }
            if (!(obj instanceof Failure)) {
                return false;
            }
            Failure failure = (Failure) obj;
            return AbstractC0280Uh.I00oOIl(this.commandName, failure.commandName) && AbstractC0280Uh.I00oOIl(this.reason, failure.reason) && this.isVehicleOffline == failure.isVehicleOffline;
        }

        public final String getCommandName() {
            return this.commandName;
        }

        public final String getReason() {
            return this.reason;
        }

        public int hashCode() {
            return Boolean.hashCode(this.isVehicleOffline) + AbstractC0551dy.I00I010l(this.commandName.hashCode() * 31, 31, this.reason);
        }

        public final boolean isVehicleOffline() {
            return this.isVehicleOffline;
        }

        public String toString() {
            String str = this.commandName;
            String str2 = this.reason;
            boolean z = this.isVehicleOffline;
            StringBuilder sbI0O = AbstractC0551dy.I0O("Failure(commandName=", str, ", reason=", str2, ", isVehicleOffline=");
            sbI0O.append(z);
            sbI0O.append(")");
            return sbI0O.toString();
        }

        public /* synthetic */ Failure(String str, String str2, boolean z, int i, AbstractC0916l5 abstractC0916l5) {
            this(str, str2, (i & 4) != 0 ? false : z);
        }
    }
}
