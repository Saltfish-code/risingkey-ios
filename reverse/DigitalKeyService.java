package com.uaes.key.ble;

import android.app.Service;
import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothDevice;
import android.bluetooth.BluetoothGatt;
import android.bluetooth.BluetoothGattCallback;
import android.bluetooth.BluetoothGattCharacteristic;
import android.bluetooth.BluetoothGattDescriptor;
import android.bluetooth.BluetoothGattService;
import android.bluetooth.BluetoothManager;
import android.bluetooth.le.AdvertiseCallback;
import android.bluetooth.le.AdvertiseData;
import android.bluetooth.le.AdvertiseSettings;
import android.bluetooth.le.BluetoothLeAdvertiser;
import android.bluetooth.le.BluetoothLeScanner;
import android.bluetooth.le.ScanCallback;
import android.bluetooth.le.ScanFilter;
import android.bluetooth.le.ScanResult;
import android.content.Context;
import android.content.Intent;
import android.hardware.Sensor;
import android.hardware.SensorEvent;
import android.hardware.SensorEventListener;
import android.hardware.SensorManager;
import android.os.Binder;
import android.os.Handler;
import android.os.IBinder;
import android.os.ParcelUuid;
import android.text.TextUtils;
import com.blankj.utilcode.util.ReflectUtils;
import com.fanzi.ble.NativeKeyDistanceStore;
import com.fanzi.ble.SdkHooks;
import com.google.gson.Gson;
import com.growingio.android.sdk.autoburry.VdsAgent;
import com.networkbench.agent.impl.instrumentation.NBSInstrumented;
import com.networkbench.agent.impl.instrumentation.NBSRunnableInspect;
import com.uaes.key.DigitalKeySDK;
import com.uaes.key.bean.ControlCmdType;
import com.uaes.key.ble.base.request.BleRequestBody;
import com.uaes.key.callback.CallBack;
import com.uaes.key.config.DigitalKeyConfig;
import com.uaes.key.constant.Constants;
import com.uaes.key.constant.Intents;
import com.uaes.key.core.CommandCenter;
import com.uaes.key.core.StatusCenter;
import com.uaes.key.utils.AlgorithmUtil;
import com.uaes.key.utils.BleUtils;
import com.uaes.key.utils.GsonUtil;
import com.uaes.key.utils.HexUtils;
import com.uaes.key.utils.SPUtils;
import com.uaes.z_one.utils.MyLog;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.UUID;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class DigitalKeyService extends Service {
    public static final String H = "core_DigitalKey_id";
    public static final String I = "core_DigitalKey_name";
    public static boolean J;
    public static CallBack K;
    public DigitalKeyConfig B;
    public boolean D;
    public ScanResult F;
    public String G;
    public BluetoothAdapter c;
    public BluetoothLeScanner d;
    public ScanCallback e;
    public c f;
    public BluetoothGatt g;
    public BluetoothDevice h;
    public Intent j;
    public BluetoothGattCharacteristic l;
    public BluetoothGattCharacteristic m;
    public BluetoothGattCharacteristic n;
    public CommandPool o;
    public BluetoothLeAdvertiser r;
    public SensorManager u;
    public b v;
    public boolean w;
    public boolean x;
    public boolean y;
    public Handler z;
    public int a = 1003;
    public String b = "DigitalKeyService";
    public boolean i = false;
    public int k = 0;
    public e q = new e();
    public AdvertiseSettings s = e();
    public AdvertiseData t = d();
    public Runnable A = new a();
    public int C = 0;
    public SimpleDateFormat E = new SimpleDateFormat("yy-MM-dd HH:mm:ss.SSS", Locale.CHINA);
    public Context p = this;

    @NBSInstrumented
    public class a implements Runnable {
        public NBSRunnableInspect nbsHandler = new NBSRunnableInspect();

        public a() {
        }

        @Override // java.lang.Runnable
        public void run() {
            NBSRunnableInspect nBSRunnableInspect = this.nbsHandler;
            if (nBSRunnableInspect != null) {
                nBSRunnableInspect.preRunMethod();
            }
            if (DigitalKeyService.this.i) {
                if (DigitalKeyService.this.c != null && DigitalKeyService.this.c.isEnabled()) {
                    DigitalKeyService.this.d.stopScan(DigitalKeyService.this.e);
                }
                MyLog.i(" ms scan timeout ");
                DigitalKeyService.this.a(Intents.ACTION_BLE_SCAN_TIMEOUT, "");
                DigitalKeyService.this.i = false;
            }
            NBSRunnableInspect nBSRunnableInspect2 = this.nbsHandler;
            if (nBSRunnableInspect2 != null) {
                nBSRunnableInspect2.sufRunMethod();
            }
        }
    }

    public class b implements SensorEventListener {
        public float a;
        public float b;
        public float c;
        public long d;

        public b() {
        }

        @Override // android.hardware.SensorEventListener
        public void onAccuracyChanged(Sensor sensor, int i) {
            MyLog.d("onAccuracyChanged");
        }

        @Override // android.hardware.SensorEventListener
        public void onSensorChanged(SensorEvent sensorEvent) {
            long jCurrentTimeMillis = System.currentTimeMillis();
            if (jCurrentTimeMillis - this.d >= Constants.PERIODIC_REPORTING_APP_STATUS_DURATION) {
                if (sensorEvent.sensor.getType() == 10) {
                    this.a = Math.abs(sensorEvent.values[0]);
                    this.b = Math.abs(sensorEvent.values[1]);
                    this.c = Math.abs(sensorEvent.values[2]);
                    if (Math.floor(this.a) == 0.0d && Math.floor(this.b) == 0.0d && Math.floor(this.c) == 0.0d) {
                        if (DigitalKeyService.J && DigitalKeyService.this.c != null && DigitalKeyService.this.c.isEnabled()) {
                            DigitalKeySDK.getInstance().sendCmd(CommandCenter.getInstance().createAppStatsNotifyCmd(ControlCmdType.APP_STOP_MOVE));
                        }
                    } else if (DigitalKeyService.this.c != null && DigitalKeyService.this.c.isEnabled() && DigitalKeyService.J) {
                        DigitalKeySDK.getInstance().sendCmd(CommandCenter.getInstance().createAppStatsNotifyCmd(ControlCmdType.APP_MOVE));
                    }
                }
                this.d = jCurrentTimeMillis;
            }
        }
    }

    public class c extends BluetoothGattCallback {
        public c() {
        }

        public final void a() {
            Set<BluetoothDevice> bondedDevices = DigitalKeyService.this.c.getBondedDevices();
            boolean zContains = bondedDevices != null ? bondedDevices.contains(DigitalKeyService.this.h) : false;
            boolean zIsSupportJustWork = DigitalKeyService.K.isSupportJustWork();
            MyLog.d("isSupportJustWork: " + zIsSupportJustWork + "; isBound: " + zContains);
            if (!zIsSupportJustWork || DigitalKeyService.this.h == null) {
                return;
            }
            MyLog.d("start create bound");
            DigitalKeyService.this.h.createBond();
        }

        @Override // android.bluetooth.BluetoothGattCallback
        public void onCharacteristicChanged(BluetoothGatt bluetoothGatt, BluetoothGattCharacteristic bluetoothGattCharacteristic) {
            if (SdkHooks.beginPacket(DigitalKeyService.this, bluetoothGatt)) {
                try {
                    if (bluetoothGattCharacteristic.getUuid().equals(d.c.e)) {
                        byte[] value = bluetoothGattCharacteristic.getValue();
                        if (value.length > 0) {
                            MyLog.i(DigitalKeyService.this.b, "car  receive  hex :  " + HexUtils.encodeHexString(value));
                            DigitalKeyService.this.a(Intents.ACTION_BLE_READ_DATA, value);
                        }
                    } else if (bluetoothGattCharacteristic.getUuid().equals(d.c.b)) {
                        String strEncodeHexString = HexUtils.encodeHexString(bluetoothGattCharacteristic.getValue());
                        MyLog.i("UUID paring result receiver = " + strEncodeHexString);
                        if (TextUtils.equals(strEncodeHexString, "81")) {
                            DigitalKeyService.this.a(10);
                        } else if (TextUtils.equals(strEncodeHexString, StatusCenter.STATUS_CAR_CODE_6_0x20_HSM_ERROR_PAR)) {
                            DigitalKeyService.this.h();
                            DigitalKeyService.this.a(11);
                        } else if (TextUtils.equals(strEncodeHexString, "00")) {
                            DigitalKeyService.this.a(9);
                        }
                    }
                } finally {
                    SdkHooks.endPacket();
                }
            }
        }

        @Override // android.bluetooth.BluetoothGattCallback
        public void onCharacteristicRead(BluetoothGatt bluetoothGatt, BluetoothGattCharacteristic bluetoothGattCharacteristic, int i) {
            MyLog.d("onCharacteristicRead UUID : " + bluetoothGattCharacteristic.getUuid() + " , " + HexUtils.encodeHexString(bluetoothGattCharacteristic.getValue()));
        }

        @Override // android.bluetooth.BluetoothGattCallback
        public void onCharacteristicWrite(BluetoothGatt bluetoothGatt, BluetoothGattCharacteristic bluetoothGattCharacteristic, int i) {
            if (!bluetoothGattCharacteristic.getUuid().equals(d.c.d)) {
                bluetoothGattCharacteristic.getUuid().equals(d.c.e);
                return;
            }
            MyLog.d("onCharacteristicWrite UUID: " + bluetoothGattCharacteristic.getUuid() + " data : " + HexUtils.encodeHexStr(bluetoothGattCharacteristic.getValue()));
        }

        @Override // android.bluetooth.BluetoothGattCallback
        public void onConnectionStateChange(BluetoothGatt bluetoothGatt, int i, int i2) {
            if (SdkHooks.beginGattCallback(DigitalKeyService.this, bluetoothGatt, i, i2)) {
                if (i != 0) {
                    i2 = 0;
                }
                try {
                    MyLog.d(DigitalKeyService.this.b, "onConnectionStateChange status : " + i + "  newState : " + i2);
                    if (i2 == 2) {
                        if (!DigitalKeyService.this.w) {
                            DigitalKeyService digitalKeyService = DigitalKeyService.this;
                            digitalKeyService.w = digitalKeyService.g.discoverServices();
                            MyLog.e(DigitalKeyService.this.b, "discoverServices = " + DigitalKeyService.this.w);
                        }
                        DigitalKeyService digitalKeyService2 = DigitalKeyService.this;
                        digitalKeyService2.o = new CommandPool(digitalKeyService2, digitalKeyService2.g);
                        DigitalKeyService.this.a(2);
                        MyLog.i("ble status : connected ");
                    } else if (i2 == 0) {
                        DigitalKeyService.this.f();
                        boolean unused = DigitalKeyService.J = false;
                        DigitalKeyService.this.w = false;
                        DigitalKeyService.this.a(0);
                        MyLog.i("ble status : disconnected ");
                    } else if (i2 == 1) {
                        DigitalKeyService.this.a(1);
                        MyLog.i("ble status : connecting ");
                    } else if (i2 == 3) {
                        DigitalKeyService.this.a(3);
                        MyLog.i("ble status : disconnecting ");
                    }
                    if (DigitalKeyService.this.y) {
                        DigitalKeyService.this.a();
                    }
                } finally {
                    SdkHooks.endGattCallback();
                }
            }
        }

        @Override // android.bluetooth.BluetoothGattCallback
        public void onDescriptorWrite(BluetoothGatt bluetoothGatt, BluetoothGattDescriptor bluetoothGattDescriptor, int i) {
            if (SdkHooks.beginPacket(DigitalKeyService.this, bluetoothGatt)) {
                try {
                    MyLog.d("onDescriptorWrite descriptor = " + bluetoothGattDescriptor.getUuid() + " , " + Arrays.toString(bluetoothGattDescriptor.getValue()));
                    BluetoothGattCharacteristic characteristic = bluetoothGattDescriptor.getCharacteristic();
                    MyLog.d(" onDescriptorWrite - characteristic - uuid = " + characteristic.getUuid().toString());
                    if (characteristic.getUuid().equals(d.c.b)) {
                        MyLog.d(" paring notify set successful, then set car receive notify ");
                        if (DigitalKeyService.this.l != null) {
                            bluetoothGatt.setCharacteristicNotification(DigitalKeyService.this.l, true);
                            UUID uuid = d.c.f;
                            BluetoothGattDescriptor descriptor = DigitalKeyService.this.l.getDescriptor(uuid);
                            descriptor.setValue(BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE);
                            bluetoothGatt.writeDescriptor(descriptor);
                            MyLog.i("setting car receiver notify  " + uuid.toString());
                        }
                    } else if (characteristic.getUuid().equals(d.c.e)) {
                        MyLog.d("car receive notify set successful ");
                        a();
                        if (DigitalKeyService.K != null) {
                            DigitalKeyService.K.onReceivedCarNotify();
                        }
                    }
                } finally {
                    SdkHooks.endPacket();
                }
            }
        }

        @Override // android.bluetooth.BluetoothGattCallback
        public void onMtuChanged(BluetoothGatt bluetoothGatt, int i, int i2) {
            if (SdkHooks.beginPacket(DigitalKeyService.this, bluetoothGatt)) {
                try {
                    super.onMtuChanged(bluetoothGatt, i, i2);
                    MyLog.d("onMtuChanged - mtu = " + i + " , status = " + i2 + " mAuth:" + DigitalKeyService.J);
                    DigitalKeyService.this.a(bluetoothGatt, i2);
                } finally {
                    SdkHooks.endPacket();
                }
            }
        }

        @Override // android.bluetooth.BluetoothGattCallback
        public void onReadRemoteRssi(BluetoothGatt bluetoothGatt, int i, int i2) {
            SdkHooks.onReadRemoteRssi(DigitalKeyService.this, bluetoothGatt, i, i2);
        }

        @Override // android.bluetooth.BluetoothGattCallback
        public void onServicesDiscovered(BluetoothGatt bluetoothGatt, int i) {
            if (SdkHooks.beginPacket(DigitalKeyService.this, bluetoothGatt)) {
                try {
                    MyLog.d(DigitalKeyService.this.b, "onServicesDiscovered ");
                    if (DigitalKeyService.this.q != null) {
                        DigitalKeyService.this.q.e();
                    }
                } finally {
                    SdkHooks.endPacket();
                }
            }
        }

        public /* synthetic */ c(DigitalKeyService digitalKeyService, a aVar) {
            this();
        }
    }

    public class d extends ScanCallback {
        public d() {
        }

        @Override // android.bluetooth.le.ScanCallback
        public void onScanFailed(int i) {
            super.onScanFailed(i);
            MyLog.d("onScanFailed : " + i);
        }

        @Override // android.bluetooth.le.ScanCallback
        public void onScanResult(int i, ScanResult scanResult) {
            if (scanResult != null) {
                DigitalKeyService.this.i = true;
                String name = scanResult.getDevice().getName();
                if (!TextUtils.isEmpty(name)) {
                    MyLog.d("onScanResult DeviceName : " + name + " DeviceAddress : " + scanResult.getDevice().getAddress());
                }
                if (TextUtils.isEmpty(name)) {
                    return;
                }
                DigitalKeyService.this.a(7);
                String stringValue = SPUtils.getInstance().getStringValue(Constants.SP_CAR_VIN);
                MyLog.d(" LeScanCallback  vin " + stringValue);
                if (stringValue.length() == 17) {
                    stringValue = stringValue.substring(5);
                }
                MyLog.d(" LeScanCallback  onScanResult tempVin = " + stringValue);
                if (BleUtils.filterCarByVin(scanResult, stringValue)) {
                    DigitalKeyService.this.F = scanResult;
                    DigitalKeyService.this.G = stringValue;
                    DigitalKeyService.this.a(8);
                    MyLog.i("-----找到设备 " + DigitalKeyService.this.E.format(new Date()));
                    MyLog.d(" 检查是否绑定 ");
                    DigitalKeyService.this.m();
                    DigitalKeyService.this.h = scanResult.getDevice();
                    DigitalKeyService.this.h.getAddress();
                    if (DigitalKeyService.this.c.getBondedDevices().contains(DigitalKeyService.this.h)) {
                        DigitalKeyService.this.g();
                        MyLog.d("已绑定 ... ");
                        return;
                    }
                    DigitalKeyService.this.D = false;
                    MyLog.d("未绑定 start pair ");
                    if (!DigitalKeyService.this.x) {
                        DigitalKeyService.this.g();
                    } else {
                        MyLog.d("拉活场景  return");
                        DigitalKeyService.this.a(Intents.ACTION_BLE_KEY_PAIR_PULL_LIVE, "");
                    }
                }
            }
        }

        public /* synthetic */ d(DigitalKeyService digitalKeyService, a aVar) {
            this();
        }
    }

    public static /* synthetic */ int p(DigitalKeyService digitalKeyService) {
        int i = digitalKeyService.C;
        digitalKeyService.C = i + 1;
        return i;
    }

    public void a(int i) {
        SdkHooks.sendStatusEvent(this, i);
    }

    public final void a(String str, byte[] bArr) {
        SdkHooks.sendReadEvent(this, str, bArr);
    }

    @Override // android.app.Service
    public IBinder onBind(Intent intent) {
        return this.q;
    }

    @Override // android.app.Service
    public void onCreate() {
        super.onCreate();
        this.z = new Handler();
        a aVar = null;
        this.e = new d(this, aVar);
        this.f = new c(this, aVar);
        this.u = (SensorManager) getSystemService("sensor");
        this.v = new b();
        SensorManager sensorManager = this.u;
        if (sensorManager != null) {
            this.u.registerListener(this.v, sensorManager.getDefaultSensor(10), 3);
        }
        if (j()) {
            k();
        }
    }

    @Override // android.app.Service
    public void onDestroy() {
        super.onDestroy();
    }

    @Override // android.app.Service
    public void onRebind(Intent intent) {
        MyLog.d("onRebind");
        super.onRebind(intent);
    }

    @Override // android.app.Service
    public int onStartCommand(Intent intent, int i, int i2) {
        VdsAgent.onServiceStartCommand(this, intent, i, i2);
        MyLog.d("onStartCommand");
        return 1;
    }

    public class e extends Binder {
        public e() {
        }

        public void a(BleRequestBody bleRequestBody) {
            if (bleRequestBody == null || DigitalKeyService.this.o == null) {
                return;
            }
            NativeKeyDistanceStore.guardedPoolSend(DigitalKeyService.this.o, bleRequestBody, DigitalKeyService.this.m);
        }

        public final BluetoothLeAdvertiser b() {
            if (DigitalKeyService.this.r == null) {
                MyLog.d("advertiser is null, begin to init ");
                if (DigitalKeyService.this.c != null) {
                    DigitalKeyService digitalKeyService = DigitalKeyService.this;
                    digitalKeyService.r = digitalKeyService.c.getBluetoothLeAdvertiser();
                } else {
                    MyLog.e("advertiser and bluetoothAdapter is null ");
                }
            }
            return DigitalKeyService.this.r;
        }

        public DigitalKeyService c() {
            return DigitalKeyService.this;
        }

        public boolean d() {
            return DigitalKeyService.J;
        }

        public void e() {
            if (DigitalKeyService.this.g != null) {
                MyLog.i("set mtu = " + DigitalKeyService.this.g.requestMtu(Constants.MTU_SIZE));
            }
        }

        public void f() {
            DigitalKeyService.this.C = 0;
        }

        public void a(AdvertiseCallback advertiseCallback) {
            if (b() != null) {
                DigitalKeyService.this.r.stopAdvertising(advertiseCallback);
                MyLog.d("startAdvertiser  advertiseSettings:" + DigitalKeyService.this.s + " advertiseData:" + DigitalKeyService.this.t);
                DigitalKeyService.this.r.startAdvertising(DigitalKeyService.this.s, DigitalKeyService.this.t, advertiseCallback);
                return;
            }
            MyLog.e("advertiser is null ");
        }

        public void b(boolean z) {
            boolean unused = DigitalKeyService.J = z;
            MyLog.d(DigitalKeyService.this.b, "onAuthChanged()  mAuth:" + DigitalKeyService.J);
        }

        public void a(boolean z) {
            DigitalKeyService.this.y = false;
            DigitalKeyService.this.x = z;
            MyLog.d("connectBle()");
            DigitalKeyService.this.l();
        }

        public void a() {
            DigitalKeyService.this.y = true;
            MyLog.i("disconnectBle()");
            if (DigitalKeyService.this.i && DigitalKeyService.this.d != null && DigitalKeyService.this.e != null) {
                DigitalKeyService.this.m();
            }
            DigitalKeyService.this.a();
        }

        public void a(CallBack callBack) {
            CallBack unused = DigitalKeyService.K = callBack;
        }

        public void a(BluetoothDevice bluetoothDevice) {
            DigitalKeyService.this.y = false;
            MyLog.d(GsonUtil.object2Json(bluetoothDevice));
            if (bluetoothDevice != null) {
                MyLog.d("connectBle");
                DigitalKeyService.this.h = bluetoothDevice;
                DigitalKeyService.this.g();
            }
        }
    }

    public final void f() {
        MyLog.i("close gatt");
        BluetoothGatt bluetoothGatt = this.g;
        if (bluetoothGatt == null) {
            return;
        }
        a(bluetoothGatt);
        this.g.close();
        this.g = null;
        this.w = false;
    }

    public final int g() {
        SdkHooks.lockCallbacks();
        try {
            SdkHooks.beginAttempt(this);
            MyLog.i(this.b, "connectToGatt() ");
            if (this.h == null) {
                MyLog.i(this.b, "connectToGatt()   targetDevice is null");
                return 0;
            }
            String str = this.b;
            StringBuilder sb = new StringBuilder();
            sb.append("gatt == null ? ");
            sb.append(this.g == null);
            MyLog.i(str, sb.toString());
            BluetoothGatt bluetoothGatt = this.g;
            if (bluetoothGatt != null) {
                bluetoothGatt.close();
            }
            this.g = null;
            this.w = false;
            SdkHooks.connectGatt(this, this.h, true, this.f);
            MyLog.i(this.b, "connectToGatt ...   " + this.h.getName());
            return 1;
        } finally {
            SdkHooks.unlockCallbacks();
        }
    }

    public void h() {
        if (TextUtils.isEmpty(this.G) || this.F == null) {
            return;
        }
        int iGeneratePairCode = AlgorithmUtil.generatePairCode(a(this.F), AlgorithmUtil.generateDF(this.G));
        MyLog.d("配对码 通知app " + iGeneratePairCode);
        a(Intents.ACTION_BLE_KEY_PAIR, String.valueOf(iGeneratePairCode));
    }

    public DigitalKeyConfig i() {
        DigitalKeyConfig digitalKeyConfig = this.B;
        if (digitalKeyConfig != null) {
            return digitalKeyConfig;
        }
        String stringValue = SPUtils.getInstance().getStringValue(Constants.SP_DIGITAL_KEY_CONFIG);
        return TextUtils.isEmpty(stringValue) ? new DigitalKeyConfig() : (DigitalKeyConfig) new Gson().fromJson(stringValue, DigitalKeyConfig.class);
    }

    public boolean j() {
        BluetoothAdapter adapter = ((BluetoothManager) getSystemService("bluetooth")).getAdapter();
        this.c = adapter;
        this.r = adapter.getBluetoothLeAdvertiser();
        BluetoothAdapter bluetoothAdapter = this.c;
        return (bluetoothAdapter == null || bluetoothAdapter.getState() == 10) ? false : true;
    }

    public boolean k() {
        BluetoothLeScanner bluetoothLeScanner = this.c.getBluetoothLeScanner();
        this.d = bluetoothLeScanner;
        return bluetoothLeScanner != null;
    }

    public void l() {
        Runnable runnable;
        if (this.d == null) {
            if (k()) {
                l();
                return;
            }
            return;
        }
        new ArrayList().add(new ScanFilter.Builder().setServiceUuid(new ParcelUuid(d.c.c)).build());
        if (this.i) {
            MyLog.d(this.b, "startLeScan()  scanning:" + this.i + " begin stopScan ");
            this.i = false;
            this.d.stopScan(this.e);
        }
        SdkHooks.startScan(this.d, this.e);
        this.i = true;
        MyLog.d(this.b, "start scan, state:" + this.i);
        long j = i().scanTime;
        Handler handler = this.z;
        if (handler != null && (runnable = this.A) != null) {
            handler.removeCallbacks(runnable);
        }
        this.z.postDelayed(this.A, j);
    }

    public final void m() {
        MyLog.d("prepare to stopScan");
        BluetoothLeScanner bluetoothLeScanner = this.d;
        if (bluetoothLeScanner != null) {
            try {
                bluetoothLeScanner.stopScan(this.e);
            } catch (Exception unused) {
            }
        }
        n();
        this.i = false;
    }

    public final void n() {
        Runnable runnable;
        Handler handler = this.z;
        if (handler == null || (runnable = this.A) == null) {
            return;
        }
        handler.removeCallbacks(runnable);
    }

    public final AdvertiseData d() {
        return new AdvertiseData.Builder().addServiceUuid(new ParcelUuid(d.c.d)).setIncludeDeviceName(true).build();
    }

    public final AdvertiseSettings e() {
        return new AdvertiseSettings.Builder().setAdvertiseMode(2).setTxPowerLevel(3).setTimeout(0).build();
    }

    public final byte[] a(ScanResult scanResult) {
        byte[] bArr = new byte[1];
        try {
            if (!TextUtils.isEmpty(scanResult.getDevice().getName())) {
                List listC = d.b.c(HexUtils.encodeHexString(scanResult.getScanRecord().getBytes()));
                if (!listC.isEmpty()) {
                    for (int i = 0; i < listC.size(); i++) {
                        e.c cVar = (e.c) listC.get(i);
                        if (cVar != null && cVar.c() == -1) {
                            String strA = cVar.a();
                            if (strA.length() == 10) {
                                String strSubstring = strA.substring(0, 8);
                                MyLog.d("车端随机数rnd:" + strSubstring);
                                return HexUtils.hexStringToBytes(strSubstring);
                            }
                        }
                    }
                }
            }
        } catch (Exception e2) {
            MyLog.e("getBroadcastRandom()  " + e2.getMessage());
        }
        return bArr;
    }

    public final void a(String str, String str2) {
        Intent intent = new Intent();
        this.j = intent;
        intent.setAction(str);
        this.j.putExtra(str, str2);
        this.p.sendBroadcast(this.j);
    }

    public final void a(BluetoothGatt bluetoothGatt) {
        if (bluetoothGatt != null) {
            MyLog.d("bluetoothGatt refresh : " + ((Boolean) ReflectUtils.reflect(bluetoothGatt).method("refresh").get()).booleanValue());
        }
    }

    public final void a(String str, boolean z) {
        Intent intent = new Intent();
        this.j = intent;
        intent.setAction(str);
        this.j.putExtra(str, z);
        this.p.sendBroadcast(this.j);
    }

    public final void a() {
        try {
            if (this.g != null) {
                DigitalKeySDK.getInstance().sendCmd(CommandCenter.getInstance().createAppStatsNotifyCmd(ControlCmdType.APP_BLE_DISCONNECT));
                this.g.disconnect();
            }
        } catch (Exception e2) {
            MyLog.d(e2.getMessage());
        }
    }

    public final void a(BluetoothGatt bluetoothGatt, int i) {
        List<BluetoothGattService> services = bluetoothGatt.getServices();
        if (services != null) {
            MyLog.i("onServicesDiscovered num: " + services.size());
        }
        if (i == 0) {
            for (BluetoothGattService bluetoothGattService : services) {
                MyLog.d("hello onServicesDiscovered service: " + bluetoothGattService.getUuid());
                for (BluetoothGattCharacteristic bluetoothGattCharacteristic : bluetoothGattService.getCharacteristics()) {
                    MyLog.d(" charac uuid = " + bluetoothGattCharacteristic.getUuid());
                    if (bluetoothGattCharacteristic.getUuid().equals(d.c.e)) {
                        this.l = bluetoothGattCharacteristic;
                    } else if (bluetoothGattCharacteristic.getUuid().equals(d.c.d)) {
                        this.m = bluetoothGattCharacteristic;
                    } else if (bluetoothGattCharacteristic.getUuid().equals(d.c.b)) {
                        this.n = bluetoothGattCharacteristic;
                        bluetoothGatt.setCharacteristicNotification(bluetoothGattCharacteristic, true);
                        UUID uuid = d.c.f;
                        BluetoothGattDescriptor descriptor = this.n.getDescriptor(uuid);
                        descriptor.setValue(BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE);
                        bluetoothGatt.writeDescriptor(descriptor);
                        MyLog.i("setting paring notify  " + uuid.toString());
                    }
                }
            }
        }
    }
}
