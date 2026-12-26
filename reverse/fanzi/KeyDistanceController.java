package com.fanzi.ble;

import android.content.Context;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class KeyDistanceController {
    public static final int CUSTOM = 1;
    public static final int RECOMMENDED = 2;
    private final String accountVehicleIdentity;
    private Connection appliedConnection;
    private final Clock clock;
    private boolean closed;
    private final Gateway gateway;
    private long generation;
    private final String identity;
    private Setting initial;
    private String initialMaterialVersion;
    private boolean initialized;
    private boolean invalidated;
    private Connection lastConnection;
    private Listener listener;
    private boolean paused;
    private boolean pendingApply;
    private String reason;
    private Setting saved;
    private Setting selected;
    private long sendDeadline;
    private boolean sending;
    private ApplyStatus status;
    private boolean visible;

    public enum ApplyStatus {
        NONE,
        LOCAL_SAVED,
        WAITING_CONNECTION,
        SENDING,
        SENT_UNCONFIRMED,
        FAILED
    }

    public interface Boundary {
        boolean run() throws Exception;
    }

    public interface Clock {
        long now();
    }

    public interface Completion {
        void completed(boolean z);
    }

    public interface Gateway {
        Connection connection();

        String material(Setting setting) throws Exception;

        String materialVersion() throws Exception;

        Setting read() throws Exception;

        void send(String str, Connection connection, Guard guard, Completion completion) throws Exception;

        void write(Setting setting) throws Exception;
    }

    public interface Guard {
        boolean allows();

        boolean atBoundary(Boundary boundary) throws Exception;
    }

    public interface Listener {
        void changed(State state);
    }

    public static final class MaterialException extends Exception {
        public final String reason;

        public MaterialException(String str) {
            this.reason = str;
        }
    }

    public static final class Connection {
        public final String accountVehicleIdentity;
        public final boolean authenticated;
        public final boolean eligible;
        public final String identity;
        public final boolean ordinary;
        public final boolean paired;
        public final String reason;
        public final String sessionToken;
        public final Object transport;

        public Connection(String str, String str2, String str3, Object obj, boolean z, boolean z2, boolean z3, boolean z4, String str4) {
            this.identity = str;
            this.accountVehicleIdentity = str2;
            this.sessionToken = str3;
            this.transport = obj;
            this.eligible = z;
            this.ordinary = z2;
            this.paired = z3;
            this.authenticated = z4;
            this.reason = str4;
        }

        public boolean connected() {
            return this.ordinary && this.paired && this.authenticated && this.identity != null && this.sessionToken != null && this.transport != null;
        }

        public boolean sameSession(Connection connection) {
            return connection != null && KeyDistanceController.same(this.identity, connection.identity) && KeyDistanceController.same(this.sessionToken, connection.sessionToken) && this.transport == connection.transport;
        }
    }

    public static final class Setting {
        public final int level;
        public final int type;

        public Setting(int i, int i2) {
            if ((i != 1 && i != 2) || i2 < 1 || i2 > 5) {
                throw new IllegalArgumentException("距离配置无效");
            }
            this.type = i;
            this.level = i2;
        }

        public boolean equals(Object obj) {
            if (obj instanceof Setting) {
                Setting setting = (Setting) obj;
                if (setting.type == this.type && setting.level == this.level) {
                    return true;
                }
            }
            return false;
        }

        public int hashCode() {
            return (this.type * 31) + this.level;
        }
    }

    public static final class State {
        public final boolean active;
        public final ApplyStatus applyStatus;
        public final boolean connected;
        public final boolean dirty;
        public final boolean eligible;
        public final Setting initial;
        public final boolean invalidated;
        public final boolean paused;
        public final boolean pendingApply;
        public final String reason;
        public final Setting saved;
        public final Setting selected;
        public final boolean sending;

        private State(KeyDistanceController keyDistanceController, Connection connection) {
            this.initial = keyDistanceController.initial;
            this.saved = keyDistanceController.saved;
            this.selected = keyDistanceController.selected;
            this.dirty = !this.selected.equals(this.saved);
            this.pendingApply = keyDistanceController.pendingApply;
            this.sending = keyDistanceController.sending;
            this.paused = keyDistanceController.paused || !keyDistanceController.visible;
            this.invalidated = keyDistanceController.invalidated || keyDistanceController.closed;
            this.active = keyDistanceController.visible && !keyDistanceController.closed;
            this.connected = connection != null && connection.connected();
            this.eligible = connection != null && connection.eligible && connection.ordinary && connection.paired;
            this.applyStatus = keyDistanceController.status;
            this.reason = keyDistanceController.reason;
        }

        public boolean canObserve() {
            return (!this.connected || !this.eligible || this.dirty || this.sending || this.pendingApply || this.paused || this.invalidated) ? false : true;
        }

        public boolean canSave() {
            return this.active && this.connected && this.eligible && this.dirty && !this.sending && !this.invalidated;
        }

        public boolean canContinueApply() {
            return this.active && this.connected && this.eligible && !this.dirty && this.pendingApply && !this.sending && !this.invalidated;
        }
    }

    public static KeyDistanceController create(Context context) {
        return new KeyDistanceController(new NativeKeyDistanceStore(context));
    }

    public KeyDistanceController(Gateway gateway) {
        this(gateway, new Clock() { // from class: com.fanzi.ble.KeyDistanceController.1
            @Override // com.fanzi.ble.KeyDistanceController.Clock
            public long now() {
                return System.nanoTime() / 1000000;
            }
        });
    }

    public KeyDistanceController(Gateway gateway, Clock clock) {
        this.visible = true;
        this.status = ApplyStatus.NONE;
        this.reason = "";
        this.gateway = gateway;
        this.clock = clock;
        Connection connection = gateway.connection();
        String strMaterialVersion = null;
        this.identity = connection == null ? null : connection.identity;
        this.accountVehicleIdentity = connection == null ? null : connection.accountVehicleIdentity;
        Setting setting = new Setting(1, 3);
        try {
            if (this.identity != null && connection.eligible) {
                setting = gateway.read();
                strMaterialVersion = gateway.materialVersion();
                this.initialized = true;
            } else {
                this.invalidated = this.identity == null || this.accountVehicleIdentity == null;
                this.reason = connection == null ? "key_ineligible" : connection.reason;
            }
        } catch (Exception e) {
            this.invalidated = true;
            this.reason = "settings_unavailable";
        }
        this.selected = setting;
        this.saved = setting;
        this.initial = setting;
        this.initialMaterialVersion = strMaterialVersion;
        this.lastConnection = connection;
    }

    public synchronized State state() {
        return new State(refresh());
    }

    public synchronized boolean select(int i) {
        if (!operable()) {
            return false;
        }
        Setting setting = new Setting(1, i);
        if (!setting.equals(this.selected)) {
            cancelAttempt();
            this.selected = setting;
            this.paused = false;
            this.reason = "";
        }
        return true;
    }

    public synchronized void save(Listener listener) {
        this.listener = listener;
        if (operable()) {
            commit(this.selected);
        } else {
            publish();
        }
    }

    public synchronized boolean discardDraft() {
        if (!operable()) {
            return false;
        }
        if (!this.selected.equals(this.saved)) {
            cancelAttempt();
            this.selected = this.saved;
        }
        return true;
    }

    public synchronized void restore(Listener listener) {
        this.listener = listener;
        if (!operable()) {
            publish();
            return;
        }
        try {
            if (!same(this.initialMaterialVersion, this.gateway.materialVersion())) {
                this.reason = "initial_material_changed";
                this.status = ApplyStatus.FAILED;
                publish();
            } else {
                this.selected = this.initial;
                commit(this.initial);
            }
        } catch (Exception e) {
            this.reason = "settings_unavailable";
            this.status = ApplyStatus.FAILED;
            publish();
        }
    }

    public synchronized void userContinue(Listener listener) {
        this.listener = listener;
        if (operable() && this.pendingApply && this.selected.equals(this.saved)) {
            attempt();
            return;
        }
        publish();
    }

    public synchronized void pause() {
        this.visible = false;
        if (this.sending) {
            cancelAttempt();
            this.pendingApply = true;
            this.status = ApplyStatus.WAITING_CONNECTION;
        }
        this.paused = true;
        this.listener = null;
    }

    public synchronized void resume() {
        if (!this.closed) {
            this.visible = true;
            refresh();
        }
    }

    public synchronized void close() {
        cancelAttempt();
        this.closed = true;
        this.visible = false;
        this.listener = null;
    }

    private boolean operable() {
        refresh();
        return !this.closed && !this.invalidated && this.visible && this.initialized && this.lastConnection != null && this.lastConnection.eligible && this.lastConnection.ordinary;
    }

    private void commit(Setting setting) {
        cancelAttempt();
        try {
            if (!operable()) {
                publish();
                return;
            }
            this.gateway.write(setting);
            if (!operable()) {
                publish();
                return;
            }
            this.saved = setting;
            this.pendingApply = true;
            this.status = ApplyStatus.LOCAL_SAVED;
            attempt();
        } catch (Exception e) {
            this.status = ApplyStatus.FAILED;
            this.reason = e instanceof MaterialException ? ((MaterialException) e).reason : "save_failed";
            publish();
        }
    }

    private void attempt() {
        final Connection connectionRefresh = refresh();
        if (this.invalidated || this.closed || !this.visible || !this.initialized || connectionRefresh == null || !connectionRefresh.eligible) {
            publish();
            return;
        }
        if (connectionRefresh == null || !connectionRefresh.connected()) {
            this.paused = true;
            this.status = ApplyStatus.WAITING_CONNECTION;
            this.reason = "connection_required";
            publish();
            return;
        }
        final Setting setting = this.saved;
        try {
            final String strMaterialVersion = this.gateway.materialVersion();
            String strMaterial = this.gateway.material(setting);
            if (strMaterial == null || strMaterial.length() == 0) {
                throw new IllegalStateException();
            }
            final long j = 1 + this.generation;
            this.generation = j;
            this.sending = true;
            this.sendDeadline = this.clock.now() + 15000;
            this.paused = false;
            this.status = ApplyStatus.SENDING;
            this.reason = "";
            publish();
            final Guard guard = new Guard() { // from class: com.fanzi.ble.KeyDistanceController.2
                @Override // com.fanzi.ble.KeyDistanceController.Guard
                public boolean allows() {
                    synchronized (KeyDistanceController.this) {
                        Connection connectionRefresh2 = KeyDistanceController.this.refresh();
                        if (KeyDistanceController.this.generation != j || KeyDistanceController.this.closed || KeyDistanceController.this.invalidated || !KeyDistanceController.this.visible || !setting.equals(KeyDistanceController.this.saved) || !setting.equals(KeyDistanceController.this.selected) || connectionRefresh2 == null || !connectionRefresh2.eligible || !connectionRefresh2.connected() || !connectionRefresh.sameSession(connectionRefresh2)) {
                            return false;
                        }
                        try {
                            return KeyDistanceController.same(strMaterialVersion, KeyDistanceController.this.gateway.materialVersion());
                        } catch (Exception e) {
                            return false;
                        }
                    }
                }

                @Override // com.fanzi.ble.KeyDistanceController.Guard
                public boolean atBoundary(Boundary boundary) throws Exception {
                    boolean z;
                    synchronized (KeyDistanceController.this) {
                        z = allows() && boundary.run();
                    }
                    return z;
                }
            };
            try {
                this.gateway.send(strMaterial, connectionRefresh, guard, new Completion() { // from class: com.fanzi.ble.KeyDistanceController.3
                    @Override // com.fanzi.ble.KeyDistanceController.Completion
                    public void completed(boolean z) {
                        synchronized (KeyDistanceController.this) {
                            if (KeyDistanceController.this.generation != j) {
                                return;
                            }
                            boolean zAllows = guard.allows();
                            KeyDistanceController keyDistanceController = KeyDistanceController.this;
                            boolean z2 = true;
                            if (!zAllows) {
                                keyDistanceController.cancelAttempt();
                                KeyDistanceController.this.pendingApply = true;
                                KeyDistanceController.this.paused = true;
                                KeyDistanceController.this.status = ApplyStatus.WAITING_CONNECTION;
                                KeyDistanceController.this.reason = "send_interrupted";
                                KeyDistanceController.this.publish();
                                return;
                            }
                            keyDistanceController.sending = false;
                            if (!z) {
                                KeyDistanceController.this.cancelAttempt();
                            }
                            KeyDistanceController keyDistanceController2 = KeyDistanceController.this;
                            if (z) {
                                z2 = false;
                            }
                            keyDistanceController2.pendingApply = z2;
                            KeyDistanceController.this.appliedConnection = z ? connectionRefresh : null;
                            KeyDistanceController.this.status = z ? ApplyStatus.SENT_UNCONFIRMED : ApplyStatus.FAILED;
                            KeyDistanceController.this.reason = z ? "vehicle_application_unconfirmed" : "send_failed";
                            KeyDistanceController.this.publish();
                        }
                    }
                });
            } catch (Exception e) {
                if (this.generation == j) {
                    this.sending = false;
                    this.pendingApply = true;
                    cancelAttempt();
                    this.status = ApplyStatus.FAILED;
                    this.reason = e instanceof MaterialException ? ((MaterialException) e).reason : "send_failed";
                    publish();
                }
            }
        } catch (Exception e2) {
            this.status = ApplyStatus.FAILED;
            this.reason = e2 instanceof MaterialException ? ((MaterialException) e2).reason : "material_unavailable";
            publish();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public Connection refresh() {
        Connection connection = this.gateway.connection();
        if (this.sending && this.clock.now() >= this.sendDeadline) {
            cancelAttempt();
            this.pendingApply = true;
            this.status = ApplyStatus.FAILED;
            this.reason = "send_timeout";
        }
        if (!this.closed && !this.invalidated) {
            if ((connection != null && ("logged_out".equals(connection.reason) || "no_vehicle".equals(connection.reason) || "no_account".equals(connection.reason))) || !((connection == null || connection.accountVehicleIdentity == null || same(this.accountVehicleIdentity, connection.accountVehicleIdentity)) && (connection == null || connection.identity == null || same(this.identity, connection.identity)))) {
                cancelAttempt();
                this.invalidated = true;
                this.paused = true;
                this.reason = "identity_changed";
            } else if (connection != null && !connection.eligible) {
                if (this.sending || this.appliedConnection != null) {
                    cancelAttempt();
                    this.pendingApply = true;
                    this.appliedConnection = null;
                    this.status = ApplyStatus.WAITING_CONNECTION;
                }
                this.paused = true;
                this.reason = connection.reason;
            } else if (connection == null || !connection.connected() || (this.lastConnection != null && !this.lastConnection.sameSession(connection))) {
                if (this.sending || this.appliedConnection != null) {
                    cancelAttempt();
                    this.pendingApply = true;
                    this.appliedConnection = null;
                    this.status = ApplyStatus.WAITING_CONNECTION;
                }
                this.pendingApply = true;
                this.status = ApplyStatus.WAITING_CONNECTION;
                this.paused = true;
                this.reason = "connection_required";
            } else if (!this.pendingApply && !this.sending) {
                this.paused = !this.visible;
            }
            if (!this.invalidated && connection != null && connection.eligible && !this.initialized) {
                try {
                    Setting setting = this.gateway.read();
                    String strMaterialVersion = this.gateway.materialVersion();
                    this.selected = setting;
                    this.saved = setting;
                    this.initial = setting;
                    this.initialMaterialVersion = strMaterialVersion;
                    this.initialized = true;
                    if (connection.connected() && !this.pendingApply) {
                        this.paused = this.visible ? false : true;
                        this.reason = "";
                    }
                } catch (Exception e) {
                    this.paused = true;
                    this.reason = "settings_unavailable";
                }
            } else if (connection != null && connection.eligible && !this.pendingApply && !this.sending && this.reason.startsWith("settings_")) {
                this.reason = "";
            }
        }
        this.lastConnection = connection;
        return connection;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void cancelAttempt() {
        this.generation++;
        this.sending = false;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void publish() {
        if (this.listener != null) {
            this.listener.changed(new State(refresh()));
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static boolean same(Object obj, Object obj2) {
        if (obj == null) {
            return obj2 == null;
        }
        return obj.equals(obj2);
    }
}
