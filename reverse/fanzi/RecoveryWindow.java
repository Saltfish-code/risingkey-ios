package com.fanzi.ble;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class RecoveryWindow {
    public static final int MAX_ATTEMPTS = 2;
    public static final long WINDOW_MS = 90000;
    private int attempts;
    private boolean backgroundAllowed;
    private boolean connected;
    private long endedAt = -1;
    private String identity;
    private long lastSeen;
    private long monitorSince;
    private boolean monitoring;
    private boolean seen;
    private long until;
    private boolean vehicleHold;

    public void identity(String str) {
        if (str == null || str.equals(this.identity)) {
            return;
        }
        this.identity = str;
        this.monitorSince = 0L;
        this.lastSeen = 0L;
        this.until = 0L;
        this.endedAt = -1L;
        this.attempts = 0;
        this.seen = false;
        this.monitoring = false;
        this.vehicleHold = false;
        this.connected = false;
        this.backgroundAllowed = false;
    }

    public void clear() {
        this.identity = null;
        this.until = 0L;
        this.connected = false;
        this.monitoring = false;
        this.backgroundAllowed = false;
    }

    public void suspended() {
        if (!this.vehicleHold && (this.connected || this.attempts == 0)) {
            this.until = 0L;
            this.seen = false;
        }
        this.connected = false;
        this.backgroundAllowed = false;
    }

    private void open(long j, boolean z) {
        this.until = j + WINDOW_MS;
        this.attempts = 0;
        this.backgroundAllowed = z;
    }

    public void userAction(long j) {
        boolean z = this.backgroundAllowed && canContinue(j);
        this.vehicleHold = false;
        if (!this.connected) {
            open(j, z);
        }
    }

    public void connection(long j, boolean z) {
        if (z) {
            this.connected = true;
            this.until = 0L;
        } else if (this.connected) {
            this.connected = false;
            if (!this.vehicleHold) {
                open(j, true);
            }
        }
    }

    public void vehicleEnded(long j) {
        this.vehicleHold = true;
        this.connected = false;
        this.until = 0L;
        this.backgroundAllowed = false;
        this.endedAt = j;
        this.monitorSince = j;
    }

    public void monitorStarted(long j) {
        this.monitoring = true;
        this.monitorSince = j;
    }

    public void monitorStopped() {
        this.monitoring = false;
    }

    public boolean observed(long j, long j2) {
        if (!this.monitoring || j2 < this.monitorSince || j2 > j || j - j2 > 20000) {
            return false;
        }
        return ownVehicleObserved(j, j2);
    }

    boolean companionObserved(long j) {
        return ownVehicleObserved(j, j);
    }

    private boolean ownVehicleObserved(long j, long j2) {
        if (this.identity == null || this.connected || j2 <= this.endedAt) {
            return false;
        }
        this.lastSeen = Math.max(this.lastSeen, j2);
        this.seen = true;
        if (canStart(j)) {
            this.backgroundAllowed = true;
            return false;
        }
        if (this.attempts > 0 && !this.vehicleHold) {
            return false;
        }
        this.vehicleHold = false;
        open(j, true);
        return true;
    }

    public boolean canStart(long j) {
        return canContinue(j) && this.attempts < 2;
    }

    public boolean canContinue(long j) {
        return (this.identity == null || this.connected || this.vehicleHold || j >= this.until) ? false : true;
    }

    public boolean exhausted(long j) {
        return (this.attempts <= 0 || this.connected || this.vehicleHold || canStart(j)) ? false : true;
    }

    public boolean canRunInBackground() {
        return this.backgroundAllowed;
    }

    public void started() {
        this.attempts++;
    }

    public boolean held() {
        return this.vehicleHold;
    }

    public boolean waiting(long j) {
        return !canContinue(j);
    }

    public int attempts() {
        return this.attempts;
    }

    String diagnostic(long j) {
        return "held=" + this.vehicleHold + " attempts=" + this.attempts + " window_ms=" + Math.max(0L, this.until - j) + " monitoring=" + this.monitoring + " seen=" + this.seen + " last_seen_age_ms=" + (this.seen ? Math.max(0L, j - this.lastSeen) : -1L);
    }
}
