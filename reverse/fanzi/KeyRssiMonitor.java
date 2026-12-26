package com.fanzi.ble;

import android.bluetooth.BluetoothGatt;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import java.lang.ref.WeakReference;
import java.util.Map;
import java.util.WeakHashMap;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class KeyRssiMonitor {
    private static final long FIRST_RECOVERY_MS = 10000;
    public static final long INTERVAL_MS = 2000;
    private static final long RECOVERY_INTERVAL_MS = 30000;
    public static final long STALE_MS = 6000;
    public static final long TIMEOUT_MS = 4000;
    private static volatile KeyRssiMonitor active;
    private static Pending pending;
    private static final Map<BluetoothGatt, Recovery> recovery = new WeakHashMap();
    private ForegroundReconnect.CurrentKeyEvidence current;
    private volatile long generation;
    private final Listener listener;
    private boolean polling;
    private volatile boolean running;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private volatile State state = new State(false, (Integer) null, 0L, false, "not_started");
    private final Runnable tick = new Runnable() { // from class: com.fanzi.ble.KeyRssiMonitor.1
        @Override // java.lang.Runnable
        public void run() {
            KeyRssiMonitor.this.poll();
        }
    };

    public interface Listener {
        void changed(State state);
    }

    public static final class State {
        public final boolean connected;
        public final String reason;
        public final boolean referenceOnly;
        public final long sampledAt;
        public final boolean stale;
        public final Integer valueDbm;

        private State(boolean z, Integer num, long j, boolean z2, String str) {
            this(z, num, j, z2, str, false);
        }

        private State(boolean z, Integer num, long j, boolean z2, String str, boolean z3) {
            this.connected = z;
            this.valueDbm = num;
            this.sampledAt = j;
            this.stale = z2;
            this.reason = str;
            this.referenceOnly = z3;
        }
    }

    private static final class Recovery {
        boolean ambiguous;
        boolean blocked;
        final String identity;
        int lostReads;
        long nextAllowedAt;
        final WeakReference<Object> service;

        Recovery(ForegroundReconnect.CurrentKeyEvidence currentKeyEvidence) {
            this.identity = currentKeyEvidence.identity;
            this.service = new WeakReference<>(currentKeyEvidence.service);
        }

        boolean owns(ForegroundReconnect.CurrentKeyEvidence currentKeyEvidence) {
            return this.identity != null && this.identity.equals(currentKeyEvidence.identity) && this.service.get() == currentKeyEvidence.service;
        }
    }

    private static final class Pending {
        final ForegroundReconnect.CurrentKeyEvidence evidence;
        KeyRssiMonitor owner;
        final long pageGeneration;
        final Recovery recovery;
        final long startedAt;

        Pending(KeyRssiMonitor keyRssiMonitor, ForegroundReconnect.CurrentKeyEvidence currentKeyEvidence, long j, Recovery recovery) {
            this.owner = keyRssiMonitor;
            this.evidence = currentKeyEvidence;
            this.startedAt = j;
            this.pageGeneration = keyRssiMonitor.generation;
            this.recovery = recovery;
        }
    }

    public KeyRssiMonitor(Listener listener) {
        this.listener = listener;
    }

    public State state() {
        return this.state;
    }

    public void start() {
        if (this.running) {
            return;
        }
        if (active != null && active != this) {
            active.stop();
        }
        this.running = true;
        this.generation++;
        active = this;
        this.handler.post(this.tick);
    }

    public void stop() {
        this.running = false;
        this.generation++;
        this.handler.removeCallbacksAndMessages(null);
        if (active == this) {
            active = null;
        }
        synchronized (KeyRssiMonitor.class) {
            if (pending != null && pending.owner == this) {
                pending.owner = null;
            }
        }
        this.current = null;
        this.state = new State(false, (Integer) null, 0L, false, "page_hidden");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void publish(State state) {
        this.state = state;
        if (this.polling || this.listener == null) {
            return;
        }
        this.listener.changed(state);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void poll() {
        if (this.running) {
            long j = this.generation;
            this.polling = true;
            SdkHooks.lockCallbacks();
            try {
                ForegroundReconnect.CurrentKeyEvidence currentKeyEvidence = ForegroundReconnect.currentKeyEvidence();
                if (!currentKeyEvidence.authenticated) {
                    this.current = null;
                    synchronized (KeyRssiMonitor.class) {
                        if (pending != null && pending.owner == this) {
                            pending.owner = null;
                        }
                    }
                    publish(new State(false, (Integer) null, 0L, false, currentKeyEvidence.reason));
                } else {
                    if (!currentKeyEvidence.sameSession(this.current)) {
                        this.current = currentKeyEvidence;
                        publish(new State(true, (Integer) null, 0L, false, "sample_pending"));
                    }
                    long jElapsedRealtime = SystemClock.elapsedRealtime();
                    read(currentKeyEvidence, jElapsedRealtime);
                    if (this.state.valueDbm != null && jElapsedRealtime - this.state.sampledAt >= STALE_MS) {
                        publish(new State(true, this.state.valueDbm, this.state.sampledAt, true, "sample_expired", this.state.referenceOnly));
                    }
                }
                SdkHooks.unlockCallbacks();
                this.polling = false;
                if (this.running && this.generation == j && this.listener != null) {
                    this.listener.changed(this.state);
                }
                if (!this.running || this.generation != j) {
                    return;
                }
                this.handler.postDelayed(this.tick, INTERVAL_MS);
            } catch (Throwable th) {
                SdkHooks.unlockCallbacks();
                this.polling = false;
                throw th;
            }
        }
    }

    private void read(ForegroundReconnect.CurrentKeyEvidence currentKeyEvidence, long j) {
        Pending pending2;
        synchronized (KeyRssiMonitor.class) {
            Recovery recovery2 = recovery.get(currentKeyEvidence.gatt);
            if (recovery2 == null) {
                recovery2 = new Recovery(currentKeyEvidence);
                recovery.put(currentKeyEvidence.gatt, recovery2);
            }
            Recovery recovery3 = recovery2;
            boolean z = true;
            if (!recovery3.owns(currentKeyEvidence)) {
                recovery3.blocked = true;
            }
            if (recovery3.blocked) {
                publish(new State(true, (Integer) null, 0L, true, "rssi_identity_changed"));
                return;
            }
            if (pending != null && pending.evidence.gatt != currentKeyEvidence.gatt) {
                pending.recovery.ambiguous = true;
                pending = null;
            }
            if (pending != null && j >= recovery3.nextAllowedAt) {
                recovery3.ambiguous = true;
                recovery3.lostReads++;
                pending = null;
            }
            Pending pending3 = pending;
            if (pending3 == null && j >= recovery3.nextAllowedAt) {
                recovery3.nextAllowedAt = j + (recovery3.lostReads == 0 ? FIRST_RECOVERY_MS : 30000L);
                Pending pending4 = new Pending(this, currentKeyEvidence, j, recovery3);
                pending = pending4;
                pending2 = pending4;
            } else {
                z = false;
                pending2 = pending3;
            }
            if (z) {
                try {
                    if (!currentKeyEvidence.gatt.readRemoteRssi()) {
                        failedStart(pending2, "read_rejected");
                        return;
                    }
                    return;
                } catch (SecurityException e) {
                    failedStart(pending2, "permission_missing");
                    return;
                } catch (RuntimeException e2) {
                    failedStart(pending2, "read_unavailable");
                    return;
                }
            }
            if (pending2 == null || j - pending2.startedAt >= TIMEOUT_MS) {
                publish(new State(true, this.state.valueDbm, this.state.sampledAt, true, "read_timeout", this.state.referenceOnly));
            }
        }
    }

    private void failedStart(Pending pending2, String str) {
        synchronized (KeyRssiMonitor.class) {
            if (pending == pending2) {
                pending = null;
            }
            if (!pending2.recovery.ambiguous) {
                pending2.recovery.nextAllowedAt = 0L;
            }
        }
        publish(new State(true, this.state.valueDbm, this.state.sampledAt, true, str, this.state.referenceOnly));
    }

    static void readResult(Object obj, BluetoothGatt bluetoothGatt, String str, final int i, final int i2) {
        synchronized (KeyRssiMonitor.class) {
            if (pending != null && pending.evidence.service == obj && pending.evidence.gatt == bluetoothGatt) {
                final Pending pending2 = pending;
                pending = null;
                if (!pending2.recovery.ambiguous) {
                    pending2.recovery.nextAllowedAt = 0L;
                }
                KeyRssiMonitor keyRssiMonitor = pending2.owner;
                if (keyRssiMonitor == null || !str.equals(pending2.evidence.sessionToken)) {
                    return;
                }
                final long jElapsedRealtime = SystemClock.elapsedRealtime();
                keyRssiMonitor.handler.post(new Runnable() { // from class: com.fanzi.ble.KeyRssiMonitor.2
                    @Override // java.lang.Runnable
                    public void run() {
                        if (!KeyRssiMonitor.this.running || KeyRssiMonitor.this.generation != pending2.pageGeneration) {
                            return;
                        }
                        ForegroundReconnect.CurrentKeyEvidence currentKeyEvidence = ForegroundReconnect.currentKeyEvidence();
                        if (!currentKeyEvidence.authenticated || !currentKeyEvidence.sameSession(pending2.evidence)) {
                            KeyRssiMonitor.this.current = null;
                            KeyRssiMonitor.this.publish(new State(false, (Integer) null, 0L, false, currentKeyEvidence.reason));
                            return;
                        }
                        if (jElapsedRealtime - pending2.startedAt >= KeyRssiMonitor.TIMEOUT_MS) {
                            KeyRssiMonitor.this.publish(new State(true, KeyRssiMonitor.this.state.valueDbm, KeyRssiMonitor.this.state.sampledAt, true, "read_timeout", KeyRssiMonitor.this.state.referenceOnly));
                            return;
                        }
                        if (SystemClock.elapsedRealtime() - jElapsedRealtime >= KeyRssiMonitor.STALE_MS) {
                            KeyRssiMonitor.this.publish(new State(true, KeyRssiMonitor.this.state.valueDbm, KeyRssiMonitor.this.state.sampledAt, true, "sample_expired", KeyRssiMonitor.this.state.referenceOnly));
                            return;
                        }
                        if (i2 != 0) {
                            KeyRssiMonitor.this.publish(new State(true, KeyRssiMonitor.this.state.valueDbm, KeyRssiMonitor.this.state.sampledAt, true, "read_failed", KeyRssiMonitor.this.state.referenceOnly));
                            return;
                        }
                        synchronized (KeyRssiMonitor.class) {
                            if (!pending2.recovery.blocked && pending2.recovery.owns(currentKeyEvidence)) {
                                pending2.recovery.lostReads = 0;
                                pending2.recovery.nextAllowedAt = 0L;
                                KeyRssiMonitor.this.publish(new State(true, Integer.valueOf(i), jElapsedRealtime, false, "sample_ready", pending2.recovery.ambiguous));
                            }
                        }
                    }
                });
            }
        }
    }

    static void transportEnded(final Object obj, final BluetoothGatt bluetoothGatt) {
        KeyRssiMonitor keyRssiMonitor = active;
        final String strCurrentTransportToken = SdkHooks.currentTransportToken(obj, bluetoothGatt);
        final long j = keyRssiMonitor == null ? -1L : keyRssiMonitor.generation;
        synchronized (KeyRssiMonitor.class) {
            if (pending != null && pending.evidence.service == obj && pending.evidence.gatt == bluetoothGatt) {
                pending.recovery.ambiguous = true;
                pending = null;
            }
        }
        if (keyRssiMonitor == null) {
            return;
        }
        keyRssiMonitor.handler.post(new Runnable() { // from class: com.fanzi.ble.KeyRssiMonitor.3
            @Override // java.lang.Runnable
            public void run() {
                if (KeyRssiMonitor.this.running && KeyRssiMonitor.this.generation == j && KeyRssiMonitor.this.current != null && KeyRssiMonitor.this.current.service == obj && KeyRssiMonitor.this.current.gatt == bluetoothGatt && strCurrentTransportToken != null && strCurrentTransportToken.equals(KeyRssiMonitor.this.current.sessionToken)) {
                    KeyRssiMonitor.this.current = null;
                    KeyRssiMonitor.this.publish(new State(false, (Integer) null, 0L, false, "disconnected"));
                }
            }
        });
    }
}
