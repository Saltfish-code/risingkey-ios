package com.fanzi.ble;

import android.app.Activity;
import android.bluetooth.le.ScanFilter;
import android.companion.AssociationInfo;
import android.companion.AssociationRequest;
import android.companion.BluetoothDeviceFilter;
import android.companion.BluetoothLeDeviceFilter;
import android.companion.CompanionDeviceManager;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Build;
import com.xiaomi.mipush.sdk.Constants;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.Iterator;
import java.util.UUID;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class CompanionKeyAssociation {
    private static final String ATTEMPT = "attempted_hash";
    static final String EXTRA_HASH = "identity_hash";
    static final String EXTRA_TOKEN = "request_token";
    static final String EXTRA_VIN = "vehicle_vin";
    private static final String FILE = "fanzi_key_companion";
    private static final String HASH = "identity_hash";
    private static final String ID = "association_id";
    private static final String MAC = "device_address";
    private static final String PENDING = "pending_hash";
    private static final String PENDING_MAC = "pending_address";
    private static final String RETIRED = "retired_ids";
    private static final String REVOKED = "revoked";
    private static final String TOKEN = "request_token";
    private static int observedId = -1;
    private static int stoppedId = -1;

    private CompanionKeyAssociation() {
    }

    public static synchronized void maybeRequest(Activity activity, String str, String str2) {
        try {
            request(activity, str, str2, false);
        } catch (LinkageError | RuntimeException e) {
            trace("companion_optional_unavailable type=" + e.getClass().getSimpleName());
        }
    }

    public static synchronized void retry(Activity activity, String str, String str2) {
        try {
            request(activity, str, str2, true);
        } catch (LinkageError | RuntimeException e) {
            trace("companion_optional_unavailable type=" + e.getClass().getSimpleName());
        }
    }

    private static void request(Activity activity, String str, String str2, boolean z) {
        if (activity == null || activity.isFinishing() || activity.isDestroyed() || str == null || TargetAdvertisement.suffix(str2) == null || !available(activity) || !AutoConnectionPreference.isEnabled(activity) || !str.equals(ForegroundReconnect.companionIdentity())) {
            return;
        }
        sync(activity, str, false, true);
        SharedPreferences sharedPreferencesPrefs = prefs(activity);
        String strHash = hash(str);
        String string = sharedPreferencesPrefs.getString("request_token", null);
        if (z && string != null && !CompanionAssociationActivity.activeToken(string)) {
            cancel(activity, string);
        }
        if (sharedPreferencesPrefs.getInt(ID, -1) != -1 || sharedPreferencesPrefs.getString("request_token", null) != null) {
            return;
        }
        if (!z && strHash.equals(sharedPreferencesPrefs.getString(ATTEMPT, null))) {
            return;
        }
        String string2 = UUID.randomUUID().toString();
        if (sharedPreferencesPrefs.edit().putString(ATTEMPT, strHash).putString("request_token", string2).putString(PENDING, strHash).commit()) {
            try {
                activity.startActivity(new Intent(activity, (Class<?>) CompanionAssociationActivity.class).putExtra("identity_hash", strHash).putExtra(EXTRA_VIN, str2).putExtra("request_token", string2));
            } catch (RuntimeException e) {
                cancel(activity, string2);
                trace("companion_request_unavailable type=" + e.getClass().getSimpleName());
            }
        }
    }

    public static synchronized void sync(Context context, String str, boolean z, boolean z2) {
        try {
            syncInternal(context, str, z, z2);
        } catch (LinkageError | RuntimeException e) {
            trace("companion_optional_unavailable type=" + e.getClass().getSimpleName());
        }
    }

    private static void syncInternal(Context context, String str, boolean z, boolean z2) {
        int i;
        if (context == null || !available(context)) {
            return;
        }
        SharedPreferences sharedPreferencesPrefs = prefs(context);
        cleanRetired(context);
        String strHash = str == null ? null : hash(str);
        String string = sharedPreferencesPrefs.getString("identity_hash", null);
        String string2 = sharedPreferencesPrefs.getString(PENDING, null);
        boolean z3 = (strHash == null || ((string == null || strHash.equals(string)) && (string2 == null || strHash.equals(string2)))) ? false : true;
        if (z || z3 || sharedPreferencesPrefs.getBoolean(REVOKED, false)) {
            sharedPreferencesPrefs.edit().remove("request_token").remove(PENDING).remove(PENDING_MAC).remove(ATTEMPT).putBoolean(REVOKED, true).commit();
            stop(context, sharedPreferencesPrefs.getInt(ID, -1), sharedPreferencesPrefs.getString(MAC, null));
            if (revoke(context, sharedPreferencesPrefs.getInt(ID, -1))) {
                sharedPreferencesPrefs.edit().remove(ID).remove("identity_hash").remove(MAC).remove(REVOKED).commit();
                return;
            }
            return;
        }
        if (!z2) {
            sharedPreferencesPrefs.edit().remove("request_token").remove(PENDING).remove(PENDING_MAC).commit();
            stop(context, sharedPreferencesPrefs.getInt(ID, -1), sharedPreferencesPrefs.getString(MAC, null));
            return;
        }
        if (strHash == null || (i = sharedPreferencesPrefs.getInt(ID, -1)) == -1) {
            return;
        }
        try {
            AssociationInfo associationInfoAssociation = association(context, i, sharedPreferencesPrefs.getString(MAC, null));
            if (associationInfoAssociation == null) {
                stop(context, i, sharedPreferencesPrefs.getString(MAC, null));
                sharedPreferencesPrefs.edit().remove(ID).remove("identity_hash").remove(MAC).commit();
                trace("companion_association_missing");
            } else if (strHash.equals(string) && observedId != i) {
                manager(context).startObservingDevicePresence(associationInfoAssociation.getDeviceMacAddress().toString());
                observedId = i;
                stoppedId = -1;
                trace("companion_observing_started");
            }
        } catch (Exception e) {
            trace("companion_observing_unavailable type=" + e.getClass().getSimpleName());
        }
    }

    public static synchronized boolean accepts(Context context, int i, String str) {
        try {
            return acceptsInternal(context, i, str);
        } catch (LinkageError e) {
            return false;
        } catch (RuntimeException e2) {
            return false;
        }
    }

    public static synchronized boolean isAssociated(Context context, String str) {
        if (context != null && str != null) {
            if (available(context)) {
                try {
                    SharedPreferences sharedPreferencesPrefs = prefs(context);
                    if (!sharedPreferencesPrefs.getBoolean(REVOKED, false) && hash(str).equals(sharedPreferencesPrefs.getString("identity_hash", null))) {
                        return association(context, sharedPreferencesPrefs.getInt(ID, -1), sharedPreferencesPrefs.getString(MAC, null)) != null;
                    }
                    return false;
                } catch (LinkageError | RuntimeException e) {
                    return false;
                }
            }
        }
        return false;
    }

    private static boolean acceptsInternal(Context context, int i, String str) {
        if (context == null || str == null || i < 0 || !available(context) || !AutoConnectionPreference.isEnabled(context)) {
            return false;
        }
        SharedPreferences sharedPreferencesPrefs = prefs(context);
        if (sharedPreferencesPrefs.getBoolean(REVOKED, false) || i != sharedPreferencesPrefs.getInt(ID, -1) || !hash(str).equals(sharedPreferencesPrefs.getString("identity_hash", null))) {
            return false;
        }
        try {
            return association(context, i, sharedPreferencesPrefs.getString(MAC, null)) != null;
        } catch (RuntimeException e) {
            return false;
        }
    }

    static AssociationRequest associationRequest(String str, String str2) {
        String strSuffix = TargetAdvertisement.suffix(str);
        if (Build.VERSION.SDK_INT < 33 || strSuffix == null) {
            return null;
        }
        if (str2 != null) {
            return new AssociationRequest.Builder().addDeviceFilter(new BluetoothDeviceFilter.Builder().setAddress(str2).build()).setSingleDevice(true).build();
        }
        return new AssociationRequest.Builder().addDeviceFilter(new BluetoothLeDeviceFilter.Builder().setScanFilter(new ScanFilter.Builder().setAdvertisingDataTypeWithData(9, TargetAdvertisement.data(strSuffix), TargetAdvertisement.mask(strSuffix)).build()).build()).setSingleDevice(false).build();
    }

    static synchronized boolean current(Context context, String str, String str2) {
        boolean z = false;
        if (str != null && str2 != null) {
            if (available(context) && AutoConnectionPreference.isEnabled(context)) {
                SharedPreferences sharedPreferencesPrefs = prefs(context);
                String strCompanionIdentity = ForegroundReconnect.companionIdentity();
                if (!sharedPreferencesPrefs.getBoolean(REVOKED, false) && str.equals(sharedPreferencesPrefs.getString("request_token", null)) && str2.equals(sharedPreferencesPrefs.getString(PENDING, null)) && strCompanionIdentity != null && str2.equals(hash(strCompanionIdentity))) {
                    z = true;
                }
                return z;
            }
        }
        return false;
    }

    /* JADX WARN: Code duplicated, block: B:40:0x00a3  */
    /* JADX WARN: Code duplicated, block: B:49:0x00be A[Catch: RuntimeException -> 0x0122, all -> 0x0153, TRY_LEAVE, TryCatch #1 {RuntimeException -> 0x0122, blocks: (B:34:0x0081, B:60:0x0114, B:41:0x00a5, B:44:0x00ad, B:47:0x00b4, B:49:0x00be, B:52:0x00c7, B:54:0x00f9, B:57:0x0102, B:38:0x009d), top: B:76:0x0081, outer: #0 }] */
    /* JADX WARN: Code duplicated, block: B:52:0x00c7 A[Catch: RuntimeException -> 0x0122, all -> 0x0153, TRY_ENTER, TryCatch #1 {RuntimeException -> 0x0122, blocks: (B:34:0x0081, B:60:0x0114, B:41:0x00a5, B:44:0x00ad, B:47:0x00b4, B:49:0x00be, B:52:0x00c7, B:54:0x00f9, B:57:0x0102, B:38:0x009d), top: B:76:0x0081, outer: #0 }] */
    /* JADX WARN: Code duplicated, block: B:54:0x00f9 A[Catch: RuntimeException -> 0x0122, all -> 0x0153, TRY_LEAVE, TryCatch #1 {RuntimeException -> 0x0122, blocks: (B:34:0x0081, B:60:0x0114, B:41:0x00a5, B:44:0x00ad, B:47:0x00b4, B:49:0x00be, B:52:0x00c7, B:54:0x00f9, B:57:0x0102, B:38:0x009d), top: B:76:0x0081, outer: #0 }] */
    /* JADX WARN: Code duplicated, block: B:57:0x0102 A[Catch: RuntimeException -> 0x0122, all -> 0x0153, TRY_ENTER, TRY_LEAVE, TryCatch #1 {RuntimeException -> 0x0122, blocks: (B:34:0x0081, B:60:0x0114, B:41:0x00a5, B:44:0x00ad, B:47:0x00b4, B:49:0x00be, B:52:0x00c7, B:54:0x00f9, B:57:0x0102, B:38:0x009d), top: B:76:0x0081, outer: #0 }] */
    static synchronized boolean created(Context context, String str, String str2, String str3, AssociationInfo associationInfo) {
        if (associationInfo != null) {
            if (associationInfo.getId() >= 0) {
                if (associationInfo.getDeviceMacAddress() != null && !associationInfo.isSelfManaged()) {
                    SharedPreferences sharedPreferencesPrefs = prefs(context);
                    String strCompanionIdentity = ForegroundReconnect.companionIdentity();
                    String string = sharedPreferencesPrefs.getString(MAC, null);
                    if (associationInfo.getId() == sharedPreferencesPrefs.getInt(ID, -1) && str2 != null && str2.equals(sharedPreferencesPrefs.getString("identity_hash", null)) && !sharedPreferencesPrefs.getBoolean(REVOKED, false) && string != null && string.equalsIgnoreCase(associationInfo.getDeviceMacAddress().toString()) && (strCompanionIdentity == null || str2.equals(hash(strCompanionIdentity)))) {
                        return true;
                    }
                    if (!current(context, str, str2)) {
                        discard(context, associationInfo.getId());
                        trace("companion_created_stale discarded=true");
                        return false;
                    }
                    try {
                        String string2 = associationInfo.getDeviceMacAddress().toString();
                        String string3 = sharedPreferencesPrefs.getString(PENDING_MAC, null);
                        String strCompanionAddress = ForegroundReconnect.companionAddress(ForegroundReconnect.companionIdentity());
                        if (string3 == null) {
                            if (str3 == null) {
                                if (string3 != null || (string3.equalsIgnoreCase(string2) && (strCompanionAddress == null || string3.equalsIgnoreCase(strCompanionAddress)))) {
                                    if (association(context, associationInfo.getId(), string2) == null) {
                                        discard(context, associationInfo.getId());
                                        return false;
                                    }
                                    if (!sharedPreferencesPrefs.edit().putInt(ID, associationInfo.getId()).putString("identity_hash", str2).putString(MAC, string2).remove("request_token").remove(PENDING).remove(PENDING_MAC).commit()) {
                                        discard(context, associationInfo.getId());
                                        return false;
                                    }
                                    sync(context, ForegroundReconnect.companionIdentity(), false, AutoConnectionPreference.isEnabled(context));
                                    trace("companion_association_created");
                                    return true;
                                }
                            }
                        } else if (string3.equals(str3)) {
                            if (string3 != null) {
                            }
                            if (association(context, associationInfo.getId(), string2) == null) {
                                discard(context, associationInfo.getId());
                                return false;
                            }
                            if (!sharedPreferencesPrefs.edit().putInt(ID, associationInfo.getId()).putString("identity_hash", str2).putString(MAC, string2).remove("request_token").remove(PENDING).remove(PENDING_MAC).commit()) {
                                discard(context, associationInfo.getId());
                                return false;
                            }
                            sync(context, ForegroundReconnect.companionIdentity(), false, AutoConnectionPreference.isEnabled(context));
                            trace("companion_association_created");
                            return true;
                        }
                        discard(context, associationInfo.getId());
                        trace("companion_created_address_changed discarded=true");
                        return false;
                    } catch (RuntimeException e) {
                        discard(context, associationInfo.getId());
                        trace("companion_created_unavailable type=" + e.getClass().getSimpleName());
                        return false;
                    }
                }
                discard(context, associationInfo.getId());
                return false;
            }
        }
        return false;
    }

    static synchronized void cancel(Context context, String str) {
        SharedPreferences sharedPreferencesPrefs = prefs(context);
        if (str != null && str.equals(sharedPreferencesPrefs.getString("request_token", null))) {
            sharedPreferencesPrefs.edit().remove("request_token").remove(PENDING).remove(PENDING_MAC).commit();
        }
    }

    static synchronized boolean bindAddress(Context context, String str, String str2, String str3) {
        if (current(context, str, str2)) {
            return str3 == null ? prefs(context).edit().remove(PENDING_MAC).commit() : prefs(context).edit().putString(PENDING_MAC, str3).commit();
        }
        return false;
    }

    static boolean available(Context context) {
        try {
            return Build.VERSION.SDK_INT >= 33 && context.getPackageManager().hasSystemFeature("android.software.companion_device_setup") && manager(context) != null;
        } catch (LinkageError | RuntimeException e) {
            return false;
        }
    }

    static CompanionDeviceManager manager(Context context) {
        return (CompanionDeviceManager) context.getSystemService(CompanionDeviceManager.class);
    }

    private static SharedPreferences prefs(Context context) {
        return context.getSharedPreferences(FILE, 0);
    }

    private static AssociationInfo association(Context context, int i, String str) {
        if (i < 0 || str == null) {
            return null;
        }
        for (AssociationInfo associationInfo : manager(context).getMyAssociations()) {
            if (associationInfo != null && associationInfo.getId() == i && !associationInfo.isSelfManaged() && associationInfo.getDeviceMacAddress() != null && str.equalsIgnoreCase(associationInfo.getDeviceMacAddress().toString())) {
                return associationInfo;
            }
        }
        return null;
    }

    private static void stop(Context context, int i, String str) {
        if (i < 0 || str == null) {
            return;
        }
        if (stoppedId != i || observedId == i) {
            observedId = -1;
            try {
                manager(context).stopObservingDevicePresence(str);
                stoppedId = i;
                trace("companion_observing_stopped");
            } catch (Exception e) {
                trace("companion_stop_unavailable type=" + e.getClass().getSimpleName());
            }
        }
    }

    private static boolean revoke(Context context, int i) {
        if (i < 0) {
            return true;
        }
        try {
            Iterator<AssociationInfo> it = manager(context).getMyAssociations().iterator();
            while (it.hasNext()) {
                if (it.next().getId() == i) {
                    manager(context).disassociate(i);
                    break;
                }
            }
            trace("companion_association_revoked");
            return true;
        } catch (RuntimeException e) {
            trace("companion_revoke_unavailable type=" + e.getClass().getSimpleName());
            return false;
        }
    }

    private static void discard(Context context, int i) {
        if (revoke(context, i)) {
            return;
        }
        SharedPreferences sharedPreferencesPrefs = prefs(context);
        String string = sharedPreferencesPrefs.getString(RETIRED, "");
        String string2 = Integer.toString(i);
        for (String str : string.split(Constants.ACCEPT_TIME_SEPARATOR_SP)) {
            if (string2.equals(str)) {
                return;
            }
        }
        SharedPreferences.Editor editorEdit = sharedPreferencesPrefs.edit();
        if (!string.isEmpty()) {
            string2 = string + Constants.ACCEPT_TIME_SEPARATOR_SP + string2;
        }
        editorEdit.putString(RETIRED, string2).commit();
    }

    private static void cleanRetired(Context context) {
        SharedPreferences sharedPreferencesPrefs = prefs(context);
        String string = sharedPreferencesPrefs.getString(RETIRED, "");
        if (string.isEmpty()) {
            return;
        }
        StringBuilder sb = new StringBuilder();
        for (String str : string.split(Constants.ACCEPT_TIME_SEPARATOR_SP)) {
            if (!revoke(context, Integer.parseInt(str))) {
                if (sb.length() > 0) {
                    sb.append(',');
                }
                sb.append(str);
            }
        }
        sharedPreferencesPrefs.edit().putString(RETIRED, sb.toString()).commit();
    }

    static String hash(String str) {
        try {
            byte[] bArrDigest = MessageDigest.getInstance("SHA-256").digest(str.getBytes(StandardCharsets.UTF_8));
            StringBuilder sb = new StringBuilder(64);
            for (byte b : bArrDigest) {
                sb.append(Character.forDigit((b >>> 4) & 15, 16));
                sb.append(Character.forDigit(b & 15, 16));
            }
            return sb.toString();
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException("SHA-256 unavailable", e);
        }
    }

    static void trace(String str) {
        ForegroundReconnect.trace(str);
    }
}
