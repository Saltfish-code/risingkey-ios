package com.fanzi.ble;

import android.app.Activity;
import android.app.Application;
import android.app.KeyguardManager;
import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothDevice;
import android.bluetooth.BluetoothGatt;
import android.bluetooth.BluetoothManager;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.location.LocationManager;
import android.net.ConnectivityManager;
import android.net.NetworkInfo;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.PowerManager;
import android.os.SystemClock;
import android.util.Log;
import com.uc.webview.export.extension.UCCore;
import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.lang.reflect.Field;
import java.lang.reflect.InvocationHandler;
import java.lang.reflect.Method;
import java.lang.reflect.Proxy;
import java.nio.charset.StandardCharsets;
import java.util.Collections;
import java.util.IdentityHashMap;
import java.util.List;
import java.util.Set;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class ForegroundReconnect implements Application.ActivityLifecycleCallbacks {
    private static final String BLE_PROVIDER = "com.zone.tsp.digitalkey.provider.IBluetoothFunctionProvider";
    private static final long BOOTSTRAP_MS = 20000;
    private static final String CLEANUP_PENDING_TEXT = "旧连接清理未完成，请重试";
    private static final boolean DIAGNOSTICS = false;
    private static final String PROVIDERS = "com.zone.tsp.library.arouter.provider.";
    private static final String TAG = "FanziBleAuto";
    private static final String VEHICLE_ACTIVITY = "com.zone.tsp.carsdk.carcontrol.ui.activity.VehicleNewHomeActivity";
    private static ForegroundReconnect instance;
    private AutoContinuation activeAuto;
    private final Application app;
    private int attempts;
    private long autoStartedAt;
    private boolean bootstrapAttempted;
    private boolean bootstrapClosed;
    private boolean bootstrapPending;
    private boolean bootstrapServiceAllowed;
    private long bootstrapUntil;
    private boolean cancelClearWindow;
    private boolean cancelForget;
    private boolean cancelRecoverReadiness;
    private volatile String currentIdentity;
    private volatile String currentVin;
    private AutoContinuation executingAuto;
    private long lastDiagnosticAt;
    private Boolean lastLoggedForeground;
    private long lastPresenceDecisionAt;
    private String lastState;
    private boolean launching;
    private volatile LiveRequest liveRequest;
    private boolean manualGateBlocked;
    private boolean manualRequestAwaitingStart;
    private String manualWaitIdentity;
    private Object manualWaitResultScope;
    private long manualWaitUntil;
    private volatile boolean nativeCancellationPending;
    private long nextReplacedCloseAt;
    private long nextServiceStart;
    private volatile boolean notificationRestorePending;
    private long pendingCompanionAt;
    private NativeGattWait.Owned pendingReplacedClose;
    private Activity pendingVehicleEntry;
    private final VehiclePresenceMonitor presence;
    private long previousCheckAt;
    private volatile long recoveryGeneration;
    private boolean restoreInitRequested;
    private long restoreInitUntil;
    private String restoredIdentity;
    private long scheduledFor;
    private final VerifiedKeyDeviceStore verifiedDeviceStore;
    private Object walletReservationOwner;
    private boolean wasVisible;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private final ReconnectPolicy policy = new ReconnectPolicy();
    private final LinkEvidence linkEvidence = new LinkEvidence();
    private final RecoveryWindow window = new RecoveryWindow();
    private final NativeGattWait nativeWait = new NativeGattWait();
    private final ThreadLocal<Object> nativeRegistration = new ThreadLocal<>();
    private final Set<Activity> resumed = Collections.newSetFromMap(new IdentityHashMap());
    private int pendingCompanionId = -1;
    private boolean recoveryNeedsEvidence = true;
    private volatile String probeStage = "idle";
    private final Runnable tick = new Runnable() { // from class: com.fanzi.ble.ForegroundReconnect.1
        @Override // java.lang.Runnable
        public void run() {
            ForegroundReconnect.this.check();
        }
    };

    private static final class LiveRequest {
        long generation = -1;
        final String identity;
        final NativeGattWait.Owned nativeOwner;

        LiveRequest(String str, NativeGattWait.Owned owned) {
            this.identity = str;
            this.nativeOwner = owned;
        }
    }

    private ForegroundReconnect(final Application application) {
        this.app = application;
        this.verifiedDeviceStore = new VerifiedKeyDeviceStore(application);
        this.presence = new VehiclePresenceMonitor(new VehiclePresenceMonitor.Listener() { // from class: com.fanzi.ble.ForegroundReconnect.2
            @Override // com.fanzi.ble.VehiclePresenceMonitor.Listener
            public void observed(long j) {
                if (AutoConnectionPreference.isEnabled(application) || ForegroundReconnect.this.visible()) {
                    long jElapsedRealtime = SystemClock.elapsedRealtime();
                    if (ForegroundReconnect.this.nativeWait.exhausted() || ForegroundReconnect.this.scanBudgetExhausted(jElapsedRealtime)) {
                        ForegroundReconnect.this.presence.stop();
                        return;
                    }
                    boolean zCanRunInBackground = ForegroundReconnect.this.window.canRunInBackground();
                    boolean zObserved = ForegroundReconnect.this.window.observed(jElapsedRealtime, j);
                    boolean z = ForegroundReconnect.this.window.canRunInBackground() && ForegroundReconnect.this.window.canStart(jElapsedRealtime) && ForegroundReconnect.this.policy.freshEvidenceReady(jElapsedRealtime);
                    if (zObserved || ((!zCanRunInBackground && ForegroundReconnect.this.window.canRunInBackground()) || z)) {
                        ForegroundReconnect.trace("target_observed window_opened=" + zObserved);
                        ForegroundReconnect.this.check(true);
                    }
                }
            }

            @Override // com.fanzi.ble.VehiclePresenceMonitor.Listener
            public void monitorChanged(boolean z) {
                ForegroundReconnect foregroundReconnect = ForegroundReconnect.this;
                if (z) {
                    foregroundReconnect.window.monitorStarted(SystemClock.elapsedRealtime());
                } else {
                    foregroundReconnect.window.monitorStopped();
                }
            }
        });
        BroadcastReceiver broadcastReceiver = new BroadcastReceiver() { // from class: com.fanzi.ble.ForegroundReconnect.3
            @Override // android.content.BroadcastReceiver
            public void onReceive(Context context, Intent intent) {
                String action = intent.getAction();
                if ("android.bluetooth.adapter.action.STATE_CHANGED".equals(action)) {
                    ForegroundReconnect.this.presence.adapterChanged(intent.getIntExtra("android.bluetooth.adapter.extra.STATE", -1));
                    ForegroundReconnect.this.window.suspended();
                    ForegroundReconnect.this.clearLiveUpdate();
                    ForegroundReconnect.this.cancelAutomatic();
                    ForegroundReconnect.this.cancelNative(false);
                    ForegroundReconnect.this.clearManualWait();
                    ForegroundReconnect.this.nativeWait.adapterUnavailable();
                    if (intent.getIntExtra("android.bluetooth.adapter.extra.STATE", -1) == 12) {
                        ForegroundReconnect.this.nativeWait.adapterAvailable();
                        if (!ForegroundReconnect.this.window.held()) {
                            ForegroundReconnect.this.window.userAction(SystemClock.elapsedRealtime());
                        }
                        ForegroundReconnect.this.wasVisible = false;
                    }
                    ForegroundReconnect.trace("adapter_changed state=" + intent.getIntExtra("android.bluetooth.adapter.extra.STATE", -1) + " listener_invalidated=true");
                } else {
                    if ("android.intent.action.SCREEN_OFF".equals(action) || "android.intent.action.USER_PRESENT".equals(action)) {
                        ForegroundReconnect.this.wasVisible = false;
                    }
                    ForegroundReconnect.trace("screen_changed on=" + "android.intent.action.SCREEN_ON".equals(action) + " off=" + "android.intent.action.SCREEN_OFF".equals(action) + " user_present=" + "android.intent.action.USER_PRESENT".equals(action));
                    if ("android.intent.action.SCREEN_OFF".equals(action)) {
                        ConnectingIndicator.screenOff();
                        if ("sdk_connecting".equals(ForegroundReconnect.this.lastState)) {
                            ForegroundReconnect.this.state(ForegroundReconnect.this.lastState);
                        }
                    }
                }
                ForegroundReconnect.this.schedule(0L);
            }
        };
        IntentFilter intentFilter = new IntentFilter("android.bluetooth.adapter.action.STATE_CHANGED");
        intentFilter.addAction("android.intent.action.SCREEN_ON");
        intentFilter.addAction("android.intent.action.SCREEN_OFF");
        intentFilter.addAction("android.intent.action.USER_PRESENT");
        if (Build.VERSION.SDK_INT < 33) {
            application.registerReceiver(broadcastReceiver, intentFilter);
        } else {
            application.registerReceiver(broadcastReceiver, intentFilter, 2);
        }
    }

    public static Context applicationContext() {
        if (instance == null) {
            return null;
        }
        return instance.app;
    }

    public static void retryAutomaticFromForeground(final Activity activity) {
        ForegroundReconnect foregroundReconnect = instance;
        if (foregroundReconnect == null || activity == null) {
            return;
        }
        foregroundReconnect.onMain(new Runnable() { // from class: com.fanzi.ble.ForegroundReconnect.4
            @Override // java.lang.Runnable
            public void run() {
                if (ForegroundReconnect.this.resumed.contains(activity) && ForegroundReconnect.this.visible() && AutoConnectionPreference.isEnabled(ForegroundReconnect.this.app)) {
                    ForegroundReconnect.this.nextServiceStart = 0L;
                    ForegroundReconnect.this.schedule(0L);
                }
            }
        });
    }

    public static void notificationModeChanged() {
        ForegroundReconnect foregroundReconnect = instance;
        if (foregroundReconnect == null) {
            return;
        }
        foregroundReconnect.onMain(new Runnable() { // from class: com.fanzi.ble.ForegroundReconnect.5
            @Override // java.lang.Runnable
            public void run() {
                ForegroundReconnect.trace("notification_mode enabled=" + AutoConnectionPreference.isNotificationRequested(ForegroundReconnect.this.app));
                if (!AutoConnectionPreference.isNotificationRequested(ForegroundReconnect.this.app)) {
                    ForegroundReconnect.this.clearLiveUpdate();
                }
                ForegroundReconnect.this.notificationRestorePending = AutoConnectionPreference.isNotificationEnabled(ForegroundReconnect.this.app);
                ForegroundReconnect.this.nextServiceStart = 0L;
                ForegroundReconnect.this.schedule(0L);
            }
        });
    }

    /* JADX INFO: Access modifiers changed from: private */
    public boolean retainingNotificationState() {
        return this.notificationRestorePending && AutoConnectionPreference.isNotificationEnabled(this.app);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public boolean backgroundAvailable() {
        return AutoConnectionPreference.isEnabled(this.app) && (!AutoConnectionPreference.isNotificationRequested(this.app) || KeyConnectionService.running());
    }

    public static void automaticModeChanged(final boolean z) {
        final ForegroundReconnect foregroundReconnect = instance;
        if (foregroundReconnect == null) {
            return;
        }
        final Object objConnectionWakeAttempt = z ? null : SdkHooks.connectionWakeAttempt();
        foregroundReconnect.onMain(new Runnable() { // from class: com.fanzi.ble.ForegroundReconnect.6
            @Override // java.lang.Runnable
            public void run() {
                if (!z) {
                    SdkHooks.finishConnectionWake(objConnectionWakeAttempt);
                    foregroundReconnect.clearLiveUpdate();
                }
                foregroundReconnect.invalidateBootstrap(!z);
                if (z) {
                    foregroundReconnect.bootstrapAttempted = false;
                }
                foregroundReconnect.cancelAutomatic();
                foregroundReconnect.cancelNative(!z, false, false);
                foregroundReconnect.clearManualWait();
                if (z) {
                    foregroundReconnect.nativeWait.userAction();
                }
                if (z) {
                    foregroundReconnect.restoredIdentity = null;
                }
                foregroundReconnect.presence.stop();
                if (!z) {
                    CompanionKeyAssociation.sync(foregroundReconnect.app, null, false, false);
                }
                foregroundReconnect.window.suspended();
                foregroundReconnect.linkEvidence.reset();
                foregroundReconnect.policy.poll(SystemClock.elapsedRealtime(), false, null, false, false);
                if ((z || foregroundReconnect.visible()) && !foregroundReconnect.window.held()) {
                    foregroundReconnect.window.userAction(SystemClock.elapsedRealtime());
                }
                foregroundReconnect.nextServiceStart = 0L;
                foregroundReconnect.wasVisible = foregroundReconnect.visible();
                ForegroundReconnect.trace("automatic_mode enabled=" + z);
                foregroundReconnect.schedule(0L);
            }
        });
    }

    public static boolean networkAvailable() {
        Context contextApplicationContext = applicationContext();
        if (contextApplicationContext == null) {
            return false;
        }
        ConnectivityManager connectivityManager = (ConnectivityManager) contextApplicationContext.getSystemService("connectivity");
        NetworkInfo activeNetworkInfo = connectivityManager == null ? null : connectivityManager.getActiveNetworkInfo();
        return activeNetworkInfo != null && activeNetworkInfo.isConnectedOrConnecting();
    }

    public static void serviceChanged(final boolean z) {
        final ForegroundReconnect foregroundReconnect = instance;
        if (foregroundReconnect == null) {
            return;
        }
        foregroundReconnect.onMain(new Runnable() { // from class: com.fanzi.ble.ForegroundReconnect.7
            @Override // java.lang.Runnable
            public void run() {
                if (z) {
                    foregroundReconnect.notificationRestorePending = false;
                }
                if (z) {
                    foregroundReconnect.restoredIdentity = null;
                }
                if (!z && !foregroundReconnect.backgroundAvailable() && !foregroundReconnect.retainingNotificationState()) {
                    foregroundReconnect.invalidateBootstrap(foregroundReconnect.bootstrapClosed);
                    foregroundReconnect.cancelAutomatic();
                    foregroundReconnect.presence.stop();
                    foregroundReconnect.cancelNative(false);
                }
                ForegroundReconnect.trace("foreground_service running=" + z);
                foregroundReconnect.schedule(0L);
            }
        });
    }

    public static void vehicleEnded() {
        final ForegroundReconnect foregroundReconnect = instance;
        if (foregroundReconnect == null) {
            return;
        }
        final String str = foregroundReconnect.currentIdentity;
        final String strSdkVin = SdkHooks.sdkVin();
        foregroundReconnect.onMain(new Runnable() { // from class: com.fanzi.ble.ForegroundReconnect.8
            @Override // java.lang.Runnable
            public void run() {
                if (str != null && str.equals(foregroundReconnect.currentIdentity) && strSdkVin != null && strSdkVin.equalsIgnoreCase(foregroundReconnect.currentVin)) {
                    foregroundReconnect.clearLiveUpdate();
                    foregroundReconnect.window.vehicleEnded(SystemClock.elapsedRealtime());
                    foregroundReconnect.clearManualWait();
                    foregroundReconnect.cancelAutomatic();
                    foregroundReconnect.cancelNative(false);
                    foregroundReconnect.nativeWait.userAction();
                    ForegroundReconnect.trace("vehicle_end automatic_hold=true");
                    foregroundReconnect.schedule(0L);
                }
            }
        });
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void schedule(long j) {
        this.scheduledFor = SystemClock.elapsedRealtime() + j;
        this.handler.removeCallbacks(this.tick);
        this.handler.postDelayed(this.tick, j);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public boolean allowedToContinue() {
        return (visible() || (backgroundAvailable() && this.window.canRunInBackground())) && this.window.canContinue(SystemClock.elapsedRealtime());
    }

    static void trace(String str) {
        Log.i(TAG, str);
        try {
            KeyEventLog.trace(str);
        } catch (LinkageError | RuntimeException e) {
        }
    }

    private static void installEventLog(final Application application) {
        try {
            KeyEventLog.install(new KeyEventLog.Storage() { // from class: com.fanzi.ble.ForegroundReconnect.9
                @Override // com.fanzi.ble.KeyEventLog.Storage
                public File directory() throws Exception {
                    File filesDir = application.getFilesDir();
                    if (filesDir == null) {
                        throw new IOException("log_directory_unavailable");
                    }
                    return new File(filesDir, "fanzi-key-log");
                }

                @Override // com.fanzi.ble.KeyEventLog.Storage
                public File legacyDirectory() {
                    return application.getExternalFilesDir(null);
                }

                @Override // com.fanzi.ble.KeyEventLog.Storage
                public String buildIdentity() throws Exception {
                    InputStream inputStreamOpen = application.getAssets().open("fanzi/guard-build.txt");
                    try {
                        byte[] bArr = new byte[128];
                        int i = 0;
                        while (i < 128) {
                            int i2 = inputStreamOpen.read(bArr, i, 128 - i);
                            if (i2 <= 0) {
                                break;
                            }
                            i += i2;
                        }
                        String strTrim = new String(bArr, 0, i, StandardCharsets.UTF_8).trim();
                        if (inputStreamOpen != null) {
                            inputStreamOpen.close();
                        }
                        return strTrim;
                    } catch (Throwable th) {
                        if (inputStreamOpen != null) {
                            try {
                                inputStreamOpen.close();
                            } catch (Throwable th2) {
                                th.addSuppressed(th2);
                            }
                        }
                        throw th;
                    }
                }
            });
        } catch (LinkageError | RuntimeException e) {
        }
    }

    public static void install(Application application) {
        install(application, true);
    }

    private static synchronized void install(Application application, boolean z) {
        if (ProcessIdentity.isMain(application) && instance == null) {
            installEventLog(application);
            try {
                instance = new ForegroundReconnect(application);
                application.registerActivityLifecycleCallbacks(instance);
                instance.beginBootstrap(z);
                instance.schedule(0L);
                trace("installed");
            } catch (RuntimeException e) {
                Log.w(TAG, "install_unavailable");
                trace("install_unavailable");
            }
        }
    }

    public static void serviceBootstrap(Context context) {
        Context applicationContext = context.getApplicationContext();
        if (applicationContext instanceof Application) {
            install((Application) applicationContext);
            ForegroundReconnect foregroundReconnect = instance;
            if (foregroundReconnect == null) {
                return;
            }
            foregroundReconnect.onMain(new Runnable() { // from class: com.fanzi.ble.ForegroundReconnect.10
                @Override // java.lang.Runnable
                public void run() {
                    if (AutoConnectionPreference.isEnabled(ForegroundReconnect.this.app)) {
                        ForegroundReconnect.this.beginBootstrap(false);
                    }
                    ForegroundReconnect.this.schedule(0L);
                }
            });
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void beginBootstrap(boolean z) {
        if (this.bootstrapAttempted || this.bootstrapClosed) {
            return;
        }
        this.bootstrapAttempted = true;
        this.bootstrapServiceAllowed = z;
        this.bootstrapPending = true;
        this.bootstrapUntil = SystemClock.elapsedRealtime() + BOOTSTRAP_MS;
        trace("service_bootstrap pending=true");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void invalidateBootstrap(boolean z) {
        this.recoveryGeneration++;
        this.bootstrapPending = false;
        this.bootstrapClosed = z;
        this.pendingCompanionId = -1;
    }

    private boolean awaitBootstrap(long j, boolean z) {
        if (!this.bootstrapPending) {
            return false;
        }
        if (j < this.bootstrapUntil) {
            state("sdk_initializing");
            schedule(Math.min(1000L, this.bootstrapUntil - j));
            return true;
        }
        invalidateBootstrap(false);
        cancelAutomatic();
        cancelNative(false);
        this.presence.stop();
        if (!z) {
            KeyConnectionService.stop(this.app);
        }
        state("bootstrap_expired");
        if (z) {
            schedule(10000L);
        }
        trace("service_bootstrap expired=true");
        return true;
    }

    public static void manualRefresh() {
        ForegroundReconnect foregroundReconnect = instance;
        if (foregroundReconnect == null) {
            return;
        }
        foregroundReconnect.onMain(new Runnable() { // from class: com.fanzi.ble.ForegroundReconnect.11
            @Override // java.lang.Runnable
            public void run() {
                ForegroundReconnect.this.rememberManualWait();
                boolean zEquals = true;
                ForegroundReconnect.this.manualRequestAwaitingStart = true;
                ForegroundReconnect.this.cancelNative(false);
                ForegroundReconnect.this.nativeWait.userAction();
                try {
                    zEquals = Boolean.TRUE.equals(Class.forName("com.zone.tsp.library.utils.NetworkUtils").getMethod("isNetworkConnected", Context.class).invoke(null, ForegroundReconnect.this.app));
                } catch (Exception e) {
                } catch (LinkageError e2) {
                }
                ForegroundReconnect.this.cancelAutomatic();
                ForegroundReconnect.this.linkEvidence.reset();
                ForegroundReconnect.this.window.userAction(SystemClock.elapsedRealtime());
                ForegroundReconnect.this.policy.manualRefresh(SystemClock.elapsedRealtime(), zEquals);
                ForegroundReconnect.trace("manual_refresh auto_yield=" + zEquals);
                ForegroundReconnect.this.schedule(0L);
            }
        });
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void clearManualWait() {
        this.manualWaitIdentity = null;
        this.manualWaitResultScope = null;
        this.manualWaitUntil = 0L;
        this.manualRequestAwaitingStart = false;
        this.manualGateBlocked = false;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void rememberManualWait() {
        clearManualWait();
        if (AutoConnectionPreference.isEnabled(this.app)) {
            try {
                Snapshot snapshot = snapshot(false);
                BluetoothDevice bluetoothDevice = (BluetoothDevice) this.nativeWait.target(snapshot.identity);
                if (snapshot.identity != null && bluetoothDevice != null && bluetoothDevice.getBondState() == 12) {
                    this.manualWaitIdentity = snapshot.identity;
                    this.manualWaitUntil = SystemClock.elapsedRealtime() + ReconnectPolicy.PENDING_MS;
                }
            } catch (Exception | LinkageError e) {
                clearManualWait();
            }
        }
    }

    private void restoreManualWait(Snapshot snapshot, long j) {
        Object obj;
        if (this.manualWaitIdentity == null) {
            return;
        }
        if (!AutoConnectionPreference.isEnabled(this.app) || terminalCondition(snapshot.reason) || (!(snapshot.associationIdentity == null || this.manualWaitIdentity.equals(snapshot.associationIdentity)) || this.window.held() || snapshot.connected)) {
            clearManualWait();
            return;
        }
        if (this.manualWaitIdentity.equals(snapshot.identity) && !snapshot.busy && this.activeAuto == null) {
            boolean z = this.manualWaitResultScope != null && SdkHooks.resultScopeCurrent(this.manualWaitResultScope);
            if (z || j >= this.manualWaitUntil) {
                SdkHooks.lockCallbacks();
                try {
                    if (z) {
                        try {
                            obj = this.manualWaitResultScope;
                        } catch (Exception e) {
                            trace("manual_wait_restore_unavailable");
                        } catch (LinkageError e2) {
                            trace("manual_wait_restore_unavailable");
                        }
                    } else {
                        obj = null;
                    }
                    if (!SdkHooks.transportSettled(obj)) {
                        SdkHooks.unlockCallbacks();
                        return;
                    }
                    BluetoothDevice bluetoothDevice = (BluetoothDevice) this.nativeWait.target(snapshot.identity);
                    if (bluetoothDevice != null && bluetoothDevice.getBondState() == 12) {
                        if (!this.nativeWait.retryPending() && this.nativeWait.owned() == null) {
                            this.policy.manualFinished(j);
                            this.nativeWait.userAction();
                            clearManualWait();
                            trace("manual_search_finished trusted_wait_rearmed=true");
                            SdkHooks.unlockCallbacks();
                            return;
                        }
                        SdkHooks.unlockCallbacks();
                        return;
                    }
                    clearManualWait();
                    SdkHooks.unlockCallbacks();
                } catch (Throwable th) {
                    SdkHooks.unlockCallbacks();
                    throw th;
                }
            }
        }
    }

    public static boolean retainNativeWaitForPageAuto() {
        ForegroundReconnect foregroundReconnect = instance;
        if (foregroundReconnect == null) {
            return false;
        }
        SdkHooks.lockCallbacks();
        try {
            if (AutoConnectionPreference.isEnabled(foregroundReconnect.app) && ((foregroundReconnect.backgroundAvailable() || foregroundReconnect.retainingNotificationState()) && !foregroundReconnect.window.held())) {
                NativeGattWait.Owned owned = foregroundReconnect.nativeWait.owned();
                if (owned == null) {
                    return false;
                }
                Snapshot snapshot = foregroundReconnect.snapshot(false);
                if (snapshot.identity != null && foregroundReconnect.nativeWait.sameIdentity(snapshot.identity)) {
                    if (!owned.waiting() || (!snapshot.connected && !snapshot.busy)) {
                        ConnectionEvidence evidence = foregroundReconnect.readEvidence(snapshot, false);
                        if (evidence != null && evidence.service == owned.service && evidence.gatt == owned.transport && evidence.device != null && evidence.device.getBondState() == 12 && SdkHooks.ownsCurrent(owned.service, (BluetoothGatt) owned.transport)) {
                            if (!owned.waiting() && (!snapshot.busy || evidence.osState != 2)) {
                                return false;
                            }
                            trace("page_auto_reused_native_wait");
                            foregroundReconnect.onMain(new Runnable() { // from class: com.fanzi.ble.ForegroundReconnect.12
                                @Override // java.lang.Runnable
                                public void run() {
                                    ForegroundReconnect.this.schedule(0L);
                                }
                            });
                            return true;
                        }
                        return false;
                    }
                }
                return false;
            }
            return false;
        } catch (Exception e) {
            return false;
        } catch (LinkageError e2) {
            return false;
        } finally {
            SdkHooks.unlockCallbacks();
        }
    }

    public static boolean originalConnectionStarting() {
        ForegroundReconnect foregroundReconnect = instance;
        if (foregroundReconnect == null) {
            return true;
        }
        if (Looper.myLooper() == Looper.getMainLooper() && foregroundReconnect.launching) {
            return !foregroundReconnect.nativeCancellationPending;
        }
        boolean zCancelNative = foregroundReconnect.cancelNative(false);
        if (!zCancelNative && foregroundReconnect.manualRequestAwaitingStart) {
            foregroundReconnect.manualGateBlocked = true;
        }
        if (zCancelNative) {
            foregroundReconnect.manualRequestAwaitingStart = false;
        }
        return zCancelNative;
    }

    static void nativeGattCreated(Object obj, BluetoothGatt bluetoothGatt) throws Throwable {
        ForegroundReconnect foregroundReconnect = instance;
        Object obj2 = foregroundReconnect == null ? null : foregroundReconnect.nativeRegistration.get();
        if (obj2 != null) {
            foregroundReconnect.nativeWait.registered(obj, bluetoothGatt, obj2, SdkHooks.currentTransportToken(obj, bluetoothGatt), SystemClock.elapsedRealtime(), SdkHooks.currentTransportOwner(obj, bluetoothGatt));
        }
    }

    static Object nativeResultOwner(Object obj, Object obj2, String str) {
        ForegroundReconnect foregroundReconnect = instance;
        if (foregroundReconnect == null) {
            return null;
        }
        return foregroundReconnect.nativeWait.resultOwner(obj, obj2, str);
    }

    static void nativeGattCleanupCompleted(final Object obj, final BluetoothGatt bluetoothGatt, final String str) {
        ForegroundReconnect foregroundReconnect = instance;
        if (foregroundReconnect == null) {
            return;
        }
        foregroundReconnect.onMain(new Runnable() { // from class: com.fanzi.ble.ForegroundReconnect.13
            @Override // java.lang.Runnable
            public void run() {
                ForegroundReconnect.this.nativeWait.gattCleanupCompleted(obj, bluetoothGatt, str);
                if (!ForegroundReconnect.this.nativeWait.retryPending() || ForegroundReconnect.this.nativeWait.retryAwaitingCleanup()) {
                    if (ForegroundReconnect.this.manualWaitIdentity != null) {
                        ForegroundReconnect.this.schedule(0L);
                        return;
                    }
                    return;
                }
                ForegroundReconnect.this.check();
            }
        });
    }

    static boolean nativeTransportEvent(Object obj, BluetoothGatt bluetoothGatt, int i, int i2) {
        ForegroundReconnect foregroundReconnect = instance;
        boolean z = true;
        if (foregroundReconnect == null) {
            return true;
        }
        if (i != 0 || i2 == 0) {
            foregroundReconnect.nativeWait.authenticatedEnded(bluetoothGatt, i, SystemClock.elapsedRealtime());
        }
        if (!foregroundReconnect.nativeWait.matches(obj, bluetoothGatt)) {
            return true;
        }
        try {
            Snapshot snapshot = foregroundReconnect.snapshot(false);
            if (AutoConnectionPreference.isEnabled(foregroundReconnect.app) && !foregroundReconnect.window.held() && foregroundReconnect.nativeWait.sameIdentity(snapshot.identity)) {
                if (i != 0 || i2 == 0) {
                    foregroundReconnect.nativeWait.transportFailed(SystemClock.elapsedRealtime());
                    trace("native_wait_failed status=" + i + " state=" + i2);
                    foregroundReconnect.onMain(new Runnable() { // from class: com.fanzi.ble.ForegroundReconnect.14
                        @Override // java.lang.Runnable
                        public void run() {
                            ForegroundReconnect.this.schedule(0L);
                        }
                    });
                } else if (i2 == 2 && foregroundReconnect.nativeWait.connected(obj, bluetoothGatt, SystemClock.elapsedRealtime())) {
                    final NativeGattWait.Owned owned = foregroundReconnect.nativeWait.owned();
                    if (owned == null) {
                        return false;
                    }
                    Field declaredField = owned.manager.getClass().getDeclaredField("isConnecting");
                    declaredField.setAccessible(true);
                    declaredField.setBoolean(owned.manager, true);
                    final LiveRequest liveRequestNewLiveRequest = foregroundReconnect.newLiveRequest(snapshot.identity, owned);
                    call(owned.manager, "k");
                    trace("native_wait_transport_connected authentication_started=true");
                    foregroundReconnect.onMain(new Runnable() { // from class: com.fanzi.ble.ForegroundReconnect.15
                        @Override // java.lang.Runnable
                        public void run() {
                            if (ForegroundReconnect.this.nativeWait.owned() == owned && SdkHooks.ownsCurrent(owned.service, (BluetoothGatt) owned.transport)) {
                                ForegroundReconnect.this.startLiveUpdate(liveRequestNewLiveRequest);
                            }
                            ForegroundReconnect.this.schedule(0L);
                        }
                    });
                }
                return true;
            }
            foregroundReconnect.cancelNative(false);
            return false;
        } catch (Exception | LinkageError e) {
            if (i2 != 0) {
                z = false;
            }
            foregroundReconnect.cancelNative(false, z);
            trace("native_wait_event_unavailable status=" + i + " state=" + i2);
            return false;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public boolean cancelNative(boolean z) {
        return cancelNative(z, false);
    }

    private boolean cancelNative(boolean z, boolean z2) {
        return cancelNative(z, z2, z);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public boolean cancelNative(boolean z, boolean z2, boolean z3) {
        SdkHooks.lockCallbacks();
        try {
            this.notificationRestorePending = false;
            this.cancelForget |= z;
            this.cancelClearWindow = (z && z3) | this.cancelClearWindow;
            if (!this.nativeCancellationPending) {
                this.cancelRecoverReadiness = z2;
            } else if (!z2) {
                this.cancelRecoverReadiness = false;
            }
            this.nativeCancellationPending = true;
            return drainNativeCancellation();
        } finally {
            SdkHooks.unlockCallbacks();
        }
    }

    private boolean drainNativeCancellation() {
        boolean z;
        boolean z2;
        SdkHooks.lockCallbacks();
        try {
            if (!this.nativeCancellationPending) {
                return true;
            }
            long jElapsedRealtime = SystemClock.elapsedRealtime();
            NativeGattWait.Owned owned = this.nativeWait.owned();
            if (owned == null && !this.cancelRecoverReadiness) {
                owned = this.nativeWait.failed();
            }
            if (owned != null) {
                if (waitingForReplacedClose(owned, jElapsedRealtime)) {
                    return false;
                }
                try {
                    Snapshot snapshot = snapshot(false);
                    ConnectionEvidence evidence = snapshot.identity == null ? null : readEvidence(snapshot);
                    z = this.nativeWait.sameIdentity(snapshot.identity) && evidence != null && evidence.service == owned.service && evidence.gatt == owned.transport && evidence.authenticated && evidence.osState == 2;
                } catch (Exception | LinkageError e) {
                    z = false;
                }
                boolean zCurrentOrReplacedRequestUncontested = SdkHooks.currentOrReplacedRequestUncontested(owned.service, (BluetoothGatt) owned.transport, owned.cleanupOwner);
                boolean zCloseOwned = z || (owned == this.nativeWait.failed() && this.nativeWait.failedOwnerReplaced(owned));
                if (!zCloseOwned) {
                    zCloseOwned = SdkHooks.closeOwned(owned.service, (BluetoothGatt) owned.transport, owned.cleanupOwner);
                }
                if (!zCloseOwned) {
                    replacedCloseFailed(owned, jElapsedRealtime);
                    return false;
                }
                final LiveRequest liveRequest = this.liveRequest;
                if (!z && liveRequest != null && liveRequest.nativeOwner == owned) {
                    onMain(new Runnable() { // from class: com.fanzi.ble.ForegroundReconnect.16
                        @Override // java.lang.Runnable
                        public void run() {
                            if (ForegroundReconnect.this.liveRequest == liveRequest) {
                                ForegroundReconnect.this.clearLiveUpdate();
                            }
                        }
                    });
                }
                if (z || !zCurrentOrReplacedRequestUncontested) {
                    z2 = false;
                } else {
                    try {
                        if (!owned.waiting()) {
                            call(owned.manager, "a");
                        }
                        call(owned.manager, "i");
                        call(owned.manager, "clearConnectingAnimation");
                        z2 = true;
                    } catch (Exception | LinkageError e2) {
                        trace("native_wait_busy_release_unavailable");
                        z2 = false;
                    }
                }
                if (this.cancelRecoverReadiness && z2 && this.nativeWait.interruptedAndCleaned(owned, jElapsedRealtime)) {
                    trace("native_wait_readiness_interrupted cleanup_completed=true");
                }
                if (this.nativeWait.matches(owned.service, owned.transport)) {
                    this.nativeWait.release();
                }
                trace("native_wait_released authenticated_preserved=" + z);
            }
            if (!this.cancelRecoverReadiness) {
                this.nativeWait.cancelRetry();
            }
            if (this.manualGateBlocked) {
                this.policy.manualFinished(jElapsedRealtime);
                if (!this.cancelForget && AutoConnectionPreference.isEnabled(this.app) && this.nativeWait.sameIdentity(this.manualWaitIdentity)) {
                    this.nativeWait.userAction();
                }
                clearManualWait();
                trace("manual_start_blocked cleanup_completed=true");
            }
            if (this.cancelForget) {
                if (this.nativeWait.sameIdentity(this.currentIdentity)) {
                    this.restoredIdentity = this.currentIdentity;
                }
                this.nativeWait.forget();
                if (this.cancelClearWindow) {
                    this.window.clear();
                }
                clearManualWait();
            }
            this.cancelRecoverReadiness = false;
            this.cancelClearWindow = false;
            this.cancelForget = false;
            this.nativeCancellationPending = false;
            this.pendingReplacedClose = null;
            this.nextReplacedCloseAt = 0L;
            return true;
        } finally {
            SdkHooks.unlockCallbacks();
        }
    }

    private void restoreVerifiedDevice(Snapshot snapshot) {
        if (snapshot.identity == null || this.nativeWait.sameIdentity(snapshot.identity) || snapshot.identity.equals(this.restoredIdentity)) {
            return;
        }
        this.restoredIdentity = snapshot.identity;
        String strLoad = this.verifiedDeviceStore.load(snapshot.identity);
        if (strLoad == null) {
            return;
        }
        try {
            BluetoothAdapter defaultAdapter = BluetoothAdapter.getDefaultAdapter();
            if (defaultAdapter != null && defaultAdapter.isEnabled()) {
                BluetoothDevice remoteDevice = defaultAdapter.getRemoteDevice(strLoad);
                if (remoteDevice.getBondState() != 12) {
                    this.verifiedDeviceStore.clear();
                    trace("trusted_restore_rejected reason=not_bonded");
                    return;
                } else {
                    if (this.nativeWait.restore(snapshot.identity, remoteDevice)) {
                        trace("trusted_restored authenticated=false");
                        return;
                    }
                    return;
                }
            }
            this.restoredIdentity = null;
        } catch (SecurityException e) {
            this.restoredIdentity = null;
        } catch (RuntimeException e2) {
            this.verifiedDeviceStore.clear();
            trace("trusted_restore_rejected reason=invalid_device");
        }
    }

    private boolean waitingForReplacedClose(NativeGattWait.Owned owned, long j) {
        if (this.pendingReplacedClose != owned || j >= this.nextReplacedCloseAt) {
            return false;
        }
        this.presence.stop();
        state("native_cleanup_pending");
        if (!AutoConnectionPreference.isEnabled(this.app)) {
            this.handler.removeCallbacks(this.tick);
            this.scheduledFor = 0L;
            return true;
        }
        schedule(this.nextReplacedCloseAt - j);
        return true;
    }

    private void replacedCloseFailed(NativeGattWait.Owned owned, long j) {
        this.pendingReplacedClose = owned;
        this.nextReplacedCloseAt = j + KeyRssiMonitor.INTERVAL_MS;
        trace("native_wait_replaced_close_pending retry_ms=2000");
        this.presence.stop();
        state("native_cleanup_pending");
        if (AutoConnectionPreference.isEnabled(this.app)) {
            schedule(KeyRssiMonitor.INTERVAL_MS);
        } else {
            this.handler.removeCallbacks(this.tick);
            this.scheduledFor = 0L;
        }
    }

    private boolean finishReplacedRequest(NativeGattWait.Owned owned, boolean z) throws Exception {
        if (!z || owned.waiting()) {
            return false;
        }
        call(owned.manager, "a");
        call(owned.manager, "i");
        call(owned.manager, "clearConnectingAnimation");
        return true;
    }

    /* JADX WARN: Failed to calculate best type for var: r11v8 ??
    jadx.core.utils.exceptions.JadxRuntimeException: Type update failed for variable: r11v8 ??, new type: com.fanzi.ble.NativeGattWait
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:109)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:59)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.calculateFromBounds(TypeInferenceVisitor.java:147)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.setBestType(TypeInferenceVisitor.java:125)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.lambda$runTypePropagation$1(TypeInferenceVisitor.java:103)
    	at java.base/java.util.ArrayList.forEach(Unknown Source)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.runTypePropagation(TypeInferenceVisitor.java:103)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.visit(TypeInferenceVisitor.java:75)
    Caused by: java.lang.NullPointerException: Cannot invoke "jadx.core.dex.instructions.args.InsnArg.getType()" because "arg" is null
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.verifyType(TypeUpdate.java:210)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.queueTypeUpdate(TypeUpdate.java:171)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.sameFirstArgListener(TypeUpdate.java:454)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.requestUpdate(TypeUpdate.java:310)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.runUpdate(TypeUpdate.java:124)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:91)
    	... 7 more
     */
    /* JADX WARN: Failed to calculate best type for var: r12v15 ??
    jadx.core.utils.exceptions.JadxRuntimeException: Type update failed for variable: r12v15 ??, new type: boolean
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:109)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:59)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.calculateFromBounds(TypeInferenceVisitor.java:147)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.setBestType(TypeInferenceVisitor.java:125)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.lambda$runTypePropagation$1(TypeInferenceVisitor.java:103)
    	at java.base/java.util.ArrayList.forEach(Unknown Source)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.runTypePropagation(TypeInferenceVisitor.java:103)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.visit(TypeInferenceVisitor.java:75)
    Caused by: java.lang.NullPointerException: Cannot invoke "jadx.core.dex.instructions.args.InsnArg.getType()" because "arg" is null
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.verifyType(TypeUpdate.java:210)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.queueTypeUpdate(TypeUpdate.java:171)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.sameFirstArgListener(TypeUpdate.java:454)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.requestUpdate(TypeUpdate.java:310)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.runUpdate(TypeUpdate.java:124)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:91)
    	... 7 more
     */
    /* JADX WARN: Failed to calculate best type for var: r16v1 ??
    jadx.core.utils.exceptions.JadxRuntimeException: Type update failed for variable: r16v1 ??, new type: boolean
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:109)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:59)
    	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.calculateFromBounds(FixTypesVisitor.java:159)
    	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.setBestType(FixTypesVisitor.java:136)
    	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.deduceType(FixTypesVisitor.java:241)
    	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.tryDeduceTypes(FixTypesVisitor.java:224)
    	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.visit(FixTypesVisitor.java:94)
    Caused by: java.lang.NullPointerException: Cannot invoke "jadx.core.dex.instructions.args.InsnArg.getType()" because "arg" is null
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.verifyType(TypeUpdate.java:210)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.queueTypeUpdate(TypeUpdate.java:171)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.sameFirstArgListener(TypeUpdate.java:454)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.requestUpdate(TypeUpdate.java:310)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.runUpdate(TypeUpdate.java:124)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:91)
    	... 6 more
     */
    /* JADX WARN: Failed to calculate best type for var: r16v1 ??
    jadx.core.utils.exceptions.JadxRuntimeException: Type update failed for variable: r16v1 ??, new type: boolean
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:109)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:59)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.calculateFromBounds(TypeInferenceVisitor.java:147)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.setBestType(TypeInferenceVisitor.java:125)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.lambda$runTypePropagation$1(TypeInferenceVisitor.java:103)
    	at java.base/java.util.ArrayList.forEach(Unknown Source)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.runTypePropagation(TypeInferenceVisitor.java:103)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.visit(TypeInferenceVisitor.java:75)
    Caused by: java.lang.NullPointerException: Cannot invoke "jadx.core.dex.instructions.args.InsnArg.getType()" because "arg" is null
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.verifyType(TypeUpdate.java:210)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.queueTypeUpdate(TypeUpdate.java:171)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.sameFirstArgListener(TypeUpdate.java:454)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.requestUpdate(TypeUpdate.java:310)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.runUpdate(TypeUpdate.java:124)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:91)
    	... 7 more
     */
    /* JADX WARN: Failed to calculate best type for var: r16v2 ??
    jadx.core.utils.exceptions.JadxRuntimeException: Type update failed for variable: r16v2 ??, new type: boolean
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:109)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:59)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.calculateFromBounds(TypeInferenceVisitor.java:147)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.setBestType(TypeInferenceVisitor.java:125)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.lambda$runTypePropagation$1(TypeInferenceVisitor.java:103)
    	at java.base/java.util.ArrayList.forEach(Unknown Source)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.runTypePropagation(TypeInferenceVisitor.java:103)
    	at jadx.core.dex.visitors.typeinference.TypeInferenceVisitor.visit(TypeInferenceVisitor.java:75)
    Caused by: java.lang.NullPointerException: Cannot invoke "jadx.core.dex.instructions.args.InsnArg.getType()" because "arg" is null
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.verifyType(TypeUpdate.java:210)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.queueTypeUpdate(TypeUpdate.java:171)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.sameFirstArgListener(TypeUpdate.java:454)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.requestUpdate(TypeUpdate.java:310)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.runUpdate(TypeUpdate.java:124)
    	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:91)
    	... 7 more
     */
    /* JADX WARN: Type inference fix 'apply assigned field type' failed
    java.lang.UnsupportedOperationException: ArgType.getObject(), call class: class jadx.core.dex.instructions.args.ArgType$UnknownArg
    	at jadx.core.dex.instructions.args.ArgType.getObject(ArgType.java:596)
    	at jadx.core.dex.attributes.nodes.ClassTypeVarsAttr.getTypeVarsMapFor(ClassTypeVarsAttr.java:35)
    	at jadx.core.dex.nodes.utils.TypeUtils.replaceClassGenerics(TypeUtils.java:177)
    	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.insertExplicitUseCast(FixTypesVisitor.java:397)
    	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.tryFieldTypeWithNewCasts(FixTypesVisitor.java:359)
    	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.applyFieldType(FixTypesVisitor.java:309)
    	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.visit(FixTypesVisitor.java:94)
     */
    /*  JADX ERROR: Types fix failed
        jadx.core.utils.exceptions.JadxRuntimeException: Type update failed for variable: r16v1 ??, new type: boolean
        	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:109)
        	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:59)
        	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.tryPossibleTypes(FixTypesVisitor.java:186)
        	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.deduceType(FixTypesVisitor.java:245)
        	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.tryDeduceTypes(FixTypesVisitor.java:224)
        	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.visit(FixTypesVisitor.java:94)
        Caused by: java.lang.NullPointerException: Cannot invoke "jadx.core.dex.instructions.args.InsnArg.getType()" because "arg" is null
        	at jadx.core.dex.visitors.typeinference.TypeUpdate.verifyType(TypeUpdate.java:210)
        	at jadx.core.dex.visitors.typeinference.TypeUpdate.queueTypeUpdate(TypeUpdate.java:171)
        	at jadx.core.dex.visitors.typeinference.TypeUpdate.sameFirstArgListener(TypeUpdate.java:454)
        	at jadx.core.dex.visitors.typeinference.TypeUpdate.requestUpdate(TypeUpdate.java:310)
        	at jadx.core.dex.visitors.typeinference.TypeUpdate.runUpdate(TypeUpdate.java:124)
        	at jadx.core.dex.visitors.typeinference.TypeUpdate.apply(TypeUpdate.java:91)
        	... 5 more
        */
    private boolean maintainNative(com.fanzi.ble.ForegroundReconnect.Snapshot r21, boolean r22, long r23) throws java.lang.Exception {
        /*
            Method dump skipped, instruction units count: 992
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.fanzi.ble.ForegroundReconnect.maintainNative(com.fanzi.ble.ForegroundReconnect$Snapshot, boolean, long):boolean");
    }

    public static void connectionRequested(boolean z, boolean z2) {
        if (z || z2) {
            return;
        }
        connectionRequested();
    }

    public static void connectionRequested() {
        final ForegroundReconnect foregroundReconnect = instance;
        if (foregroundReconnect == null) {
            return;
        }
        final boolean z = Looper.myLooper() == Looper.getMainLooper() && foregroundReconnect.launching;
        final LiveRequest liveRequestNewLiveRequest = foregroundReconnect.nativeRegistration.get() != null ? null : foregroundReconnect.newLiveRequest(foregroundReconnect.liveIdentity(), null);
        foregroundReconnect.onMain(new Runnable() { // from class: com.fanzi.ble.ForegroundReconnect.17
            @Override // java.lang.Runnable
            public void run() {
                if (liveRequestNewLiveRequest != null) {
                    foregroundReconnect.startLiveUpdate(liveRequestNewLiveRequest);
                }
                if (z) {
                    return;
                }
                foregroundReconnect.cancelAutomatic();
                foregroundReconnect.linkEvidence.reset();
                long jElapsedRealtime = SystemClock.elapsedRealtime();
                if (foregroundReconnect.manualWaitIdentity != null) {
                    foregroundReconnect.manualWaitResultScope = null;
                    foregroundReconnect.manualWaitUntil = ReconnectPolicy.PENDING_MS + jElapsedRealtime;
                }
                foregroundReconnect.policy.externalStart(jElapsedRealtime);
                ForegroundReconnect.trace("original_connect auto_yield=true");
                foregroundReconnect.schedule(0L);
            }
        });
    }

    private String liveIdentity() {
        try {
            return snapshot(false).identity;
        } catch (Exception | LinkageError e) {
            return null;
        }
    }

    private LiveRequest newLiveRequest(String str, NativeGattWait.Owned owned) {
        LiveRequest liveRequest = new LiveRequest(str, owned);
        this.liveRequest = liveRequest;
        return liveRequest;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void clearLiveUpdate() {
        this.liveRequest = null;
        KeyLiveUpdate.clear(this.app);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void startLiveUpdate(LiveRequest liveRequest) {
        if (this.liveRequest != liveRequest) {
            return;
        }
        if (liveRequest.identity == null || !AutoConnectionPreference.isNotificationEnabled(this.app)) {
            clearLiveUpdate();
            return;
        }
        try {
            Snapshot snapshot = snapshot(false);
            if (this.liveRequest != liveRequest) {
                return;
            }
            if (!liveRequest.identity.equals(snapshot.identity)) {
                clearLiveUpdate();
            } else {
                KeyLiveUpdate.started(this.app, liveRequest.identity);
                liveRequest.generation = KeyLiveUpdate.generation();
            }
        } catch (Exception | LinkageError e) {
            if (this.liveRequest == liveRequest) {
                clearLiveUpdate();
            }
        }
    }

    private void observeLiveUpdate(Snapshot snapshot) {
        if (snapshot.identity == null || !AutoConnectionPreference.isNotificationEnabled(this.app)) {
            clearLiveUpdate();
            return;
        }
        LiveRequest liveRequest = this.liveRequest;
        if (liveRequest != null && !snapshot.identity.equals(liveRequest.identity)) {
            clearLiveUpdate();
        }
        NativeGattWait.Owned owned = this.nativeWait.owned();
        boolean zEquals = "connected_sdk_authenticated".equals(snapshot.reason);
        KeyLiveUpdate.observed(this.app, snapshot.identity, snapshot.busy, zEquals, owned != null && owned.waiting() && this.nativeWait.sameIdentity(snapshot.identity));
        if (!zEquals || this.liveRequest != liveRequest) {
            return;
        }
        this.liveRequest = null;
    }

    public static void connectionResult(final boolean z) {
        final ForegroundReconnect foregroundReconnect = instance;
        if (foregroundReconnect == null) {
            return;
        }
        final Object objConnectionWakeAttempt = SdkHooks.connectionWakeAttempt();
        final NativeGattWait.Owned owned = (NativeGattWait.Owned) SdkHooks.connectionResultOwner();
        final Object objConnectionResultScope = SdkHooks.connectionResultScope();
        final LiveRequest liveRequest = foregroundReconnect.liveRequest;
        foregroundReconnect.onMain(new Runnable() { // from class: com.fanzi.ble.ForegroundReconnect.18
            @Override // java.lang.Runnable
            public void run() {
                if (liveRequest != null && foregroundReconnect.liveRequest == liveRequest && liveRequest.generation >= 0 && SdkHooks.resultScopeCurrent(objConnectionResultScope)) {
                    try {
                        boolean z2 = false;
                        Snapshot snapshot = foregroundReconnect.snapshot(false);
                        CurrentKeyEvidence currentKeyEvidence = z ? ForegroundReconnect.currentKeyEvidence() : null;
                        if (!z || (currentKeyEvidence.authenticated && liveRequest.identity.equals(currentKeyEvidence.identity))) {
                            z2 = true;
                        }
                        if (foregroundReconnect.liveRequest == liveRequest && liveRequest.identity.equals(snapshot.identity) && z2) {
                            KeyLiveUpdate.result(foregroundReconnect.app, liveRequest.identity, liveRequest.generation, z);
                            foregroundReconnect.liveRequest = null;
                        }
                    } catch (Exception | LinkageError e) {
                        if (foregroundReconnect.liveRequest == liveRequest) {
                            foregroundReconnect.clearLiveUpdate();
                        }
                    }
                }
                if (!z) {
                    foregroundReconnect.nativeWait.resultCompleted(owned);
                }
                if (!z) {
                    SdkHooks.finishConnectionWake(objConnectionWakeAttempt);
                }
                foregroundReconnect.linkEvidence.reset();
                foregroundReconnect.policy.result(SystemClock.elapsedRealtime(), z);
                boolean z3 = z;
                ForegroundReconnect foregroundReconnect2 = foregroundReconnect;
                if (z3) {
                    foregroundReconnect2.clearManualWait();
                } else if (foregroundReconnect2.manualWaitIdentity != null && SdkHooks.resultScopeCurrent(objConnectionResultScope)) {
                    foregroundReconnect.manualWaitResultScope = objConnectionResultScope;
                }
                ForegroundReconnect.trace("sdk_result connected=" + z);
                if (z) {
                    try {
                        foregroundReconnect.snapshot(true);
                    } catch (Exception | LinkageError e2) {
                        ForegroundReconnect.trace("auth_result_evidence_unavailable");
                    }
                }
                if (z || !foregroundReconnect.nativeWait.retryPending()) {
                    foregroundReconnect.schedule(0L);
                    return;
                }
                boolean zRetryAwaitingCleanup = foregroundReconnect.nativeWait.retryAwaitingCleanup();
                ForegroundReconnect foregroundReconnect3 = foregroundReconnect;
                if (!zRetryAwaitingCleanup) {
                    foregroundReconnect3.check();
                } else {
                    foregroundReconnect3.schedule(0L);
                }
            }
        });
    }

    public static Object guardInitialization(Object obj) {
        ForegroundReconnect foregroundReconnect = instance;
        return foregroundReconnect == null ? obj : foregroundReconnect.guard(obj, null, false);
    }

    public static Object guardWallet(Object obj, Object obj2) {
        ForegroundReconnect foregroundReconnect = instance;
        return foregroundReconnect == null ? obj2 : foregroundReconnect.guard(obj2, obj, true);
    }

    private Object guard(final Object obj, Object obj2, final boolean z) {
        if (Looper.myLooper() != Looper.getMainLooper() || !this.launching || this.executingAuto == null) {
            return obj;
        }
        final AutoContinuation autoContinuation = this.executingAuto;
        if (z) {
            autoContinuation.reserveWallet();
            this.walletReservationOwner = obj2;
        }
        try {
            Class<?> cls = Class.forName(z ? "io.reactivex.functions.Consumer" : "com.zone.tsp.digitalkey.bluetooth.BluetoothCallBack");
            return Proxy.newProxyInstance(cls.getClassLoader(), new Class[]{cls}, new InvocationHandler() { // from class: com.fanzi.ble.ForegroundReconnect.19
                @Override // java.lang.reflect.InvocationHandler
                public Object invoke(Object obj3, final Method method, final Object[] objArr) {
                    if (method.getDeclaringClass() != Object.class) {
                        ForegroundReconnect.this.onMain(new Runnable() { // from class: com.fanzi.ble.ForegroundReconnect.19.1
                            @Override // java.lang.Runnable
                            public void run() {
                                if (ForegroundReconnect.this.activeAuto != autoContinuation) {
                                    return;
                                }
                                try {
                                    try {
                                        Snapshot snapshot = ForegroundReconnect.this.snapshot(false);
                                        boolean zAllows = autoContinuation.allows(ForegroundReconnect.this.allowedToContinue(), snapshot.identity, snapshot.connected, snapshot.busy);
                                        AnonymousClass19 anonymousClass19 = AnonymousClass19.this;
                                        if (!zAllows) {
                                            ForegroundReconnect.this.cancelAutomatic();
                                            ForegroundReconnect.trace("auto_continuation_cancelled stage=" + (z ? "wallet" : UCCore.LEGACY_EVENT_INIT));
                                            ForegroundReconnect.this.executingAuto = null;
                                            ForegroundReconnect.this.launching = false;
                                            return;
                                        }
                                        if (z) {
                                            autoContinuation.sdkStarted();
                                            ForegroundReconnect.this.walletReservationOwner = null;
                                        }
                                        ForegroundReconnect.this.executingAuto = autoContinuation;
                                        ForegroundReconnect.this.launching = true;
                                        method.invoke(obj, objArr);
                                        ForegroundReconnect.this.executingAuto = null;
                                        ForegroundReconnect.this.launching = false;
                                    } catch (Throwable th) {
                                        ForegroundReconnect.this.executingAuto = null;
                                        ForegroundReconnect.this.launching = false;
                                        throw th;
                                    }
                                } catch (Exception | LinkageError e) {
                                    ForegroundReconnect.this.cancelAutomatic();
                                    ForegroundReconnect.this.policy.result(SystemClock.elapsedRealtime(), false);
                                    Log.w(ForegroundReconnect.TAG, "auto_continuation_unavailable");
                                    ForegroundReconnect.trace("auto_continuation_unavailable");
                                }
                            }
                        });
                        return null;
                    }
                    if (method.getName().equals("hashCode")) {
                        return Integer.valueOf(System.identityHashCode(obj3));
                    }
                    if (method.getName().equals("equals")) {
                        return Boolean.valueOf(obj3 == objArr[0]);
                    }
                    return "FanziAutoContinuation";
                }
            });
        } catch (Exception | LinkageError e) {
            cancelAutomatic();
            this.policy.result(SystemClock.elapsedRealtime(), false);
            throw new IllegalStateException("automatic continuation unavailable", e);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void cancelAutomatic() {
        AutoContinuation autoContinuation = this.activeAuto;
        this.activeAuto = null;
        if (autoContinuation != null && autoContinuation.cancel() && this.walletReservationOwner != null) {
            try {
                call(this.walletReservationOwner, "i");
                call(this.walletReservationOwner, "clearConnectingAnimation");
            } catch (Exception | LinkageError e) {
                Log.w(TAG, "auto_reservation_release_unavailable");
                trace("auto_reservation_release_unavailable");
            }
        }
        this.walletReservationOwner = null;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void onMain(Runnable runnable) {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            runnable.run();
        } else {
            this.handler.post(runnable);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public boolean visible() {
        PowerManager powerManager = (PowerManager) this.app.getSystemService("power");
        KeyguardManager keyguardManager = (KeyguardManager) this.app.getSystemService("keyguard");
        return (this.resumed.isEmpty() || powerManager == null || !powerManager.isInteractive() || keyguardManager == null || keyguardManager.isKeyguardLocked()) ? false : true;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void state(String str) {
        String str2;
        if (!str.equals(this.lastState)) {
            this.lastState = str;
            trace("state=" + str);
        }
        if ("native_cleanup_pending".equals(str)) {
            str2 = CLEANUP_PENDING_TEXT;
        } else if ("automatic_disabled".equals(str)) {
            str2 = "自动连接已禁用";
        } else if ("sdk_initializing".equals(str)) {
            str2 = "正在准备无感钥匙";
        } else if ("native_waiting".equals(str)) {
            str2 = "等待连接·已预约下次解锁";
        } else if ("connected_sdk_authenticated".equals(str)) {
            str2 = "钥匙已连接";
        } else if ("sdk_connecting".equals(str)) {
            str2 = visible() ? "正在连接" : "无感钥匙就绪 · 连接未确认";
        } else if ("vehicle_end_hold".equals(str)) {
            str2 = "钥匙未连接";
        } else if ("recovery_exhausted".equals(str)) {
            str2 = "连接多次失败，下次请打开 app 连接";
        } else if ("waiting_vehicle".equals(str) || "eligible_disconnected".equals(str)) {
            str2 = this.presence.running() ? "等待连接 · 低功耗监听" : "钥匙未连接，请打开 App 检查";
        } else if ("bluetooth_off".equals(str)) {
            str2 = "等待开启蓝牙";
        } else if (str.startsWith("connected_") || str.startsWith("connection_evidence")) {
            str2 = "正在核实钥匙状态";
        } else {
            str2 = "background_unavailable".equals(str) ? "请打开 App 恢复钥匙守护" : "请打开 App 检查钥匙条件";
        }
        KeyConnectionService.status(str2);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void check() {
        check(false);
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Code duplicated, block: B:115:0x01db A[Catch: LinkageError -> 0x00ce, Exception -> 0x00d0, all -> 0x0545, TryCatch #0 {Exception -> 0x00d0, blocks: (B:41:0x00ba, B:43:0x00c5, B:51:0x00df, B:54:0x00e6, B:65:0x0104, B:70:0x0113, B:77:0x0128, B:79:0x0132, B:85:0x014a, B:89:0x0156, B:91:0x015a, B:93:0x0166, B:95:0x016e, B:97:0x0174, B:99:0x017a, B:100:0x017e, B:103:0x0185, B:105:0x01a6, B:107:0x01ac, B:109:0x01bc, B:111:0x01c0, B:113:0x01cf, B:114:0x01d4, B:119:0x01e2, B:121:0x01e6, B:124:0x01f7, B:129:0x0202, B:130:0x0221, B:134:0x0244, B:137:0x025d, B:139:0x0267, B:149:0x027d, B:151:0x0283, B:153:0x0289, B:154:0x028d, B:157:0x0294, B:162:0x02bd, B:172:0x0318, B:115:0x01db, B:74:0x011f), top: B:322:0x00ba }] */
    /* JADX WARN: Code duplicated, block: B:116:0x01dd  */
    /* JADX WARN: Code duplicated, block: B:132:0x0241  */
    /* JADX WARN: Code duplicated, block: B:133:0x0243  */
    /* JADX WARN: Code duplicated, block: B:143:0x026e  */
    /* JADX WARN: Code duplicated, block: B:161:0x02bc A[RETURN] */
    /* JADX WARN: Code duplicated, block: B:179:0x0338 A[Catch: LinkageError -> 0x0541, Exception -> 0x0543, all -> 0x0545, TryCatch #3 {, blocks: (B:39:0x00b6, B:41:0x00ba, B:43:0x00c5, B:49:0x00d7, B:51:0x00df, B:52:0x00e2, B:54:0x00e6, B:63:0x00f5, B:65:0x0104, B:68:0x010b, B:70:0x0113, B:75:0x0121, B:77:0x0128, B:79:0x0132, B:82:0x0144, B:85:0x014a, B:89:0x0156, B:91:0x015a, B:93:0x0166, B:95:0x016e, B:97:0x0174, B:99:0x017a, B:100:0x017e, B:103:0x0185, B:105:0x01a6, B:107:0x01ac, B:109:0x01bc, B:111:0x01c0, B:113:0x01cf, B:114:0x01d4, B:119:0x01e2, B:121:0x01e6, B:124:0x01f7, B:129:0x0202, B:130:0x0221, B:134:0x0244, B:135:0x0259, B:137:0x025d, B:139:0x0267, B:144:0x026f, B:149:0x027d, B:151:0x0283, B:153:0x0289, B:154:0x028d, B:157:0x0294, B:159:0x02b3, B:162:0x02bd, B:170:0x02f1, B:172:0x0318, B:173:0x0327, B:175:0x032e, B:302:0x054f, B:305:0x0571, B:177:0x0332, B:179:0x0338, B:187:0x035b, B:189:0x0361, B:195:0x0374, B:197:0x0378, B:199:0x0386, B:200:0x038e, B:202:0x0396, B:203:0x03ab, B:205:0x03af, B:207:0x03b3, B:209:0x03b7, B:211:0x03bb, B:214:0x03c5, B:216:0x03cb, B:218:0x03cf, B:220:0x03d9, B:222:0x03e1, B:224:0x03e7, B:226:0x03f6, B:228:0x03fa, B:230:0x03fe, B:233:0x0407, B:236:0x040f, B:241:0x041b, B:243:0x0429, B:245:0x0431, B:247:0x0435, B:251:0x043c, B:252:0x0444, B:254:0x0448, B:256:0x044c, B:259:0x0452, B:261:0x0458, B:269:0x0471, B:271:0x0476, B:273:0x04f8, B:283:0x052e, B:284:0x0532, B:285:0x0538, B:282:0x052c, B:264:0x0463, B:268:0x046f, B:232:0x0402, B:225:0x03f1, B:191:0x0369, B:180:0x033e, B:182:0x0342, B:183:0x0349, B:185:0x0353, B:167:0x02ce, B:115:0x01db, B:72:0x0117, B:74:0x011f), top: B:323:0x00b6 }] */
    /* JADX WARN: Code duplicated, block: B:180:0x033e A[Catch: LinkageError -> 0x0541, Exception -> 0x0543, all -> 0x0545, TryCatch #3 {, blocks: (B:39:0x00b6, B:41:0x00ba, B:43:0x00c5, B:49:0x00d7, B:51:0x00df, B:52:0x00e2, B:54:0x00e6, B:63:0x00f5, B:65:0x0104, B:68:0x010b, B:70:0x0113, B:75:0x0121, B:77:0x0128, B:79:0x0132, B:82:0x0144, B:85:0x014a, B:89:0x0156, B:91:0x015a, B:93:0x0166, B:95:0x016e, B:97:0x0174, B:99:0x017a, B:100:0x017e, B:103:0x0185, B:105:0x01a6, B:107:0x01ac, B:109:0x01bc, B:111:0x01c0, B:113:0x01cf, B:114:0x01d4, B:119:0x01e2, B:121:0x01e6, B:124:0x01f7, B:129:0x0202, B:130:0x0221, B:134:0x0244, B:135:0x0259, B:137:0x025d, B:139:0x0267, B:144:0x026f, B:149:0x027d, B:151:0x0283, B:153:0x0289, B:154:0x028d, B:157:0x0294, B:159:0x02b3, B:162:0x02bd, B:170:0x02f1, B:172:0x0318, B:173:0x0327, B:175:0x032e, B:302:0x054f, B:305:0x0571, B:177:0x0332, B:179:0x0338, B:187:0x035b, B:189:0x0361, B:195:0x0374, B:197:0x0378, B:199:0x0386, B:200:0x038e, B:202:0x0396, B:203:0x03ab, B:205:0x03af, B:207:0x03b3, B:209:0x03b7, B:211:0x03bb, B:214:0x03c5, B:216:0x03cb, B:218:0x03cf, B:220:0x03d9, B:222:0x03e1, B:224:0x03e7, B:226:0x03f6, B:228:0x03fa, B:230:0x03fe, B:233:0x0407, B:236:0x040f, B:241:0x041b, B:243:0x0429, B:245:0x0431, B:247:0x0435, B:251:0x043c, B:252:0x0444, B:254:0x0448, B:256:0x044c, B:259:0x0452, B:261:0x0458, B:269:0x0471, B:271:0x0476, B:273:0x04f8, B:283:0x052e, B:284:0x0532, B:285:0x0538, B:282:0x052c, B:264:0x0463, B:268:0x046f, B:232:0x0402, B:225:0x03f1, B:191:0x0369, B:180:0x033e, B:182:0x0342, B:183:0x0349, B:185:0x0353, B:167:0x02ce, B:115:0x01db, B:72:0x0117, B:74:0x011f), top: B:323:0x00b6 }] */
    /* JADX WARN: Code duplicated, block: B:182:0x0342 A[Catch: LinkageError -> 0x0541, Exception -> 0x0543, all -> 0x0545, TryCatch #3 {, blocks: (B:39:0x00b6, B:41:0x00ba, B:43:0x00c5, B:49:0x00d7, B:51:0x00df, B:52:0x00e2, B:54:0x00e6, B:63:0x00f5, B:65:0x0104, B:68:0x010b, B:70:0x0113, B:75:0x0121, B:77:0x0128, B:79:0x0132, B:82:0x0144, B:85:0x014a, B:89:0x0156, B:91:0x015a, B:93:0x0166, B:95:0x016e, B:97:0x0174, B:99:0x017a, B:100:0x017e, B:103:0x0185, B:105:0x01a6, B:107:0x01ac, B:109:0x01bc, B:111:0x01c0, B:113:0x01cf, B:114:0x01d4, B:119:0x01e2, B:121:0x01e6, B:124:0x01f7, B:129:0x0202, B:130:0x0221, B:134:0x0244, B:135:0x0259, B:137:0x025d, B:139:0x0267, B:144:0x026f, B:149:0x027d, B:151:0x0283, B:153:0x0289, B:154:0x028d, B:157:0x0294, B:159:0x02b3, B:162:0x02bd, B:170:0x02f1, B:172:0x0318, B:173:0x0327, B:175:0x032e, B:302:0x054f, B:305:0x0571, B:177:0x0332, B:179:0x0338, B:187:0x035b, B:189:0x0361, B:195:0x0374, B:197:0x0378, B:199:0x0386, B:200:0x038e, B:202:0x0396, B:203:0x03ab, B:205:0x03af, B:207:0x03b3, B:209:0x03b7, B:211:0x03bb, B:214:0x03c5, B:216:0x03cb, B:218:0x03cf, B:220:0x03d9, B:222:0x03e1, B:224:0x03e7, B:226:0x03f6, B:228:0x03fa, B:230:0x03fe, B:233:0x0407, B:236:0x040f, B:241:0x041b, B:243:0x0429, B:245:0x0431, B:247:0x0435, B:251:0x043c, B:252:0x0444, B:254:0x0448, B:256:0x044c, B:259:0x0452, B:261:0x0458, B:269:0x0471, B:271:0x0476, B:273:0x04f8, B:283:0x052e, B:284:0x0532, B:285:0x0538, B:282:0x052c, B:264:0x0463, B:268:0x046f, B:232:0x0402, B:225:0x03f1, B:191:0x0369, B:180:0x033e, B:182:0x0342, B:183:0x0349, B:185:0x0353, B:167:0x02ce, B:115:0x01db, B:72:0x0117, B:74:0x011f), top: B:323:0x00b6 }] */
    /* JADX WARN: Code duplicated, block: B:183:0x0349 A[Catch: LinkageError -> 0x0541, Exception -> 0x0543, all -> 0x0545, TryCatch #3 {, blocks: (B:39:0x00b6, B:41:0x00ba, B:43:0x00c5, B:49:0x00d7, B:51:0x00df, B:52:0x00e2, B:54:0x00e6, B:63:0x00f5, B:65:0x0104, B:68:0x010b, B:70:0x0113, B:75:0x0121, B:77:0x0128, B:79:0x0132, B:82:0x0144, B:85:0x014a, B:89:0x0156, B:91:0x015a, B:93:0x0166, B:95:0x016e, B:97:0x0174, B:99:0x017a, B:100:0x017e, B:103:0x0185, B:105:0x01a6, B:107:0x01ac, B:109:0x01bc, B:111:0x01c0, B:113:0x01cf, B:114:0x01d4, B:119:0x01e2, B:121:0x01e6, B:124:0x01f7, B:129:0x0202, B:130:0x0221, B:134:0x0244, B:135:0x0259, B:137:0x025d, B:139:0x0267, B:144:0x026f, B:149:0x027d, B:151:0x0283, B:153:0x0289, B:154:0x028d, B:157:0x0294, B:159:0x02b3, B:162:0x02bd, B:170:0x02f1, B:172:0x0318, B:173:0x0327, B:175:0x032e, B:302:0x054f, B:305:0x0571, B:177:0x0332, B:179:0x0338, B:187:0x035b, B:189:0x0361, B:195:0x0374, B:197:0x0378, B:199:0x0386, B:200:0x038e, B:202:0x0396, B:203:0x03ab, B:205:0x03af, B:207:0x03b3, B:209:0x03b7, B:211:0x03bb, B:214:0x03c5, B:216:0x03cb, B:218:0x03cf, B:220:0x03d9, B:222:0x03e1, B:224:0x03e7, B:226:0x03f6, B:228:0x03fa, B:230:0x03fe, B:233:0x0407, B:236:0x040f, B:241:0x041b, B:243:0x0429, B:245:0x0431, B:247:0x0435, B:251:0x043c, B:252:0x0444, B:254:0x0448, B:256:0x044c, B:259:0x0452, B:261:0x0458, B:269:0x0471, B:271:0x0476, B:273:0x04f8, B:283:0x052e, B:284:0x0532, B:285:0x0538, B:282:0x052c, B:264:0x0463, B:268:0x046f, B:232:0x0402, B:225:0x03f1, B:191:0x0369, B:180:0x033e, B:182:0x0342, B:183:0x0349, B:185:0x0353, B:167:0x02ce, B:115:0x01db, B:72:0x0117, B:74:0x011f), top: B:323:0x00b6 }] */
    /* JADX WARN: Code duplicated, block: B:185:0x0353 A[Catch: LinkageError -> 0x0541, Exception -> 0x0543, all -> 0x0545, TryCatch #3 {, blocks: (B:39:0x00b6, B:41:0x00ba, B:43:0x00c5, B:49:0x00d7, B:51:0x00df, B:52:0x00e2, B:54:0x00e6, B:63:0x00f5, B:65:0x0104, B:68:0x010b, B:70:0x0113, B:75:0x0121, B:77:0x0128, B:79:0x0132, B:82:0x0144, B:85:0x014a, B:89:0x0156, B:91:0x015a, B:93:0x0166, B:95:0x016e, B:97:0x0174, B:99:0x017a, B:100:0x017e, B:103:0x0185, B:105:0x01a6, B:107:0x01ac, B:109:0x01bc, B:111:0x01c0, B:113:0x01cf, B:114:0x01d4, B:119:0x01e2, B:121:0x01e6, B:124:0x01f7, B:129:0x0202, B:130:0x0221, B:134:0x0244, B:135:0x0259, B:137:0x025d, B:139:0x0267, B:144:0x026f, B:149:0x027d, B:151:0x0283, B:153:0x0289, B:154:0x028d, B:157:0x0294, B:159:0x02b3, B:162:0x02bd, B:170:0x02f1, B:172:0x0318, B:173:0x0327, B:175:0x032e, B:302:0x054f, B:305:0x0571, B:177:0x0332, B:179:0x0338, B:187:0x035b, B:189:0x0361, B:195:0x0374, B:197:0x0378, B:199:0x0386, B:200:0x038e, B:202:0x0396, B:203:0x03ab, B:205:0x03af, B:207:0x03b3, B:209:0x03b7, B:211:0x03bb, B:214:0x03c5, B:216:0x03cb, B:218:0x03cf, B:220:0x03d9, B:222:0x03e1, B:224:0x03e7, B:226:0x03f6, B:228:0x03fa, B:230:0x03fe, B:233:0x0407, B:236:0x040f, B:241:0x041b, B:243:0x0429, B:245:0x0431, B:247:0x0435, B:251:0x043c, B:252:0x0444, B:254:0x0448, B:256:0x044c, B:259:0x0452, B:261:0x0458, B:269:0x0471, B:271:0x0476, B:273:0x04f8, B:283:0x052e, B:284:0x0532, B:285:0x0538, B:282:0x052c, B:264:0x0463, B:268:0x046f, B:232:0x0402, B:225:0x03f1, B:191:0x0369, B:180:0x033e, B:182:0x0342, B:183:0x0349, B:185:0x0353, B:167:0x02ce, B:115:0x01db, B:72:0x0117, B:74:0x011f), top: B:323:0x00b6 }] */
    /* JADX WARN: Code duplicated, block: B:202:0x0396 A[Catch: LinkageError -> 0x0541, Exception -> 0x0543, all -> 0x0545, TryCatch #3 {, blocks: (B:39:0x00b6, B:41:0x00ba, B:43:0x00c5, B:49:0x00d7, B:51:0x00df, B:52:0x00e2, B:54:0x00e6, B:63:0x00f5, B:65:0x0104, B:68:0x010b, B:70:0x0113, B:75:0x0121, B:77:0x0128, B:79:0x0132, B:82:0x0144, B:85:0x014a, B:89:0x0156, B:91:0x015a, B:93:0x0166, B:95:0x016e, B:97:0x0174, B:99:0x017a, B:100:0x017e, B:103:0x0185, B:105:0x01a6, B:107:0x01ac, B:109:0x01bc, B:111:0x01c0, B:113:0x01cf, B:114:0x01d4, B:119:0x01e2, B:121:0x01e6, B:124:0x01f7, B:129:0x0202, B:130:0x0221, B:134:0x0244, B:135:0x0259, B:137:0x025d, B:139:0x0267, B:144:0x026f, B:149:0x027d, B:151:0x0283, B:153:0x0289, B:154:0x028d, B:157:0x0294, B:159:0x02b3, B:162:0x02bd, B:170:0x02f1, B:172:0x0318, B:173:0x0327, B:175:0x032e, B:302:0x054f, B:305:0x0571, B:177:0x0332, B:179:0x0338, B:187:0x035b, B:189:0x0361, B:195:0x0374, B:197:0x0378, B:199:0x0386, B:200:0x038e, B:202:0x0396, B:203:0x03ab, B:205:0x03af, B:207:0x03b3, B:209:0x03b7, B:211:0x03bb, B:214:0x03c5, B:216:0x03cb, B:218:0x03cf, B:220:0x03d9, B:222:0x03e1, B:224:0x03e7, B:226:0x03f6, B:228:0x03fa, B:230:0x03fe, B:233:0x0407, B:236:0x040f, B:241:0x041b, B:243:0x0429, B:245:0x0431, B:247:0x0435, B:251:0x043c, B:252:0x0444, B:254:0x0448, B:256:0x044c, B:259:0x0452, B:261:0x0458, B:269:0x0471, B:271:0x0476, B:273:0x04f8, B:283:0x052e, B:284:0x0532, B:285:0x0538, B:282:0x052c, B:264:0x0463, B:268:0x046f, B:232:0x0402, B:225:0x03f1, B:191:0x0369, B:180:0x033e, B:182:0x0342, B:183:0x0349, B:185:0x0353, B:167:0x02ce, B:115:0x01db, B:72:0x0117, B:74:0x011f), top: B:323:0x00b6 }] */
    /* JADX WARN: Code duplicated, block: B:225:0x03f1 A[Catch: LinkageError -> 0x0541, Exception -> 0x0543, all -> 0x0545, TryCatch #3 {, blocks: (B:39:0x00b6, B:41:0x00ba, B:43:0x00c5, B:49:0x00d7, B:51:0x00df, B:52:0x00e2, B:54:0x00e6, B:63:0x00f5, B:65:0x0104, B:68:0x010b, B:70:0x0113, B:75:0x0121, B:77:0x0128, B:79:0x0132, B:82:0x0144, B:85:0x014a, B:89:0x0156, B:91:0x015a, B:93:0x0166, B:95:0x016e, B:97:0x0174, B:99:0x017a, B:100:0x017e, B:103:0x0185, B:105:0x01a6, B:107:0x01ac, B:109:0x01bc, B:111:0x01c0, B:113:0x01cf, B:114:0x01d4, B:119:0x01e2, B:121:0x01e6, B:124:0x01f7, B:129:0x0202, B:130:0x0221, B:134:0x0244, B:135:0x0259, B:137:0x025d, B:139:0x0267, B:144:0x026f, B:149:0x027d, B:151:0x0283, B:153:0x0289, B:154:0x028d, B:157:0x0294, B:159:0x02b3, B:162:0x02bd, B:170:0x02f1, B:172:0x0318, B:173:0x0327, B:175:0x032e, B:302:0x054f, B:305:0x0571, B:177:0x0332, B:179:0x0338, B:187:0x035b, B:189:0x0361, B:195:0x0374, B:197:0x0378, B:199:0x0386, B:200:0x038e, B:202:0x0396, B:203:0x03ab, B:205:0x03af, B:207:0x03b3, B:209:0x03b7, B:211:0x03bb, B:214:0x03c5, B:216:0x03cb, B:218:0x03cf, B:220:0x03d9, B:222:0x03e1, B:224:0x03e7, B:226:0x03f6, B:228:0x03fa, B:230:0x03fe, B:233:0x0407, B:236:0x040f, B:241:0x041b, B:243:0x0429, B:245:0x0431, B:247:0x0435, B:251:0x043c, B:252:0x0444, B:254:0x0448, B:256:0x044c, B:259:0x0452, B:261:0x0458, B:269:0x0471, B:271:0x0476, B:273:0x04f8, B:283:0x052e, B:284:0x0532, B:285:0x0538, B:282:0x052c, B:264:0x0463, B:268:0x046f, B:232:0x0402, B:225:0x03f1, B:191:0x0369, B:180:0x033e, B:182:0x0342, B:183:0x0349, B:185:0x0353, B:167:0x02ce, B:115:0x01db, B:72:0x0117, B:74:0x011f), top: B:323:0x00b6 }] */
    /* JADX WARN: Code duplicated, block: B:232:0x0402 A[Catch: LinkageError -> 0x0541, Exception -> 0x0543, all -> 0x0545, TryCatch #3 {, blocks: (B:39:0x00b6, B:41:0x00ba, B:43:0x00c5, B:49:0x00d7, B:51:0x00df, B:52:0x00e2, B:54:0x00e6, B:63:0x00f5, B:65:0x0104, B:68:0x010b, B:70:0x0113, B:75:0x0121, B:77:0x0128, B:79:0x0132, B:82:0x0144, B:85:0x014a, B:89:0x0156, B:91:0x015a, B:93:0x0166, B:95:0x016e, B:97:0x0174, B:99:0x017a, B:100:0x017e, B:103:0x0185, B:105:0x01a6, B:107:0x01ac, B:109:0x01bc, B:111:0x01c0, B:113:0x01cf, B:114:0x01d4, B:119:0x01e2, B:121:0x01e6, B:124:0x01f7, B:129:0x0202, B:130:0x0221, B:134:0x0244, B:135:0x0259, B:137:0x025d, B:139:0x0267, B:144:0x026f, B:149:0x027d, B:151:0x0283, B:153:0x0289, B:154:0x028d, B:157:0x0294, B:159:0x02b3, B:162:0x02bd, B:170:0x02f1, B:172:0x0318, B:173:0x0327, B:175:0x032e, B:302:0x054f, B:305:0x0571, B:177:0x0332, B:179:0x0338, B:187:0x035b, B:189:0x0361, B:195:0x0374, B:197:0x0378, B:199:0x0386, B:200:0x038e, B:202:0x0396, B:203:0x03ab, B:205:0x03af, B:207:0x03b3, B:209:0x03b7, B:211:0x03bb, B:214:0x03c5, B:216:0x03cb, B:218:0x03cf, B:220:0x03d9, B:222:0x03e1, B:224:0x03e7, B:226:0x03f6, B:228:0x03fa, B:230:0x03fe, B:233:0x0407, B:236:0x040f, B:241:0x041b, B:243:0x0429, B:245:0x0431, B:247:0x0435, B:251:0x043c, B:252:0x0444, B:254:0x0448, B:256:0x044c, B:259:0x0452, B:261:0x0458, B:269:0x0471, B:271:0x0476, B:273:0x04f8, B:283:0x052e, B:284:0x0532, B:285:0x0538, B:282:0x052c, B:264:0x0463, B:268:0x046f, B:232:0x0402, B:225:0x03f1, B:191:0x0369, B:180:0x033e, B:182:0x0342, B:183:0x0349, B:185:0x0353, B:167:0x02ce, B:115:0x01db, B:72:0x0117, B:74:0x011f), top: B:323:0x00b6 }] */
    /* JADX WARN: Code duplicated, block: B:240:0x041a  */
    /* JADX WARN: Code duplicated, block: B:250:0x043b  */
    /* JADX WARN: Code duplicated, block: B:268:0x046f A[Catch: Exception | LinkageError -> 0x053b, Exception -> 0x053d, all -> 0x0545, TryCatch #3 {, blocks: (B:39:0x00b6, B:41:0x00ba, B:43:0x00c5, B:49:0x00d7, B:51:0x00df, B:52:0x00e2, B:54:0x00e6, B:63:0x00f5, B:65:0x0104, B:68:0x010b, B:70:0x0113, B:75:0x0121, B:77:0x0128, B:79:0x0132, B:82:0x0144, B:85:0x014a, B:89:0x0156, B:91:0x015a, B:93:0x0166, B:95:0x016e, B:97:0x0174, B:99:0x017a, B:100:0x017e, B:103:0x0185, B:105:0x01a6, B:107:0x01ac, B:109:0x01bc, B:111:0x01c0, B:113:0x01cf, B:114:0x01d4, B:119:0x01e2, B:121:0x01e6, B:124:0x01f7, B:129:0x0202, B:130:0x0221, B:134:0x0244, B:135:0x0259, B:137:0x025d, B:139:0x0267, B:144:0x026f, B:149:0x027d, B:151:0x0283, B:153:0x0289, B:154:0x028d, B:157:0x0294, B:159:0x02b3, B:162:0x02bd, B:170:0x02f1, B:172:0x0318, B:173:0x0327, B:175:0x032e, B:302:0x054f, B:305:0x0571, B:177:0x0332, B:179:0x0338, B:187:0x035b, B:189:0x0361, B:195:0x0374, B:197:0x0378, B:199:0x0386, B:200:0x038e, B:202:0x0396, B:203:0x03ab, B:205:0x03af, B:207:0x03b3, B:209:0x03b7, B:211:0x03bb, B:214:0x03c5, B:216:0x03cb, B:218:0x03cf, B:220:0x03d9, B:222:0x03e1, B:224:0x03e7, B:226:0x03f6, B:228:0x03fa, B:230:0x03fe, B:233:0x0407, B:236:0x040f, B:241:0x041b, B:243:0x0429, B:245:0x0431, B:247:0x0435, B:251:0x043c, B:252:0x0444, B:254:0x0448, B:256:0x044c, B:259:0x0452, B:261:0x0458, B:269:0x0471, B:271:0x0476, B:273:0x04f8, B:283:0x052e, B:284:0x0532, B:285:0x0538, B:282:0x052c, B:264:0x0463, B:268:0x046f, B:232:0x0402, B:225:0x03f1, B:191:0x0369, B:180:0x033e, B:182:0x0342, B:183:0x0349, B:185:0x0353, B:167:0x02ce, B:115:0x01db, B:72:0x0117, B:74:0x011f), top: B:323:0x00b6 }] */
    /* JADX WARN: Code duplicated, block: B:271:0x0476 A[Catch: Exception | LinkageError -> 0x053b, Exception -> 0x053d, all -> 0x0545, TRY_LEAVE, TryCatch #3 {, blocks: (B:39:0x00b6, B:41:0x00ba, B:43:0x00c5, B:49:0x00d7, B:51:0x00df, B:52:0x00e2, B:54:0x00e6, B:63:0x00f5, B:65:0x0104, B:68:0x010b, B:70:0x0113, B:75:0x0121, B:77:0x0128, B:79:0x0132, B:82:0x0144, B:85:0x014a, B:89:0x0156, B:91:0x015a, B:93:0x0166, B:95:0x016e, B:97:0x0174, B:99:0x017a, B:100:0x017e, B:103:0x0185, B:105:0x01a6, B:107:0x01ac, B:109:0x01bc, B:111:0x01c0, B:113:0x01cf, B:114:0x01d4, B:119:0x01e2, B:121:0x01e6, B:124:0x01f7, B:129:0x0202, B:130:0x0221, B:134:0x0244, B:135:0x0259, B:137:0x025d, B:139:0x0267, B:144:0x026f, B:149:0x027d, B:151:0x0283, B:153:0x0289, B:154:0x028d, B:157:0x0294, B:159:0x02b3, B:162:0x02bd, B:170:0x02f1, B:172:0x0318, B:173:0x0327, B:175:0x032e, B:302:0x054f, B:305:0x0571, B:177:0x0332, B:179:0x0338, B:187:0x035b, B:189:0x0361, B:195:0x0374, B:197:0x0378, B:199:0x0386, B:200:0x038e, B:202:0x0396, B:203:0x03ab, B:205:0x03af, B:207:0x03b3, B:209:0x03b7, B:211:0x03bb, B:214:0x03c5, B:216:0x03cb, B:218:0x03cf, B:220:0x03d9, B:222:0x03e1, B:224:0x03e7, B:226:0x03f6, B:228:0x03fa, B:230:0x03fe, B:233:0x0407, B:236:0x040f, B:241:0x041b, B:243:0x0429, B:245:0x0431, B:247:0x0435, B:251:0x043c, B:252:0x0444, B:254:0x0448, B:256:0x044c, B:259:0x0452, B:261:0x0458, B:269:0x0471, B:271:0x0476, B:273:0x04f8, B:283:0x052e, B:284:0x0532, B:285:0x0538, B:282:0x052c, B:264:0x0463, B:268:0x046f, B:232:0x0402, B:225:0x03f1, B:191:0x0369, B:180:0x033e, B:182:0x0342, B:183:0x0349, B:185:0x0353, B:167:0x02ce, B:115:0x01db, B:72:0x0117, B:74:0x011f), top: B:323:0x00b6 }] */
    /* JADX WARN: Code duplicated, block: B:304:0x0570 A[RETURN] */
    /* JADX WARN: Code duplicated, block: B:305:0x0571 A[Catch: all -> 0x0545, TRY_LEAVE, TryCatch #3 {, blocks: (B:39:0x00b6, B:41:0x00ba, B:43:0x00c5, B:49:0x00d7, B:51:0x00df, B:52:0x00e2, B:54:0x00e6, B:63:0x00f5, B:65:0x0104, B:68:0x010b, B:70:0x0113, B:75:0x0121, B:77:0x0128, B:79:0x0132, B:82:0x0144, B:85:0x014a, B:89:0x0156, B:91:0x015a, B:93:0x0166, B:95:0x016e, B:97:0x0174, B:99:0x017a, B:100:0x017e, B:103:0x0185, B:105:0x01a6, B:107:0x01ac, B:109:0x01bc, B:111:0x01c0, B:113:0x01cf, B:114:0x01d4, B:119:0x01e2, B:121:0x01e6, B:124:0x01f7, B:129:0x0202, B:130:0x0221, B:134:0x0244, B:135:0x0259, B:137:0x025d, B:139:0x0267, B:144:0x026f, B:149:0x027d, B:151:0x0283, B:153:0x0289, B:154:0x028d, B:157:0x0294, B:159:0x02b3, B:162:0x02bd, B:170:0x02f1, B:172:0x0318, B:173:0x0327, B:175:0x032e, B:302:0x054f, B:305:0x0571, B:177:0x0332, B:179:0x0338, B:187:0x035b, B:189:0x0361, B:195:0x0374, B:197:0x0378, B:199:0x0386, B:200:0x038e, B:202:0x0396, B:203:0x03ab, B:205:0x03af, B:207:0x03b3, B:209:0x03b7, B:211:0x03bb, B:214:0x03c5, B:216:0x03cb, B:218:0x03cf, B:220:0x03d9, B:222:0x03e1, B:224:0x03e7, B:226:0x03f6, B:228:0x03fa, B:230:0x03fe, B:233:0x0407, B:236:0x040f, B:241:0x041b, B:243:0x0429, B:245:0x0431, B:247:0x0435, B:251:0x043c, B:252:0x0444, B:254:0x0448, B:256:0x044c, B:259:0x0452, B:261:0x0458, B:269:0x0471, B:271:0x0476, B:273:0x04f8, B:283:0x052e, B:284:0x0532, B:285:0x0538, B:282:0x052c, B:264:0x0463, B:268:0x046f, B:232:0x0402, B:225:0x03f1, B:191:0x0369, B:180:0x033e, B:182:0x0342, B:183:0x0349, B:185:0x0353, B:167:0x02ce, B:115:0x01db, B:72:0x0117, B:74:0x011f), top: B:323:0x00b6 }] */
    /* JADX WARN: Code duplicated, block: B:337:0x02bd A[EXC_TOP_SPLITTER, SYNTHETIC] */
    /* JADX WARN: Code duplicated, block: B:51:0x00df A[Catch: LinkageError -> 0x00ce, Exception -> 0x00d0, all -> 0x0545, TRY_ENTER, TRY_LEAVE, TryCatch #0 {Exception -> 0x00d0, blocks: (B:41:0x00ba, B:43:0x00c5, B:51:0x00df, B:54:0x00e6, B:65:0x0104, B:70:0x0113, B:77:0x0128, B:79:0x0132, B:85:0x014a, B:89:0x0156, B:91:0x015a, B:93:0x0166, B:95:0x016e, B:97:0x0174, B:99:0x017a, B:100:0x017e, B:103:0x0185, B:105:0x01a6, B:107:0x01ac, B:109:0x01bc, B:111:0x01c0, B:113:0x01cf, B:114:0x01d4, B:119:0x01e2, B:121:0x01e6, B:124:0x01f7, B:129:0x0202, B:130:0x0221, B:134:0x0244, B:137:0x025d, B:139:0x0267, B:149:0x027d, B:151:0x0283, B:153:0x0289, B:154:0x028d, B:157:0x0294, B:162:0x02bd, B:172:0x0318, B:115:0x01db, B:74:0x011f), top: B:322:0x00ba }] */
    /* JADX WARN: Code duplicated, block: B:57:0x00ec  */
    /* JADX WARN: Code duplicated, block: B:62:0x00f4  */
    /* JADX WARN: Code duplicated, block: B:70:0x0113 A[Catch: LinkageError -> 0x00ce, Exception -> 0x00d0, all -> 0x0545, TRY_ENTER, TRY_LEAVE, TryCatch #0 {Exception -> 0x00d0, blocks: (B:41:0x00ba, B:43:0x00c5, B:51:0x00df, B:54:0x00e6, B:65:0x0104, B:70:0x0113, B:77:0x0128, B:79:0x0132, B:85:0x014a, B:89:0x0156, B:91:0x015a, B:93:0x0166, B:95:0x016e, B:97:0x0174, B:99:0x017a, B:100:0x017e, B:103:0x0185, B:105:0x01a6, B:107:0x01ac, B:109:0x01bc, B:111:0x01c0, B:113:0x01cf, B:114:0x01d4, B:119:0x01e2, B:121:0x01e6, B:124:0x01f7, B:129:0x0202, B:130:0x0221, B:134:0x0244, B:137:0x025d, B:139:0x0267, B:149:0x027d, B:151:0x0283, B:153:0x0289, B:154:0x028d, B:157:0x0294, B:162:0x02bd, B:172:0x0318, B:115:0x01db, B:74:0x011f), top: B:322:0x00ba }] */
    /* JADX WARN: Code duplicated, block: B:72:0x0117 A[Catch: all -> 0x0545, LinkageError -> 0x0548, Exception | LinkageError -> 0x054a, TRY_ENTER, TRY_LEAVE, TryCatch #3 {, blocks: (B:39:0x00b6, B:41:0x00ba, B:43:0x00c5, B:49:0x00d7, B:51:0x00df, B:52:0x00e2, B:54:0x00e6, B:63:0x00f5, B:65:0x0104, B:68:0x010b, B:70:0x0113, B:75:0x0121, B:77:0x0128, B:79:0x0132, B:82:0x0144, B:85:0x014a, B:89:0x0156, B:91:0x015a, B:93:0x0166, B:95:0x016e, B:97:0x0174, B:99:0x017a, B:100:0x017e, B:103:0x0185, B:105:0x01a6, B:107:0x01ac, B:109:0x01bc, B:111:0x01c0, B:113:0x01cf, B:114:0x01d4, B:119:0x01e2, B:121:0x01e6, B:124:0x01f7, B:129:0x0202, B:130:0x0221, B:134:0x0244, B:135:0x0259, B:137:0x025d, B:139:0x0267, B:144:0x026f, B:149:0x027d, B:151:0x0283, B:153:0x0289, B:154:0x028d, B:157:0x0294, B:159:0x02b3, B:162:0x02bd, B:170:0x02f1, B:172:0x0318, B:173:0x0327, B:175:0x032e, B:302:0x054f, B:305:0x0571, B:177:0x0332, B:179:0x0338, B:187:0x035b, B:189:0x0361, B:195:0x0374, B:197:0x0378, B:199:0x0386, B:200:0x038e, B:202:0x0396, B:203:0x03ab, B:205:0x03af, B:207:0x03b3, B:209:0x03b7, B:211:0x03bb, B:214:0x03c5, B:216:0x03cb, B:218:0x03cf, B:220:0x03d9, B:222:0x03e1, B:224:0x03e7, B:226:0x03f6, B:228:0x03fa, B:230:0x03fe, B:233:0x0407, B:236:0x040f, B:241:0x041b, B:243:0x0429, B:245:0x0431, B:247:0x0435, B:251:0x043c, B:252:0x0444, B:254:0x0448, B:256:0x044c, B:259:0x0452, B:261:0x0458, B:269:0x0471, B:271:0x0476, B:273:0x04f8, B:283:0x052e, B:284:0x0532, B:285:0x0538, B:282:0x052c, B:264:0x0463, B:268:0x046f, B:232:0x0402, B:225:0x03f1, B:191:0x0369, B:180:0x033e, B:182:0x0342, B:183:0x0349, B:185:0x0353, B:167:0x02ce, B:115:0x01db, B:72:0x0117, B:74:0x011f), top: B:323:0x00b6 }] */
    /* JADX WARN: Code duplicated, block: B:74:0x011f A[Catch: LinkageError -> 0x00ce, Exception -> 0x00d0, all -> 0x0545, TRY_ENTER, TRY_LEAVE, TryCatch #0 {Exception -> 0x00d0, blocks: (B:41:0x00ba, B:43:0x00c5, B:51:0x00df, B:54:0x00e6, B:65:0x0104, B:70:0x0113, B:77:0x0128, B:79:0x0132, B:85:0x014a, B:89:0x0156, B:91:0x015a, B:93:0x0166, B:95:0x016e, B:97:0x0174, B:99:0x017a, B:100:0x017e, B:103:0x0185, B:105:0x01a6, B:107:0x01ac, B:109:0x01bc, B:111:0x01c0, B:113:0x01cf, B:114:0x01d4, B:119:0x01e2, B:121:0x01e6, B:124:0x01f7, B:129:0x0202, B:130:0x0221, B:134:0x0244, B:137:0x025d, B:139:0x0267, B:149:0x027d, B:151:0x0283, B:153:0x0289, B:154:0x028d, B:157:0x0294, B:162:0x02bd, B:172:0x0318, B:115:0x01db, B:74:0x011f), top: B:322:0x00ba }] */
    /* JADX WARN: Code duplicated, block: B:81:0x0143  */
    /* JADX WARN: Code duplicated, block: B:85:0x014a A[Catch: LinkageError -> 0x00ce, Exception -> 0x00d0, all -> 0x0545, TRY_ENTER, TryCatch #0 {Exception -> 0x00d0, blocks: (B:41:0x00ba, B:43:0x00c5, B:51:0x00df, B:54:0x00e6, B:65:0x0104, B:70:0x0113, B:77:0x0128, B:79:0x0132, B:85:0x014a, B:89:0x0156, B:91:0x015a, B:93:0x0166, B:95:0x016e, B:97:0x0174, B:99:0x017a, B:100:0x017e, B:103:0x0185, B:105:0x01a6, B:107:0x01ac, B:109:0x01bc, B:111:0x01c0, B:113:0x01cf, B:114:0x01d4, B:119:0x01e2, B:121:0x01e6, B:124:0x01f7, B:129:0x0202, B:130:0x0221, B:134:0x0244, B:137:0x025d, B:139:0x0267, B:149:0x027d, B:151:0x0283, B:153:0x0289, B:154:0x028d, B:157:0x0294, B:162:0x02bd, B:172:0x0318, B:115:0x01db, B:74:0x011f), top: B:322:0x00ba }] */
    /* JADX WARN: Multi-variable type inference failed */
    /* JADX WARN: Type inference failed for: r12v1 */
    /* JADX WARN: Type inference failed for: r12v11 */
    /* JADX WARN: Type inference failed for: r12v12 */
    /* JADX WARN: Type inference failed for: r12v2 */
    /* JADX WARN: Type inference failed for: r12v21 */
    /* JADX WARN: Type inference failed for: r12v22 */
    /* JADX WARN: Type inference failed for: r12v23 */
    /* JADX WARN: Type inference failed for: r12v24 */
    /* JADX WARN: Type inference failed for: r12v25 */
    /* JADX WARN: Type inference failed for: r12v26 */
    /* JADX WARN: Type inference failed for: r12v27 */
    /* JADX WARN: Type inference failed for: r12v28 */
    /* JADX WARN: Type inference failed for: r12v29 */
    /* JADX WARN: Type inference failed for: r12v3 */
    /* JADX WARN: Type inference failed for: r12v4 */
    /* JADX WARN: Type inference failed for: r12v5 */
    /* JADX WARN: Type inference failed for: r12v7 */
    /* JADX WARN: Type inference failed for: r12v8 */
    /* JADX WARN: Type inference failed for: r12v9 */
    /* JADX WARN: Type inference failed for: r14v0 */
    /* JADX WARN: Type inference failed for: r14v1, types: [long] */
    /* JADX WARN: Type inference failed for: r14v2 */
    /* JADX WARN: Type inference failed for: r18v0 */
    /* JADX WARN: Type inference failed for: r18v1 */
    /* JADX WARN: Type inference failed for: r18v2 */
    /* JADX WARN: Type inference failed for: r18v4 */
    /* JADX WARN: Type inference failed for: r7v38 */
    /* JADX WARN: Type inference failed for: r7v39 */
    /* JADX WARN: Type inference failed for: r7v5 */
    /* JADX WARN: Type inference failed for: r7v6, types: [long] */
    public void check(boolean z) {
        ?? r12;
        ?? r18;
        ?? r13;
        ?? r7;
        ?? r14;
        boolean zIsEnabled;
        boolean z2;
        boolean z3;
        Snapshot snapshot;
        boolean z4;
        boolean z5;
        boolean z6;
        boolean z7;
        boolean zPoll;
        boolean z8;
        long jNextCheckDelay;
        String str;
        Activity activity;
        ?? r15;
        boolean z9;
        this.handler.removeCallbacks(this.tick);
        long jElapsedRealtime = SystemClock.elapsedRealtime();
        boolean zVisible = visible();
        if (this.lastLoggedForeground == null || this.lastLoggedForeground.booleanValue() != zVisible) {
            this.lastLoggedForeground = Boolean.valueOf(zVisible);
            trace("app_visibility foreground=" + zVisible);
        }
        this.previousCheckAt = jElapsedRealtime;
        if (this.pendingCompanionId >= 0 && jElapsedRealtime - this.pendingCompanionAt >= BOOTSTRAP_MS) {
            this.pendingCompanionId = -1;
        }
        boolean z10 = this.pendingVehicleEntry != null && this.resumed.contains(this.pendingVehicleEntry);
        boolean z11 = zVisible && (!this.wasVisible || z10);
        this.wasVisible = zVisible;
        if (zVisible || backgroundAvailable() || this.bootstrapPending || this.pendingCompanionId >= 0) {
            try {
                if (this.activeAuto != null) {
                    try {
                        try {
                            if (jElapsedRealtime - this.autoStartedAt >= ReconnectPolicy.PENDING_MS) {
                                cancelAutomatic();
                                trace("auto_continuation_expired");
                            }
                            zIsEnabled = AutoConnectionPreference.isEnabled(this.app);
                            if (!zIsEnabled) {
                                invalidateBootstrap(true);
                            }
                            if (this.bootstrapPending || !this.bootstrapServiceAllowed) {
                                z2 = false;
                            } else {
                                z2 = true;
                            }
                            if (!zIsEnabled || zVisible) {
                                z3 = true;
                            } else {
                                z3 = false;
                            }
                            snapshot = snapshot(z3);
                            observeLiveUpdate(snapshot);
                            if (!"sdk_not_ready".equals(snapshot.reason) && awaitBootstrap(jElapsedRealtime, zVisible)) {
                                return;
                            }
                            if (terminalCondition(snapshot.reason)) {
                                invalidateBootstrap(true);
                            } else if (!"sdk_not_ready".equals(snapshot.reason)) {
                                this.bootstrapPending = false;
                            }
                            refreshAuthorizationEntry(snapshot, zIsEnabled);
                            if (snapshot.identity != null && !snapshot.identity.equals(this.currentIdentity)) {
                                this.currentIdentity = snapshot.identity;
                                this.currentVin = snapshot.vin;
                                this.window.identity(snapshot.identity);
                                if (zVisible) {
                                    z11 = true;
                                }
                            }
                            if (this.pendingCompanionId < 0) {
                                z4 = z;
                            } else {
                                if (jElapsedRealtime - this.pendingCompanionAt < BOOTSTRAP_MS || !zIsEnabled) {
                                    this.pendingCompanionId = -1;
                                } else if (snapshot.identity != null) {
                                    boolean zAccepts = CompanionKeyAssociation.accepts(this.app, this.pendingCompanionId, snapshot.identity);
                                    if (zAccepts && AutoConnectionPreference.isNotificationEnabled(this.app) && !KeyConnectionService.running()) {
                                        if (jElapsedRealtime >= this.nextServiceStart) {
                                            this.nextServiceStart = jElapsedRealtime + ReconnectPolicy.MIN_GAP_MS;
                                            try {
                                                KeyConnectionService.start(this.app);
                                            } catch (RuntimeException e) {
                                                this.pendingCompanionId = -1;
                                                trace("companion_service_rejected type=" + e.getClass().getSimpleName());
                                                return;
                                            }
                                        }
                                        if (!KeyConnectionService.running()) {
                                            schedule(Math.min(1000L, BOOTSTRAP_MS - (jElapsedRealtime - this.pendingCompanionAt)));
                                            return;
                                        }
                                    }
                                    this.pendingCompanionId = -1;
                                    if (zAccepts) {
                                        this.recoveryNeedsEvidence = false;
                                        this.nativeWait.userAction();
                                        if (!this.window.held()) {
                                            this.window.userAction(jElapsedRealtime);
                                        }
                                        this.window.companionObserved(jElapsedRealtime);
                                        z4 = true;
                                    }
                                }
                                z4 = z;
                            }
                            r12 = 0;
                            r12 = 0;
                            if (z11 && snapshot.identity != null) {
                                activity = this.pendingVehicleEntry;
                                this.pendingVehicleEntry = null;
                                r15 = 0;
                                r15 = 0;
                                this.nextServiceStart = 0L;
                                this.nativeWait.userAction();
                                if (activity != null && zIsEnabled) {
                                    try {
                                        String str2 = snapshot.identity;
                                        String str3 = snapshot.vin;
                                        CompanionKeyAssociation.maybeRequest(activity, str2, str3);
                                        r15 = str3;
                                    } catch (LinkageError | RuntimeException e2) {
                                        trace("companion_prompt_unavailable type=" + e2.getClass().getSimpleName());
                                        r15 = "companion_prompt_unavailable type=";
                                    }
                                }
                                this.window.identity(snapshot.identity);
                                this.window.userAction(jElapsedRealtime);
                                this.policy.foregroundAction(jElapsedRealtime);
                                StringBuilder sbAppend = new StringBuilder().append("foreground_recovery window_opened=");
                                if (snapshot.connected) {
                                    z9 = false;
                                } else {
                                    z9 = true;
                                }
                                trace(sbAppend.append(z9).append(" vehicle_entry=").append(z10).toString());
                                r12 = r15;
                            }
                            if (snapshot.identity == null || ("bluetooth_off".equals(snapshot.reason) && snapshot.associationIdentity != null)) {
                                z5 = true;
                            } else {
                                z5 = false;
                            }
                            if (AutoConnectionPreference.isNotificationEnabled(this.app) && z5 && ((zVisible || z2) && !KeyConnectionService.running() && jElapsedRealtime >= this.nextServiceStart)) {
                                this.nextServiceStart = jElapsedRealtime + ReconnectPolicy.MIN_GAP_MS;
                                try {
                                    KeyConnectionService.start(this.app);
                                } catch (RuntimeException e3) {
                                    trace("service_start_rejected type=" + e3.getClass().getSimpleName());
                                }
                            }
                            restoreManualWait(snapshot, jElapsedRealtime);
                            if (maintainNative(snapshot, zIsEnabled, jElapsedRealtime)) {
                                return;
                            }
                            try {
                                CompanionKeyAssociation.sync(this.app, snapshot.associationIdentity, terminalCondition(snapshot.reason), zIsEnabled);
                            } catch (LinkageError | RuntimeException e4) {
                                trace("companion_sync_unavailable type=" + e4.getClass().getSimpleName());
                            }
                            try {
                                if (zIsEnabled && !zVisible) {
                                    this.pendingVehicleEntry = null;
                                    this.pendingCompanionId = -1;
                                    cancelAutomatic();
                                    clearManualWait();
                                    this.presence.stop();
                                    this.window.suspended();
                                    this.policy.poll(jElapsedRealtime, false, snapshot.identity, false, false);
                                    if (terminalCondition(snapshot.reason)) {
                                        this.window.clear();
                                        this.currentIdentity = null;
                                        this.currentVin = null;
                                        KeyConnectionService.stop(this.app);
                                    }
                                    state("automatic_disabled");
                                    schedule(10000L);
                                    return;
                                }
                                r13 = 10000;
                                r14 = 10000;
                                r14 = 10000;
                                if (snapshot.identity == null) {
                                    this.window.suspended();
                                } else if (!snapshot.connected) {
                                    this.window.connection(jElapsedRealtime, false);
                                } else if ("connected_sdk_authenticated".equals(snapshot.reason)) {
                                    this.window.connection(jElapsedRealtime, true);
                                }
                                z6 = (!zVisible || (backgroundAvailable() && this.window.canRunInBackground())) && this.window.canContinue(jElapsedRealtime);
                                if (this.activeAuto != null && !this.activeAuto.allows(z6, snapshot.identity, snapshot.connected, snapshot.busy)) {
                                    cancelAutomatic();
                                    snapshot = snapshot(true);
                                }
                                if (terminalCondition(snapshot.reason)) {
                                    this.pendingVehicleEntry = null;
                                    clearManualWait();
                                    this.window.clear();
                                    this.currentIdentity = null;
                                    this.currentVin = null;
                                    KeyConnectionService.stop(this.app);
                                }
                                if (snapshot.identity == null && !snapshot.connected && !snapshot.busy && this.activeAuto == null && !this.policy.isPending() && ((zVisible || backgroundAvailable()) && ((!this.recoveryNeedsEvidence || this.nativeWait.target(snapshot.identity) != null) && !this.nativeWait.exhausted() && !scanBudgetExhausted(jElapsedRealtime)))) {
                                    this.presence.start(snapshot.identity, snapshot.vin);
                                } else {
                                    this.presence.stop();
                                }
                                if (snapshot.identity != null || !snapshot.connected || snapshot.busy) {
                                    this.linkEvidence.reset();
                                }
                                ReconnectPolicy reconnectPolicy = this.policy;
                                if (!snapshot.connected || (z6 && this.window.canStart(jElapsedRealtime))) {
                                    z7 = true;
                                } else {
                                    z7 = false;
                                }
                                zPoll = reconnectPolicy.poll(jElapsedRealtime, z7, snapshot.identity, snapshot.connected, snapshot.busy, z4);
                                ReconnectPolicy reconnectPolicy2 = this.policy;
                                if (z6 || !this.window.canStart(jElapsedRealtime) || snapshot.identity == null || snapshot.connected) {
                                    z8 = false;
                                } else {
                                    z8 = true;
                                }
                                jNextCheckDelay = reconnectPolicy2.nextCheckDelay(jElapsedRealtime, 10000L, z8, snapshot.busy);
                                try {
                                    if (snapshot.identity != null || snapshot.connected || snapshot.busy || (z6 && !scanBudgetExhausted(jElapsedRealtime))) {
                                        str = snapshot.reason;
                                    } else if (this.window.held()) {
                                        str = "vehicle_end_hold";
                                    } else {
                                        str = scanBudgetExhausted(jElapsedRealtime) ? "recovery_exhausted" : "waiting_vehicle";
                                    }
                                    state(str);
                                    r7 = jNextCheckDelay;
                                    if (zPoll) {
                                        this.window.started();
                                        this.presence.stop();
                                        cancelAutomatic();
                                        AutoContinuation autoContinuation = new AutoContinuation(snapshot.identity);
                                        this.executingAuto = autoContinuation;
                                        this.activeAuto = autoContinuation;
                                        this.autoStartedAt = jElapsedRealtime;
                                        this.launching = true;
                                        try {
                                            try {
                                                this.attempts++;
                                                trace("auto_connect attempt=" + this.attempts + " foreground=" + zVisible + " window_attempt=" + this.window.attempts() + " presence_delivery=" + z4);
                                                call(snapshot.provider, "connectBluetooth", new Class[]{String.class, Boolean.TYPE}, snapshot.vin, false);
                                                this.launching = false;
                                            } catch (Throwable th) {
                                                this.launching = false;
                                                this.executingAuto = null;
                                                throw th;
                                            }
                                        } catch (Exception | LinkageError e5) {
                                            this.policy.result(jElapsedRealtime, false);
                                            Log.w(TAG, "connect_unavailable type=" + e5.getClass().getSimpleName());
                                            trace("connect_unavailable");
                                            this.launching = false;
                                        }
                                        this.executingAuto = null;
                                        r7 = jNextCheckDelay;
                                    }
                                } catch (Exception | LinkageError e6) {
                                    e = e6;
                                    r18 = jNextCheckDelay;
                                    cancelAutomatic();
                                    cancelNative(false, true);
                                    this.presence.stop();
                                    this.window.suspended();
                                    this.policy.poll(jElapsedRealtime, true, null, false, false);
                                    if (awaitBootstrap(jElapsedRealtime, zVisible)) {
                                        return;
                                    }
                                    state("sdk_not_ready_" + this.probeStage + "_" + e.getClass().getSimpleName());
                                    clearLiveUpdate();
                                    refreshAuthorizationEntry(new Snapshot("sdk_not_ready"), AutoConnectionPreference.isEnabled(this.app));
                                    r7 = r18;
                                    r14 = r13;
                                }
                            } catch (Exception e7) {
                                e = e7;
                                r18 = r12;
                                r13 = r12;
                            } catch (LinkageError e8) {
                                e = e8;
                                r18 = r12;
                                r13 = r12;
                            }
                        } catch (Exception e9) {
                            e = e9;
                            r13 = 10000;
                            r18 = 10000;
                        }
                    } catch (LinkageError e10) {
                        e = e10;
                        r13 = 10000;
                        r18 = 10000;
                    }
                    r18 = r12;
                    r13 = r12;
                    cancelAutomatic();
                    cancelNative(false, true);
                    this.presence.stop();
                    this.window.suspended();
                    this.policy.poll(jElapsedRealtime, true, null, false, false);
                    if (awaitBootstrap(jElapsedRealtime, zVisible)) {
                        return;
                    }
                    state("sdk_not_ready_" + this.probeStage + "_" + e.getClass().getSimpleName());
                    clearLiveUpdate();
                    refreshAuthorizationEntry(new Snapshot("sdk_not_ready"), AutoConnectionPreference.isEnabled(this.app));
                    r7 = r18;
                    r14 = r13;
                } else {
                    zIsEnabled = AutoConnectionPreference.isEnabled(this.app);
                    if (!zIsEnabled) {
                        invalidateBootstrap(true);
                    }
                    if (this.bootstrapPending) {
                        z2 = false;
                    } else {
                        z2 = false;
                    }
                    if (zIsEnabled) {
                        z3 = true;
                    } else {
                        z3 = true;
                    }
                    snapshot = snapshot(z3);
                    observeLiveUpdate(snapshot);
                    if (!"sdk_not_ready".equals(snapshot.reason)) {
                    }
                    if (terminalCondition(snapshot.reason)) {
                        invalidateBootstrap(true);
                    } else if (!"sdk_not_ready".equals(snapshot.reason)) {
                        this.bootstrapPending = false;
                    }
                    refreshAuthorizationEntry(snapshot, zIsEnabled);
                    if (snapshot.identity != null) {
                        this.currentIdentity = snapshot.identity;
                        this.currentVin = snapshot.vin;
                        this.window.identity(snapshot.identity);
                        if (zVisible) {
                            z11 = true;
                        }
                    }
                    if (this.pendingCompanionId < 0) {
                        z4 = z;
                    } else if (jElapsedRealtime - this.pendingCompanionAt < BOOTSTRAP_MS) {
                        this.pendingCompanionId = -1;
                        z4 = z;
                    } else {
                        this.pendingCompanionId = -1;
                        z4 = z;
                    }
                    r12 = 0;
                    r12 = 0;
                    if (z11) {
                        activity = this.pendingVehicleEntry;
                        this.pendingVehicleEntry = null;
                        r15 = 0;
                        r15 = 0;
                        this.nextServiceStart = 0L;
                        this.nativeWait.userAction();
                        if (activity != null) {
                            String str4 = snapshot.identity;
                            String str5 = snapshot.vin;
                            CompanionKeyAssociation.maybeRequest(activity, str4, str5);
                            r15 = str5;
                        }
                        this.window.identity(snapshot.identity);
                        this.window.userAction(jElapsedRealtime);
                        this.policy.foregroundAction(jElapsedRealtime);
                        StringBuilder sbAppend2 = new StringBuilder().append("foreground_recovery window_opened=");
                        if (snapshot.connected) {
                            z9 = true;
                        } else {
                            z9 = false;
                        }
                        trace(sbAppend2.append(z9).append(" vehicle_entry=").append(z10).toString());
                        r12 = r15;
                    }
                    if (snapshot.identity == null) {
                        z5 = true;
                    } else {
                        z5 = true;
                    }
                    if (AutoConnectionPreference.isNotificationEnabled(this.app)) {
                        this.nextServiceStart = jElapsedRealtime + ReconnectPolicy.MIN_GAP_MS;
                        KeyConnectionService.start(this.app);
                    }
                    restoreManualWait(snapshot, jElapsedRealtime);
                    if (maintainNative(snapshot, zIsEnabled, jElapsedRealtime)) {
                        return;
                    }
                    CompanionKeyAssociation.sync(this.app, snapshot.associationIdentity, terminalCondition(snapshot.reason), zIsEnabled);
                    if (zIsEnabled) {
                    }
                    r13 = 10000;
                    r14 = 10000;
                    r14 = 10000;
                    if (snapshot.identity == null) {
                        this.window.suspended();
                    } else if (!snapshot.connected) {
                        this.window.connection(jElapsedRealtime, false);
                    } else if ("connected_sdk_authenticated".equals(snapshot.reason)) {
                        this.window.connection(jElapsedRealtime, true);
                    }
                    if (zVisible) {
                    }
                    if (this.activeAuto != null) {
                        cancelAutomatic();
                        snapshot = snapshot(true);
                    }
                    if (terminalCondition(snapshot.reason)) {
                        this.pendingVehicleEntry = null;
                        clearManualWait();
                        this.window.clear();
                        this.currentIdentity = null;
                        this.currentVin = null;
                        KeyConnectionService.stop(this.app);
                    }
                    if (snapshot.identity == null) {
                        this.presence.stop();
                    } else {
                        this.presence.stop();
                    }
                    if (snapshot.identity != null) {
                        this.linkEvidence.reset();
                    } else {
                        this.linkEvidence.reset();
                    }
                    ReconnectPolicy reconnectPolicy3 = this.policy;
                    if (snapshot.connected) {
                        z7 = true;
                    } else {
                        z7 = true;
                    }
                    zPoll = reconnectPolicy3.poll(jElapsedRealtime, z7, snapshot.identity, snapshot.connected, snapshot.busy, z4);
                    ReconnectPolicy reconnectPolicy4 = this.policy;
                    if (z6) {
                        z8 = false;
                    } else {
                        z8 = false;
                    }
                    jNextCheckDelay = reconnectPolicy4.nextCheckDelay(jElapsedRealtime, 10000L, z8, snapshot.busy);
                    if (snapshot.identity != null) {
                        str = snapshot.reason;
                    } else {
                        str = snapshot.reason;
                    }
                    state(str);
                    r7 = jNextCheckDelay;
                    if (zPoll) {
                        this.window.started();
                        this.presence.stop();
                        cancelAutomatic();
                        AutoContinuation autoContinuation2 = new AutoContinuation(snapshot.identity);
                        this.executingAuto = autoContinuation2;
                        this.activeAuto = autoContinuation2;
                        this.autoStartedAt = jElapsedRealtime;
                        this.launching = true;
                        this.attempts++;
                        trace("auto_connect attempt=" + this.attempts + " foreground=" + zVisible + " window_attempt=" + this.window.attempts() + " presence_delivery=" + z4);
                        call(snapshot.provider, "connectBluetooth", new Class[]{String.class, Boolean.TYPE}, snapshot.vin, false);
                        this.launching = false;
                        this.executingAuto = null;
                        r7 = jNextCheckDelay;
                    }
                    r18 = r12;
                    r13 = r12;
                    cancelAutomatic();
                    cancelNative(false, true);
                    this.presence.stop();
                    this.window.suspended();
                    this.policy.poll(jElapsedRealtime, true, null, false, false);
                    if (awaitBootstrap(jElapsedRealtime, zVisible)) {
                        return;
                    }
                    state("sdk_not_ready_" + this.probeStage + "_" + e.getClass().getSimpleName());
                    clearLiveUpdate();
                    refreshAuthorizationEntry(new Snapshot("sdk_not_ready"), AutoConnectionPreference.isEnabled(this.app));
                    r7 = r18;
                    r14 = r13;
                }
            } catch (Exception | LinkageError e11) {
                e = e11;
                r12 = 10000;
            }
            schedule(Math.min((long) ((zVisible || this.activeAuto != null || (this.window.canContinue(jElapsedRealtime) && (this.window.canRunInBackground() || this.policy.isPending()))) ? 2000 : r14), (long) r7));
            return;
        }
        clearLiveUpdate();
        this.scheduledFor = 0L;
        if (retainingNotificationState()) {
            this.presence.stop();
            state("background_unavailable");
            return;
        }
        cancelAutomatic();
        cancelNative(false);
        this.linkEvidence.reset();
        this.presence.stop();
        this.policy.poll(jElapsedRealtime, false, null, false, false);
        state("background_unavailable");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public boolean scanBudgetExhausted(long j) {
        return this.activeAuto == null && !this.policy.isPending() && this.window.exhausted(j);
    }

    private void refreshAuthorizationEntry(Snapshot snapshot, boolean z) {
        String str;
        String str2;
        String str3;
        if (this.resumed.isEmpty()) {
            return;
        }
        String str4 = snapshot.busy ? "正在连接" : "未连接";
        if (this.nativeCancellationPending || this.pendingReplacedClose != null) {
            str = CLEANUP_PENDING_TEXT;
        } else if (snapshot.connected && !snapshot.busy) {
            try {
                ConnectionEvidence evidence = readEvidence(snapshot);
                if (evidence == null || !evidence.authenticated || evidence.gatt == null || evidence.osState != 2) {
                    str3 = "连接未确认";
                } else {
                    str3 = "钥匙已连接";
                }
                str = str3;
            } catch (Exception | LinkageError e) {
                str = "连接未确认";
            }
        } else if (snapshot.identity != null && !snapshot.busy && z) {
            NativeGattWait.Owned owned = this.nativeWait.owned();
            if (owned != null && owned.waiting() && this.nativeWait.sameIdentity(snapshot.identity) && SdkHooks.ownsCurrent(owned.service, (BluetoothGatt) owned.transport)) {
                str2 = "等待连接·已预约下次解锁";
            } else {
                str2 = (this.nativeWait.exhausted() || scanBudgetExhausted(SystemClock.elapsedRealtime())) ? "连接多次失败，请重新进入车控或手动重试" : "等待连接";
            }
            str = str2;
        } else if (!z && !snapshot.connected && !snapshot.busy) {
            str = visible() ? "未连接" : "后台无感解锁已关闭";
        } else {
            str = str4;
        }
        for (Activity activity : this.resumed) {
            if (VEHICLE_ACTIVITY.equals(activity.getClass().getName())) {
                try {
                    KeyAuthorizationEntry.refresh(activity, snapshot.associationIdentity, z ? snapshot.identity : null, snapshot.vin, str, z ? snapshot.reason : "automatic_disabled");
                } catch (LinkageError | RuntimeException e2) {
                    trace("authorization_entry_unavailable type=" + e2.getClass().getSimpleName());
                }
            }
        }
    }

    static String companionIdentity() {
        ForegroundReconnect foregroundReconnect = instance;
        if (foregroundReconnect == null || !AutoConnectionPreference.isEnabled(foregroundReconnect.app)) {
            return null;
        }
        try {
            return foregroundReconnect.snapshot(false).identity;
        } catch (Exception | LinkageError e) {
            return null;
        }
    }

    static String companionAddress(String str) {
        ConnectionEvidence evidence;
        ForegroundReconnect foregroundReconnect = instance;
        if (foregroundReconnect == null || str == null) {
            return null;
        }
        try {
            Snapshot snapshot = foregroundReconnect.snapshot(false);
            if (!str.equals(snapshot.identity) || !snapshot.connected || snapshot.busy || (evidence = foregroundReconnect.readEvidence(snapshot)) == null || !evidence.authenticated || evidence.gatt == null || evidence.device == null || evidence.osState != 2) {
                return null;
            }
            return evidence.device.getAddress();
        } catch (Exception | LinkageError e) {
            return null;
        }
    }

    public static void companionAppeared(Context context, int i) {
        Context applicationContext = context.getApplicationContext();
        if (applicationContext instanceof Application) {
            install((Application) applicationContext, false);
        }
        companionAppeared(i);
    }

    public static void companionAppeared(final int i) {
        final ForegroundReconnect foregroundReconnect = instance;
        if (foregroundReconnect == null || i < 0) {
            return;
        }
        final long j = foregroundReconnect.recoveryGeneration;
        final long jElapsedRealtime = SystemClock.elapsedRealtime();
        foregroundReconnect.onMain(new Runnable() { // from class: com.fanzi.ble.ForegroundReconnect.20
            @Override // java.lang.Runnable
            public void run() {
                if (j == foregroundReconnect.recoveryGeneration && AutoConnectionPreference.isEnabled(foregroundReconnect.app) && !foregroundReconnect.bootstrapClosed && SystemClock.elapsedRealtime() - jElapsedRealtime < ForegroundReconnect.BOOTSTRAP_MS) {
                    try {
                        Snapshot snapshot = foregroundReconnect.snapshot(false);
                        if (ForegroundReconnect.terminalCondition(snapshot.reason)) {
                            foregroundReconnect.invalidateBootstrap(true);
                            return;
                        }
                        if (snapshot.identity == null && !foregroundReconnect.bootstrapPending && foregroundReconnect.bootstrapAttempted) {
                            return;
                        }
                        if (snapshot.identity != null && !CompanionKeyAssociation.accepts(foregroundReconnect.app, i, snapshot.identity)) {
                            ForegroundReconnect.trace("companion_present_ignored eligible=true");
                            return;
                        }
                        if (foregroundReconnect.pendingCompanionId >= 0) {
                            return;
                        }
                        foregroundReconnect.pendingCompanionId = i;
                        foregroundReconnect.pendingCompanionAt = jElapsedRealtime;
                        foregroundReconnect.beginBootstrap(false);
                        ForegroundReconnect.trace("companion_present pending_identity_check=true");
                        foregroundReconnect.check(true);
                    } catch (Exception | LinkageError e) {
                        if (!foregroundReconnect.bootstrapPending && foregroundReconnect.bootstrapAttempted) {
                        }
                    }
                }
            }
        });
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static boolean terminalCondition(String str) {
        return "logged_out".equals(str) || "no_account".equals(str) || "no_vehicle".equals(str) || "key_not_active".equals(str) || "no_local_key".equals(str) || "key_switch_off".equals(str) || "key_privilege_denied".equals(str) || "key_not_supported".equals(str);
    }

    private boolean granted(String str) {
        return this.app.checkSelfPermission(str) == 0;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public Snapshot snapshot(boolean z) throws Exception {
        String str;
        this.probeStage = "login_vehicle";
        Object objProvider = provider("com.zone.tsp.library.arouter.provider.ILoginProvider");
        if (!Boolean.TRUE.equals(call(objProvider, "isLoginState"))) {
            return new Snapshot("logged_out");
        }
        Object objCall = call(provider("com.zone.tsp.library.arouter.provider.IAccountProvider"), "getSelectVehicle");
        if (objCall == null) {
            return new Snapshot("no_vehicle");
        }
        String str2 = (String) call(objCall, "getVin");
        if (empty(str2)) {
            return new Snapshot("no_vehicle");
        }
        Object objCall2 = call(objProvider, "getLoginInfo");
        if (objCall2 == null) {
            return new Snapshot("no_account");
        }
        String str3 = (String) call(objCall2, "getUserId");
        if (empty(str3)) {
            return new Snapshot("no_account");
        }
        this.probeStage = "key";
        Object objProvider2 = provider(BLE_PROVIDER);
        Object objCall3 = call(provider("com.zone.tsp.library.arouter.provider.IDigitalProvider"), "isBlueKeyActive", new Class[]{String.class}, str2);
        if (objCall3 == null) {
            return new Snapshot("sdk_not_ready", str3, str2);
        }
        if (!Boolean.TRUE.equals(objCall3)) {
            return new Snapshot("key_not_active", str3, str2);
        }
        String str4 = (String) call(objProvider2, "getLocalBlueKey", new Class[]{String.class}, str2);
        if (empty(str4)) {
            return new Snapshot("no_local_key", str3, str2);
        }
        if (!Boolean.TRUE.equals(call(objProvider2, "openBlueSwitch", new Class[]{String.class}, str2))) {
            return new Snapshot("key_switch_off", str3, str2);
        }
        String str5 = str3 + '\n' + str2 + '\n' + str4;
        this.probeStage = "vehicle_contract";
        Object objCall4 = call(Class.forName("com.zone.tsp.carsdk.manager.c").getField("a").get(null), "b");
        if (objCall4 != null && !str2.equals(call(objCall4, "getVin"))) {
            return new Snapshot("vehicle_switching", str5);
        }
        if (Boolean.FALSE.equals(call(call(Class.forName("com.zone.tsp.vehiclecontrol.command.VehicleCommandMenu").getField("BLUETOOTH").get(null), "getCommand"), "isPrivilegeOfInit"))) {
            return new Snapshot("key_privilege_denied", str3, str2);
        }
        List list = (List) call(staticCall("com.zone.tsp.vehiclecontrol.instance.VehicleInstance", "getInstance"), "getFullFunctionsIdentifyList");
        if (list != null && !list.isEmpty() && !list.contains("S30V")) {
            return new Snapshot("key_not_supported", str3, str2);
        }
        this.probeStage = "permissions";
        if (!granted("android.permission.ACCESS_FINE_LOCATION") || !granted("android.permission.ACCESS_COARSE_LOCATION")) {
            return new Snapshot("location_permission_missing", str5);
        }
        if (Build.VERSION.SDK_INT >= 31 && (!granted("android.permission.BLUETOOTH_SCAN") || !granted("android.permission.BLUETOOTH_CONNECT") || !granted("android.permission.BLUETOOTH_ADVERTISE"))) {
            return new Snapshot("bluetooth_permission_missing", str5);
        }
        BluetoothAdapter defaultAdapter = BluetoothAdapter.getDefaultAdapter();
        if (defaultAdapter == null || !defaultAdapter.isEnabled()) {
            return new Snapshot("bluetooth_off", str5);
        }
        LocationManager locationManager = (LocationManager) this.app.getSystemService("location");
        if (locationManager == null || (!locationManager.isProviderEnabled("gps") && !locationManager.isProviderEnabled("network"))) {
            return new Snapshot("location_off", str5);
        }
        this.probeStage = "connection";
        boolean zEquals = Boolean.TRUE.equals(call(objProvider2, "isBluetoothConnected"));
        boolean zEquals2 = Boolean.TRUE.equals(call(objProvider2, "isBluetoothConnecting"));
        if (zEquals) {
            str = "connected";
        } else {
            str = zEquals2 ? "sdk_connecting" : "eligible_disconnected";
        }
        Snapshot snapshot = new Snapshot(str);
        snapshot.associationIdentity = str5;
        snapshot.identity = str5;
        snapshot.accountVehicleIdentity = str3 + '\n' + str2;
        snapshot.vin = str2;
        snapshot.provider = objProvider2;
        snapshot.connected = zEquals;
        snapshot.busy = zEquals2;
        if (z && zEquals && !zEquals2) {
            verifyConnection(snapshot);
        }
        return snapshot;
    }

    private ConnectionEvidence readEvidence(Snapshot snapshot) throws Exception {
        return readEvidence(snapshot, true);
    }

    public static CurrentKeyEvidence currentKeyEvidence() {
        String str;
        ForegroundReconnect foregroundReconnect = instance;
        if (foregroundReconnect == null) {
            return new CurrentKeyEvidence("sdk_not_ready", null, null, null, null);
        }
        SdkHooks.lockCallbacks();
        boolean z = false;
        try {
            Snapshot snapshot = foregroundReconnect.snapshot(false);
            if (snapshot.identity == null) {
                return new CurrentKeyEvidence(snapshot.reason, snapshot, null, null, null);
            }
            Object objStaticCall = staticCall("com.zone.tsp.digitalkey.bluetooth.BluetoothManager", "getInstance");
            ConnectionEvidence evidence = foregroundReconnect.readEvidence(snapshot, false);
            if (snapshot.connected && !snapshot.busy && evidence != null && evidence.connectedVehicle && evidence.authenticated && evidence.gatt != null && evidence.osState == 2 && evidence.device != null && evidence.device.getBondState() == 12 && SdkHooks.ownsCurrent(evidence.service, evidence.gatt)) {
                z = true;
            }
            if (evidence == null) {
                str = "ordinary_key_unavailable";
            } else {
                str = z ? "connected_sdk_authenticated" : "connection_evidence_pending";
            }
            return new CurrentKeyEvidence(str, snapshot, evidence, objStaticCall, Boolean.valueOf(z));
        } catch (Exception | LinkageError e) {
            return new CurrentKeyEvidence("evidence_unavailable", null, null, null, null);
        } finally {
            SdkHooks.unlockCallbacks();
        }
    }

    public static final class CurrentKeyEvidence {
        public final String accountVehicleIdentity;
        public final boolean authenticated;
        public final boolean eligible;
        public final BluetoothGatt gatt;
        public final String identity;
        public final Object manager;
        public final boolean ordinary;
        public final boolean paired;
        public final Object provider;
        public final String reason;
        public final Object service;
        public final String sessionToken;
        public final String vin;

        private CurrentKeyEvidence(String str, Snapshot snapshot, ConnectionEvidence connectionEvidence, Object obj, Boolean bool) {
            this.reason = str;
            this.accountVehicleIdentity = snapshot == null ? null : snapshot.accountVehicleIdentity;
            this.identity = snapshot == null ? null : snapshot.identity;
            this.vin = snapshot == null ? null : snapshot.vin;
            this.provider = snapshot == null ? null : snapshot.provider;
            this.manager = obj;
            this.service = connectionEvidence == null ? null : connectionEvidence.service;
            this.gatt = connectionEvidence == null ? null : connectionEvidence.gatt;
            this.sessionToken = connectionEvidence != null ? SdkHooks.currentTransportToken(connectionEvidence.service, connectionEvidence.gatt) : null;
            this.eligible = this.identity != null;
            this.ordinary = connectionEvidence != null;
            this.paired = (connectionEvidence == null || connectionEvidence.device == null || connectionEvidence.device.getBondState() != 12) ? false : true;
            this.authenticated = Boolean.TRUE.equals(bool) && this.paired && this.sessionToken != null;
        }

        public boolean sameSession(CurrentKeyEvidence currentKeyEvidence) {
            return currentKeyEvidence != null && this.identity != null && this.identity.equals(currentKeyEvidence.identity) && this.service == currentKeyEvidence.service && this.gatt != null && this.gatt == currentKeyEvidence.gatt && this.sessionToken != null && this.sessionToken.equals(currentKeyEvidence.sessionToken);
        }
    }

    /* JADX WARN: Multi-variable type inference failed */
    private ConnectionEvidence readEvidence(Snapshot snapshot, boolean z) throws Exception {
        String str = (String) call(snapshot.provider, "getLatestBlueConnectVin");
        Object objProvider = provider("com.zone.tsp.library.arouter.provider.IWalletProvider");
        Object objCall = call(staticCall("com.uaes.key.config.DKConfigManager", "getInstance"), "getPhoneType");
        boolean z2 = ((z && !snapshot.vin.equals(str)) || objCall == null || objCall.getClass().getField("type").getInt(objCall) != 3 || objCall.getClass().getField("isOpenWallet").getBoolean(objCall) || Boolean.TRUE.equals(call(objProvider, "isBoundWallet")) || Boolean.TRUE.equals(call(objProvider, "isBindWallet"))) ? false : true;
        Object[] objArr = 0;
        if (!z2) {
            return null;
        }
        ConnectionEvidence connectionEvidence = new ConnectionEvidence();
        connectionEvidence.connectedVehicle = snapshot.vin.equals(str);
        connectionEvidence.sdk = staticCall("com.uaes.key.DigitalKeySDK", "getInstance");
        connectionEvidence.binder = connectionEvidence.sdk.getClass().getField("mService").get(null);
        connectionEvidence.service = connectionEvidence.binder == null ? null : connectionEvidence.binder.getClass().getField("a").get(connectionEvidence.binder);
        connectionEvidence.gatt = connectionEvidence.service == null ? null : (BluetoothGatt) connectionEvidence.service.getClass().getField("g").get(connectionEvidence.service);
        connectionEvidence.device = connectionEvidence.gatt != null ? connectionEvidence.gatt.getDevice() : null;
        BluetoothManager bluetoothManager = (BluetoothManager) this.app.getSystemService("bluetooth");
        connectionEvidence.osState = (connectionEvidence.device == null || bluetoothManager == null) ? -1 : bluetoothManager.getConnectionState(connectionEvidence.device, 7);
        connectionEvidence.sdkStatus = ((Integer) call(connectionEvidence.sdk, "getBleStatus")).intValue();
        connectionEvidence.authenticated = ((Boolean) field(connectionEvidence.sdk, "mHasAuthSuccess")).booleanValue();
        return connectionEvidence;
    }

    private String confirm(Snapshot snapshot, ConnectionEvidence connectionEvidence) {
        return this.linkEvidence.confirm(SystemClock.elapsedRealtime(), snapshot.identity, connectionEvidence.gatt == null ? connectionEvidence.service : connectionEvidence.gatt, true, snapshot.connected, snapshot.busy, Boolean.valueOf(connectionEvidence.authenticated), connectionEvidence.sdkStatus, connectionEvidence.osState);
    }

    private void verifyConnection(Snapshot snapshot) {
        try {
            ConnectionEvidence evidence = readEvidence(snapshot);
            if (evidence == null) {
                this.linkEvidence.reset();
                snapshot.reason = "connected_other_mode_or_unknown";
                return;
            }
            boolean z = evidence.authenticated && evidence.gatt != null && evidence.osState == 2;
            snapshot.reason = z ? "connected_sdk_authenticated" : "connection_evidence_pending";
            if (z) {
                SdkHooks.authenticated(evidence.service, evidence.gatt);
                long jCurrentTransportCreatedAt = SdkHooks.currentTransportCreatedAt(evidence.service, evidence.gatt);
                if (AutoConnectionPreference.isEnabled(this.app) && jCurrentTransportCreatedAt >= 0 && evidence.device != null && evidence.device.getBondState() == 12 && this.nativeWait.authenticated(snapshot.identity, evidence.device, evidence.gatt, SystemClock.elapsedRealtime())) {
                    boolean zSave = this.verifiedDeviceStore.save(snapshot.identity, evidence.device.getAddress());
                    this.restoredIdentity = null;
                    trace("trusted_recorded process_auth=true bonded=true persisted=" + zSave);
                }
                if (!snapshot.busy) {
                    long jCurrentTransportCreatedAt2 = SdkHooks.currentTransportCreatedAt(evidence.service, evidence.gatt);
                    if (jCurrentTransportCreatedAt2 >= 0) {
                        cancelAutomatic();
                        if (this.policy.authenticatedTransport(snapshot.identity, SystemClock.elapsedRealtime(), jCurrentTransportCreatedAt2)) {
                            trace("completed_attempt_released verified_transport=true");
                        }
                    }
                }
            }
            String strConfirm = confirm(snapshot, evidence);
            if (strConfirm == null) {
                return;
            }
            Object objField = field(staticCall("com.zone.tsp.digitalkey.bluetooth.BluetoothManager", "getInstance"), "bluetoothWholeCallback");
            synchronized (objField) {
                Snapshot snapshot2 = snapshot(false);
                if ((visible() || backgroundAvailable()) && snapshot.identity.equals(snapshot2.identity) && snapshot2.connected && !snapshot2.busy) {
                    ConnectionEvidence evidence2 = readEvidence(snapshot2);
                    if (evidence2 != null && evidence.sameSession(evidence2) && strConfirm.equals(confirm(snapshot2, evidence2))) {
                        call(objField, "onAuthStatusChanged", new Class[]{Boolean.TYPE}, false);
                        trace("stale_connection_cleared reason=" + strConfirm + " sdk_status=" + evidence2.sdkStatus + " system_gatt=" + evidence2.osState);
                        this.linkEvidence.reset();
                        snapshot.connected = false;
                        snapshot.reason = "stale_connection_cleared";
                        return;
                    }
                    this.linkEvidence.reset();
                    return;
                }
                this.linkEvidence.reset();
            }
        } catch (Exception | LinkageError e) {
            this.linkEvidence.reset();
            snapshot.reason = "connection_evidence_unavailable";
        }
    }

    private static final class ConnectionEvidence {
        boolean authenticated;
        Object binder;
        boolean connectedVehicle;
        BluetoothDevice device;
        BluetoothGatt gatt;
        int osState;
        Object sdk;
        int sdkStatus;
        Object service;

        private ConnectionEvidence() {
        }

        boolean sameSession(ConnectionEvidence connectionEvidence) {
            return this.sdk == connectionEvidence.sdk && this.binder == connectionEvidence.binder && this.service == connectionEvidence.service && this.gatt == connectionEvidence.gatt && (this.device != null ? this.device.equals(connectionEvidence.device) : connectionEvidence.device == null);
        }
    }

    private static Object field(Object obj, String str) throws Exception {
        Field declaredField = obj.getClass().getDeclaredField(str);
        declaredField.setAccessible(true);
        return declaredField.get(obj);
    }

    private static boolean empty(String str) {
        return str == null || str.isEmpty();
    }

    private static Object provider(String str) throws Exception {
        return Class.forName("com.zone.tsp.library.arouter.RouteUtil").getMethod("providerService", Class.class).invoke(null, Class.forName(str));
    }

    private static Object staticCall(String str, String str2) throws Exception {
        return Class.forName(str).getMethod(str2, new Class[0]).invoke(null, new Object[0]);
    }

    private static Object call(Object obj, String str) throws Exception {
        return call(obj, str, new Class[0], new Object[0]);
    }

    private static Object call(Object obj, String str, Class<?>[] clsArr, Object... objArr) throws Exception {
        return obj.getClass().getMethod(str, clsArr).invoke(obj, objArr);
    }

    private static final class Snapshot {
        String accountVehicleIdentity;
        String associationIdentity;
        boolean busy;
        boolean connected;
        String identity;
        Object provider;
        String reason;
        String vin;

        Snapshot(String str) {
            this.reason = str;
        }

        Snapshot(String str, String str2, String str3) {
            this.reason = str;
            this.accountVehicleIdentity = str2 + '\n' + str3;
            this.vin = str3;
        }

        Snapshot(String str, String str2) {
            this.reason = str;
            this.associationIdentity = str2;
            int iLastIndexOf = str2.lastIndexOf(10);
            this.accountVehicleIdentity = str2.substring(0, iLastIndexOf);
            this.vin = str2.substring(str2.indexOf(10) + 1, iLastIndexOf);
        }
    }

    @Override // android.app.Application.ActivityLifecycleCallbacks
    public void onActivityResumed(Activity activity) {
        ConnectingIndicator.onActivityResumed(activity);
        boolean zIsEmpty = this.resumed.isEmpty();
        this.bootstrapClosed = false;
        this.bootstrapAttempted = false;
        this.recoveryNeedsEvidence = false;
        if (VEHICLE_ACTIVITY.equals(activity.getClass().getName())) {
            try {
                KeyAuthorizationEntry.onResume(activity);
            } catch (LinkageError | RuntimeException e) {
                trace("authorization_entry_attach_failed type=" + e.getClass().getSimpleName());
            }
            trace("vehicle_page resumed=true");
        }
        boolean zAdd = this.resumed.add(activity);
        if (zAdd && VEHICLE_ACTIVITY.equals(activity.getClass().getName())) {
            this.pendingVehicleEntry = activity;
        }
        if (zAdd && visible() && (zIsEmpty || VEHICLE_ACTIVITY.equals(activity.getClass().getName()))) {
            this.nextServiceStart = 0L;
            this.restoredIdentity = null;
            this.nativeWait.userAction();
        }
        if (zIsEmpty && visible()) {
            KeyConnectionService.refreshNotification();
        }
        schedule(0L);
    }

    @Override // android.app.Application.ActivityLifecycleCallbacks
    public void onActivityPaused(Activity activity) {
        ConnectingIndicator.onActivityPaused(activity);
        if (VEHICLE_ACTIVITY.equals(activity.getClass().getName())) {
            try {
                KeyAuthorizationEntry.onPause(activity);
            } catch (LinkageError e) {
            } catch (RuntimeException e2) {
            }
            trace("vehicle_page resumed=false");
        }
        this.resumed.remove(activity);
        if (this.pendingVehicleEntry == activity) {
            this.pendingVehicleEntry = null;
        }
        if (this.resumed.isEmpty() && "sdk_connecting".equals(this.lastState)) {
            state(this.lastState);
        }
        schedule(700L);
    }

    @Override // android.app.Application.ActivityLifecycleCallbacks
    public void onActivityDestroyed(Activity activity) {
        if (VEHICLE_ACTIVITY.equals(activity.getClass().getName())) {
            try {
                KeyAuthorizationEntry.onDestroy(activity);
            } catch (LinkageError e) {
            } catch (RuntimeException e2) {
            }
        }
        this.resumed.remove(activity);
        if (this.pendingVehicleEntry == activity) {
            this.pendingVehicleEntry = null;
        }
    }

    @Override // android.app.Application.ActivityLifecycleCallbacks
    public void onActivityCreated(Activity activity, Bundle bundle) {
    }

    @Override // android.app.Application.ActivityLifecycleCallbacks
    public void onActivityStarted(Activity activity) {
    }

    @Override // android.app.Application.ActivityLifecycleCallbacks
    public void onActivityStopped(Activity activity) {
    }

    @Override // android.app.Application.ActivityLifecycleCallbacks
    public void onActivitySaveInstanceState(Activity activity, Bundle bundle) {
    }
}
