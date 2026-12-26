package com.fanzi.ble;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class VehiclePresenceReceiver extends BroadcastReceiver {
    @Override // android.content.BroadcastReceiver
    public void onReceive(Context context, Intent intent) {
        try {
            VehiclePresenceMonitor.receive(context, intent);
        } catch (LinkageError | RuntimeException e) {
            ForegroundReconnect.trace("presence_delivery_rejected type=" + e.getClass().getSimpleName());
        }
    }
}
