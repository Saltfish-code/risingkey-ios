package com.fanzi.ble;

import java.util.UUID;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class GattSession {
    private long createdAt = -1;
    private long generation;
    private Object owner;
    private String stamp;
    private Object transport;

    public synchronized void begin(Object obj) {
        this.generation++;
        this.owner = obj;
        this.transport = null;
        this.stamp = UUID.randomUUID().toString();
        this.createdAt = -1L;
    }

    public synchronized void created(Object obj, Object obj2) {
        created(obj, obj2, -1L);
    }

    public synchronized void created(Object obj, Object obj2, long j) {
        if (this.owner == obj && this.transport == obj2 && this.stamp != null) {
            return;
        }
        String string = null;
        String str = (this.owner == obj && this.transport == null) ? this.stamp : null;
        if (str == null) {
            this.generation++;
        }
        this.owner = obj;
        this.transport = obj2;
        if (obj2 != null) {
            if (str != null) {
                string = str;
            } else {
                string = UUID.randomUUID().toString();
            }
        }
        this.stamp = string;
        if (obj2 == null) {
            j = -1;
        }
        this.createdAt = j;
    }

    public synchronized long currentCreatedAt(Object obj, Object obj2, Object obj3) {
        return capture(obj, obj2, obj3) == null ? -1L : this.createdAt;
    }

    public synchronized String capture(Object obj, Object obj2, Object obj3) {
        return (this.owner == obj && obj2 != null && obj2 == this.transport && obj2 == obj3) ? this.stamp : null;
    }

    public synchronized long generation() {
        return this.generation;
    }

    public synchronized boolean hasTransport(Object obj, String str) {
        return this.owner == obj && this.stamp != null && this.stamp.equals(str) && this.transport != null;
    }

    public synchronized String queuedToken(Object obj, Object obj2) {
        return (this.owner == obj && (obj2 == null || obj2 == this.transport)) ? this.stamp : null;
    }

    public synchronized boolean accepts(Object obj, Object obj2, String str) {
        return this.owner == obj && str != null && str.equals(this.stamp) && (obj2 == null || obj2 == this.transport);
    }
}
