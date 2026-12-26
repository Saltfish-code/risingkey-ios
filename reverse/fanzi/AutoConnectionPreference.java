package com.fanzi.ble;

import android.content.Context;
import android.content.SharedPreferences;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class AutoConnectionPreference {
    private static final String FILE = "fanzi_key_guard";
    private static final String KEY = "automatic_connection_enabled";
    private static final String NOTICE_KEY = "resident_notification_enabled";

    private AutoConnectionPreference() {
    }

    public static boolean isEnabled(Context context) {
        return context.getSharedPreferences(FILE, 0).getBoolean(KEY, true);
    }

    static boolean isNotificationRequested(Context context) {
        return context.getSharedPreferences(FILE, 0).getBoolean(NOTICE_KEY, true);
    }

    static boolean isNotificationEnabled(Context context) {
        return isEnabled(context) && isNotificationRequested(context);
    }

    static boolean saveNotification(Context context, boolean z) {
        if (!z || isEnabled(context)) {
            return saveBoolean(context, NOTICE_KEY, z);
        }
        return false;
    }

    static boolean save(Context context, boolean z) {
        return saveBoolean(context, KEY, z);
    }

    private static boolean saveBoolean(Context context, String str, boolean z) {
        SharedPreferences sharedPreferences = context.getSharedPreferences(FILE, 0);
        boolean z2 = sharedPreferences.getBoolean(str, true);
        if (sharedPreferences.edit().putBoolean(str, z).commit()) {
            return true;
        }
        sharedPreferences.edit().putBoolean(str, z2).commit();
        return false;
    }
}
