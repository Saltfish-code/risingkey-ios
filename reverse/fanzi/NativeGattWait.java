package com.fanzi.ble;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class NativeGattWait {
    public static final int MAX_FAILURES = 5;
    private static final long STABLE_AUTH_MS = 30000;
    private boolean adapterSuspended;
    private long authenticatedAt;
    private Object authenticatedTransport;
    private int consecutiveFailures;
    private Object device;
    private Owned failed;
    private String identity;
    private Owned owned;
    private long retryAt = -1;
    private boolean retryCleanupReady;
    private int shortCycles;
    private boolean spent;

    public static final class Owned {
        public final Object cleanupOwner;
        private volatile long connectedAt = -1;
        private boolean gattClean;
        public final Object manager;
        private boolean resultClean;
        public final Object service;
        public final String token;
        public final Object transport;

        Owned(Object obj, Object obj2, Object obj3, String str, long j, Object obj4) {
            this.service = obj;
            this.transport = obj2;
            this.manager = obj3;
            this.token = str;
            this.cleanupOwner = obj4;
        }

        public boolean waiting() {
            return this.connectedAt < 0;
        }

        public long connectedAt() {
            return this.connectedAt;
        }
    }

    public synchronized boolean authenticated(String str, Object obj, Object obj2, long j) {
        if (str == null || obj == null || obj2 == null) {
            return false;
        }
        if (str.equals(this.identity) && obj2 == this.authenticatedTransport) {
            return false;
        }
        if (!str.equals(this.identity)) {
            this.shortCycles = 0;
        }
        this.consecutiveFailures = 0;
        this.authenticatedAt = j;
        this.identity = str;
        this.device = obj;
        this.authenticatedTransport = obj2;
        this.adapterSuspended = false;
        this.spent = false;
        this.retryAt = -1L;
        this.retryCleanupReady = false;
        if (this.owned != null && this.owned.transport == obj2) {
            this.owned = null;
        }
        return true;
    }

    public synchronized void authenticatedEnded(Object obj, int i, long j) {
        if (this.authenticatedTransport == obj && obj != null) {
            this.authenticatedTransport = null;
            if (i == 0 || j - this.authenticatedAt >= 30000) {
                this.shortCycles = 0;
            } else if (this.shortCycles < 5) {
                this.shortCycles++;
            }
        }
    }

    public synchronized boolean restore(String str, Object obj) {
        if (str != null && obj != null) {
            if (this.identity == null && this.owned == null) {
                this.identity = str;
                this.device = obj;
                this.authenticatedTransport = null;
                this.adapterSuspended = false;
                this.spent = false;
                this.shortCycles = 0;
                this.consecutiveFailures = 0;
                this.retryAt = -1L;
                this.retryCleanupReady = false;
                return true;
            }
        }
        return false;
    }

    public synchronized boolean sameIdentity(String str) {
        return this.identity != null && this.identity.equals(str);
    }

    public synchronized Object target(String str) {
        return sameIdentity(str) ? this.device : null;
    }

    public synchronized boolean canRegister(String str) {
        return sameIdentity(str) && !this.spent && !exhausted() && this.owned == null && (this.retryAt < 0 || this.retryCleanupReady || this.failed == null);
    }

    public synchronized void attempted() {
        this.spent = true;
        this.retryAt = -1L;
        this.retryCleanupReady = false;
        this.failed = null;
    }

    public synchronized void transportFailed(long j) {
        long j2;
        if (this.owned == null) {
            return;
        }
        this.failed = this.owned;
        this.owned = null;
        this.spent = false;
        this.retryCleanupReady = false;
        if (this.consecutiveFailures < 5) {
            this.consecutiveFailures++;
        }
        if (this.consecutiveFailures == 1) {
            j2 = 0;
        } else if (this.consecutiveFailures == 2) {
            j2 = KeyRssiMonitor.INTERVAL_MS;
        } else if (this.consecutiveFailures == 3) {
            j2 = 5000;
        } else {
            j2 = this.consecutiveFailures == 4 ? 10000L : 30000L;
        }
        this.retryAt = j + j2;
    }

    synchronized boolean interruptedAndCleaned(Owned owned, long j) {
        if (this.owned == owned && owned != null && owned.waiting()) {
            transportFailed(j);
            this.retryCleanupReady = true;
            return true;
        }
        return false;
    }

    public synchronized boolean exhausted() {
        return this.consecutiveFailures >= 5 || this.shortCycles >= 5;
    }

    public synchronized void userAction() {
        this.shortCycles = 0;
        this.consecutiveFailures = 0;
        if (this.owned == null && this.retryAt < 0 && this.device != null) {
            this.spent = false;
        }
        if (this.retryAt >= 0 && this.retryCleanupReady) {
            this.retryAt = 0L;
        }
    }

    public synchronized boolean retryPending() {
        return this.retryAt >= 0;
    }

    public synchronized boolean retryAwaitingCleanup() {
        return (this.retryAt < 0 || this.failed == null || this.retryCleanupReady) ? false : true;
    }

    public synchronized Owned failed() {
        return this.failed;
    }

    public synchronized boolean failedOwnerReplaced(Owned owned) {
        return failedOwnerReplaced(owned, false);
    }

    public synchronized boolean failedOwnerReplaced(Owned owned, boolean z) {
        if (owned != null) {
            if (this.failed == owned && (owned.gattClean || z)) {
                this.failed = null;
                return true;
            }
        }
        return false;
    }

    public synchronized Owned resultOwner(Object obj, Object obj2, String str) {
        Owned owned;
        owned = this.owned != null ? this.owned : this.failed;
        if (owned == null || owned.service != obj || owned.manager != obj2 || str == null || !str.equals(owned.token)) {
            owned = null;
        }
        return owned;
    }

    public synchronized void resultCompleted(Owned owned) {
        if (owned != null) {
            if (owned == this.owned || owned == this.failed) {
                owned.resultClean = true;
                cleanupReady();
            }
        }
    }

    public synchronized void gattCleanupCompleted(Object obj, Object obj2, String str) {
        if (this.failed != null && this.failed.service == obj && this.failed.transport == obj2 && str != null && str.equals(this.failed.token)) {
            this.failed.gattClean = true;
            cleanupReady();
        }
    }

    private void cleanupReady() {
        if (this.retryAt < 0 || this.failed == null || !this.failed.gattClean || !this.failed.resultClean) {
            return;
        }
        this.retryCleanupReady = true;
    }

    public synchronized long retryDelay(long j) {
        return this.retryAt >= 0 ? Math.max(0L, this.retryAt - j) : 0L;
    }

    public synchronized void cancelRetry() {
        if (this.retryAt >= 0) {
            this.retryAt = -1L;
            this.spent = true;
        }
        this.retryCleanupReady = false;
        this.failed = null;
    }

    public synchronized void registered(Object obj, Object obj2, Object obj3, String str, long j) {
        register(obj, obj2, obj3, str, j, null);
    }

    public synchronized void registered(Object obj, Object obj2, Object obj3, String str, long j, Object obj4) throws Throwable {
        try {
            if (obj4 == null) {
                throw new IllegalStateException("native wait cleanup ownership unavailable");
            }
            try {
                register(obj, obj2, obj3, str, j, obj4);
            } catch (Throwable th) {
                th = th;
                throw th;
            }
        } catch (Throwable th2) {
            th = th2;
        }
    }

    private void register(Object obj, Object obj2, Object obj3, String str, long j, Object obj4) {
        if (!this.spent || obj == null || obj2 == null || obj3 == null || str == null || this.owned != null) {
            throw new IllegalStateException("native wait ownership unavailable");
        }
        this.owned = new Owned(obj, obj2, obj3, str, j, obj4);
    }

    public synchronized Owned owned() {
        return this.owned;
    }

    public synchronized boolean matches(Object obj, Object obj2) {
        return this.owned != null && this.owned.service == obj && this.owned.transport == obj2;
    }

    public synchronized boolean connected(Object obj, Object obj2, long j) {
        if (matches(obj, obj2) && this.owned.waiting()) {
            this.owned.connectedAt = j;
            return true;
        }
        return false;
    }

    public synchronized boolean ownerReplaced(Owned owned) {
        if (owned != null) {
            if (this.owned == owned) {
                this.owned = null;
                this.spent = false;
                return true;
            }
        }
        return false;
    }

    public synchronized Owned release() {
        Owned owned;
        owned = this.owned;
        this.owned = null;
        return owned;
    }

    public synchronized void adapterUnavailable() {
        this.adapterSuspended = true;
    }

    public synchronized void adapterAvailable() {
        if (this.adapterSuspended) {
            this.adapterSuspended = false;
            this.spent = false;
            this.shortCycles = 0;
            this.consecutiveFailures = 0;
            this.retryAt = -1L;
            this.retryCleanupReady = false;
        }
    }

    public synchronized void forget() {
        this.identity = null;
        this.authenticatedTransport = null;
        this.device = null;
        this.failed = null;
        this.adapterSuspended = false;
        this.spent = false;
        this.shortCycles = 0;
        this.consecutiveFailures = 0;
        this.retryAt = -1L;
        this.retryCleanupReady = false;
    }
}
