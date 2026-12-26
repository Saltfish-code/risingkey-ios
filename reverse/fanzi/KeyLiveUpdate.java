package com.fanzi.ble;

import android.R;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import com.uc.webview.export.extension.UCCore;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
final class KeyLiveUpdate {
    static final String CHANNEL = "fanzi_key_live";
    static final int NOTICE = 1024073;
    private static final String REQUEST_PROMOTED = "android.requestPromotedOngoing";
    private static KeyLiveUpdate instance;
    private final Context app;
    private Bitmap appLogo;
    private boolean channelCreated;
    private boolean logoLoaded;
    private final KeyLiveSession session = new KeyLiveSession(System.nanoTime() & 4611686018427387903L);
    private final Handler handler = new Handler(Looper.getMainLooper());
    private long postedGeneration = -1;
    private int postedPhase = 0;
    private final Runnable expire = new Runnable() { // from class: com.fanzi.ble.KeyLiveUpdate.1
        @Override // java.lang.Runnable
        public void run() {
            KeyLiveUpdate.this.render();
        }
    };

    private KeyLiveUpdate(Context context) {
        this.app = context.getApplicationContext();
    }

    static synchronized long generation() {
        return instance == null ? 0L : instance.session.generation();
    }

    static void started(Context context, String str) {
        KeyLiveUpdate keyLiveUpdate;
        if (context == null || str == null || !ProcessIdentity.isMain(context)) {
            return;
        }
        synchronized (KeyLiveUpdate.class) {
            if (instance == null) {
                instance = new KeyLiveUpdate(context);
            }
            keyLiveUpdate = instance;
        }
        if (!keyLiveUpdate.eligible(str, false)) {
            keyLiveUpdate.clear();
        } else {
            keyLiveUpdate.session.started(str, SystemClock.elapsedRealtime());
            keyLiveUpdate.render();
        }
    }

    static void observed(Context context, String str, boolean z, boolean z2, boolean z3) {
        KeyLiveUpdate keyLiveUpdate = instance;
        if (keyLiveUpdate == null || !ProcessIdentity.isMain(context)) {
            return;
        }
        if (!AutoConnectionPreference.isNotificationEnabled(context)) {
            keyLiveUpdate.clear();
        } else {
            keyLiveUpdate.session.observed(str, z, z2, z3, SystemClock.elapsedRealtime());
            keyLiveUpdate.render();
        }
    }

    static void result(Context context, String str, long j, boolean z) {
        KeyLiveUpdate keyLiveUpdate = instance;
        if (keyLiveUpdate == null || !ProcessIdentity.isMain(context) || j != keyLiveUpdate.session.generation() || keyLiveUpdate.session.phase() != 1) {
            return;
        }
        if (!keyLiveUpdate.eligible(str, z)) {
            keyLiveUpdate.clear();
        } else {
            keyLiveUpdate.session.result(str, j, z, SystemClock.elapsedRealtime());
            keyLiveUpdate.render();
        }
    }

    static void clear(Context context) {
        if (context == null || !ProcessIdentity.isMain(context)) {
            return;
        }
        KeyLiveUpdate keyLiveUpdate = instance;
        if (keyLiveUpdate == null) {
            try {
                ((NotificationManager) context.getSystemService("notification")).cancel(NOTICE);
                return;
            } catch (RuntimeException e) {
                ForegroundReconnect.trace("live_notification_cancel_unavailable type=" + e.getClass().getSimpleName());
                return;
            }
        }
        keyLiveUpdate.clear();
    }

    static void dismissed(Context context, long j) {
        KeyLiveUpdate keyLiveUpdate = instance;
        if (keyLiveUpdate == null || !ProcessIdentity.isMain(context)) {
            return;
        }
        keyLiveUpdate.session.dismiss(j);
        keyLiveUpdate.render();
    }

    private boolean eligible(String str, boolean z) {
        if (!AutoConnectionPreference.isNotificationEnabled(this.app) || str == null) {
            return false;
        }
        ForegroundReconnect.CurrentKeyEvidence currentKeyEvidence = ForegroundReconnect.currentKeyEvidence();
        if (currentKeyEvidence.eligible && str.equals(currentKeyEvidence.identity)) {
            return !z || currentKeyEvidence.authenticated;
        }
        return false;
    }

    private void clear() {
        this.session.clear();
        this.handler.removeCallbacks(this.expire);
        cancel();
    }

