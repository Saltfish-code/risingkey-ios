package com.fanzi.ble;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class PresenceRestartBudget {
    private static final int OFF = 10;
    private static final int ON = 12;
    private static final int TURNING_OFF = 13;
    private static final int TURNING_ON = 11;
    public static final long WAIT_MS = 25000;
    private boolean available;
    private boolean on;
    private long registeredAt = -1;
    private boolean sawOff;

    public void adapterState(int i) {
        if (i == 12) {
            if (!this.on) {
                this.available = this.sawOff;
                this.sawOff = false;
                this.registeredAt = -1L;
            }
            this.on = true;
            return;
        }
        if (i == 10) {
            this.sawOff = true;
            this.available = false;
            this.on = false;
            this.registeredAt = -1L;
            return;
        }
        if (i == 11 || i == 13) {
            this.available = false;
            this.on = false;
            this.registeredAt = -1L;
            if (i == 13) {
                this.sawOff = false;
                return;
            }
            return;
        }
        this.available = false;
        this.on = false;
        this.sawOff = false;
        this.registeredAt = -1L;
    }

    public void registered(long j) {
        if (!this.on || !this.available) {
            j = -1;
        }
        this.registeredAt = j;
    }

    public void stopped() {
        this.registeredAt = -1L;
    }

    public void freshTarget() {
        this.available = false;
        this.registeredAt = -1L;
    }

    public boolean waiting() {
        return this.registeredAt >= 0 && this.available && this.on;
    }

    public boolean consume(long j) {
        if (!waiting() || j < this.registeredAt || j - this.registeredAt < WAIT_MS) {
            return false;
        }
        this.available = false;
        this.registeredAt = -1L;
        return true;
    }
}
