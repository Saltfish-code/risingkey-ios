package com.fanzi.ble;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class LinkEvidence {
    private long firstSeen;
    private String identity;
    private String reason;
    private Object transport;

    public void reset() {
        this.reason = null;
        this.identity = null;
        this.transport = null;
    }

    /* JADX WARN: Code duplicated, block: B:15:0x001f  */
    public String confirm(long j, String str, Object obj, boolean z, boolean z2, boolean z3, Boolean bool, int i, int i2) {
        String str2;
        if (z && z2 && !z3 && str != null) {
            if (Boolean.FALSE.equals(bool)) {
                str2 = "sdk_auth_lost";
            } else if (i2 == 0 && (i == 0 || i == 3)) {
                str2 = "gatt_disconnected";
            } else {
                str2 = null;
            }
        } else {
            str2 = null;
        }
        if (str2 == null) {
            reset();
            return null;
        }
        if (str.equals(this.identity) && obj == this.transport && str2.equals(this.reason)) {
            if (j - this.firstSeen >= KeyRssiMonitor.INTERVAL_MS) {
                return str2;
            }
            return null;
        }
        this.identity = str;
        this.transport = obj;
        this.reason = str2;
        this.firstSeen = j;
        return null;
    }
}
