package com.fanzi.ble;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class AutoContinuation {
    private final String identity;
    private boolean valid = true;
    private boolean walletReserved;

    public AutoContinuation(String str) {
        this.identity = str;
    }

    public boolean allows(boolean z, String str, boolean z2, boolean z3) {
        return this.valid && z && this.identity.equals(str) && !z2 && (!z3 || this.walletReserved);
    }

    public void reserveWallet() {
        this.walletReserved = true;
    }

    public void sdkStarted() {
        this.walletReserved = false;
    }

    public boolean cancel() {
        this.valid = false;
        boolean z = this.walletReserved;
        this.walletReserved = false;
        return z;
    }
}
