package com.fanzi.ble;

import android.app.PendingIntent;
import android.bluetooth.BluetoothAdapter;
import android.bluetooth.le.BluetoothLeScanner;
import android.bluetooth.le.ScanFilter;
import android.bluetooth.le.ScanResult;
import android.bluetooth.le.ScanSettings;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import com.xiaomi.mipush.sdk.Constants;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.UUID;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
final class VehiclePresenceMonitor {
    static final String ACTION = "com.fanzi.ble.TARGET_PRESENCE";
    private static VehiclePresenceMonitor active;
    private String identity;
    private long lastDiagnosticAt;
    private final Listener listener;
    private PendingIntent pending;
    private final PresenceRestartBudget restartBudget = new PresenceRestartBudget();
    private final Handler restartHandler = new Handler(Looper.getMainLooper());
    private final Runnable restartOnce = new Runnable() { // from class: com.fanzi.ble.VehiclePresenceMonitor.1
        @Override // java.lang.Runnable
        public void run() {
            if (VehiclePresenceMonitor.this.pending != null && VehiclePresenceMonitor.this.restartBudget.consume(SystemClock.elapsedRealtime())) {
                String str = VehiclePresenceMonitor.this.identity;
                String str2 = VehiclePresenceMonitor.this.vehicleVin;
                ForegroundReconnect.trace("presence_restart_once reason=no_fresh_target budget_consumed=true");
                VehiclePresenceMonitor.this.stop();
                VehiclePresenceMonitor.this.start(str, str2);
            }
        }
    };
    private long retryAt;
    private BluetoothLeScanner scanner;
    private Uri session;
    private long startedAt;
    private String suffix;
    private String vehicleVin;

    interface Listener {
        void monitorChanged(boolean z);

        void observed(long j);
    }

    boolean running() {
        return this.pending != null;
    }

    void adapterChanged(int i) {
        this.restartBudget.adapterState(i);
        stop();
        this.retryAt = 0L;
    }

    VehiclePresenceMonitor(Listener listener) {
        this.listener = listener;
    }

    static List<ScanFilter> filters(String str) {
        String strSuffix = TargetAdvertisement.suffix(str);
        if (Build.VERSION.SDK_INT < 33 || strSuffix == null) {
            return null;
        }
        return Collections.singletonList(new ScanFilter.Builder().setAdvertisingDataTypeWithData(9, TargetAdvertisement.data(strSuffix), TargetAdvertisement.mask(strSuffix)).build());
    }

    void start(String str, String str2) {
        if (this.pending == null || !str.equals(this.identity)) {
            stop();
            long jElapsedRealtime = SystemClock.elapsedRealtime();
            if (jElapsedRealtime < this.retryAt) {
                return;
            }
            List<ScanFilter> listFilters = filters(str2);
            Context contextApplicationContext = ForegroundReconnect.applicationContext();
            if (listFilters == null || contextApplicationContext == null) {
                return;
            }
            try {
                BluetoothAdapter defaultAdapter = BluetoothAdapter.getDefaultAdapter();
                this.scanner = defaultAdapter == null ? null : defaultAdapter.getBluetoothLeScanner();
                if (this.scanner == null) {
                    return;
                }
                this.session = Uri.parse("fanzi-ble://presence/" + UUID.randomUUID().toString());
                this.pending = PendingIntent.getBroadcast(contextApplicationContext, 0, new Intent(contextApplicationContext, (Class<?>) VehiclePresenceReceiver.class).setAction(ACTION).setData(this.session), 167772160);
                this.identity = str;
                this.vehicleVin = str2;
                this.suffix = TargetAdvertisement.suffix(str2);
                this.startedAt = jElapsedRealtime;
                this.lastDiagnosticAt = 0L;
                active = this;
                int iStartScan = this.scanner.startScan(listFilters, new ScanSettings.Builder().setScanMode(0).setReportDelay(0L).build(), this.pending);
                if (iStartScan != 0) {
                    failed(iStartScan);
                    return;
                }
                this.restartBudget.registered(SystemClock.elapsedRealtime());
                if (this.restartBudget.waiting()) {
                    this.restartHandler.postDelayed(this.restartOnce, PresenceRestartBudget.WAIT_MS);
                }
                this.listener.monitorChanged(true);
                ForegroundReconnect.trace("presence_started filtered=true low_power=true delivery=pending_intent report_delay_ms=0");
            } catch (RuntimeException e) {
                stop();
                this.retryAt = jElapsedRealtime + Constants.ASSEMBLE_PUSH_NETWORK_INTERVAL;
                ForegroundReconnect.trace("presence_unavailable type=" + e.getClass().getSimpleName());
            }
        }
    }

