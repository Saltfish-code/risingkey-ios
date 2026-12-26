package com.fanzi.ble;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class TitleTripleTap {
    private int count;
    private long first;

    public boolean tap(long j) {
        if (this.count == 0 || j < this.first || j - this.first > ReconnectPolicy.SETTLE_MS) {
            this.count = 0;
            this.first = j;
        }
        int i = this.count + 1;
        this.count = i;
        if (i < 3) {
            return false;
        }
        reset();
        return true;
    }

    public void reset() {
        this.count = 0;
        this.first = 0L;
    }
}