    private void cancel() {
        try {
            ((NotificationManager) this.app.getSystemService("notification")).cancel(NOTICE);
        } catch (RuntimeException e) {
            ForegroundReconnect.trace("live_notification_cancel_unavailable type=" + e.getClass().getSimpleName());
        }
        this.postedGeneration = -1L;
        this.postedPhase = 0;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void render() {
        this.handler.removeCallbacks(this.expire);
        long jElapsedRealtime = SystemClock.elapsedRealtime();
        if (this.session.phase() == 0) {
            cancel();
            return;
        }
        ForegroundReconnect.CurrentKeyEvidence currentKeyEvidence = ForegroundReconnect.currentKeyEvidence();
        if (!AutoConnectionPreference.isNotificationEnabled(this.app) || !currentKeyEvidence.eligible || !this.session.identity().equals(currentKeyEvidence.identity)) {
            clear();
            return;
        }
        this.session.observed(currentKeyEvidence.identity, false, currentKeyEvidence.authenticated, false, jElapsedRealtime);
        this.session.expire(jElapsedRealtime);
        if (this.session.phase() == 0) {
            cancel();
            return;
        }
        boolean zVisible = this.session.visible(jElapsedRealtime);
        long j = this.postedGeneration;
        if (zVisible) {
            if (j != this.session.generation() || this.postedPhase != this.session.phase()) {
                post(jElapsedRealtime);
            }
        } else if (j >= 0) {
            cancel();
        }
        long jNextChange = this.session.nextChange(jElapsedRealtime);
        if (jNextChange > 0) {
            this.handler.postDelayed(this.expire, jNextChange);
        }
    }

    private void post(long j) {
        String str;
        String str2;
        Notification.Builder builder;
        boolean z;
        boolean z2 = this.session.phase() == 1;
        boolean z3 = this.session.phase() == 2;
        if (z2) {
            str = "钥匙连接中";
        } else {
            str = z3 ? "钥匙已连接" : "钥匙连接失败";
        }
        if (z2) {
            str2 = "正在连接当前车辆";
        } else {
            str2 = z3 ? "已连接当前车辆" : "进入车控查看或重试";
        }
        try {
            NotificationManager notificationManager = (NotificationManager) this.app.getSystemService("notification");
            if (Build.VERSION.SDK_INT >= 26 && !this.channelCreated) {
                NotificationChannel notificationChannel = new NotificationChannel(CHANNEL, "钥匙连接进展", 2);
                notificationChannel.setDescription("仅显示实际连接进展和本轮连接结果");
                notificationChannel.setShowBadge(false);
                notificationChannel.enableVibration(false);
                notificationManager.createNotificationChannel(notificationChannel);
                this.channelCreated = true;
            }
            if (Build.VERSION.SDK_INT < 26) {
                builder = new Notification.Builder(this.app);
            } else {
                builder = new Notification.Builder(this.app, CHANNEL);
            }
            PendingIntent activity = PendingIntent.getActivity(this.app, NOTICE, new Intent("android.intent.action.VIEW").setClassName(this.app, "com.fanzi.launch.VehicleShortcutActivity").putExtra("key_shortcut_menu_router_url", "/RLoveCarHome/showVehiclePage").putExtra("key_shortcut_menu_id", "1").setFlags(335609856), 201326592);
            Notification.Builder deleteIntent = builder.setSmallIcon(R.drawable.stat_sys_data_bluetooth).setColor(-12889490).setContentTitle(str).setContentText(str2).setStyle(new Notification.BigTextStyle().bigText(str2)).setOngoing(z2).setOnlyAlertOnce(true).setShowWhen(false).setVisibility(0).setCategory(UCCore.EVENT_PROGRESS).setContentIntent(activity).setDeleteIntent(PendingIntent.getBroadcast(this.app, (int) (this.session.generation() & 2147483647L), new Intent(this.app, (Class<?>) KeyLiveDismissReceiver.class).setAction("com.fanzi.ble.DISMISS_KEY_LIVE." + this.session.generation()).putExtra("generation", this.session.generation()), 201326592));
            boolean z4 = false;
            deleteIntent.addAction(new Notification.Action.Builder(0, z3 ? "查看车控" : "打开车控", activity).build());
            Bitmap bitmapAppLogo = appLogo();
            if (bitmapAppLogo != null) {
                builder.setLargeIcon(bitmapAppLogo);
            }
            if (Build.VERSION.SDK_INT >= 26) {
                builder.setTimeoutAfter(Math.max(1L, this.session.deadline() - j));
            }
            if (Build.VERSION.SDK_INT < 36 || !z2) {
                z = true;
            } else {
                builder.setShortCriticalText("连接中");
                z = true;
                builder.getExtras().putBoolean(REQUEST_PROMOTED, true);
            }
            notificationManager.notify(NOTICE, builder.build());
            this.postedGeneration = this.session.generation();
            this.postedPhase = this.session.phase();
            StringBuilder sbAppend = new StringBuilder().append("live_notification_posted phase=").append(this.session.phase()).append(" promotion_requested=");
            if (Build.VERSION.SDK_INT >= 36 && z2) {
                z4 = z;
            }
            ForegroundReconnect.trace(sbAppend.append(z4).toString());
        } catch (LinkageError | RuntimeException e) {
            this.postedGeneration = this.session.generation();
            this.postedPhase = this.session.phase();
            ForegroundReconnect.trace("live_notification_unavailable type=" + e.getClass().getSimpleName());
        }
    }

    private Bitmap appLogo() {
        if (!this.logoLoaded) {
            this.logoLoaded = true;
            try {
                this.appLogo = BitmapFactory.decodeResource(this.app.getResources(), this.app.getApplicationInfo().icon);
            } catch (LinkageError e) {
            } catch (RuntimeException e2) {
            }
        }
        return this.appLogo;
    }
}
