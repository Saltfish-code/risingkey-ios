package com.fanzi.ble;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
final class KeyLiveSession {
    static final int CONNECTING = 1;
    static final long CONNECTING_DEBOUNCE_MS = 1000;
    static final long CONNECTING_LIMIT_MS = 75000;
    static final int FAILURE = 3;
    static final long FAILURE_MS = 10000;
    static final int NONE = 0;
    static final int SUCCESS = 2;
    static final long SUCCESS_MS = 8000;
    private long deadline;
    private boolean dismissed;
    private long generation;
    private String identity;
    private int phase;
    private long startedAt;

    KeyLiveSession() {
    }

    KeyLiveSession(long j) {
        this.generation = j;
    }

    synchronized long generation() {
        return this.generation;
    }

    synchronized int phase() {
        return this.phase;
    }

    synchronized String identity() {
        return this.identity;
    }

    synchronized long deadline() {
        return this.deadline;
    }

    synchronized boolean dismissed() {
        return this.dismissed;
    }

    synchronized void started(String str, long j) {
        try {
            if (str == null) {
                clear();
                return;
            }
            this.generation++;
            this.identity = str;
            this.phase = 1;
            this.startedAt = j;
            this.deadline = j + 75000;
            this.dismissed = false;
        } catch (Throwable th) {
            throw th;
        }
    }

    synchronized void result(String str, long j, boolean z, long j2) {
        if (this.phase == 1 && j == this.generation && sameIdentity(str)) {
            expire(j2);
            if (this.phase != 1) {
                if (z && this.phase == 3) {
                    clear();
                }
            } else {
                this.phase = z ? 2 : 3;
                this.deadline = j2 + (z ? SUCCESS_MS : FAILURE_MS);
            }
        }
    }

    synchronized void observed(String str, boolean z, boolean z2, boolean z3, long j) {
        if (this.phase == 0) {
            return;
        }
        if (!sameIdentity(str)) {
            clear();
            return;
        }
        if (this.phase == 1 && z2) {
            result(str, this.generation, true, j);
        } else if ((this.phase == 2 && !z2) || ((this.phase == 3 && z2) || (this.phase == 1 && z3))) {
            clear();
        }
    }

    synchronized void dismiss(long j) {
        if (this.phase != 0 && this.generation == j) {
            this.dismissed = true;
        }
    }

    synchronized void expire(long j) {
        if (this.phase != 0 && j >= this.deadline) {
            if (this.phase == 1) {
                this.phase = 3;
                this.deadline += FAILURE_MS;
                if (j >= this.deadline) {
                    clear();
                }
            } else {
                clear();
            }
        }
    }

    /* JADX WARN: Code duplicated, block: B:15:0x001e  */
    synchronized boolean visible(long j) {
        boolean z;
        if (this.phase == 0 || this.dismissed || j >= this.deadline) {
            z = false;
        } else {
            z = true;
            if (this.phase == 1 && j < this.startedAt + CONNECTING_DEBOUNCE_MS) {
                z = false;
            }
        }
        return z;
    }

    synchronized long nextChange(long j) {
        if (this.phase == 0) {
            return 0L;
        }
        return Math.max(1L, ((this.phase != 1 || j >= this.startedAt + CONNECTING_DEBOUNCE_MS) ? this.deadline : this.startedAt + CONNECTING_DEBOUNCE_MS) - j);
    }

    synchronized void clear() {
        if (this.phase == 0 && this.identity == null) {
            return;
        }
        this.generation++;
        this.identity = null;
        this.phase = 0;
        this.startedAt = 0L;
        this.deadline = 0L;
        this.dismissed = false;
    }

    private boolean sameIdentity(String str) {
        return this.identity != null && this.identity.equals(str);
    }
}
