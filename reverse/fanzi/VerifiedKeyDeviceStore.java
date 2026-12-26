package com.fanzi.ble;

import android.content.Context;
import android.content.SharedPreferences;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.Locale;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
final class VerifiedKeyDeviceStore {
    private static final String FILE = "fanzi_verified_key_device";
    private static final String RECORD = "record";
    private final SharedPreferences preferences;
    private boolean writeFailed;

    VerifiedKeyDeviceStore(Context context) {
        SharedPreferences sharedPreferences;
        try {
            sharedPreferences = context.getSharedPreferences(FILE, 0);
        } catch (RuntimeException e) {
            sharedPreferences = null;
        }
        this.preferences = sharedPreferences;
    }

    synchronized boolean save(String str, String str2) {
        if (str != null) {
            if (!str.isEmpty() && validAddress(str2)) {
                String strHash = hash(str);
                if (strHash == null || this.preferences == null) {
                    this.writeFailed = true;
                    return false;
                }
                try {
                    boolean zCommit = this.preferences.edit().clear().putString(RECORD, "1\n" + strHash + "\n" + str2.toUpperCase(Locale.ROOT)).commit();
                    this.writeFailed = !zCommit;
                    return zCommit;
                } catch (RuntimeException e) {
                    this.writeFailed = true;
                    return false;
                }
            }
        }
        this.writeFailed = true;
        return false;
    }

    synchronized String load(String str) {
        if (str != null) {
            if (!this.writeFailed && this.preferences != null) {
                try {
                    String string = this.preferences.getString(RECORD, null);
                    if (string == null) {
                        if (!this.preferences.getAll().isEmpty()) {
                            clear();
                        }
                        return null;
                    }
                    String[] strArrSplit = string.split("\n", -1);
                    String strHash = hash(str);
                    if (strArrSplit.length == 3 && "1".equals(strArrSplit[0]) && strArrSplit[1].matches("[0-9a-f]{64}") && validAddress(strArrSplit[2]) && !str.isEmpty() && strHash != null && strArrSplit[1].equals(strHash)) {
                        return strArrSplit[2].toUpperCase(Locale.ROOT);
                    }
                    clear();
                    return null;
                } catch (RuntimeException e) {
                    clear();
                    return null;
                }
            }
        }
        return null;
    }

    synchronized boolean clear() {
        if (this.preferences == null) {
            this.writeFailed = true;
            return false;
        }
        try {
            boolean zCommit = this.preferences.edit().clear().commit();
            this.writeFailed = !zCommit;
            return zCommit;
        } catch (RuntimeException e) {
            this.writeFailed = true;
            return false;
        }
    }

    private static boolean validAddress(String str) {
        return str != null && str.matches("(?i)[0-9a-f]{2}(:[0-9a-f]{2}){5}");
    }

    private static String hash(String str) {
        try {
            byte[] bArrDigest = MessageDigest.getInstance("SHA-256").digest(str.getBytes(StandardCharsets.UTF_8));
            StringBuilder sb = new StringBuilder(64);
            for (byte b : bArrDigest) {
                int i = b & 255;
                sb.append(Character.forDigit(i >>> 4, 16));
                sb.append(Character.forDigit(i & 15, 16));
            }
            return sb.toString();
        } catch (NoSuchAlgorithmException e) {
            return null;
        }
    }
}
