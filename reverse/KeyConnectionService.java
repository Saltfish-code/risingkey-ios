package com.fanzi.ble;

import android.R;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import android.os.IBinder;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class KeyConnectionService extends Service {
    private static final String CHANNEL = "fanzi_key_guard_v4";
    private static final String DISABLE = "com.fanzi.ble.DISABLE_AUTOMATIC_CONNECTION";
    private static final String DISABLED_TEXT = "后台无感解锁已关闭";
    private static final String ENABLE = "com.fanzi.ble.ENABLE_AUTOMATIC_CONNECTION";
    private static final int NOTICE = 1024064;
    private static volatile KeyConnectionService instance;
    private boolean promoted;
    private String shown;

    static boolean running() {
        return instance != null;
    }

    static void start(Context context) {
        if (ProcessIdentity.isMain(context) && AutoConnectionPreference.isNotificationEnabled(context)) {
            Intent intent = new Intent(context, (Class<?>) KeyConnectionService.class);
            if (Build.VERSION.SDK_INT >= 26) {
                context.startForegroundService(intent);
            } else {
                context.startService(intent);
            }
        }
    }

    static void stop(Context context) {
        if (ProcessIdentity.isMain(context)) {
            context.stopService(new Intent(context, (Class<?>) KeyConnectionService.class));
        }
    }

    static void status(String str) {
        KeyConnectionService keyConnectionService = instance;
        if (keyConnectionService != null && ProcessIdentity.isMain(keyConnectionService) && AutoConnectionPreference.isNotificationEnabled(keyConnectionService) && !str.equals(keyConnectionService.shown)) {
            keyConnectionService.shown = str;
            try {
                ((NotificationManager) keyConnectionService.getSystemService("notification")).notify(NOTICE, keyConnectionService.notification(str));
            } catch (RuntimeException e) {
                ForegroundReconnect.trace("notification_post_unavailable type=" + e.getClass().getSimpleName());
            }
        }
    }

    static void refreshNotification() {
        KeyConnectionService keyConnectionService = instance;
        if (keyConnectionService != null && ProcessIdentity.isMain(keyConnectionService)) {
            String str = keyConnectionService.shown == null ? "正在检查钥匙条件" : keyConnectionService.shown;
            keyConnectionService.shown = null;
            status(str);
        }
    }

    static boolean changeAutomatic(Context context, boolean z) {
        if (!ProcessIdentity.isMain(context)) {
            return false;
        }
        if (z == AutoConnectionPreference.isEnabled(context)) {
            return true;
        }
        if (!AutoConnectionPreference.save(context, z)) {
            ForegroundReconnect.trace("automatic_preference_save_failed");
            return false;
        }
        status(z ? "正在检查钥匙条件" : DISABLED_TEXT);
        ForegroundReconnect.automaticModeChanged(z);
        if (!AutoConnectionPreference.isNotificationEnabled(context)) {
            stop(context);
        }
        return true;
    }

    static boolean changeResidentNotification(Context context, boolean z) {
        if (!ProcessIdentity.isMain(context)) {
            return false;
        }
        if (z && !AutoConnectionPreference.isEnabled(context)) {
            return false;
        }
        if (z == AutoConnectionPreference.isNotificationRequested(context)) {
            return true;
        }
        if (!AutoConnectionPreference.saveNotification(context, z)) {
            return false;
        }
        ForegroundReconnect.notificationModeChanged();
        if (!z) {
            stop(context);
        }
        return true;
    }

    @Override // android.app.Service
    public void onCreate() {
        super.onCreate();
    }

    private boolean promote() {
        try {
            if (Build.VERSION.SDK_INT >= 26) {
                NotificationChannel notificationChannel = new NotificationChannel(CHANNEL, "蓝牙钥匙守护", 2);
                notificationChannel.setDescription("显示钥匙连接与等待车辆的状态");
                notificationChannel.setShowBadge(false);
                ((NotificationManager) getSystemService("notification")).createNotificationChannel(notificationChannel);
            }
            Notification notification = notification("正在检查钥匙条件");
            if (Build.VERSION.SDK_INT >= 29) {
                startForeground(NOTICE, notification, 24);
            } else {
                startForeground(NOTICE, notification);
            }
            this.promoted = true;
            this.shown = "正在检查钥匙条件";
            instance = this;
            ForegroundReconnect.serviceChanged(true);
            return true;
        } catch (RuntimeException e) {
            ForegroundReconnect.trace("foreground_service_unavailable type=" + e.getClass().getSimpleName());
            stopSelf();
            return false;
        }
    }

    private Notification notification(String str) {
        boolean zIsEnabled = AutoConnectionPreference.isEnabled(this);
        Notification.Builder builder = Build.VERSION.SDK_INT >= 26 ? new Notification.Builder(this, CHANNEL) : new Notification.Builder(this);
        Notification.Builder contentTitle = builder.setSmallIcon(R.drawable.stat_sys_data_bluetooth).setContentTitle("蓝牙钥匙");
        if (!zIsEnabled) {
            str = DISABLED_TEXT;
        }
        contentTitle.setContentText(str).setOngoing(true).setOnlyAlertOnce(true).setShowWhen(true).setCategory("service");
        builder.setContentIntent(PendingIntent.getActivity(this, NOTICE, new Intent("android.intent.action.VIEW").setClassName(this, "com.fanzi.launch.VehicleShortcutActivity").putExtra("key_shortcut_menu_router_url", "/RLoveCarHome/showVehiclePage").putExtra("key_shortcut_menu_id", "1").setFlags(335609856), 201326592));
        builder.addAction(new Notification.Action.Builder(0, zIsEnabled ? "禁用" : "启用", PendingIntent.getService(this, zIsEnabled ? 1024065 : 1024066, new Intent(this, (Class<?>) KeyConnectionService.class).setAction(zIsEnabled ? DISABLE : ENABLE), 201326592)).build());
        return builder.build();
    }

    @Override // android.app.Service
    public int onStartCommand(Intent intent, int i, int i2) {
        if (!ProcessIdentity.isMain(this)) {
            stopSelf();
            return 2;
        }
        String action = intent == null ? null : intent.getAction();
        if (ENABLE.equals(action) || DISABLE.equals(action)) {
            changeAutomatic(this, ENABLE.equals(action));
        }
        boolean zIsNotificationEnabled = AutoConnectionPreference.isNotificationEnabled(this);
        boolean z = this.promoted;
        if (!zIsNotificationEnabled) {
            if (z) {
                stopForeground(true);
            }
            this.promoted = false;
            stopSelf();
            return 2;
        }
        if (!z && !promote()) {
            return 2;
        }
        ForegroundReconnect.serviceBootstrap(this);
        refreshNotification();
        return 1;
    }

    @Override // android.app.Service
    public IBinder onBind(Intent intent) {
        return null;
    }

    @Override // android.app.Service
    public void onDestroy() {
        if (this.promoted) {
            stopForeground(true);
        }
        this.promoted = false;
        if (instance == this) {
            instance = null;
            ForegroundReconnect.serviceChanged(false);
        }
        super.onDestroy();
    }
}