    static void receive(Context context, Intent intent) {
        if (intent == null || !ACTION.equals(intent.getAction())) {
            return;
        }
        VehiclePresenceMonitor vehiclePresenceMonitor = active;
        if (vehiclePresenceMonitor == null || vehiclePresenceMonitor.pending == null || !vehiclePresenceMonitor.session.equals(intent.getData())) {
            discard(context, intent);
            return;
        }
        int intExtra = intent.getIntExtra("android.bluetooth.le.extra.ERROR_CODE", 0);
        if (intExtra != 0) {
            vehiclePresenceMonitor.failed(intExtra);
            return;
        }
        ArrayList<ScanResult> parcelableArrayListExtra = intent.getParcelableArrayListExtra("android.bluetooth.le.extra.LIST_SCAN_RESULT");
        if (parcelableArrayListExtra == null) {
            return;
        }
        long jElapsedRealtime = SystemClock.elapsedRealtime();
        for (ScanResult scanResult : parcelableArrayListExtra) {
            if (scanResult != null && scanResult.getScanRecord() != null && TargetAdvertisement.matches(scanResult.getScanRecord().getBytes(), vehiclePresenceMonitor.suffix)) {
                long timestampNanos = scanResult.getTimestampNanos() / 1000000;
                long j = jElapsedRealtime - timestampNanos;
                boolean z = timestampNanos >= vehiclePresenceMonitor.startedAt && j >= 0 && j <= 20000;
                if (vehiclePresenceMonitor.lastDiagnosticAt == 0 || jElapsedRealtime - vehiclePresenceMonitor.lastDiagnosticAt >= 10000) {
                    vehiclePresenceMonitor.lastDiagnosticAt = jElapsedRealtime;
                    ForegroundReconnect.trace("presence_match delivery=pending_intent fresh=" + z + " age_ms=" + j);
                }
                if (z) {
                    vehiclePresenceMonitor.restartBudget.freshTarget();
                    vehiclePresenceMonitor.restartHandler.removeCallbacks(vehiclePresenceMonitor.restartOnce);
                    vehiclePresenceMonitor.listener.observed(timestampNanos);
                    if (active != vehiclePresenceMonitor || vehiclePresenceMonitor.pending == null || !intent.getData().equals(vehiclePresenceMonitor.session)) {
                        return;
                    }
                } else {
                    continue;
                }
            }
        }
    }

    private static void discard(Context context, Intent intent) {
        if (intent.getData() == null || !"fanzi-ble".equals(intent.getData().getScheme()) || !"presence".equals(intent.getData().getHost())) {
            return;
        }
        try {
            PendingIntent broadcast = PendingIntent.getBroadcast(context, 0, new Intent(context, (Class<?>) VehiclePresenceReceiver.class).setAction(ACTION).setData(intent.getData()), 570425344);
            if (broadcast == null) {
                return;
            }
            BluetoothAdapter defaultAdapter = BluetoothAdapter.getDefaultAdapter();
            BluetoothLeScanner bluetoothLeScanner = defaultAdapter == null ? null : defaultAdapter.getBluetoothLeScanner();
            if (bluetoothLeScanner != null) {
                bluetoothLeScanner.stopScan(broadcast);
            }
            broadcast.cancel();
        } catch (RuntimeException e) {
        }
    }

    private void failed(int i) {
        stop();
        this.retryAt = SystemClock.elapsedRealtime() + Constants.ASSEMBLE_PUSH_NETWORK_INTERVAL;
        ForegroundReconnect.trace("presence_failed error=" + i);
    }

    void stop() {
        this.restartHandler.removeCallbacks(this.restartOnce);
        this.restartBudget.stopped();
        PendingIntent pendingIntent = this.pending;
        this.pending = null;
        this.session = null;
        this.vehicleVin = null;
        this.suffix = null;
        this.identity = null;
        if (active == this) {
            active = null;
        }
        BluetoothLeScanner bluetoothLeScanner = this.scanner;
        this.scanner = null;
        if (pendingIntent == null) {
            return;
        }
        if (bluetoothLeScanner != null) {
            try {
                bluetoothLeScanner.stopScan(pendingIntent);
            } catch (RuntimeException e) {
            }
        }
        pendingIntent.cancel();
        this.listener.monitorChanged(false);
        ForegroundReconnect.trace("presence_stopped");
    }
}
