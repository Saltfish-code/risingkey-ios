package com.uaes.key;

import android.bluetooth.BluetoothDevice;
import android.bluetooth.le.AdvertiseCallback;
import android.bluetooth.le.AdvertiseSettings;
import android.bluetooth.le.ScanFilter;
import android.content.BroadcastReceiver;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.ServiceConnection;
import android.os.Build;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;
import android.os.Message;
import android.os.ParcelUuid;
import android.os.RemoteException;
import android.text.TextUtils;
import android.util.Log;
import com.bangcle.everisk100.core.DoCrypto;
import com.bangcle.everisk100.core.OfflineCallBack;
import com.bangcle.everisk100.core.OfflineType;
import com.bangcle.everisk100.core.RiskStubAPI;
import com.blankj.utilcode.util.CollectionUtils;
import com.fanzi.ble.ForegroundReconnect;
import com.fanzi.ble.NativeKeyDistanceStore;
import com.fanzi.ble.SdkHooks;
import com.google.gson.Gson;
import com.growingio.android.sdk.autoburry.VdsAgent;
import com.huawei.wallet.ble.service.BleProcedureStatus;
import com.huawei.wallet.ble.service.BleStateResponse;
import com.huawei.wallet.ble.service.CommandResponse;
import com.huawei.wallet.ble.service.IBleWalletListener;
import com.huawei.wallet.ble.service.IBleWalletService;
import com.networkbench.agent.impl.instrumentation.NBSInstrumented;
import com.networkbench.agent.impl.instrumentation.NBSRunnableInspect;
import com.uaes.key.bean.BleCmdRequestTimeoutRetryBean;
import com.uaes.key.bean.BleStabilityBean;
import com.uaes.key.bean.BleStabilityTestPacketsBean;
import com.uaes.key.bean.ControlCmdType;
import com.uaes.key.bean.GattErrorCode;
import com.uaes.key.bean.KeyObject;
import com.uaes.key.bean.PhoneType;
import com.uaes.key.bean.RTCTimeSyncWrapperBean;
import com.uaes.key.bean.Response;
import com.uaes.key.ble.DigitalKeyService;
import com.uaes.key.ble.base.carlog.TlvMessageCarLog;
import com.uaes.key.ble.base.request.BleRequestBody;
import com.uaes.key.callback.AuthStatusCallback;
import com.uaes.key.callback.BleStabilityCallBack;
import com.uaes.key.callback.CallBack;
import com.uaes.key.callback.CommonCallBack;
import com.uaes.key.callback.PullLiveCallback;
import com.uaes.key.callback.QueryKeyCallback;
import com.uaes.key.config.DKConfigManager;
import com.uaes.key.config.DigitalKeyConfig;
import com.uaes.key.constant.Constants;
import com.uaes.key.constant.Intents;
import com.uaes.key.core.CommandCenter;
import com.uaes.key.core.StatusCenter;
import com.uaes.key.core.daemon.DaemonConfigBean;
import com.uaes.key.core.daemon.FixedThreadPool;
import com.uaes.key.core.daemon.PullLiveManager;
import com.uaes.key.core.daemon.VivoBleConfig;
import com.uaes.key.core.daemon.huawei.WalletAidlCallback;
import com.uaes.key.core.daemon.huawei.WalletBleManager;
import com.uaes.key.data.json.ActiveKeyJson;
import com.uaes.key.data.json.AuxiliaryInfoJson;
import com.uaes.key.data.json.KRJson;
import com.uaes.key.data.json.UdidJson;
import com.uaes.key.data.json.WhiteResponse;
import com.uaes.key.data.room.dao.DigitalKeyDao;
import com.uaes.key.data.room.entity.DigitalKeyEntity;
import com.uaes.key.utils.AESUtils;
import com.uaes.key.utils.BleUtils;
import com.uaes.key.utils.ByteUtil;
import com.uaes.key.utils.CheckUtils;
import com.uaes.key.utils.GsonUtil;
import com.uaes.key.utils.HexUtils;
import com.uaes.key.utils.PhoneUtils;
import com.uaes.key.utils.RomUtil;
import com.uaes.key.utils.SPUtils;
import com.uaes.z_one.pub.Callback;
import com.uaes.z_one.pub.ErrorCode;
import com.uaes.z_one.pub.WhiteCallBack;
import com.uaes.z_one.pub.WholeCallback;
import com.uaes.z_one.pub.park.AIParkReq;
import com.uaes.z_one.pub.park.ParkResult;
import com.uaes.z_one.utils.MyLog;
import com.uc.webview.export.extension.UCCore;
import com.vivo.car.networking.sdk.nearby.api.VivoAuthorizationUtils;
import com.vivo.car.networking.sdk.nearby.api.ble.BleConfig;
import io.reactivex.Observable;
import io.reactivex.ObservableEmitter;
import io.reactivex.ObservableOnSubscribe;
import io.reactivex.Single;
import io.reactivex.SingleObserver;
import io.reactivex.android.schedulers.AndroidSchedulers;
import io.reactivex.disposables.Disposable;
import io.reactivex.functions.Action;
import io.reactivex.functions.Consumer;
import io.reactivex.functions.Function;
import io.reactivex.functions.Predicate;
import io.reactivex.schedulers.Schedulers;
import java.util.HashMap;
import java.util.Iterator;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.concurrent.TimeUnit;
import org.apache.commons.lang3.ArrayUtils;
import org.apache.commons.lang3.StringUtils;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class DigitalKeySDK {
    private static final String TAG = "DigitalKeySDK";
    private static CallBack callBack;
    public static volatile boolean initSuccess;
    private static DigitalKeySDK instance;
    public static boolean mIsQa;
    public static DigitalKeyService.e mService;
    private static PullLiveCallback pullLiveCallback;
    private String bleNum;
    private BleRequestBody bleRequestBody;
    private BleStabilityCallBack bleStabilityCallBack;
    private int bleStabilityInterval;
    public int bleStatus;
    private int carRequestCount;
    private int carResponseCount;
    private int connectCount;
    private int connectedCount;
    private Context ctx;
    private String currentControlCmdType;
    public Disposable disposable;
    public Disposable heartDisposable;
    private volatile boolean isBluetoothPaired;
    private boolean isInit;
    private volatile boolean isReceivedCarNotify;
    public byte[] k2;
    private String ksTemp;
    private String mCardAtc;
    private DigitalKeyConfig mDigitalKeyConfig;
    private Handler mHandler;
    private boolean mHasAuthSuccess;
    private WholeCallback mWholeCallback;
    private int phoneRequestCount;
    private int phoneResponseCount;
    private PhoneType phoneType;
    public byte[] prnd;
    private PullLiveManager pullLiveManager;
    private String rke_rnd;
    private String sTemp;
    private int timeCount;
    public byte[] vrnd;
    private WalletBleManager walletBleManager;
    private WhiteCallBack whiteCallBack;
    private final String EXTRA_CALIBRATION_TYPE = StatusCenter.STATUS_CAR_CODE_6_0x04_RET_KPRE;
    public byte[] cardiv = new byte[16];
    private final ServiceConnection conn = new k();
    private BleStabilityTestPacketsBean mPhoneBleStabilityTestPackets = new BleStabilityTestPacketsBean();
    private BleStabilityTestPacketsBean mCarBleStabilityTestPackets = new BleStabilityTestPacketsBean();
    private KRJson krTemp = new KRJson();
    private AuxiliaryInfoJson auxiliaryInfoTemp = new AuxiliaryInfoJson();
    private boolean isBleStabilityTest = false;
    private String mMac = "";
    private long requestCount = 0;
    private boolean signRequest = true;
    private Observable<Long> signRequestObservable = Observable.interval(1, TimeUnit.SECONDS).takeWhile(new a0()).doOnNext(new z()).subscribeOn(Schedulers.io()).observeOn(Schedulers.io()).doFinally(new v());
    private final IBleWalletListener bleWalletListener = new b0();
    private final Handler.Callback handlerCallback = new c0();
    private HashMap<Integer, Callback> mCallBackHashMap = new HashMap<>();
    private OfflineCallBack whiteCallBackInner = new d0();
    private int mCurrentCallbackType = -1;
    private AdvertiseCallback mAdvertiseCallback = new e0();
    private String rtcRnd = "";
    private int rtcType = 1;
    public WalletAidlCallback mWalletAidlCallback = new f0();
    public Runnable mTestStabilityRunnable = new a();
    public BroadcastReceiver receiver = new b();
    private final DigitalKeyDao keyDao = null;

    public class NotifyEventTypeRecevier extends BroadcastReceiver {
        public NotifyEventTypeRecevier() {
        }

        @Override // android.content.BroadcastReceiver
        public void onReceive(Context context, Intent intent) {
            VdsAgent.onBroadcastReceiver(this, context, intent);
            String stringExtra = intent.getStringExtra("passNumber");
            String stringExtra2 = intent.getStringExtra("eventType");
            int intExtra = intent.getIntExtra("eventResult", -1);
            DigitalKeySDK.callBack.huaweiWalletNotify(stringExtra, stringExtra2, intExtra);
            MyLog.d(" huawei wallet notify passNumber=" + stringExtra + " , eventType = " + stringExtra2 + " ,eventResult = " + intExtra);
        }
    }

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
            if (DigitalKeySDK.this.isBleStabilityTest) {
                DigitalKeySDK.this.sendStartBle();
            }
            NBSRunnableInspect nBSRunnableInspect2 = this.nbsHandler;
            if (nBSRunnableInspect2 != null) {
                nBSRunnableInspect2.sufRunMethod();
            }
        }
    }

    public class a0 implements Predicate<Long> {
        public a0() {
        }

        /* JADX INFO: renamed from: a, reason: merged with bridge method [inline-methods] */
        public boolean test(Long l) throws Exception {
            return DigitalKeySDK.this.signRequest;
        }
    }

    public class b extends BroadcastReceiver {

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
                if (DigitalKeySDK.this.isBleStabilityTest) {
                    DigitalKeySDK digitalKeySDK = DigitalKeySDK.this;
                    digitalKeySDK.connectBle(digitalKeySDK.phoneType, false);
                }
                NBSRunnableInspect nBSRunnableInspect2 = this.nbsHandler;
                if (nBSRunnableInspect2 != null) {
                    nBSRunnableInspect2.sufRunMethod();
                }
            }
        }

        public b() {
        }

        /* JADX WARN: Can't fix incorrect switch cases order, some code will duplicate */
        @Override // android.content.BroadcastReceiver
        public void onReceive(Context context, Intent intent) {
            SdkHooks.lockCallbacks();
            try {
                VdsAgent.onBroadcastReceiver(this, context, intent);
                String action = intent.getAction();
                action.hashCode();
                action.hashCode();
                switch (action) {
                    case "com.saic.ACTION_BLE_STATUS":
                        if (SdkHooks.acceptStatusEvent(intent)) {
                            int intExtra = intent.getIntExtra(Intents.ACTION_BLE_STATUS, 0);
                            Callback callback = (Callback) DigitalKeySDK.this.mCallBackHashMap.get(10);
                            if (intExtra == 0) {
                                if (callback != null) {
                                    callback.onFail("disconnected");
                                }
                            } else if (intExtra == 2) {
                                if (callback != null) {
                                    callback.onSuccess("connected");
                                }
                            } else if (intExtra == 9) {
                                DigitalKeySDK.this.mWholeCallback.onPairFailed();
                            }
                            MyLog.i("receiver ble status  =  " + intExtra);
                            DigitalKeySDK.this.bleStatus = intExtra;
                            if (intExtra == 0) {
                                MyLog.i(" STATE_DISCONNECTED  isBleStabilityTest:" + DigitalKeySDK.this.isBleStabilityTest);
                                DigitalKeySDK.this.mHasAuthSuccess = false;
                                if (DigitalKeySDK.this.isBleStabilityTest) {
                                    MyLog.i(" STATE_DISCONNECTED  延迟15s开始稳定性测试");
                                    DigitalKeySDK.this.mHandler.removeMessages(2);
                                    DigitalKeySDK.this.mHandler.removeCallbacks(DigitalKeySDK.this.mTestStabilityRunnable);
                                    DigitalKeySDK.this.mHandler.postDelayed(DigitalKeySDK.this.mTestStabilityRunnable, 15000L);
                                }
                            }
                            if (DigitalKeySDK.callBack != null) {
                                DigitalKeySDK.callBack.bleStatus(DigitalKeySDK.this.bleStatus);
                            }
                        }
                        SdkHooks.unlockCallbacks();
                        return;
                    case "com.saic.ACTION_BLE_READ_DATA":
                        if (SdkHooks.acceptReadEvent(intent)) {
                            DigitalKeySDK.this.handleBleResponse(intent.getByteArrayExtra(Intents.ACTION_BLE_READ_DATA));
                        }
                        SdkHooks.unlockCallbacks();
                        return;
                    case "android.bluetooth.adapter.action.STATE_CHANGED":
                        switch (intent.getIntExtra("android.bluetooth.adapter.extra.STATE", 0)) {
                            case 10:
                                if (DigitalKeySDK.callBack != null) {
                                    DigitalKeySDK.callBack.bleAction(1);
                                }
                                MyLog.d("蓝牙已经关闭");
                                if (DigitalKeySDK.this.mHandler != null) {
                                    DigitalKeySDK.this.mHandler.sendMessage(Message.obtain(DigitalKeySDK.this.mHandler, 4));
                                }
                                break;
                            case 11:
                                MyLog.d("蓝牙正在打开");
                                if (DigitalKeySDK.callBack != null) {
                                    DigitalKeySDK.callBack.bleAction(3);
                                }
                                break;
                            case 12:
                                MyLog.d("蓝牙已经打开");
                                if (DigitalKeySDK.callBack != null) {
                                    DigitalKeySDK.callBack.bleAction(4);
                                }
                                break;
                            case 13:
                                MyLog.d("蓝牙正在关闭");
                                if (DigitalKeySDK.callBack != null) {
                                    DigitalKeySDK.callBack.bleAction(2);
                                }
                                break;
                        }
                        SdkHooks.unlockCallbacks();
                        return;
                    case "android.bluetooth.device.action.PAIRING_REQUEST":
                        DigitalKeySDK.this.bleStatus = 4;
                        if (DigitalKeySDK.callBack != null) {
                            DigitalKeySDK.callBack.bleStatus(DigitalKeySDK.this.bleStatus);
                        }
                        MyLog.i(" ACTION_PAIRING_REQUEST =  " + intent.getIntExtra("android.bluetooth.device.extra.PAIRING_VARIANT", -1));
                        SdkHooks.unlockCallbacks();
                        return;
                    case "com.saic.ACTION_BLE_GATT_CONNECT_TIMEOUT ":
                        MyLog.d(DigitalKeySDK.TAG, "ACTION_BLE_GATT_CONNECT_TIMEOUT");
                        DigitalKeySDK.callBack.gattConnectError();
                        SdkHooks.unlockCallbacks();
                        return;
                    case "com.saic.ACTION_BLE_KEY_PAIR_PULL_LIVE":
                        MyLog.d(" 拉活场景下 本地蓝牙配对记录删除了 , 通知 App  ");
                        if (DigitalKeySDK.callBack != null) {
                            DigitalKeySDK.callBack.pullLiveNoPair();
                        }
                        SdkHooks.unlockCallbacks();
                        return;
                    case "com.saic.ACTION_BLE_SCAN_TIMEOUT":
                        DigitalKeySDK.callBack.scanTimeOut();
                        if (DigitalKeySDK.this.isBleStabilityTest) {
                            MyLog.d(DigitalKeySDK.TAG, "稳定性测试中，未扫描到设备，15s重新尝试连接");
                            DigitalKeySDK.this.mHandler.postDelayed(new a(), 15000L);
                        }
                        SdkHooks.unlockCallbacks();
                        return;
                    case "com.saic.ACTION_BLE_KEY_PAIR":
                        String stringExtra = intent.getStringExtra(Intents.ACTION_BLE_KEY_PAIR);
                        MyLog.i(DigitalKeySDK.TAG, "notify app paringCode = " + stringExtra);
                        if (DigitalKeySDK.this.mWholeCallback != null) {
                            DigitalKeySDK.this.mWholeCallback.pairingCode(stringExtra);
                        }
                        SdkHooks.unlockCallbacks();
                        return;
                    case "android.bluetooth.device.action.BOND_STATE_CHANGED":
                        BluetoothDevice bluetoothDevice = (BluetoothDevice) intent.getParcelableExtra("android.bluetooth.device.extra.DEVICE");
                        try {
                            MyLog.d(" BluetoothDevice.ACTION_BOND_STATE_CHANGED EXTRA_BOND_STATE value = " + intent.getIntExtra("android.bluetooth.device.extra.BOND_STATE", Integer.MIN_VALUE));
                        } catch (Exception e) {
                            MyLog.e(" paring broadCast receiver exception : " + e.getMessage());
                        }
                        if (bluetoothDevice.getBondState() == 11) {
                            MyLog.i("蓝牙配对状态 绑定中(BOND_BONDING)  ");
                            DigitalKeySDK.this.bleStatus = 4;
                            DigitalKeySDK.callBack.bleStatus(DigitalKeySDK.this.bleStatus);
                        } else if (bluetoothDevice.getBondState() == 12) {
                            MyLog.i("蓝牙配对状态 绑定成功(BOND_BONDED)  ");
                            SPUtils.getInstance().setStringValue(Constants.SP_BONDED_DEVICE_MAC, bluetoothDevice.getAddress());
                            DigitalKeySDK.this.bleStatus = 5;
                            DigitalKeySDK.callBack.bleStatus(DigitalKeySDK.this.bleStatus);
                        } else if (bluetoothDevice.getBondState() == 10) {
                            MyLog.i("蓝牙配对状态 未配对(BOND_NONE)  ");
                            DigitalKeyService.e eVar = DigitalKeySDK.mService;
                            DigitalKeySDK.this.bleStatus = 6;
                            DigitalKeySDK.callBack.bleStatus(DigitalKeySDK.this.bleStatus);
                        }
                        SdkHooks.unlockCallbacks();
                        return;
                    default:
                        SdkHooks.unlockCallbacks();
                        return;
                }
            } catch (Throwable th) {
                SdkHooks.unlockCallbacks();
                throw th;
            }
            SdkHooks.unlockCallbacks();
            throw th;
        }
    }

    public class b0 extends IBleWalletListener.Stub {
        public b0() {
        }

        public void notifyBluetoothStatus(String str, int i) throws RemoteException {
            MyLog.d("huawei notifyBluetoothStatus" + i);
            DigitalKeySDK.this.bleStatus = BleUtils.convertWalletBleStatus2DigitalKey(i);
            if (DigitalKeySDK.this.mWholeCallback != null) {
                DigitalKeySDK.this.mWholeCallback.bleStatus(DigitalKeySDK.this.bleStatus);
            }
        }

        public String notifyCommand(String str, String str2) throws RemoteException {
            MyLog.d("huawei notifyCommand" + str2);
            e.b bVarA = e.b.a(str2);
            if (bVarA == null) {
                DigitalKeySDK.this.mHandler.removeMessages(1, DigitalKeySDK.this.currentControlCmdType);
                MyLog.e("wallet  onListener response fail: " + str2);
                Response responseGenerateResponseByPhoneStatusCode = StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0xCD);
                responseGenerateResponseByPhoneStatusCode.data = str2;
                DigitalKeySDK.this.mWholeCallback.cmdResult(responseGenerateResponseByPhoneStatusCode);
                return "OK";
            }
            String strB = bVarA.b();
            String strA = bVarA.a();
            String strC = bVarA.c();
            g.d dVar = new g.d();
            dVar.a(strC);
            g.b bVar = new g.b();
            bVar.a(dVar);
            if (strB.equals(StatusCenter.STATUS_CAR_CODE_6_0x03_RET_REQ_COMMAND) && strA.equals(StatusCenter.STATUS_CAR_CODE_6_0x03_RET_REQ_COMMAND)) {
                DigitalKeySDK.this.handleMsgId03CommandId03(str, strC);
                return "OK";
            }
            if (strB.equals(StatusCenter.STATUS_CAR_CODE_6_0x03_RET_REQ_COMMAND) && strA.equals(StatusCenter.STATUS_CAR_CODE_6_0x02_RET_REQ_MESSAGE)) {
                DigitalKeySDK.this.handleMsgId03CommandId02(str, strC, Boolean.TRUE);
                return "OK";
            }
            if (!strB.equals(StatusCenter.STATUS_CAR_CODE_6_0x02_RET_REQ_MESSAGE)) {
                if (!strB.equals("80")) {
                    return "OK";
                }
                if (strA.equals("80")) {
                    DigitalKeySDK.this.handleMsgId80CommandId80(bVar);
                    return "OK";
                }
                if (!strA.equals("81")) {
                    return "OK";
                }
                DigitalKeySDK.this.handleMsgId80CommandId81(bVar);
                return "OK";
            }
            if (strA.equals(StatusCenter.STATUS_CAR_CODE_6_0x04_RET_KPRE)) {
                DigitalKeySDK.this.handleMsgId02CommandId04(strC, true);
                return "OK";
            }
            if (strA.equals(StatusCenter.STATUS_CAR_CODE_6_0x06_RET_ERR_FORMAT)) {
                DigitalKeySDK.this.handleMsgId02CommandId06(dVar);
                return "OK";
            }
            if (strA.equals(StatusCenter.STATUS_CAR_CODE_6_0x03_RET_REQ_COMMAND)) {
                DigitalKeySDK.this.handleMsgId02CommandId03(strC, false);
                return "OK";
            }
            if (strA.equals(StatusCenter.STATUS_CAR_CODE_6_0x01_RET_CMD_FAIL)) {
                DigitalKeySDK.this.handleMsgId02CommandId01(bVar);
                return "OK";
            }
            if (strA.equals(StatusCenter.STATUS_CAR_CODE_6_0x05_RET_BUSY)) {
                DigitalKeySDK.this.handleMsgId02CommandId05(bVar);
                return "OK";
            }
            if (strA.equals(StatusCenter.STATUS_CAR_CODE_6_0x0A_RET_WAITING)) {
                DigitalKeySDK.this.handleMsgId02CommandId0A(bVar);
                return "OK";
            }
            MyLog.e("不支持该Command的请求");
            DigitalKeySDK.callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x03));
            return "OK";
        }

        public void notifyProcedureStatus(String str, BleProcedureStatus bleProcedureStatus) throws RemoteException {
            MyLog.d("huawei notifyProcedureStatus" + bleProcedureStatus.toString());
            if (DigitalKeySDK.this.mWholeCallback != null) {
                DigitalKeySDK.this.mWholeCallback.onICCEProcedureStatusNotify(str, bleProcedureStatus);
            }
        }
    }

    public class c implements SingleObserver<Integer> {
        public final /* synthetic */ String a;

        public class a implements AuthStatusCallback {
            public a() {
            }

            @Override // com.uaes.key.callback.AuthStatusCallback
            public void onSuccess(boolean z) {
                MyLog.d("huawei ICCE手机，连接AIDL服务成功,获取认证状态为：" + z);
                if (DigitalKeySDK.this.mWholeCallback != null) {
                    DigitalKeySDK.this.mWholeCallback.onAuthStatusChanged(z);
                    DigitalKeySDK.this.mWholeCallback.onWalletInit(DigitalKeySDK.this.walletBleManager);
                }
                DigitalKeyService.e eVar = DigitalKeySDK.mService;
                if (eVar != null) {
                    eVar.b(z);
                }
            }
        }

        public c(String str) {
            this.a = str;
        }

        /* JADX INFO: renamed from: a, reason: merged with bridge method [inline-methods] */
        public void onSuccess(Integer num) {
            if (DigitalKeySDK.this.walletBleManager == null) {
                DigitalKeySDK digitalKeySDK = DigitalKeySDK.this;
                digitalKeySDK.walletBleManager = new WalletBleManager(digitalKeySDK.ctx, DigitalKeySDK.this.bleWalletListener, DigitalKeySDK.this.mWalletAidlCallback, this.a);
            } else {
                if (TextUtils.isEmpty(this.a)) {
                    return;
                }
                DigitalKeySDK.this.walletBleManager.setMac(this.a);
                DigitalKeySDK.this.getAuthStatus(new a(), DigitalKeySDK.this.mMac);
            }
        }

        public void onError(Throwable th) {
            MyLog.e(" connectWalletAidl  onError () " + th.getMessage());
        }

        public void onSubscribe(Disposable disposable) {
        }
    }

    public class c0 implements Handler.Callback {
        public c0() {
        }

        @Override // android.os.Handler.Callback
        public boolean handleMessage(Message message) {
            int i = message.what;
            if (i != 1) {
                if (i != 2) {
                    if (i != 3) {
                        if (i != 4) {
                            BleCmdRequestTimeoutRetryBean bleCmdRequestTimeoutRetryBean = (BleCmdRequestTimeoutRetryBean) message.obj;
                            bleCmdRequestTimeoutRetryBean.curRetryTime++;
                            byte bE = bleCmdRequestTimeoutRetryBean.body.e();
                            byte b = bleCmdRequestTimeoutRetryBean.body.b();
                            String strA = bleCmdRequestTimeoutRetryBean.body.f().a();
                            String strByteToHex = ByteUtil.byteToHex(bE);
                            String strByteToHex2 = ByteUtil.byteToHex(b);
                            int i2 = bleCmdRequestTimeoutRetryBean.curRetryTime;
                            if (i2 > bleCmdRequestTimeoutRetryBean.maxRetryTime) {
                                String str = String.format("request cmd[%s%s%s] The maximum number of retries has been exceeded！", strByteToHex, strByteToHex2, strA);
                                MyLog.e(str);
                                StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0xCF, str);
                                DigitalKeySDK.this.handleBlueCmdTimeOut(bE, b, str);
                            } else {
                                String str2 = String.format(Locale.CHINA, "request cmd[%s%s%s] retry time %d", strByteToHex, strByteToHex2, strA, Integer.valueOf(i2));
                                MyLog.e(str2);
                                DigitalKeySDK.callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x09, str2));
                                DigitalKeySDK.this.sendCmd(bleCmdRequestTimeoutRetryBean.body, bleCmdRequestTimeoutRetryBean);
                            }
                        } else {
                            if (DigitalKeySDK.callBack != null) {
                                DigitalKeySDK.callBack.onHeartBeatDataReceived(null, StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0xCC));
                            }
                            DigitalKeySDK.this.disconnectBle();
                        }
                    } else if (DigitalKeySDK.this.timeCount > 0) {
                        DigitalKeySDK.access$1910(DigitalKeySDK.this);
                        DigitalKeySDK.this.mHandler.sendMessageDelayed(Message.obtain(DigitalKeySDK.this.mHandler, 3, Integer.valueOf(DigitalKeySDK.this.timeCount)), 1000L);
                    } else {
                        DigitalKeySDK.this.sendStopBle();
                    }
                } else if (DigitalKeySDK.this.isBleStabilityTest) {
                    DigitalKeySDK.this.mPhoneBleStabilityTestPackets = (BleStabilityTestPacketsBean) message.obj;
                    String strIncreaseHex = HexUtils.increaseHex(DigitalKeySDK.this.mPhoneBleStabilityTestPackets.packetCount);
                    DigitalKeySDK.this.mPhoneBleStabilityTestPackets.packetCount = strIncreaseHex;
                    String strIncreaseHex2 = HexUtils.increaseHex(DigitalKeySDK.this.mPhoneBleStabilityTestPackets.serialNumber);
                    DigitalKeySDK.this.mPhoneBleStabilityTestPackets.serialNumber = strIncreaseHex2;
                    MyLog.e(String.format("request cmd[%s%s%s] send serialNumber %s packetCount=%s", ByteUtil.byteToHex(DigitalKeySDK.this.mPhoneBleStabilityTestPackets.body.e()), ByteUtil.byteToHex(DigitalKeySDK.this.mPhoneBleStabilityTestPackets.body.b()), DigitalKeySDK.this.mPhoneBleStabilityTestPackets.body.f().a(), strIncreaseHex2, strIncreaseHex));
                    DigitalKeySDK.this.sendCmd(CommandCenter.getInstance().createBluetoothStabilityTestPacketsCmd(DigitalKeySDK.this.mPhoneBleStabilityTestPackets.serialNumber));
                    DigitalKeySDK.this.mHandler.sendMessageDelayed(Message.obtain(DigitalKeySDK.this.mHandler, 2, DigitalKeySDK.this.mPhoneBleStabilityTestPackets), DigitalKeySDK.this.getDigitalKeyConfig().bluetoothStabilityTestPeriod);
                } else {
                    MyLog.d(DigitalKeySDK.TAG, "mHandler WHAT_BLUETOOTH_STABILITY_TEST isBleStabilityTest:" + DigitalKeySDK.this.isBleStabilityTest);
                }
            } else if (DigitalKeySDK.callBack != null) {
                MyLog.e("RKE指令延时" + DigitalKeySDK.this.currentControlCmdType);
                Response responseGenerateResponseByPhoneStatusCode = StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0xCA);
                responseGenerateResponseByPhoneStatusCode.data = DigitalKeySDK.this.currentControlCmdType;
                DigitalKeySDK.this.mWholeCallback.cmdResult(responseGenerateResponseByPhoneStatusCode);
            }
            return false;
        }
    }

    public class d implements CallBack {
        public d() {
        }

        @Override // com.uaes.key.callback.CallBack
        public void activateKey(Response response) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void bleAction(int i) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void bleStatus(int i) {
            MyLog.d(DigitalKeySDK.TAG, "bluetooth status : " + i);
            if (i == 0) {
                MyLog.d(DigitalKeySDK.TAG, "bluetooth disconnected");
                DigitalKeySDK.this.isBluetoothPaired = false;
                return;
            }
            if (i == 2) {
                MyLog.d(DigitalKeySDK.TAG, "bluetooth connected");
                return;
            }
            if (i == 10 || i == 5) {
                MyLog.d(DigitalKeySDK.TAG, "bluetooth paired");
                DigitalKeySDK.this.isBluetoothPaired = true;
                if (DigitalKeySDK.this.mWholeCallback != null && DigitalKeySDK.this.isBluetoothPaired && DigitalKeySDK.this.isReceivedCarNotify) {
                    MyLog.d("isBluetoothPaired : " + DigitalKeySDK.this.isBluetoothPaired + " isReceivedCarNotify : " + DigitalKeySDK.this.isReceivedCarNotify);
                    DigitalKeySDK.this.mWholeCallback.onBluetoothPaired();
                }
            }
        }

        @Override // com.uaes.key.callback.CallBack
        public void carICCEVersionError(String str, String str2) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void carSoftVersion(String str) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void carStateNotify(int i, String str) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void checkLocationPermissionFail(Response response) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void cmdResult(Response response) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void deleteKey(Response response) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void downLoadKey(Response response) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void error(Response response) {
            if (DigitalKeySDK.this.mWholeCallback != null) {
                DigitalKeySDK.this.mWholeCallback.error(response);
            }
        }

        @Override // com.uaes.key.callback.CallBack
        public void gattConnectError() {
        }

        @Override // com.uaes.key.callback.CallBack
        public void huaweiWalletNotify(String str, String str2, int i) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void init(Response response) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void initWhiteException(Response response) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void initWhiteSuccess() {
        }

        @Override // com.uaes.key.callback.CallBack
        public void isSdkSupportDigitalKey(boolean z) {
        }

        @Override // com.uaes.key.callback.CallBack
        public boolean isSupportJustWork() {
            if (DigitalKeySDK.this.mWholeCallback != null) {
                return DigitalKeySDK.this.mWholeCallback.isSupportJustWork();
            }
            return true;
        }

        @Override // com.uaes.key.callback.CallBack
        public void offlineCount(String str) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void onAuthStatusChanged(String str, boolean z) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void onBluetoothStabilityTestResultReceived(Response response) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void onCarSafeAlarmReceived(String str, Response response) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void onHeartBeatDataReceived(String str, Response response) {
            if (DigitalKeySDK.this.mWholeCallback != null) {
                DigitalKeySDK.this.mWholeCallback.onHeartBeatDataReceived(str, response);
            }
        }

        @Override // com.uaes.key.callback.CallBack
        public void onICCEConsultReady() {
            if (DigitalKeySDK.this.mWholeCallback != null) {
                DigitalKeySDK.this.mWholeCallback.onVersionConsultReady();
            }
        }

        @Override // com.uaes.key.callback.CallBack
        public void onICCEProcedureStatusNotify(String str, BleProcedureStatus bleProcedureStatus) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void onOpenWalletResult(Response response) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void onReceivedCarNotify() {
            DigitalKeySDK.this.isReceivedCarNotify = true;
            if (DigitalKeySDK.this.mWholeCallback != null && DigitalKeySDK.this.isBluetoothPaired && DigitalKeySDK.this.isReceivedCarNotify) {
                MyLog.d("isBluetoothPaired : " + DigitalKeySDK.this.isBluetoothPaired + " isReceivedCarNotify : " + DigitalKeySDK.this.isReceivedCarNotify);
                DigitalKeySDK.this.mWholeCallback.onBluetoothPaired();
            }
        }

        @Override // com.uaes.key.callback.CallBack
        public void paringCode(String str) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void pullLiveNoPair() {
        }

        @Override // com.uaes.key.callback.CallBack
        public void readCarLogs(TlvMessageCarLog tlvMessageCarLog) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void readHuaWeiLogs(Response response) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void scanTimeOut() {
            if (DigitalKeySDK.this.mCallBackHashMap == null || DigitalKeySDK.this.mCallBackHashMap.get(10) == null) {
                return;
            }
            ((Callback) DigitalKeySDK.this.mCallBackHashMap.get(10)).onFail(ErrorCode.CODE_BYTE_05.toJson());
        }

        @Override // com.uaes.key.callback.CallBack
        public void timeSyncResult(Response response) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void updateDigitalKey(Response response) {
        }

        @Override // com.uaes.key.callback.CallBack
        public void updateKeyStatus(Boolean bool) {
        }
    }

    public class d0 implements OfflineCallBack {
        public d0() {
        }

        public void onResult(OfflineType offlineType, Object obj) {
            if (DigitalKeySDK.this.whiteCallBack != null) {
                DigitalKeySDK.this.whiteCallBack.riskCheck(offlineType.name(), obj);
            }
            String string = obj.toString();
            int i = y.a[offlineType.ordinal()];
            if (i != 1) {
                if (i != 2) {
                    return;
                }
                MyLog.v(DigitalKeySDK.TAG, "白盒内部日志 : " + string);
                return;
            }
            UdidJson udidJson = (UdidJson) new Gson().fromJson(string, UdidJson.class);
            boolean booleanValue = SPUtils.getInstance().getBooleanValue(Constants.WHITE_INIT_SUCCESS, false);
            MyLog.d(DigitalKeySDK.TAG, " type name = " + offlineType.name() + " UDID  OfflineCallBack:" + booleanValue);
            if (udidJson == null || booleanValue) {
                return;
            }
            String str = udidJson.UDID;
            String stringValue = SPUtils.getInstance().getStringValue(Constants.WHITE_UUID);
            if (TextUtils.isEmpty(str) || !TextUtils.isEmpty(stringValue)) {
                return;
            }
            MyLog.d(DigitalKeySDK.TAG, " 开始设置本地UUID ");
            if (DoCrypto.getInstance() != null) {
                DoCrypto.getInstance().setUUID(str);
                SPUtils.getInstance().setStringValue(Constants.WHITE_UUID, str);
                MyLog.e("OfflineCallBack  setUUID:" + str);
            }
            Callback callback = (Callback) DigitalKeySDK.this.mCallBackHashMap.get(19);
            if (callback != null) {
                callback.onFail(str);
            }
        }
    }

    public class e implements SingleObserver<Integer> {
        public e() {
        }

        /* JADX INFO: renamed from: a, reason: merged with bridge method [inline-methods] */
        public void onSuccess(Integer num) {
            if (DigitalKeySDK.this.keyDao != null) {
                try {
                    String stringValue = SPUtils.getInstance().getStringValue(Constants.SP_VIN);
                    MyLog.d("当前vin->" + stringValue);
                    DigitalKeyEntity digitalKeyEntityQueryActiveDKByVin = DigitalKeySDK.this.keyDao.queryActiveDKByVin(stringValue);
                    String str = digitalKeyEntityQueryActiveDKByVin.card_atc;
                    MyLog.d("cardAtcHex" + str);
                    byte[] bArrHexStr2bytes = ByteUtil.hexStr2bytes(str);
                    HexUtils.increase(bArrHexStr2bytes, (short) 0, (short) bArrHexStr2bytes.length);
                    String strBytes2HexStr = ByteUtil.bytes2HexStr(bArrHexStr2bytes);
                    MyLog.d("cardAtcHexNew" + strBytes2HexStr);
                    digitalKeyEntityQueryActiveDKByVin.card_atc = strBytes2HexStr;
                    DigitalKeySDK.this.keyDao.updateDK(digitalKeyEntityQueryActiveDKByVin);
                } catch (Exception unused) {
                    MyLog.e("card_atc 自加错误");
                }
            }
        }

        public void onError(Throwable th) {
        }

        public void onSubscribe(Disposable disposable) {
        }
    }

    public class e0 extends AdvertiseCallback {
        public e0() {
        }

        @Override // android.bluetooth.le.AdvertiseCallback
        public void onStartFailure(int i) {
            super.onStartFailure(i);
            String str = "Advertise failed with error: " + i;
            MyLog.e(str);
            if (DigitalKeySDK.callBack != null) {
                DigitalKeySDK.callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x30, str));
            }
        }

        @Override // android.bluetooth.le.AdvertiseCallback
        public void onStartSuccess(AdvertiseSettings advertiseSettings) {
            super.onStartSuccess(advertiseSettings);
            MyLog.d("Advertising successfully started");
        }
    }

    public class f implements SingleObserver<Boolean> {
        public f() {
        }

        /* JADX INFO: renamed from: a, reason: merged with bridge method [inline-methods] */
        public void onSuccess(Boolean bool) {
            if (bool.booleanValue()) {
                return;
            }
            DigitalKeySDK.callBack.onICCEConsultReady();
        }

        public void onError(Throwable th) {
        }

        public void onSubscribe(Disposable disposable) {
        }
    }

    public class f0 implements WalletAidlCallback {

        public class a implements AuthStatusCallback {
            public a() {
            }

            @Override // com.uaes.key.callback.AuthStatusCallback
            public void onSuccess(boolean z) {
                MyLog.d("huawei ICCE手机，连接AIDL服务成功,获取认证状态为：" + z);
                if (DigitalKeySDK.this.mWholeCallback != null) {
                    DigitalKeySDK.this.mWholeCallback.onAuthStatusChanged(z);
                }
                DigitalKeyService.e eVar = DigitalKeySDK.mService;
                if (eVar != null) {
                    eVar.b(z);
                }
            }
        }

        public f0() {
        }

        @Override // com.uaes.key.core.daemon.huawei.WalletAidlCallback
        public void onAidlConnected() {
            if (DigitalKeySDK.this.mWholeCallback != null) {
                DigitalKeySDK.this.mWholeCallback.onWalletInit(DigitalKeySDK.this.walletBleManager);
            }
            if (DigitalKeySDK.this.isInit) {
                DigitalKeySDK.this.getAuthStatus(new a(), DigitalKeySDK.this.mMac);
            }
        }

        @Override // com.uaes.key.core.daemon.huawei.WalletAidlCallback
        public void onAidlDead() {
            MyLog.d("ICCE手机，onAidlDisconnected-onAidlDead");
        }

        @Override // com.uaes.key.core.daemon.huawei.WalletAidlCallback
        public void onAidlDisconnected() {
            MyLog.d("ICCE手机，onAidlDisconnected-AIDL服务断开连接");
            DigitalKeyService.e eVar = DigitalKeySDK.mService;
            if (eVar == null || eVar.c() == null) {
                return;
            }
            DigitalKeySDK.mService.c().a(0);
        }

        @Override // com.uaes.key.core.daemon.huawei.WalletAidlCallback
        public void onInitFail(int i) {
            WalletAidlCallback.CC.$default$onInitFail(this, i);
            DigitalKeySDK.this.mWholeCallback.onWalletInitFail(i);
        }
    }

    public class g implements Function<Integer, Boolean> {
        public g() {
        }

        /* JADX INFO: renamed from: a, reason: merged with bridge method [inline-methods] */
        public Boolean apply(Integer num) throws Exception {
            String stringValue = SPUtils.getInstance().getStringValue(Constants.SP_VIN);
            MyLog.d("当前vin->" + stringValue);
            return Boolean.valueOf(DigitalKeySDK.this.keyDao.queryActiveDKByVin(stringValue) != null);
        }
    }

    public class h implements SingleObserver<CommandResponse> {
        public h() {
        }

        /* JADX INFO: renamed from: a, reason: merged with bridge method [inline-methods] */
        public void onSuccess(CommandResponse commandResponse) {
            if (commandResponse.getCommandValue() != null) {
                MyLog.i("wallet  sendRKECmdByICCE response  " + commandResponse.getCommandValue());
                e.b bVarA = e.b.a(commandResponse.getCommandValue());
                if (bVarA != null) {
                    DigitalKeySDK.this.handleMsgId02CommandId04(bVarA.c(), true);
                    return;
                }
                DigitalKeySDK.this.mHandler.removeMessages(1, DigitalKeySDK.this.currentControlCmdType);
                MyLog.e("wallet  sendRKECmdByICCE response fail: " + commandResponse.getCommandValue());
                Response responseGenerateResponseByPhoneStatusCode = StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0xCD);
                responseGenerateResponseByPhoneStatusCode.data = commandResponse.getCommandValue();
                DigitalKeySDK.callBack.cmdResult(responseGenerateResponseByPhoneStatusCode);
            }
        }

        public void onError(Throwable th) {
            MyLog.i("wallet  sendRKECmdByICCE onError fail: " + th.getMessage());
            Response responseGenerateResponseByPhoneStatusCode = StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0xCD);
            responseGenerateResponseByPhoneStatusCode.message = th.getMessage();
            DigitalKeySDK.callBack.cmdResult(responseGenerateResponseByPhoneStatusCode);
        }

        public void onSubscribe(Disposable disposable) {
        }
    }

    public class i implements Function<Integer, CommandResponse> {
        public final /* synthetic */ BleRequestBody a;

        public i(BleRequestBody bleRequestBody) {
            this.a = bleRequestBody;
        }

        /* JADX INFO: renamed from: a, reason: merged with bridge method [inline-methods] */
        public CommandResponse apply(Integer num) throws Exception {
            DigitalKeySDK.this.walletBleManager.getProcedureStatus(DKConfigManager.getInstance().getPhoneType().macAddress, "currentStatus");
            MyLog.d("msgId = " + ByteUtil.byteToHex(this.a.e()) + "comId = " + ByteUtil.byteToHex(this.a.b()) + "playload = " + this.a.f().a());
            WalletBleManager walletBleManager = DigitalKeySDK.this.walletBleManager;
            String packageName = DigitalKeySDK.this.ctx.getPackageName();
            StringBuilder sb = new StringBuilder();
            sb.append(ByteUtil.byteToHex(this.a.e()));
            sb.append(ByteUtil.byteToHex(this.a.b()));
            sb.append(this.a.f().a());
            walletBleManager.asyncGetBlueCarKeyDataInCommand(packageName, sb.toString(), true);
            return new CommandResponse(0);
        }
    }

    public class j implements SingleObserver<CommandResponse> {
        public j() {
        }

        /* JADX INFO: renamed from: a, reason: merged with bridge method [inline-methods] */
        public void onSuccess(CommandResponse commandResponse) {
            if (TextUtils.isEmpty(commandResponse.getCommandValue())) {
                return;
            }
            MyLog.i("wallet  sendRealCtlCmdToCarByIcce response  " + commandResponse.getCommandValue());
            e.b bVarA = e.b.a(commandResponse.getCommandValue());
            if (bVarA != null) {
                DigitalKeySDK.this.handleMsgId02CommandId03(bVarA.c(), true);
                return;
            }
            DigitalKeySDK.this.mHandler.removeMessages(1, DigitalKeySDK.this.currentControlCmdType);
            MyLog.e("wallet  sendRealCtlCmdToCarByIcce response fail: " + commandResponse.getCommandValue());
            Response responseGenerateResponseByPhoneStatusCode = StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0xCD);
            responseGenerateResponseByPhoneStatusCode.data = commandResponse.getCommandValue();
            DigitalKeySDK.callBack.cmdResult(responseGenerateResponseByPhoneStatusCode);
        }

        public void onError(Throwable th) {
            MyLog.i("wallet  sendRealCtlCmdToCarByIcce onError: " + th.getMessage());
            Response responseGenerateResponseByPhoneStatusCode = StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0xCD);
            responseGenerateResponseByPhoneStatusCode.message = th.getMessage();
            DigitalKeySDK.callBack.cmdResult(responseGenerateResponseByPhoneStatusCode);
        }

        public void onSubscribe(Disposable disposable) {
        }
    }

    public class k implements ServiceConnection {
        public k() {
        }

        @Override // android.content.ServiceConnection
        public void onServiceConnected(ComponentName componentName, IBinder iBinder) {
            if (!(iBinder instanceof DigitalKeyService.e)) {
                if (DigitalKeySDK.this.mWholeCallback != null) {
                    DigitalKeySDK.this.mWholeCallback.init(false);
                    return;
                }
                return;
            }
            DigitalKeyService.e eVar = (DigitalKeyService.e) iBinder;
            DigitalKeySDK.mService = eVar;
            eVar.a(DigitalKeySDK.callBack);
            MyLog.d("service connected ");
            if (DigitalKeySDK.this.mWholeCallback != null) {
                DigitalKeySDK.this.mWholeCallback.init(true);
                DigitalKeySDK.initSuccess = true;
            }
        }

        @Override // android.content.ServiceConnection
        public void onServiceDisconnected(ComponentName componentName) {
            DigitalKeySDK.mService.a((CallBack) null);
        }
    }

    public class l implements Function<Integer, CommandResponse> {
        public final /* synthetic */ BleRequestBody a;

        public l(BleRequestBody bleRequestBody) {
            this.a = bleRequestBody;
        }

        /* JADX INFO: renamed from: a, reason: merged with bridge method [inline-methods] */
        public CommandResponse apply(Integer num) throws Exception {
            DigitalKeySDK.this.walletBleManager.asyncGetBlueCarKeyDataInCommand(DigitalKeySDK.this.ctx.getPackageName(), ByteUtil.byteToHex(this.a.e()) + ByteUtil.byteToHex(this.a.b()) + this.a.f().a(), this.a.h());
            return new CommandResponse(0);
        }
    }

    public class n implements Consumer<BleProcedureStatus> {
        public final /* synthetic */ AuthStatusCallback a;
        public final /* synthetic */ String b;

        public n(AuthStatusCallback authStatusCallback, String str) {
            this.a = authStatusCallback;
            this.b = str;
        }

        /* JADX INFO: renamed from: a, reason: merged with bridge method [inline-methods] */
        public void accept(BleProcedureStatus bleProcedureStatus) throws Exception {
            if (bleProcedureStatus == null) {
                DigitalKeySDK.this.getBluetoothState(this.b, this.a);
                return;
            }
            MyLog.e(DigitalKeySDK.TAG, "name = " + bleProcedureStatus.getName() + "value = " + bleProcedureStatus.getValue() + "ExecuteStatus = " + bleProcedureStatus.getExecuteStatus() + "resultcode = " + bleProcedureStatus.getResultCode());
            if (bleProcedureStatus.getName() == null || !"auth".equals(bleProcedureStatus.getName())) {
                DigitalKeySDK.this.getBluetoothState(this.b, this.a);
                return;
            }
            int executeStatus = bleProcedureStatus.getExecuteStatus();
            if (executeStatus == 1) {
                this.a.onSuccess(DigitalKeySDK.this.updateAuthStatus(true));
            } else if (executeStatus == -1) {
                this.a.onSuccess(DigitalKeySDK.this.updateAuthStatus(false));
            } else if (executeStatus == 0) {
                DigitalKeySDK.this.getBluetoothState(this.b, this.a);
            }
        }
    }

    public class o implements ObservableOnSubscribe<BleProcedureStatus> {
        public final /* synthetic */ String a;

        public o(String str) {
            this.a = str;
        }

        public void subscribe(ObservableEmitter<BleProcedureStatus> observableEmitter) throws Exception {
            observableEmitter.onNext((!DigitalKeySDK.this.isPhoneSupportICCE2() || DigitalKeySDK.this.walletBleManager == null) ? null : DigitalKeySDK.this.walletBleManager.getProcedureStatus(this.a, "auth"));
        }
    }

    public class p implements Consumer<BleStateResponse> {
        public p() {
        }

        /* JADX INFO: renamed from: a, reason: merged with bridge method [inline-methods] */
        public void accept(BleStateResponse bleStateResponse) throws Exception {
            if (bleStateResponse == null) {
                MyLog.e("bleStateResponse is null");
                DigitalKeySDK.this.mWholeCallback.onWalletDisConnect();
                return;
            }
            MyLog.e(DigitalKeySDK.TAG, "state = " + bleStateResponse.getState() + "resultCode = " + bleStateResponse.getResultCode());
            int resultCode = bleStateResponse.getResultCode();
            if (resultCode != 0) {
                MyLog.e("resultCode = " + resultCode);
                return;
            }
            int state = bleStateResponse.getState();
            if (state == 3 || state == -1 || state == 3 || state == 4) {
                DigitalKeySDK.this.mWholeCallback.onWalletDisConnect();
                return;
            }
            MyLog.d("state = " + bleStateResponse.getState());
        }
    }

    public class q implements ObservableOnSubscribe<BleStateResponse> {
        public final /* synthetic */ String a;
        public final /* synthetic */ AuthStatusCallback b;

        public q(String str, AuthStatusCallback authStatusCallback) {
            this.a = str;
            this.b = authStatusCallback;
        }

        public void subscribe(ObservableEmitter<BleStateResponse> observableEmitter) throws Exception {
            BleStateResponse bluetoothState;
            if (!DigitalKeySDK.this.isPhoneSupportICCE2() || DigitalKeySDK.this.walletBleManager == null) {
                this.b.onSuccess(DigitalKeySDK.this.mHasAuthSuccess);
                bluetoothState = null;
            } else {
                bluetoothState = DigitalKeySDK.this.walletBleManager.getBluetoothState(this.a);
            }
            observableEmitter.onNext(bluetoothState);
        }
    }

    @NBSInstrumented
    public class r implements Runnable {
        public final /* synthetic */ Context a;
        public final /* synthetic */ CommonCallBack b;
        public NBSRunnableInspect nbsHandler = new NBSRunnableInspect();

        public r(Context context, CommonCallBack commonCallBack) {
            this.a = context;
            this.b = commonCallBack;
        }

        @Override // java.lang.Runnable
        public void run() {
            NBSRunnableInspect nBSRunnableInspect = this.nbsHandler;
            if (nBSRunnableInspect != null) {
                nBSRunnableInspect.preRunMethod();
            }
            boolean authorizationStatus = VivoAuthorizationUtils.getAuthorizationStatus(this.a);
            MyLog.d(DigitalKeySDK.TAG, "getAuthorizationStatus result: " + authorizationStatus);
            CommonCallBack commonCallBack = this.b;
            if (commonCallBack != null) {
                commonCallBack.onResult(authorizationStatus);
            }
        }
    }

    @NBSInstrumented
    public class s implements Runnable {
        public final /* synthetic */ Context a;
        public final /* synthetic */ CommonCallBack b;
        public NBSRunnableInspect nbsHandler = new NBSRunnableInspect();

        public s(Context context, CommonCallBack commonCallBack) {
            this.a = context;
            this.b = commonCallBack;
        }

        @Override // java.lang.Runnable
        public void run() {
            NBSRunnableInspect nBSRunnableInspect = this.nbsHandler;
            if (nBSRunnableInspect != null) {
                nBSRunnableInspect.preRunMethod();
            }
            boolean zOn = VivoAuthorizationUtils.on(this.a);
            MyLog.d(DigitalKeySDK.TAG, "requestVivoAuth() result: " + zOn);
            CommonCallBack commonCallBack = this.b;
            if (commonCallBack != null) {
                commonCallBack.onResult(zOn);
            }
        }
    }

    @NBSInstrumented
    public class t implements Runnable {
        public final /* synthetic */ Context a;
        public final /* synthetic */ CommonCallBack b;
        public NBSRunnableInspect nbsHandler = new NBSRunnableInspect();

        public t(Context context, CommonCallBack commonCallBack) {
            this.a = context;
            this.b = commonCallBack;
        }

        @Override // java.lang.Runnable
        public void run() {
            NBSRunnableInspect nBSRunnableInspect = this.nbsHandler;
            if (nBSRunnableInspect != null) {
                nBSRunnableInspect.preRunMethod();
            }
            boolean zOff = VivoAuthorizationUtils.off(this.a);
            MyLog.d(DigitalKeySDK.TAG, "cancelVivoAuth() result: " + zOff);
            CommonCallBack commonCallBack = this.b;
            if (commonCallBack != null) {
                commonCallBack.onResult(zOff);
            }
        }
    }

    public class u implements VivoAuthorizationUtils.ISwitchListener {
        public final /* synthetic */ VivoAuthorizationUtils.ISwitchListener a;

        public u(VivoAuthorizationUtils.ISwitchListener iSwitchListener) {
            this.a = iSwitchListener;
        }

        @Override // com.vivo.car.networking.sdk.nearby.api.VivoAuthorizationUtils.ISwitchListener
        public void onChanged(boolean z) {
            Log.d(DigitalKeySDK.TAG, "onAuthStatusChanged " + z);
            VivoAuthorizationUtils.ISwitchListener iSwitchListener = this.a;
            if (iSwitchListener != null) {
                iSwitchListener.onChanged(z);
            }
        }
    }

    public class v implements Action {
        public v() {
        }

        public void run() throws Exception {
            DigitalKeySDK.this.requestCount = 0L;
            DigitalKeySDK.this.signRequest = false;
            Disposable disposable = DigitalKeySDK.this.disposable;
            if (disposable != null) {
                disposable.dispose();
            }
            MyLog.d("sign request doFinally run ..");
        }
    }

    public class w implements AuthStatusCallback {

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
                MyLog.e(DigitalKeySDK.TAG, "sendStopBle()  准备发送开始车端测试 ");
                DigitalKeySDK.this.sendBleStability(ControlCmdType.BLE_STABILITY_TEST_START, false);
                NBSRunnableInspect nBSRunnableInspect2 = this.nbsHandler;
                if (nBSRunnableInspect2 != null) {
                    nBSRunnableInspect2.sufRunMethod();
                }
            }
        }

        public w() {
        }

        @Override // com.uaes.key.callback.AuthStatusCallback
        public void onSuccess(boolean z) {
            MyLog.d(DigitalKeySDK.TAG, "sendStartBle() getAuthStatus:" + z);
            if (z) {
                DigitalKeySDK.access$3908(DigitalKeySDK.this);
                DigitalKeySDK digitalKeySDK = DigitalKeySDK.this;
                digitalKeySDK.timeCount = digitalKeySDK.bleStabilityInterval * 60;
                DigitalKeySDK.this.mHandler.sendMessage(Message.obtain(DigitalKeySDK.this.mHandler, 3, Integer.valueOf(DigitalKeySDK.this.timeCount)));
                DigitalKeySDK.this.sendBleStability(ControlCmdType.BLE_STABILITY_TEST_START, true);
                DigitalKeySDK.this.mHandler.postDelayed(new a(), 100L);
                return;
            }
            DigitalKeySDK.access$4208(DigitalKeySDK.this);
            if (DigitalKeySDK.this.phoneType == null) {
                DigitalKeySDK.this.phoneType = new PhoneType();
                DigitalKeySDK.this.phoneType.type = 3;
                DigitalKeySDK.this.phoneType.result = false;
                DigitalKeySDK.this.phoneType.isOpenWallet = false;
            }
            DigitalKeySDK digitalKeySDK2 = DigitalKeySDK.this;
            digitalKeySDK2.connectBle(digitalKeySDK2.phoneType, false);
        }
    }

    @NBSInstrumented
    public class x implements Runnable {
        public NBSRunnableInspect nbsHandler = new NBSRunnableInspect();

        public x() {
        }

        @Override // java.lang.Runnable
        public void run() {
            NBSRunnableInspect nBSRunnableInspect = this.nbsHandler;
            if (nBSRunnableInspect != null) {
                nBSRunnableInspect.preRunMethod();
            }
            MyLog.e(DigitalKeySDK.TAG, "sendStopBle()  准备发送停止车端测试 ");
            DigitalKeySDK.this.sendBleStability(ControlCmdType.BLE_STABILITY_TEST_STOP, false);
            NBSRunnableInspect nBSRunnableInspect2 = this.nbsHandler;
            if (nBSRunnableInspect2 != null) {
                nBSRunnableInspect2.sufRunMethod();
            }
        }
    }

    public static /* synthetic */ class y {
        public static final /* synthetic */ int[] a;

        static {
            int[] iArr = new int[OfflineType.values().length];
            a = iArr;
            try {
                iArr[OfflineType.UDID.ordinal()] = 1;
            } catch (NoSuchFieldError unused) {
            }
            try {
                a[OfflineType.LOG.ordinal()] = 2;
            } catch (NoSuchFieldError unused2) {
            }
        }
    }

    public class z implements Consumer<Long> {
        public z() {
        }

        /* JADX INFO: renamed from: a, reason: merged with bridge method [inline-methods] */
        public void accept(Long l) {
            MyLog.d("sign request accept");
            DigitalKeySDK.access$208(DigitalKeySDK.this);
            if (DigitalKeySDK.this.requestCount >= 1800) {
                if (DigitalKeySDK.callBack != null) {
                    Response response = new Response();
                    response.errorCode = (byte) -40;
                    response.code = 5;
                    response.message = "轮询签名超时";
                    DigitalKeySDK.callBack.timeSyncResult(response);
                }
                DigitalKeySDK.this.signRequest = false;
                Disposable disposable = DigitalKeySDK.this.disposable;
                if (disposable != null) {
                    disposable.dispose();
                    return;
                }
                return;
            }
            String stringValue = SPUtils.getInstance().getStringValue(Constants.REQUEST_SIGN_RND);
            int intValue = SPUtils.getInstance().getIntValue(Constants.REQUEST_SIGN_TYPE);
            if (TextUtils.isEmpty(stringValue) || intValue == 0) {
                return;
            }
            DigitalKeySDK.this.responseRTCASyncForRecover(stringValue, intValue);
            MyLog.d("sign request accept ..rnd = " + stringValue + " ,type = " + intValue);
        }
    }

    static {
        MyLog.d(" load white box so");
        System.loadLibrary("release_crypto_tool");
    }

    private DigitalKeySDK() {
    }

    public static /* synthetic */ int access$1910(DigitalKeySDK digitalKeySDK) {
        int i2 = digitalKeySDK.timeCount;
        digitalKeySDK.timeCount = i2 - 1;
        return i2;
    }

    public static /* synthetic */ long access$208(DigitalKeySDK digitalKeySDK) {
        long j2 = digitalKeySDK.requestCount;
        digitalKeySDK.requestCount = 1 + j2;
        return j2;
    }

    public static /* synthetic */ int access$3908(DigitalKeySDK digitalKeySDK) {
        int i2 = digitalKeySDK.connectedCount;
        digitalKeySDK.connectedCount = i2 + 1;
        return i2;
    }

    public static /* synthetic */ int access$4208(DigitalKeySDK digitalKeySDK) {
        int i2 = digitalKeySDK.connectCount;
        digitalKeySDK.connectCount = i2 + 1;
        return i2;
    }

    private void cardAtcIncrease() {
        Single.just(1).subscribeOn(Schedulers.io()).observeOn(Schedulers.io()).subscribe(new e());
    }

    private void checkIsNeedNotifyAppActiveKey() {
        if (callBack != null) {
            Single.just(1).subscribeOn(Schedulers.io()).observeOn(Schedulers.io()).map(new g()).subscribe(new f());
        }
    }

    private void cleanBleStabilityData() {
        this.phoneRequestCount = 0;
        this.phoneResponseCount = 0;
        this.carRequestCount = 0;
        this.carResponseCount = 0;
        this.connectCount = 0;
        this.connectedCount = 0;
        this.bleStabilityCallBack = null;
    }

    private void connectWalletAidl(String str) {
        if (TextUtils.isEmpty(str)) {
            MyLog.d("macAddress is empty");
        } else {
            this.mMac = str;
        }
        Single.just(1).subscribeOn(Schedulers.io()).observeOn(Schedulers.io()).subscribe(new c(str));
    }

    private String getAuxiliary() {
        String stringValue = SPUtils.getInstance().getStringValue(Constants.SP_CAR_KEY_ID);
        MyLog.d("getAuxiliary keyId: " + stringValue);
        if (!TextUtils.isEmpty(stringValue)) {
            String stringValue2 = SPUtils.getInstance().getStringValue(stringValue);
            if (!TextUtils.isEmpty(stringValue2)) {
                return stringValue2;
            }
        }
        String stringValue3 = SPUtils.getInstance().getStringValue(Constants.SP_CAR_VIN);
        MyLog.d("getAuxiliary keyId: " + stringValue + ", vin: " + stringValue3);
        if (!TextUtils.isEmpty(stringValue3)) {
            String stringValue4 = SPUtils.getInstance().getStringValue(stringValue3);
            if (!TextUtils.isEmpty(stringValue4)) {
                return stringValue4;
            }
        }
        MyLog.d("getAuxiliary keyId: " + stringValue + ", vin: " + stringValue3 + ", no suitable data");
        return SPUtils.getInstance().getStringValue(Constants.SP_AUXILIARY);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void getBluetoothState(String str, AuthStatusCallback authStatusCallback) {
        Observable.create(new q(str, authStatusCallback)).observeOn(AndroidSchedulers.mainThread()).subscribeOn(Schedulers.io()).subscribe(new p());
    }

    private String getCountFromRnd(String str) {
        return (StringUtils.isNoneEmpty(new CharSequence[]{str}) && str.length() == 10) ? str.substring(0, 2) : "";
    }

    private CallBack getGlobalCallback() {
        if (callBack == null) {
            callBack = new d();
        }
        return callBack;
    }

    public static DigitalKeySDK getInstance() {
        if (instance == null) {
            synchronized (DigitalKeySDK.class) {
                if (instance == null) {
                    instance = new DigitalKeySDK();
                }
            }
        }
        return instance;
    }

    public static PullLiveCallback getPullLiveCallBack() {
        return pullLiveCallback;
    }

    private byte[] getS1(byte[] bArr, byte[] bArr2, byte[] bArr3, byte[] bArr4) {
        byte[] bArrAddAll = ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_9F36, (byte) bArr2.length), bArr2);
        byte[] bArrAddAll2 = ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_9F37, (byte) bArr3.length), bArr3);
        this.cardiv = ArrayUtils.addAll(bArr3, bArr4);
        MyLog.i(" getS1 中  cardiv = " + HexUtils.encodeHexString(this.cardiv));
        byte[] bArrAddAll3 = ArrayUtils.addAll(bArrAddAll, bArrAddAll2);
        MyLog.d("cartATC_readerRnd is : " + HexUtils.encodeHexString(bArrAddAll3));
        byte[] bArrAes128_cbc_encrypt = AESUtils.aes128_cbc_encrypt(bArrAddAll3, this.cardiv, bArr);
        MyLog.d("s1 SessionKey is : " + HexUtils.encodeHexString(bArrAes128_cbc_encrypt));
        return bArrAes128_cbc_encrypt;
    }

    private ActiveKeyJson getVkData(String str) {
        KRJson kRJson;
        String str2;
        Set<String> keyInfo = SPUtils.getInstance().getKeyInfo();
        if (keyInfo == null) {
            MyLog.e(TAG, "keyInfo is null ");
            return null;
        }
        Iterator<String> it = keyInfo.iterator();
        if (it != null && keyInfo.size() > 0) {
            Log.d(TAG, " sets.size: " + keyInfo.size() + " " + it.hasNext());
            while (it.hasNext()) {
                String next = it.next();
                MyLog.e(TAG, "getVkData()  begin " + next);
                ActiveKeyJson activeKeyJson = (ActiveKeyJson) new Gson().fromJson(next, ActiveKeyJson.class);
                if (activeKeyJson == null || (kRJson = activeKeyJson.kr) == null || kRJson.vin == null || (str2 = kRJson.keyId) == null || activeKeyJson.krHex == null) {
                    it.remove();
                    MyLog.e(TAG, "it.remove() ");
                } else if (str2.equals(str)) {
                    MyLog.e(TAG, "begin return vkData ");
                    return activeKeyJson;
                }
            }
        }
        MyLog.e(TAG, "return null ");
        return null;
    }

    private String getvinFromLocal(String str) {
        KRJson kRJson;
        ActiveKeyJson vkData = getVkData(str);
        return (vkData == null || (kRJson = vkData.kr) == null || kRJson.vin.length() <= 0) ? "" : vkData.kr.vin;
    }

    private void handICCEVersion(String str, String str2) {
        CallBack callBack2;
        try {
            if (TextUtils.isEmpty(str2) || str2.length() != 4 || Integer.parseInt(str, 16) <= Integer.parseInt(str2, 16) || (callBack2 = callBack) == null) {
                return;
            }
            callBack2.carICCEVersionError(str, str2);
        } catch (Exception e2) {
            MyLog.e(" handICCEVersion = " + e2.getMessage());
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void handleBleResponse(byte[] bArr) {
        if (bArr != null) {
            try {
                g.a aVarA = d.b.a(bArr, this.k2, ArrayUtils.addAll(this.vrnd, this.prnd));
                if (aVarA != null && aVarA.b() != null && aVarA.a() != null) {
                    g.b bVarA = aVarA.a();
                    g.d dVarD = bVarA.d();
                    byte bC = bVarA.c();
                    byte b2 = bVarA.b();
                    boolean zC = aVarA.c();
                    int iByteToInt = ByteUtil.byteToInt(bC, b2);
                    MyLog.d(String.format(Locale.CHINA, "移除超时重试消息[%s-%s]->what:%d", ByteUtil.byteToHex(bC), ByteUtil.byteToHex(b2), Integer.valueOf(iByteToInt)));
                    this.mHandler.removeMessages(iByteToInt);
                    MyLog.d(TAG, "");
                    MyLog.d(String.format("msgId|commandId:%s%s %s", Byte.valueOf(bC), Byte.valueOf(b2), aVarA.toString()));
                    if (!zC) {
                        MyLog.e(String.format("checkSum =%s", Boolean.valueOf(zC)));
                        callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x13));
                        return;
                    }
                    if (bC == Constants.CMD_MSG_ID_80) {
                        if (b2 == Constants.CMD_COMMAND_ID_01) {
                            handleMsgId80CommandId01(bVarA);
                            return;
                        }
                        if (b2 == Constants.CMD_COMMAND_ID_02) {
                            handleMsgId80CommandId02(bVarA);
                            return;
                        }
                        if (b2 == Constants.CMD_COMMAND_ID_03) {
                            handleMsgId80CommandId03(bVarA);
                            return;
                        }
                        if (b2 == Constants.CMD_COMMAND_ID_07) {
                            handleMsgId80CommandId07(bVarA);
                            return;
                        }
                        if (b2 == Constants.CMD_COMMAND_ID_08) {
                            handleMsgId80CommandId08(bVarA);
                            return;
                        }
                        if (b2 == Constants.CMD_COMMAND_ID_80) {
                            handleMsgId80CommandId80(bVarA);
                            return;
                        } else if (b2 == Constants.CMD_COMMAND_ID_81) {
                            handleMsgId80CommandId81(bVarA);
                            return;
                        } else {
                            MyLog.e("不支持该Command的请求");
                            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x03));
                            return;
                        }
                    }
                    if (bC == Constants.CMD_MSG_ID_01) {
                        if (b2 == Constants.CMD_COMMAND_ID_01) {
                            handleMsgId01CommandId01(dVarD);
                            return;
                        } else {
                            MyLog.e("不支持该Command的请求");
                            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x03));
                            return;
                        }
                    }
                    if (bC != Constants.CMD_MSG_ID_02) {
                        if (bC != Constants.CMD_MSG_ID_03) {
                            MyLog.e("不支持该Message的请求");
                            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x02));
                            return;
                        }
                        if (b2 == Constants.CMD_COMMAND_ID_01) {
                            handleMsgId03CommandId01(dVarD);
                            return;
                        }
                        if (b2 == Constants.CMD_COMMAND_ID_02) {
                            handleMsgId03CommandId02(null, dVarD.a(), Boolean.FALSE);
                            return;
                        }
                        if (b2 == Constants.CMD_COMMAND_ID_03) {
                            handleMsgId03CommandId03(null, dVarD.a());
                            return;
                        }
                        if (b2 == Constants.CMD_COMMAND_ID_04) {
                            handleMsgId03CommandId04(bVarA);
                            return;
                        } else if (b2 == Constants.CMD_COMMAND_ID_05) {
                            handleMsgId03CommandId05(bVarA);
                            return;
                        } else {
                            MyLog.e("不支持该Command的请求");
                            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x03));
                            return;
                        }
                    }
                    if (b2 == Constants.CMD_COMMAND_ID_01) {
                        handleMsgId02CommandId01(bVarA);
                        return;
                    }
                    if (b2 == Constants.CMD_COMMAND_ID_03) {
                        handleMsgId02CommandId03(bVarA.d().a(), false);
                        return;
                    }
                    if (b2 == Constants.CMD_COMMAND_ID_04) {
                        handleMsgId02CommandId04(bVarA.d().a(), false);
                        return;
                    }
                    if (b2 == Constants.CMD_COMMAND_ID_05) {
                        handleMsgId02CommandId05(bVarA);
                        return;
                    }
                    if (b2 == Constants.CMD_COMMAND_ID_06) {
                        handleMsgId02CommandId06(dVarD);
                        return;
                    }
                    if (b2 == Constants.CMD_COMMAND_ID_08) {
                        handleMsgId02CommandId08(bVarA);
                    } else if (b2 == Constants.CMD_COMMAND_ID_0A) {
                        handleMsgId02CommandId0A(bVarA);
                    } else {
                        MyLog.e("不支持该Command的请求");
                        callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x03));
                    }
                }
            } catch (Exception e2) {
                MyLog.e(e2.getMessage());
            }
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void handleBlueCmdTimeOut(byte b2, byte b3, String str) {
        if (callBack != null) {
            Response responseGenerateResponseByPhoneStatusCode = StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0xCF, str);
            if (b2 == -128) {
                if (b3 == 1) {
                    callBack.activateKey(responseGenerateResponseByPhoneStatusCode);
                }
            } else if (b2 != 2 && b2 == 3 && b3 == 5) {
                callBack.timeSyncResult(responseGenerateResponseByPhoneStatusCode);
            }
        }
    }

    private void handleMsgId01CommandId01(g.d dVar) throws Exception {
        MyLog.d(TAG, "messageID = 0x01, commonId = 0x01 - 蓝牙认证");
        List listD = d.b.d(dVar.a());
        if (listD.isEmpty()) {
            MyLog.d("handleMsgId01CommandId01->解析payload失败");
            sendCmd(CommandCenter.getInstance().createCommonErrorResponseCmd(Constants.CMD_MSG_ID_01, Constants.CMD_COMMAND_ID_01, false, false, false, "07"));
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        String strA = ((e.c) listD.get(0)).a();
        if (!strA.startsWith("80CA")) {
            if (!strA.startsWith("8080")) {
                MyLog.d("APDU中的TAG错误");
                sendCmd(CommandCenter.getInstance().createCommonErrorResponseCmd(Constants.CMD_MSG_ID_01, Constants.CMD_COMMAND_ID_01, false, false, false, GattErrorCode.HEX_ERROR_D0_APDU_TAG_ERROR));
                callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0xD0));
                return;
            }
            MyLog.d("蓝牙认证  车 request Auth tlvMessageData is : " + strA);
            byte[] bArrHexStringToBytes = HexUtils.hexStringToBytes(strA.substring(10));
            MyLog.d("authRequest is : " + HexUtils.encodeHexString(bArrHexStringToBytes));
            byte[] bArrSubarray = ArrayUtils.subarray(bArrHexStringToBytes, Constants.LABEL_77.length + 1, bArrHexStringToBytes.length);
            MyLog.d("s2 is : " + HexUtils.encodeHexString(bArrSubarray));
            byte[] bArrAddAll = ArrayUtils.addAll(this.vrnd, this.prnd);
            MyLog.d("vrnd is : " + k.a.a(this.vrnd));
            MyLog.d("prnd is : " + k.a.a(this.prnd));
            MyLog.d("readerRnd_carRnd is : " + k.a.a(bArrAddAll));
            MyLog.d("k2 is : " + k.a.a(this.k2));
            byte[] bArrAes128_cbc_decrypt = AESUtils.aes128_cbc_decrypt(bArrSubarray, bArrAddAll, this.k2);
            MyLog.d("s2 decrypt is : " + k.a.a(bArrAes128_cbc_decrypt));
            byte[] bArrSubarray2 = ArrayUtils.subarray(bArrAes128_cbc_decrypt, 10, 42);
            MyLog.d("readerAuthParameter_decrypt is : " + k.a.a(bArrSubarray2));
            MyLog.d("cardAuthParameterTLV2 is : " + k.a.a(Constants.LABEL_9F31));
            byte[] bArrAddAll2 = ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_9F37, (byte) this.vrnd.length), this.vrnd);
            MyLog.d("readerRndTLV2 is : " + k.a.a(bArrAddAll2));
            byte[] bArrAddAll3 = ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_9F0A, (byte) bArrSubarray2.length), bArrSubarray2);
            MyLog.d("readerRndTLV2 is : " + k.a.a(bArrAddAll3));
            byte[] bArrSHA256 = AESUtils.SHA256(ArrayUtils.addAll(bArrAddAll3, bArrAddAll2));
            MyLog.d("sha256_ReaderAuthParameter_VRnd is : " + k.a.a(bArrSHA256));
            byte[] bArrAes128_cbc_encrypt = AESUtils.aes128_cbc_encrypt(bArrSHA256, bArrAddAll, this.k2);
            MyLog.d("s3 is : " + k.a.a(bArrAes128_cbc_encrypt));
            sendAuthResponse(bArrAes128_cbc_encrypt);
            return;
        }
        String strSubstring = strA.substring(10);
        MyLog.d("蓝牙认证 GetProcessDataRequest");
        List listA = d.b.a(strSubstring);
        if (listA.isEmpty()) {
            return;
        }
        String strA2 = "";
        for (int i2 = 0; i2 < listA.size(); i2++) {
            e.d dVar2 = (e.d) listA.get(i2);
            String strC = dVar2.c();
            if (TextUtils.equals(strC, "9F35")) {
                MyLog.d("readerType" + dVar2.a());
            } else if (TextUtils.equals(strC, "9F1E")) {
                MyLog.d("bleSn" + dVar2.a());
            } else if (TextUtils.equals(strC, "9F37")) {
                strA2 = dVar2.a();
            } else {
                TextUtils.equals(strC, "9F0C");
            }
        }
        this.prnd = PhoneUtils.getPhonePRnd();
        this.vrnd = HexUtils.hexStringToBytes(strA2);
        MyLog.d("  蓝牙认证  step1 解析   prnd : " + k.a.a(this.prnd));
        MyLog.d("  蓝牙认证  step1 解析   vrnd : " + strA2);
        try {
            String stringValue = SPUtils.getInstance().getStringValue(Constants.SP_CAR_KEY_ID);
            MyLog.d(TAG, "key_Id：" + stringValue);
            ActiveKeyJson vkData = getVkData(stringValue);
            MyLog.d(TAG, "根据keyId取出本地可用钥匙数据为：" + new Gson().toJson(vkData));
            String str = vkData.ks;
            String stringValue2 = SPUtils.getInstance().getStringValue(Constants.WHITE_UUID);
            if (TextUtils.isEmpty(stringValue2)) {
                MyLog.e(" uuid 为空 !!!!!!!!!!!");
            } else {
                if (TextUtils.isEmpty(DoCrypto.getInstance().getUUID())) {
                    DoCrypto.getInstance().setUUID(stringValue2);
                }
                MyLog.d("解密使用的udid -  " + stringValue2);
                MyLog.d("解密ks -  " + str);
                MyLog.d("解密后的数据 -  " + str);
            }
            this.k2 = getK2(str, this.vrnd, this.prnd);
            MyLog.d("  蓝牙认证  step2  计算k2 : " + k.a.a(this.k2));
            byte[] s1 = getS1(this.k2, HexUtils.hexStringToBytes("00000001"), this.vrnd, this.prnd);
            MyLog.d("  蓝牙认证  step2  获取s1 : " + k.a.a(s1));
            MyLog.d("  蓝牙认证  step2  vrnd : " + k.a.a(this.vrnd));
            BleRequestBody bleRequestBodyCreateGetProcessDataResponseCmd = CommandCenter.getInstance().createGetProcessDataResponseCmd(HexUtils.hexStringToBytes("0000000000000000"), HexUtils.hexStringToBytes(stringValue), this.prnd, HexUtils.hexStringToBytes(vkData.krHex), s1);
            MyLog.d(TAG, " 0x0101 " + bleRequestBodyCreateGetProcessDataResponseCmd.f().a());
            sendCmd(bleRequestBodyCreateGetProcessDataResponseCmd);
        } catch (Exception e2) {
            MyLog.e(e2.getMessage());
            MyLog.e(TAG, "未查询到当前手机存在可用钥匙，请检查是否已经钥匙激活或下载");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0xC2));
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void handleMsgId02CommandId01(g.b bVar) {
        MyLog.d("收到车端测距请求msg02 command01");
        List listD = d.b.d(bVar.d().a());
        if (listD.isEmpty()) {
            MyLog.d("handleMsgId02CommandId01->解析payload失败");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
        } else if (((e.c) listD.get(0)).c() != 1) {
            sendCommand(CommandCenter.getInstance().createNotSupportCmd());
            MyLog.e("其他测距类别, 暂不支持");
        } else {
            sendCommand(CommandCenter.getInstance().createRangingLocation());
            MyLog.d("startAdvertiser ");
            mService.a(this.mAdvertiseCallback);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void handleMsgId02CommandId03(String str, boolean z2) {
        Response responseGenerateResponseByCarStatusCode;
        Object[] objArr = new Object[2];
        objArr[0] = z2 ? "icce" : "";
        objArr[1] = str;
        MyLog.d(String.format("收到%s RKE车控响应->%s", objArr));
        List listD = d.b.d(str);
        Callback callback = this.mCallBackHashMap.get(21);
        if (listD.isEmpty() || listD.size() <= 0) {
            this.mHandler.removeMessages(1, this.currentControlCmdType);
            Object[] objArr2 = new Object[1];
            objArr2[0] = z2 ? "icce" : "";
            MyLog.d(String.format("%s RKE车控响应解析异常", objArr2));
            if (callback != null) {
                callback.onFail("");
                removeCallback(21);
                return;
            }
            return;
        }
        e.c cVar = (e.c) listD.get(0);
        if (cVar.a().equals("00")) {
            responseGenerateResponseByCarStatusCode = StatusCenter.getInstance().generateResponseByCarStatusCode(StatusCenter.STATUS_SUCCESS_CODE_0_0X00);
            if (callback != null) {
                callback.onSuccess("");
                removeCallback(21);
            }
        } else {
            Object[] objArr3 = new Object[2];
            objArr3[0] = z2 ? "icce" : "";
            objArr3[1] = cVar.a();
            MyLog.d(String.format("收到%s RKE车控执行失败->value:%s", objArr3));
            responseGenerateResponseByCarStatusCode = StatusCenter.getInstance().generateResponseByCarStatusCode(cVar.a());
            if (callback != null) {
                callback.onFail("");
                removeCallback(21);
            }
        }
        responseGenerateResponseByCarStatusCode.data = this.currentControlCmdType;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void handleMsgId02CommandId04(String str, boolean z2) {
        Object[] objArr = new Object[2];
        objArr[0] = z2 ? "icce" : "";
        objArr[1] = str;
        MyLog.d(String.format("收到%s RKE挑战信息响应->%s", objArr));
        List listD = d.b.d(str);
        if (listD.isEmpty() || listD.size() <= 0) {
            this.mHandler.removeMessages(1, this.currentControlCmdType);
            Object[] objArr2 = new Object[1];
            objArr2[0] = z2 ? "icce" : "";
            MyLog.d(String.format("%s RKE挑战信息响应TLV解析异常", objArr2));
            this.mWholeCallback.cmdResult(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        e.c cVar = (e.c) listD.get(0);
        if (!cVar.a().equals("00")) {
            this.mHandler.removeMessages(1, this.currentControlCmdType);
            Object[] objArr3 = new Object[2];
            objArr3[0] = z2 ? "icce" : "";
            objArr3[1] = cVar.a();
            MyLog.d(String.format("%s RKE挑战信息错误->value:%s", objArr3));
            if (TextUtils.equals(cVar.a(), StatusCenter.STATUS_CAR_CODE_6_0x04_RET_KPRE)) {
                this.mWholeCallback.cmdResult(StatusCenter.getInstance().generateResponseByCarStatusCode(StatusCenter.STATUS_CAR_CODE_6_0x04_RET_KPRE));
                return;
            }
            return;
        }
        e.c cVar2 = (e.c) listD.get(1);
        this.rke_rnd = cVar2.a();
        Object[] objArr4 = new Object[2];
        objArr4[0] = z2 ? "icce" : "";
        objArr4[1] = cVar2.a();
        MyLog.d(String.format("%s RKE->rnd->%s", objArr4));
        if (z2) {
            sendRealCtlCmdToCarByIcce(CommandCenter.getInstance().createRemoteVehicleControlCmd(this.currentControlCmdType, ByteUtil.hexStr2bytes(this.rke_rnd)));
        } else {
            sendRealCtlCmdToCarByBle(this.currentControlCmdType);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void handleMsgId02CommandId05(g.b bVar) {
        g.d dVarD = bVar.d();
        MyLog.d("收到获取车辆信息响应->" + dVarD.toString());
        List listD = d.b.d(dVarD.a());
        if (listD.isEmpty() || listD.size() <= 1) {
            MyLog.d("handleMsgId02CommandId05->解析payload失败");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        e.c cVar = (e.c) listD.get(1);
        byte bC = cVar.c();
        String strA = cVar.a();
        if (bC == 1) {
            MyLog.d("收到获取车辆信息响应:上条指令执行情况 type=0x01,value=" + strA);
            return;
        }
        if (bC == 2) {
            MyLog.d("收到获取车辆信息响应:锁状态 type=0x02,value=" + strA);
            return;
        }
        if (bC == 3) {
            MyLog.d("收到获取车辆信息响应:引擎状态 type=0x03,value=" + strA);
            return;
        }
        if (bC != 4) {
            return;
        }
        MyLog.d("收到获取车辆信息响应:窗状态 type=0x04,value=" + strA);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void handleMsgId02CommandId06(g.d dVar) {
        List listD = d.b.d(dVar.a());
        if (listD.isEmpty()) {
            MyLog.d("handleMsgId02CommandId06->解析payload失败");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        e.c cVar = (e.c) listD.get(0);
        MyLog.i("  0x0206 获取移动终端信息 : " + cVar.toString());
        if ("030100".equalsIgnoreCase(cVar.a())) {
            if (this.mWholeCallback != null) {
                this.mWholeCallback.onNotifyAppCarInfo(getAuxiliary());
                return;
            }
            return;
        }
        if (StatusCenter.STATUS_CAR_CODE_6_0x04_RET_KPRE.equals(cVar.a())) {
            MyLog.d("process extra calibration");
            processExtraCalibration();
        } else {
            MyLog.d("车端反馈移动终端数据有问题");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0xC4));
        }
    }

    private void handleMsgId02CommandId08(g.b bVar) {
        MyLog.d("ICCE->收到获取ICCE版本请求");
        g.d dVarD = bVar.d();
        MyLog.d("ICCE->车端ICCE版本为:" + dVarD.a());
        String strA = ((e.c) d.b.d(dVarD.a()).get(0)).a();
        String strSubstring = strA.substring(0, 4);
        handICCEVersion(Constants.SDK_ICCE_VERSION, strA.substring(4));
        CallBack callBack2 = callBack;
        if (callBack2 != null) {
            callBack2.carSoftVersion(strSubstring);
        }
        responseICCESync();
        CallBack callBack3 = callBack;
        if (callBack3 != null) {
            callBack3.onICCEConsultReady();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void handleMsgId02CommandId0A(g.b bVar) {
        g.d dVarD = bVar.d();
        MyLog.d("收到车端可使用离线次数响应playLoad" + dVarD.a());
        List listD = d.b.d(dVarD.a());
        if (listD.isEmpty() || listD.size() <= 1) {
            MyLog.d("handleMsgId02CommandId0A->解析payload失败");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        e.c cVar = (e.c) listD.get(1);
        MyLog.d("可使用离线次数为:" + cVar.a());
        callBack.offlineCount(cVar.a());
    }

    private void handleMsgId03CommandId01(g.d dVar) {
        MyLog.i("移动终端主动向车辆通知移动终端的状态信息后收到车端响应 0301指令");
        List listD = d.b.d(dVar.a());
        if (listD.isEmpty()) {
            MyLog.d("handleMsgId03CommandId01->解析payload失败");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        for (int i2 = 0; i2 < listD.size(); i2++) {
            MyLog.i(String.format(Locale.CHINA, "响应0301指令内容为 : %d %s", Integer.valueOf(i2), ((e.c) listD.get(i2)).toString()));
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void handleMsgId03CommandId02(String str, String str2, Boolean bool) {
        MyLog.d("收到车辆状态通知:" + str2);
        List listD = d.b.d(str2);
        if (listD.isEmpty()) {
            MyLog.d("handleMsgId03CommandId02->解析payload失败");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        e.c cVar = (e.c) listD.get(0);
        byte bC = cVar.c();
        String strA = cVar.a();
        if (bC == 1) {
            MyLog.d("收到车辆状态通知:车辆状态变化 type=0x01,value=" + strA);
            sendCommand(CommandCenter.getInstance().createCarStatsNotifyRespCmd(ControlCmdType.VEHICLE_STATUS_CHANGE));
            if (strA.equals(StatusCenter.STATUS_CAR_CODE_6_0x08_RET_AUTH)) {
                ForegroundReconnect.vehicleEnded();
                disconnectBle();
                MyLog.d("收到车辆状态通知:车辆状态变化 type=0x01,value=08 车端蓝牙已断开");
            } else {
                MyLog.d("收到车辆状态通知:车辆状态变化 type=0x01,value=" + strA);
            }
            this.mWholeCallback.onCarChangeStatusReceived(strA);
            return;
        }
        if (bC != 2) {
            if (bC != 3) {
                if (bC != 4) {
                    return;
                }
                MyLog.d(TAG, "0x0302 0x04 data:" + strA);
                this.mWholeCallback.onCarChangeStatusReceived(strA);
                return;
            }
            MyLog.d("收到车端心跳包-----------" + strA);
            if (mService.d()) {
                BleRequestBody bleRequestBodyCreateCarStatsNotifyRespCmd = CommandCenter.getInstance().createCarStatsNotifyRespCmd(ControlCmdType.VEHICLE_STATUS_FEEDBACK);
                if (isPhoneSupportICCE()) {
                    MyLog.d("响应心跳包华为");
                } else {
                    MyLog.d("响应心跳包");
                    sendCmd(bleRequestBodyCreateCarStatsNotifyRespCmd);
                }
            }
            callBack.onHeartBeatDataReceived(str, StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_3_0X01_VEHICLE_STATUS_DATA, strA, ""));
            if (this.mHasAuthSuccess || !this.isBleStabilityTest) {
                return;
            }
            MyLog.e(TAG, "收到车端心跳包,没有走认证流程板子却发心跳包，并默认认证成功，准备断连重新扫描， disconnectble()");
            disconnectBle();
            return;
        }
        if (bool.booleanValue()) {
            MyLog.d("华为认证结果通知");
            PhoneType phoneType = new PhoneType();
            phoneType.type = 1;
            phoneType.isOpenWallet = true;
            phoneType.result = true;
            phoneType.macAddress = str;
            DKConfigManager.getInstance().setPhoneType(phoneType);
        } else {
            MyLog.d("非华为认证结果通知");
        }
        sendCommand(CommandCenter.getInstance().createCarStatsNotifyRespCmd(ControlCmdType.VEHICLE_APDU_EXECUTION_RESULT));
        MyLog.i("0302指令 Auth  notify payload数据 : " + str2);
        MyLog.i("0302指令 Auth  notify 认证结果: " + cVar.toString());
        if (TextUtils.equals(strA, "00")) {
            DigitalKeyService.e eVar = mService;
            this.mHasAuthSuccess = true;
            eVar.b(true);
            MyLog.d("  Auth notify success ");
            cardAtcIncrease();
            if (this.isBleStabilityTest) {
                MyLog.d(TAG, "认证成功，稳定性测试条件下，0.5s 后开始发送信息");
                sendStartBle();
            }
        } else {
            DigitalKeyService.e eVar2 = mService;
            this.mHasAuthSuccess = false;
            eVar2.b(false);
            MyLog.e("  Auth notify fail  ");
            if (TextUtils.equals(strA, StatusCenter.STATUS_CAR_CODE_6_0x60_COMM_MSG_CONNECT_NUM_EXPIRED)) {
                this.mWholeCallback.cmdResult(StatusCenter.getInstance().generateResponseByCarStatusCode(StatusCenter.STATUS_CAR_CODE_6_0x60_COMM_MSG_CONNECT_NUM_EXPIRED));
            } else {
                this.mWholeCallback.cmdResult(StatusCenter.getInstance().generateResponseByCarStatusCode(strA));
            }
        }
        this.mWholeCallback.onAuthStatusChanged(this.mHasAuthSuccess);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void handleMsgId03CommandId03(String str, String str2) {
        this.mHandler.removeMessages(1, this.currentControlCmdType);
        List listD = d.b.d(str2);
        if (listD.isEmpty()) {
            MyLog.e("handleMsgId03CommandId03 车端返回Payload数据TLV参数解析错误");
            this.mWholeCallback.cmdResult(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        List listD2 = d.b.d(((e.c) listD.get(0)).a());
        MyLog.e("handleMsgId03CommandId03 0303 TLV.size:" + listD2.size());
        if (listD2.isEmpty()) {
            MyLog.e("0303 车端返回Payload数据TLV参数解析错误");
            this.mWholeCallback.cmdResult(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        e.c cVar = (e.c) listD2.get(0);
        byte bC = cVar.c();
        String strA = cVar.a();
        if (bC != 1) {
            if (bC != 2) {
                if (bC == 3 && TextUtils.isEmpty(str)) {
                    this.mWholeCallback.onCarChangeStatusReceived(strA);
                    return;
                }
                return;
            }
            MyLog.d("收到车辆向APP通知的车辆信息:车辆安全提醒以便拉活APP通知 type=0x02,TBD=" + strA);
            sendCommand(CommandCenter.getInstance().createCarInfoNotifyRespCmd(ControlCmdType.VEHICLE_SAFETY_ALERT_TO_ACTIVATE_APP_NOTIFICATION));
            callBack.onCarSafeAlarmReceived(str, StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_3_0X02_VEHICLE_SAFE_ALARM, strA, "收到车辆安全提醒"));
            return;
        }
        sendCommand(CommandCenter.getInstance().createCarInfoNotifyRespCmd(ControlCmdType.VEHICLE_CONTROL_EXECUTION_RESULT_DATA));
        MyLog.d("收到车辆向APP通知的车辆信息:车控执行结果数据 type=0x01,value=" + strA);
        if (TextUtils.isEmpty(strA) || strA.length() != 12) {
            MyLog.e("车端响应数据格式有误");
            this.mWholeCallback.cmdResult(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        String strSubstring = strA.substring(8, 10);
        if (TextUtils.equals(strSubstring, "00")) {
            this.mWholeCallback.cmdResult(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_4_0X00_VEHICLE_CONTROL_EXECUTION_RESULT, this.currentControlCmdType, strSubstring));
            this.currentControlCmdType.equals(ControlCmdType.CAR_DOOR_UNLOCK);
        } else {
            this.mWholeCallback.cmdResult(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_4_0X01_VEHICLE_CONTROL_EXECUTION_RESULT, this.currentControlCmdType, strA.substring(10)));
        }
    }

    private void handleMsgId03CommandId04(g.b bVar) {
        MyLog.d("RTC->step 1 收到车辆RTC或白名单请求");
        List listD = d.b.d(bVar.d().a());
        if (listD.isEmpty()) {
            MyLog.d("handleMsgId03CommandId04->解析payload失败");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        List listD2 = d.b.d(((e.c) listD.get(0)).a());
        if (listD2.isEmpty()) {
            MyLog.d("RTC->解析tlv异常");
            MyLog.d("handleMsgId03CommandId04->解析payload失败");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        e.c cVar = (e.c) listD2.get(0);
        String strA = cVar.a();
        byte bC = cVar.c();
        MyLog.d("RTC->step 1 参数 rnd--- " + strA + " , type = " + ((int) bC));
        if (bC == 1) {
            MyLog.d(TAG, "掉电RTC请求");
            responseRTCSync(1);
            responseRTCASyncWrap(strA, false);
            return;
        }
        if (bC == 2) {
            MyLog.d(TAG, "周期RTC请求");
            responseRTCSync(2);
            responseRTCASync(strA, 2, false, getCountFromRnd(strA));
            return;
        }
        if (bC == 3) {
            responseRTCSync(3);
            responseRTCASync(strA, 3, false, getCountFromRnd(strA));
            return;
        }
        if (bC != 4) {
            return;
        }
        String strA2 = cVar.a();
        try {
            String strSubstring = strA2.substring(2);
            responseRTCSync(4);
            responseRTCASync(strSubstring, 4, false, getCountFromRnd(strA));
            MyLog.d(" 白名单 离线呼吸机制  data = " + strA2);
        } catch (Exception e2) {
            MyLog.d("白名单 离线呼吸机制 exception =  " + e2.getMessage());
        }
    }

    private void handleMsgId03CommandId05(g.b bVar) {
        g.d dVarD = bVar.d();
        MyLog.d("RTC->step 3.1 收到车端结果反馈playLoad=" + dVarD.toString());
        List listD = d.b.d(dVarD.a());
        if (listD.isEmpty()) {
            MyLog.d("handleMsgId03CommandId05->解析payload失败");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        List listD2 = d.b.d(((e.c) listD.get(1)).a());
        if (listD2.isEmpty()) {
            MyLog.d("handleMsgId03CommandId05->解析payload失败");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        e.c cVar = (e.c) listD2.get(0);
        byte bC = cVar.c();
        String strA = cVar.a();
        if (!strA.equals("00")) {
            MyLog.d("handleMsgId03CommandId05->收到车端错误响应码" + strA);
            callBack.error(StatusCenter.getInstance().generateResponseByCarStatusCode(strA));
            return;
        }
        if (bC == 1) {
            SPUtils.getInstance().removeValue(Constants.SP_RTC_RND);
            MyLog.d("RTC->step 3.21收到车端RTC时钟校准反馈" + strA);
        } else if (bC == 2) {
            MyLog.d("RTC->step 3.31收到车端身份有效性校验服务反馈" + strA);
        }
        SPUtils.getInstance().removeValue(Constants.REQUEST_SIGN_RND, Constants.REQUEST_SIGN_TYPE);
    }

    private void handleMsgId80CommandId01(g.b bVar) {
        List listD = d.b.d(bVar.d().a());
        if (listD.isEmpty()) {
            MyLog.e("handleMsgId80CommandId01->PayloadTLV参数解析错误");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        String strA = ((e.c) listD.get(0)).a();
        if (!TextUtils.equals(strA, "00")) {
            MyLog.e("handleMsgId80CommandId01 错误码为" + strA);
            return;
        }
        if (listD.size() > 1) {
            e.c cVar = (e.c) listD.get(1);
            byte bC = cVar.c();
            String strA2 = cVar.a();
            if (bC == 1) {
                MyLog.d("钥匙激活 step3 解析 车端返回的 sp12 ,pk2, bleNum");
                MyLog.d("pk2,bleNum,sp12=" + strA2);
                String strSubstring = strA2.substring(0, 130);
                this.bleNum = strA2.substring(130, 168);
                String strSubstring2 = strA2.substring(168);
                MyLog.d("钥匙激活 step4 转发 车端返回的 sp12 ,pk2, bleNum 给云端");
                MyLog.d(String.format("pk2=%s,bleNum=%s,sp12=%s", strSubstring, this.bleNum, strSubstring2));
                WholeCallback wholeCallback = this.mWholeCallback;
                if (wholeCallback != null) {
                    wholeCallback.onTemporaryKeyInfo(strSubstring, strSubstring2, this.bleNum);
                    return;
                }
                return;
            }
            if (bC == 2) {
                MyLog.d("钥匙激活 step6 车端返回激活条件和ka =" + strA2);
                WholeCallback wholeCallback2 = this.mWholeCallback;
                if (wholeCallback2 != null) {
                    wholeCallback2.onKeyActivationInfo(strA2, this.bleNum);
                    return;
                }
                return;
            }
            if (bC != 3) {
                return;
            }
            MyLog.d("钥匙激活 step9 收到车端灌装成功通知");
            String stringValue = SPUtils.getInstance().getStringValue(Constants.SP_VIN);
            MyLog.d("当前vin->" + stringValue);
            updateActivationStatus(stringValue);
            WholeCallback wholeCallback3 = this.mWholeCallback;
            if (wholeCallback3 != null) {
                wholeCallback3.onActivationStatus(true);
            }
        }
    }

    private void handleMsgId80CommandId02(g.b bVar) {
        String strA = bVar.d().a();
        MyLog.d("收到RTC手动校准响应 TLV0+TLV1" + strA);
        List listD = d.b.d(strA);
        if (listD.isEmpty()) {
            MyLog.e("handleMsgId80CommandId02->PayloadTLV参数解析错误");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        if (listD.size() <= 1) {
            Object[] objArr = new Object[1];
            objArr[0] = TextUtils.equals(((e.c) listD.get(0)).a(), "00") ? "成功" : "失败";
            MyLog.d(String.format("收到车端RTC手动校准[%s]响应", objArr));
            return;
        }
        e.c cVar = (e.c) listD.get(1);
        byte bC = cVar.c();
        if (bC != 1) {
            if (bC != 2) {
                return;
            }
            Object[] objArr2 = new Object[1];
            objArr2[0] = TextUtils.equals(cVar.a(), "00") ? "成功" : "失败";
            MyLog.d(String.format("收到车端RTC手动校准[%s]响应", objArr2));
            return;
        }
        String strA2 = cVar.a();
        String stringValue = SPUtils.getInstance().getStringValue(Constants.SP_VIN);
        MyLog.d("当前vin->" + stringValue);
        MyLog.e("手动校准RTC，目前已经取消");
        responseManualRTCASync(strA2, stringValue);
    }

    private void handleMsgId80CommandId03(g.b bVar) {
        String strA = bVar.d().a();
        MyLog.d("收到车端日志查询响应 TLV0+TLV1 ：" + strA);
        if (strA.length() < 6) {
            MyLog.e("日志数据格式错误");
            MyLog.e("handleMsgId80CommandId03->PayloadTLV参数解析错误");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        String strSubstring = strA.substring(0, 6);
        List listD = d.b.d(strSubstring);
        if (listD.isEmpty()) {
            MyLog.e("日志数据Payload格式解析错误");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07));
            return;
        }
        String strA2 = ((e.c) listD.get(0)).a();
        if (strA2.equals("00")) {
            TlvMessageCarLog tlvMessageCarLogE = d.b.e(strA.substring(strSubstring.length()));
            MyLog.d(String.format("收到车端车端返回日志数据[%s]响应", tlvMessageCarLogE.toString()));
            callBack.readCarLogs(tlvMessageCarLogE);
        } else {
            MyLog.e("查询日志车端返回错误码：" + strA2);
            callBack.error(StatusCenter.getInstance().generateResponseByCarStatusCode(strA2));
        }
    }

    private void handleMsgId80CommandId07(g.b bVar) {
        String strA = bVar.d().a();
        MyLog.d(String.format("收到8007响应->%s", strA));
        List listD = d.b.d(strA);
        if (listD.size() == 0) {
            MyLog.d("handleMsgId80CommandId07->解析8007车端响应时解析payload失败");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07, "手机端蓝牙稳定性测试-解析车端响应时解析payload失败"));
            return;
        }
        String strA2 = ((e.c) listD.get(0)).a();
        if (!strA2.equals("00")) {
            MyLog.d("解析8007车端响应时状态失败，错误码为：" + strA2);
            callBack.error(StatusCenter.getInstance().generateResponseByCarStatusCode(strA2));
            return;
        }
        e.c cVar = (e.c) listD.get(1);
        String strA3 = cVar.a();
        byte bC = cVar.c();
        if (bC == 1) {
            MyLog.d("开启手机测试响应成功:" + strA3);
            BleRequestBody bleRequestBodyCreateBluetoothStabilityTestPacketsCmd = CommandCenter.getInstance().createBluetoothStabilityTestPacketsCmd("00000000000000000001");
            this.mPhoneBleStabilityTestPackets = new BleStabilityTestPacketsBean(bleRequestBodyCreateBluetoothStabilityTestPacketsCmd);
            sendCmd(bleRequestBodyCreateBluetoothStabilityTestPacketsCmd);
            Handler handler = this.mHandler;
            handler.sendMessageDelayed(Message.obtain(handler, 2, this.mPhoneBleStabilityTestPackets), getDigitalKeyConfig().bluetoothStabilityTestPeriod);
            return;
        }
        if (bC != 2) {
            return;
        }
        MyLog.d("关闭手机测试响应成功:" + strA3);
        this.mHandler.removeMessages(2);
        BleStabilityTestPacketsBean bleStabilityTestPacketsBean = this.mPhoneBleStabilityTestPackets;
        MyLog.d(String.format("当前手机端发送测试包数量和最新序列号为[%s-%s],车端收到的测试包数量和最新序列号为[%s]", bleStabilityTestPacketsBean.packetCount, bleStabilityTestPacketsBean.serialNumber, strA3));
        this.phoneRequestCount += Integer.valueOf(this.mPhoneBleStabilityTestPackets.packetCount, 16).intValue();
        this.carResponseCount += Integer.valueOf(strA3.substring(0, 6), 16).intValue();
    }

    private void handleMsgId80CommandId08(g.b bVar) {
        String strA = bVar.d().a();
        MyLog.d(String.format("收到8008响应->%s", strA));
        List listD = d.b.d(strA);
        if (listD.size() == 0) {
            MyLog.d("handleMsgId80CommandId08->解析8008车端响应时解析payload失败");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0x07, "车端蓝牙稳定性测试-解析车端响应时解析payload失败"));
            return;
        }
        e.c cVar = (e.c) listD.get(0);
        byte bC = cVar.c();
        String strA2 = cVar.a();
        if (bC == 3) {
            MyLog.d("开始统计车端响应的数据");
            BleStabilityTestPacketsBean bleStabilityTestPacketsBean = this.mCarBleStabilityTestPackets;
            bleStabilityTestPacketsBean.serialNumber = HexUtils.increaseHex(bleStabilityTestPacketsBean.serialNumber);
            BleStabilityTestPacketsBean bleStabilityTestPacketsBean2 = this.mCarBleStabilityTestPackets;
            bleStabilityTestPacketsBean2.packetCount = HexUtils.increaseHex(bleStabilityTestPacketsBean2.packetCount);
            return;
        }
        if (bC == 0) {
            if (!strA2.equals("00")) {
                MyLog.d("解析8008车端响应时状态失败，错误码为：" + strA2);
                callBack.error(StatusCenter.getInstance().generateResponseByCarStatusCode(strA2));
                return;
            }
            e.c cVar2 = (e.c) listD.get(1);
            byte bC2 = cVar2.c();
            String strA3 = cVar2.a();
            if (bC2 == 1) {
                MyLog.d("开启车端测试响应成功" + strA3);
                BleStabilityTestPacketsBean bleStabilityTestPacketsBean3 = new BleStabilityTestPacketsBean((BleRequestBody) null);
                this.mCarBleStabilityTestPackets = bleStabilityTestPacketsBean3;
                bleStabilityTestPacketsBean3.serialNumber = "00000000000000000000";
                bleStabilityTestPacketsBean3.packetCount = "000000";
                return;
            }
            if (bC2 != 2) {
                return;
            }
            MyLog.d("关闭车端测试响应成功" + strA3);
            BleStabilityTestPacketsBean bleStabilityTestPacketsBean4 = this.mCarBleStabilityTestPackets;
            String str = String.format("当前手机端接收车端测试包数量和最新序列号为[%s-%s],车端发送的测试包数量和最新序列号为[%s]", bleStabilityTestPacketsBean4.packetCount, bleStabilityTestPacketsBean4.serialNumber, strA3);
            MyLog.d(TAG, "test 1");
            MyLog.d(TAG, str);
            this.phoneResponseCount += Integer.valueOf(this.mCarBleStabilityTestPackets.packetCount, 16).intValue();
            this.carRequestCount += Integer.valueOf(strA3.substring(0, 6), 16).intValue();
            MyLog.d(TAG, "test 2");
            if (this.bleStabilityCallBack != null) {
                returnStabilityData();
            } else {
                MyLog.d(TAG, " bleStabilityCallBack is null ");
            }
            MyLog.d(TAG, "disconnectBle(）  begin to disconnect");
            disconnectBle();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void handleMsgId80CommandId80(g.b bVar) {
        MyLog.d(String.format("收到泊车请求响应->%s", bVar.toString()));
        this.mWholeCallback.onParkAckReturn();
    }

    /* JADX INFO: Access modifiers changed from: private */
    /* JADX WARN: Code duplicated, block: B:31:0x00b7 A[PHI: r1
  0x00b7: PHI (r1v9 com.uaes.z_one.pub.park.ParkResult) = 
  (r1v8 com.uaes.z_one.pub.park.ParkResult)
  (r1v10 com.uaes.z_one.pub.park.ParkResult)
  (r1v11 com.uaes.z_one.pub.park.ParkResult)
  (r1v12 com.uaes.z_one.pub.park.ParkResult)
  (r1v13 com.uaes.z_one.pub.park.ParkResult)
  (r1v14 com.uaes.z_one.pub.park.ParkResult)
  (r1v15 com.uaes.z_one.pub.park.ParkResult)
  (r1v16 com.uaes.z_one.pub.park.ParkResult)
 binds: [B:9:0x005a, B:12:0x0067, B:15:0x0074, B:18:0x0081, B:21:0x008e, B:24:0x009b, B:27:0x00a8, B:30:0x00b5] A[DONT_GENERATE, DONT_INLINE]] */
    public void handleMsgId80CommandId81(g.b bVar) {
        String strA = bVar.d().a();
        MyLog.d(String.format("收到泊车请求结果响应->%s", strA));
        List listD = d.b.d(strA);
        if (CollectionUtils.isNotEmpty(listD)) {
            e.c cVar = (e.c) listD.get(0);
            MyLog.d(String.format("tlv->%S", cVar.a()));
            if (cVar.c() != 97) {
                if (cVar.c() == 1) {
                    this.mWholeCallback.onCarCycleStatusReturn(cVar.a());
                    return;
                }
                return;
            }
            ParkResult parkResult = ParkResult.OtherReason;
            byte[] bArrHexStringToBytes = HexUtils.hexStringToBytes(cVar.a());
            if (ArrayUtils.isNotEmpty(bArrHexStringToBytes)) {
                ParkResult parkResult2 = ParkResult.Approved;
                if (com.blankj.utilcode.util.ArrayUtils.equals(bArrHexStringToBytes, parkResult2.getValue())) {
                    parkResult = parkResult2;
                } else {
                    parkResult2 = ParkResult.PowerModeNotRun;
                    if (com.blankj.utilcode.util.ArrayUtils.equals(bArrHexStringToBytes, parkResult2.getValue())) {
                        parkResult = parkResult2;
                    } else {
                        parkResult2 = ParkResult.AuthenticationFailure;
                        if (com.blankj.utilcode.util.ArrayUtils.equals(bArrHexStringToBytes, parkResult2.getValue())) {
                            parkResult = parkResult2;
                        } else {
                            parkResult2 = ParkResult.FeatureTimeout;
                            if (com.blankj.utilcode.util.ArrayUtils.equals(bArrHexStringToBytes, parkResult2.getValue())) {
                                parkResult = parkResult2;
                            } else {
                                parkResult2 = ParkResult.FeatureNotSupported;
                                if (com.blankj.utilcode.util.ArrayUtils.equals(bArrHexStringToBytes, parkResult2.getValue())) {
                                    parkResult = parkResult2;
                                } else {
                                    parkResult2 = ParkResult.LostCommunication;
                                    if (com.blankj.utilcode.util.ArrayUtils.equals(bArrHexStringToBytes, parkResult2.getValue())) {
                                        parkResult = parkResult2;
                                    } else {
                                        parkResult2 = ParkResult.SystemBusy;
                                        if (com.blankj.utilcode.util.ArrayUtils.equals(bArrHexStringToBytes, parkResult2.getValue())) {
                                            parkResult = parkResult2;
                                        } else {
                                            parkResult2 = ParkResult.ADASFunctionWorking;
                                            if (com.blankj.utilcode.util.ArrayUtils.equals(bArrHexStringToBytes, parkResult2.getValue())) {
                                                parkResult = parkResult2;
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            MyLog.d(parkResult.getDescription());
            this.mWholeCallback.onParkResultReturn(parkResult);
            sendCommand(CommandCenter.getInstance().createParkResponseCmd());
        }
    }

    private void initWalletNotify(Context context) {
        registerSERecevier(context);
    }

    private boolean isCurrentBluetoothConnected() {
        MyLog.d(TAG, " bleStatus: " + this.bleStatus);
        return this.bleStatus == 2;
    }

    private boolean isKeyInfoExist() {
        Set<String> keyInfo = SPUtils.getInstance().getKeyInfo();
        return (keyInfo == null || keyInfo.isEmpty()) ? false : true;
    }

    private boolean isPhoneSupportICCE() {
        PhoneType phoneType = DKConfigManager.getInstance().getPhoneType();
        return phoneType != null && phoneType.type == 1 && phoneType.result;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public boolean isPhoneSupportICCE2() {
        String str;
        PhoneType phoneType = DKConfigManager.getInstance().getPhoneType();
        if (phoneType == null || (str = phoneType.macAddress) == null) {
            return false;
        }
        WalletBleManager walletBleManager = this.walletBleManager;
        if (walletBleManager != null) {
            walletBleManager.setMac(str);
        }
        return phoneType.type == 1 && phoneType.result && phoneType.isOpenWallet;
    }

    static /* synthetic */ void lambda$sendHwMessage$3(Throwable th) throws Exception {
        MyLog.i("wallet sendHwMessage onError: " + th.getMessage());
        Response responseGenerateResponseByPhoneStatusCode = StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0xCD);
        responseGenerateResponseByPhoneStatusCode.message = th.getMessage();
        callBack.cmdResult(responseGenerateResponseByPhoneStatusCode);
    }

    private void processExtraCalibration() {
        AuxiliaryInfoJson auxiliaryInfoJson;
        try {
            auxiliaryInfoJson = (AuxiliaryInfoJson) new Gson().fromJson(getAuxiliary(), AuxiliaryInfoJson.class);
        } catch (Exception e2) {
            e2.printStackTrace();
            auxiliaryInfoJson = null;
        }
        MyLog.d("auxiliaryInfo: " + auxiliaryInfoJson);
        if (auxiliaryInfoJson == null || TextUtils.isEmpty(auxiliaryInfoJson.signatureSupp) || TextUtils.isEmpty(auxiliaryInfoJson.calibrationDataSupp)) {
            return;
        }
        sendCommand(CommandCenter.getInstance().createExtraCalibrationResponseCmd(auxiliaryInfoJson.signatureSupp, auxiliaryInfoJson.calibrationDataSupp));
    }

    private void registerSERecevier(Context context) {
        NotifyEventTypeRecevier notifyEventTypeRecevier = new NotifyEventTypeRecevier();
        IntentFilter intentFilter = new IntentFilter();
        intentFilter.addAction("com.huawei.wallet.action.notify_event_type");
        context.registerReceiver(notifyEventTypeRecevier, intentFilter);
    }

    private void removeCallback(int i2) {
        HashMap<Integer, Callback> map = this.mCallBackHashMap;
        if (map != null) {
            map.remove(Integer.valueOf(i2));
        }
    }

    private void responseICCESync() {
        MyLog.d(String.format("获取手机端ICCE版本为%s:并响应给车端", Constants.SDK_ICCE_VERSION));
        BleRequestBody bleRequestBodyCreateObtainPhoneICCECmd = CommandCenter.getInstance().createObtainPhoneICCECmd(Constants.SDK_ICCE_VERSION);
        MyLog.d(TAG, " responseICCESync() " + bleRequestBodyCreateObtainPhoneICCECmd.f().a());
        sendCmd(bleRequestBodyCreateObtainPhoneICCECmd);
    }

    private void responseManualRTCASync(String str, String str2) {
    }

    private void responseRTCASync(String str, int i2, boolean z2, String str2) {
        this.rtcRnd = str;
        this.rtcType = i2;
        responseRTCASync(str, i2, str2);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void responseRTCASyncForRecover(String str, int i2) {
        MyLog.d(String.format("recover request sign step 2 异步从云端请求对数据的签名时间同步[%s]", Integer.valueOf(i2)));
        SPUtils.getInstance().getStringValue(Constants.SP_APP_LOGIN_TOKEN);
        String stringValue = SPUtils.getInstance().getStringValue(Constants.SP_VIN);
        MyLog.d(String.format("recover request sign step 2.1 [%s]时钟同步参数 rnd = %s vin = %s", Integer.valueOf(i2), str, stringValue));
        this.keyDao.queryActiveDKByVin(stringValue);
    }

    private void responseRTCASyncWrap(String str, boolean z2) {
        String stringValue = SPUtils.getInstance().getStringValue(Constants.SP_RTC_RND);
        if (TextUtils.isEmpty(stringValue)) {
            responseRTCASync(str, 1, z2, getCountFromRnd(str));
            return;
        }
        RTCTimeSyncWrapperBean rTCTimeSyncWrapperBean = (RTCTimeSyncWrapperBean) new Gson().fromJson(stringValue, RTCTimeSyncWrapperBean.class);
        String str2 = rTCTimeSyncWrapperBean.rnd;
        String str3 = rTCTimeSyncWrapperBean.encryptedTime;
        if (!str.equals(str2) || TextUtils.isEmpty(str3)) {
            responseRTCASync(str, 1, z2, getCountFromRnd(str));
        } else {
            sendCmd(CommandCenter.getInstance().createForwardResASync(1, str3));
        }
    }

    private void responseRTCSync(int i2) {
        try {
            if (i2 == 1) {
                MyLog.d(String.format("RTC->step 1.1 响应车端%sACK", "掉电RTC同步"));
            } else if (i2 == 2) {
                MyLog.d(String.format("RTC->step 1.1 响应车端%sACK", "周期RTC同步"));
            } else if (i2 == 3) {
                MyLog.d(String.format("RTC->step 1.1 响应车端%sACK", "白名单认证或解冻"));
            } else if (i2 == 4) {
                MyLog.d(String.format("RTC->step 1.1 响应车端%sACK", "白名单离线呼吸"));
            }
            sendCmd(CommandCenter.getInstance().createForwardResSync(i2));
        } catch (Exception e2) {
            MyLog.e("responseRTC error : " + e2.getMessage());
        }
    }

    private void returnStabilityData() {
        BleStabilityBean bleStabilityBean = new BleStabilityBean();
        bleStabilityBean.phoneRequestCount = this.phoneRequestCount;
        bleStabilityBean.carResponseCount = this.carResponseCount;
        bleStabilityBean.carRequestCount = this.carRequestCount;
        bleStabilityBean.phoneResponseCount = this.phoneResponseCount;
        bleStabilityBean.connectCount = this.connectCount;
        bleStabilityBean.connectedCount = this.connectedCount;
        MyLog.d(TAG, " bleStabilityCallBack is not null， begin to return stability data:" + bleStabilityBean.toString());
        BleStabilityCallBack bleStabilityCallBack = this.bleStabilityCallBack;
        if (bleStabilityCallBack != null) {
            bleStabilityCallBack.onBleStabilityTestResult(bleStabilityBean);
        }
        cleanBleStabilityData();
    }

    private boolean saveVkData(String str) {
        ActiveKeyJson activeKeyJson = (ActiveKeyJson) new Gson().fromJson(str, ActiveKeyJson.class);
        Set<String> keyInfo = SPUtils.getInstance().getKeyInfo();
        Iterator<String> it = keyInfo.iterator();
        if (it != null && keyInfo.size() > 0) {
            Log.d(TAG, " sets.size: " + keyInfo.size() + " " + it.hasNext() + " " + it.next());
        }
        while (it.hasNext()) {
            ActiveKeyJson activeKeyJson2 = (ActiveKeyJson) new Gson().fromJson(it.next(), ActiveKeyJson.class);
            KRJson kRJson = activeKeyJson2.kr;
            if (kRJson.vin == null || kRJson.keyId == null || activeKeyJson2.krHex == null) {
                activeKeyJson2 = null;
                it.remove();
            }
            if (activeKeyJson2 != null && activeKeyJson2.kr.keyId.equals(activeKeyJson.kr.keyId)) {
                return true;
            }
        }
        keyInfo.add(str);
        SPUtils.getInstance().setKeyInfo(keyInfo);
        return true;
    }

    private void sendAuthResponse(byte[] bArr) {
        try {
            sendCmd(CommandCenter.getInstance().createAuthResponseCmd(bArr));
        } catch (Exception e2) {
            MyLog.e(e2.getMessage());
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void sendBleStability(@ControlCmdType.TYPE String str, boolean z2) {
        BleRequestBody bleRequestBodyCreateBluetoothStabilityTestCmd = CommandCenter.getInstance().createBluetoothStabilityTestCmd(str, z2);
        MyLog.d(String.format("request cmd[%s%s%s]", ByteUtil.byteToHex(bleRequestBodyCreateBluetoothStabilityTestCmd.e()), ByteUtil.byteToHex(bleRequestBodyCreateBluetoothStabilityTestCmd.b()), bleRequestBodyCreateBluetoothStabilityTestCmd.f().a()));
        sendCmd(bleRequestBodyCreateBluetoothStabilityTestCmd);
    }

    private void sendCommand(BleRequestBody bleRequestBody) {
        if (isPhoneSupportICCE()) {
            sendHwMessage(bleRequestBody);
        } else {
            sendCmd(bleRequestBody);
        }
    }

    private void sendHwMessage(BleRequestBody bleRequestBody) {
        if (bleRequestBody == null) {
            return;
        }
        Single.just(bleRequestBody).map(new Function() { // from class: com.uaes.key.-$$Lambda$DigitalKeySDK$CzSYmGiTh5BN0R4nw2ItskGOxbE
            public final Object apply(Object obj) {
                return this.f$0.lambda$sendHwMessage$1$DigitalKeySDK((BleRequestBody) obj);
            }
        }).subscribeOn(Schedulers.io()).observeOn(Schedulers.io()).subscribe(new Consumer() { // from class: com.uaes.key.-$$Lambda$DigitalKeySDK$ibKRrccpXjeejRWBV-fs8LL1mXc
            public final void accept(Object obj) {
                MyLog.i("wallet sendHwMessage success");
            }
        }, new Consumer() { // from class: com.uaes.key.-$$Lambda$DigitalKeySDK$UmU7rYEc4bJyEcp3hQrMJyS1YWk
            public final void accept(Object obj) throws Exception {
                DigitalKeySDK.lambda$sendHwMessage$3((Throwable) obj);
            }
        });
    }

    private void sendRKECmdByICCE(BleRequestBody bleRequestBody) {
        Single.just(1).subscribeOn(Schedulers.io()).observeOn(Schedulers.io()).map(new i(bleRequestBody)).subscribe(new h());
    }

    private void sendRealCtlCmdToCarByBle(@ControlCmdType.TYPE String str) {
        try {
            sendCmd(CommandCenter.getInstance().createRemoteVehicleControlCmd(str, HexUtils.hexStringToBytes(this.rke_rnd)));
        } catch (Exception e2) {
            MyLog.e(e2.getMessage());
        }
    }

    private void sendRealCtlCmdToCarByIcce(BleRequestBody bleRequestBody) {
        Single.just(1).subscribeOn(Schedulers.io()).observeOn(Schedulers.io()).map(new l(bleRequestBody)).subscribe(new j());
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void sendStartBle() {
        MyLog.e(TAG, "sendStartBle()");
        getAuthStatus(new w(), "");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void sendStopBle() {
        MyLog.e(TAG, "sendStopBle()");
        this.timeCount = 0;
        this.mHandler.removeMessages(3);
        MyLog.e(TAG, "sendStopBle()  isPhone: true");
        sendBleStability(ControlCmdType.BLE_STABILITY_TEST_STOP, true);
        MyLog.e(TAG, "sendStopBle()  isPhone: false");
        this.mHandler.postDelayed(new x(), 100L);
    }

    public static void setPullLiveCallBack(PullLiveCallback pullLiveCallback2) {
        pullLiveCallback = pullLiveCallback2;
    }

    private void updateActivationStatus(String str) {
        MyLog.d("钥匙激活 step9 将灌装结果上传云端");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public boolean updateAuthStatus(boolean z2) {
        this.mHasAuthSuccess = z2;
        return z2;
    }

    public void activateKey(String str, CallBack callBack2) {
    }

    public void activeGetTemporaryKey(String str, String str2, Callback callback) {
        sendCmd(CommandCenter.getInstance().createForwardPk1Sp01Cmd(str, str2));
    }

    public void addCallback(int i2, Callback callback) {
        HashMap<Integer, Callback> map = this.mCallBackHashMap;
        if (map != null) {
            map.put(Integer.valueOf(i2), callback);
            this.mCurrentCallbackType = i2;
        }
    }

    public void bluetoothStabilityTest(@ControlCmdType.TYPE String str, boolean z2) {
        BleRequestBody bleRequestBodyCreateBluetoothStabilityTestCmd = CommandCenter.getInstance().createBluetoothStabilityTestCmd(str, z2);
        MyLog.d(String.format("request cmd[%s%s%s]", ByteUtil.byteToHex(bleRequestBodyCreateBluetoothStabilityTestCmd.e()), ByteUtil.byteToHex(bleRequestBodyCreateBluetoothStabilityTestCmd.b()), bleRequestBodyCreateBluetoothStabilityTestCmd.f().a()));
        sendCmd(bleRequestBodyCreateBluetoothStabilityTestCmd);
    }

    public void cancelSignatureRequest() {
        this.signRequest = false;
        Disposable disposable = this.disposable;
        if (disposable != null) {
            disposable.dispose();
        }
    }

    public void cancelVivoAuth(Context context, CommonCallBack commonCallBack) {
        if (context == null) {
            MyLog.e("cancelVivoAuth()  ->ctx不能为空");
        } else {
            FixedThreadPool.getInstance().execute(new t(context, commonCallBack));
        }
    }

    public boolean checkSupportDigitalKey() {
        return Build.VERSION.SDK_INT >= 26;
    }

    public void clearAllBleDaemonConfig(Context context, DaemonConfigBean daemonConfigBean) {
        if (context == null) {
            MyLog.e("clearAllBleDaemonConfig ctx param cannot be null !!");
        } else if (daemonConfigBean == null) {
            MyLog.e("clearAllBleDaemonConfig daemonConfig param cannot be null !!");
        } else {
            PullLiveManager.getInstance(context).clearAllBleConfig();
        }
    }

    public void connectBle(PhoneType phoneType, boolean z2, String str) {
        String str2 = getvinFromLocal(str);
        MyLog.d("DigitalKeySDK temp:" + str2);
        if (!TextUtils.isEmpty(str2) && str2.length() > 0) {
            SPUtils.getInstance().setStringValue(Constants.SP_CAR_KEY_ID, str);
            str = str2;
        }
        MyLog.d("DigitalKeySDK , phoneType = " + phoneType.toString() + " vin:" + str);
        SPUtils.getInstance().setStringValue(Constants.SP_CAR_VIN, str);
        if (!CheckUtils.check(phoneType, callBack)) {
            MyLog.e("connectBle()-入参检查未通过");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0xC8, "connectBle()-入参检查未通过"));
            return;
        }
        this.phoneType = phoneType;
        DKConfigManager.getInstance().setPhoneType(phoneType);
        DigitalKeyService.e eVar = mService;
        if (eVar != null) {
            eVar.a(z2);
        }
        DigitalKeyService.e eVar2 = mService;
        if (eVar2 != null) {
            eVar2.f();
        }
    }

    public void deleteKey(String str, Callback callback) {
        boolean z2;
        Set<String> keyInfo = SPUtils.getInstance().getKeyInfo();
        Iterator<String> it = keyInfo.iterator();
        while (true) {
            if (!it.hasNext()) {
                z2 = false;
                break;
            }
            String next = it.next();
            ActiveKeyJson activeKeyJson = (ActiveKeyJson) GsonUtil.json2Object(next, ActiveKeyJson.class);
            if (activeKeyJson != null && TextUtils.equals(str, activeKeyJson.kr.keyId)) {
                z2 = true;
                keyInfo.remove(next);
                break;
            }
        }
        if (callback != null) {
            if (z2) {
                callback.onSuccess("");
            } else {
                callback.onFail("");
            }
        }
    }

    public void disconnectBle() {
        if (mService == null) {
            MyLog.d(TAG, " disconnectBle(） mService is null ");
            return;
        }
        MyLog.d(TAG, " disconnectBle(） mService is not null ");
        DigitalKeyService.e eVar = mService;
        this.mHasAuthSuccess = false;
        eVar.b(false);
        mService.a();
        WholeCallback wholeCallback = this.mWholeCallback;
        this.mHasAuthSuccess = false;
        wholeCallback.onAuthStatusChanged(false);
    }

    public void downLoadKey(String str) {
        if (CheckUtils.check(str, callBack)) {
            return;
        }
        MyLog.e("downLoadKey()-入参检查未通过");
    }

    public void getAuthStatus(AuthStatusCallback authStatusCallback, String str) {
        CheckUtils.checkCallback(authStatusCallback);
        Observable.create(new o(str)).observeOn(AndroidSchedulers.mainThread()).subscribeOn(Schedulers.io()).subscribe(new n(authStatusCallback, str));
    }

    public int getBleStatus() {
        return this.bleStatus;
    }

    public DigitalKeyConfig getDigitalKeyConfig() {
        DigitalKeyConfig digitalKeyConfig = this.mDigitalKeyConfig;
        if (digitalKeyConfig != null) {
            return digitalKeyConfig;
        }
        String stringValue = SPUtils.getInstance().getStringValue(Constants.SP_DIGITAL_KEY_CONFIG);
        return TextUtils.isEmpty(stringValue) ? new DigitalKeyConfig() : (DigitalKeyConfig) new Gson().fromJson(stringValue, DigitalKeyConfig.class);
    }

    public long getFinalDelayMillis(DigitalKeyConfig digitalKeyConfig, byte b2, byte b3) {
        return ((b2 == -128 && b3 == 1) || (b2 == 3 && b3 == 5)) ? digitalKeyConfig.eccDelayMillis : digitalKeyConfig.delayMillis;
    }

    public String getSdkVersion() {
        return Constants.SDK_VERSION;
    }

    public void getVivoAuthStatus(Context context, CommonCallBack commonCallBack) {
        if (context == null) {
            MyLog.e("getVivoAuthStatus()  ->ctx不能为空");
        } else {
            FixedThreadPool.getInstance().execute(new r(context, commonCallBack));
        }
    }

    public WalletBleManager getWalletBleManager() {
        StringBuilder sb = new StringBuilder();
        sb.append("walletBleManager is null = ");
        sb.append(this.walletBleManager);
        MyLog.e(String.valueOf(sb.toString() == null));
        return this.walletBleManager;
    }

    public IBleWalletService getmIBleAidlService() {
        WalletBleManager walletBleManager = this.walletBleManager;
        if (walletBleManager != null) {
            return walletBleManager.getmIBleAidlService();
        }
        MyLog.d(" walletBleManager == null , please call init(..)");
        return null;
    }

    public void init(Context context, WholeCallback wholeCallback) {
        MyLog.d(TAG, "init()");
        this.ctx = context;
        callBack = getGlobalCallback();
        this.mWholeCallback = wholeCallback;
        CheckUtils.checkCallback(wholeCallback);
        if (!checkSupportDigitalKey()) {
            callBack.isSdkSupportDigitalKey(false);
            return;
        }
        MyLog.i("digital sdk init ... digitalKey_v0.6.0_2024-07-10 17:04:59");
        this.mHandler = new Handler(Looper.getMainLooper(), this.handlerCallback);
        try {
            this.cardiv = HexUtils.hexStringToBytes("00000000000000000000000000000000");
        } catch (Exception e2) {
            MyLog.e(e2.getMessage());
        }
        RomUtil.isEmui();
        context.bindService(new Intent(context, (Class<?>) DigitalKeyService.class), this.conn, 1);
        context.registerReceiver(this.receiver, Intents.getIntentFilter());
    }

    public void initWallet() {
        connectWalletAidl("");
    }

    public boolean initWhiteBox(Context context, WhiteCallBack whiteCallBack) {
        this.ctx = context;
        this.whiteCallBack = whiteCallBack;
        boolean zInitOfflineBangcleEverisk = RiskStubAPI.initOfflineBangcleEverisk(context);
        MyLog.d(TAG, "init Bangcle Everisk result:" + zInitOfflineBangcleEverisk);
        reCallback();
        DoCrypto.initDoCrypto(context);
        boolean booleanValue = SPUtils.getInstance().getBooleanValue(Constants.WHITE_INIT_SUCCESS, false);
        MyLog.d(TAG, "initWhiteBox() init:" + booleanValue);
        Callback callback = this.mCallBackHashMap.get(19);
        if (callback != null) {
            if (booleanValue) {
                callback.onSuccess("");
            } else {
                String stringValue = SPUtils.getInstance().getStringValue(Constants.WHITE_UUID);
                if (stringValue != null && stringValue.length() > 16) {
                    callback.onFail(stringValue);
                }
            }
        }
        return zInitOfflineBangcleEverisk;
    }

    public com.huawei.wallet.ble.service.Response isCanAddPass(String str) {
        WalletBleManager walletBleManager = this.walletBleManager;
        if (walletBleManager != null) {
            return walletBleManager.isCanAddPass(str);
        }
        MyLog.d(" walletBleManager == null , please call init(..)");
        return null;
    }

    public boolean isSupportReBle(Context context) {
        if (this.pullLiveManager == null) {
            this.pullLiveManager = PullLiveManager.getInstance(context);
        }
        return this.pullLiveManager.isSupportedBluetooth(context);
    }

    public void keyActivationCondition(Callback callback) {
        sendCmd(CommandCenter.getInstance().createObtainActiveStatusCmd());
    }

    public void keyActivationSaveEK1(String str, Callback callback) {
        sendCmd(CommandCenter.getInstance().createOwnerK1Cmd(str));
    }

    public /* synthetic */ CommandResponse lambda$sendHwMessage$1$DigitalKeySDK(BleRequestBody bleRequestBody) throws Exception {
        this.walletBleManager.sendMessage(bleRequestBody.h(), ByteUtil.byteToHex(bleRequestBody.e()) + ByteUtil.byteToHex(bleRequestBody.b()) + bleRequestBody.f().a(), bleRequestBody.j());
        return new CommandResponse(0);
    }

    public /* synthetic */ void lambda$sendParkHeart$0$DigitalKeySDK(Long l2) throws Exception {
        sendCommand(CommandCenter.getInstance().createParkHeartCmd());
    }

    public void offlineAndRtc(int i2, String str) {
        offlineAndRtc(i2, this.rtcRnd, str);
    }

    public void onDestroy() {
        Context context;
        ServiceConnection serviceConnection;
        WalletBleManager walletBleManager = this.walletBleManager;
        if (walletBleManager != null) {
            walletBleManager.onDestroy();
        }
        if (this.receiver != null && (context = this.ctx) != null && (serviceConnection = this.conn) != null) {
            context.unbindService(serviceConnection);
        }
        initSuccess = false;
    }

    public void queryKey(String str, Callback callback) {
    }

    public void queryKeysByUserID(String str, QueryKeyCallback queryKeyCallback) {
        CheckUtils.checkCallback(queryKeyCallback);
        if (CheckUtils.check(str, callBack)) {
            return;
        }
        MyLog.e("queryKeysByUserID()-入参检查未通过");
    }

    public void reCallback() {
        RiskStubAPI.registerOfflineService(this.whiteCallBackInner, OfflineType.RUN);
        RiskStubAPI.registerOfflineService(this.whiteCallBackInner, OfflineType.RISK_FRAME);
        RiskStubAPI.registerOfflineService(this.whiteCallBackInner, OfflineType.RISK_ENV);
        RiskStubAPI.registerOfflineService(this.whiteCallBackInner, OfflineType.EMULATOR);
        RiskStubAPI.registerOfflineService(this.whiteCallBackInner, OfflineType.MULTI_OPEN);
        RiskStubAPI.registerOfflineService(this.whiteCallBackInner, OfflineType.INJECT);
        RiskStubAPI.registerOfflineService(this.whiteCallBackInner, OfflineType.DEBUG);
        RiskStubAPI.registerOfflineService(this.whiteCallBackInner, OfflineType.HTTP_PROXY);
        RiskStubAPI.registerOfflineService(this.whiteCallBackInner, OfflineType.ROOT);
        RiskStubAPI.registerOfflineService(this.whiteCallBackInner, OfflineType.LOG);
        RiskStubAPI.registerOfflineService(this.whiteCallBackInner, OfflineType.UDID);
    }

    public void readCarLogs() {
        if (CheckUtils.isInit(initSuccess, callBack)) {
            sendCmd(CommandCenter.getInstance().createQueryCarLogCmd());
        } else {
            MyLog.e("readCarLogs()-please init DigitalKeySDK first !!");
        }
    }

    public void readHuaWeiLogs(long j2, long j3) {
    }

    public void refreshToken(String str) {
        SPUtils.getInstance().setStringValue(Constants.SP_APP_LOGIN_TOKEN, str);
    }

    public void registerDaemonConfig(Context context, DaemonConfigBean daemonConfigBean, CommonCallBack commonCallBack) {
        if (context == null) {
            MyLog.e("registerDaemonConfig ctx param cannot be null !!");
            if (commonCallBack != null) {
                commonCallBack.onResult(false);
                return;
            }
            return;
        }
        if (daemonConfigBean == null) {
            MyLog.e("registerDaemonConfig daemonConfig param cannot be null !!");
            if (commonCallBack != null) {
                commonCallBack.onResult(false);
                return;
            }
            return;
        }
        if (this.pullLiveManager == null) {
            this.pullLiveManager = PullLiveManager.getInstance(context);
        }
        if (RomUtil.isVivo()) {
            VivoBleConfig vivoBleConfig = daemonConfigBean.vivoBleConfig;
            if (vivoBleConfig == null) {
                MyLog.e("registerDaemonConfig daemonConfig.vivoBleConfig param cannot be null !!");
                if (commonCallBack != null) {
                    commonCallBack.onResult(false);
                    return;
                }
                return;
            }
            ScanFilter.Builder builder = new ScanFilter.Builder();
            builder.setDeviceAddress(vivoBleConfig.MAC);
            builder.setServiceUuid(ParcelUuid.fromString(TextUtils.isEmpty(vivoBleConfig.UUID) ? "0000fff0-0000-1000-8000-00805f9b34fb" : vivoBleConfig.UUID));
            ScanFilter scanFilterBuild = builder.build();
            BleConfig bleConfig = new BleConfig();
            bleConfig.carUUID = vivoBleConfig.carUUID;
            bleConfig.custom = vivoBleConfig.custom;
            bleConfig.min_rssi = vivoBleConfig.min_rssi;
            bleConfig.carTypeCode = vivoBleConfig.carTypeCode;
            bleConfig.scanFilter = scanFilterBuild;
            this.pullLiveManager.setBleConfig(bleConfig);
        } else if (RomUtil.isMiui()) {
            this.pullLiveManager.setMIUIConfig(daemonConfigBean.miuiConfig);
        }
        this.pullLiveManager.reBle(commonCallBack);
    }

    public void requestVivoAuth(Context context, CommonCallBack commonCallBack) {
        if (context == null) {
            MyLog.e("requestVivoAuth()  ->ctx不能为空");
        } else {
            FixedThreadPool.getInstance().execute(new s(context, commonCallBack));
        }
    }

    public void saveKey(String str, Callback callback) {
        boolean zSaveVkData = saveVkData(str);
        if (callback != null) {
            if (zSaveVkData) {
                callback.onSuccess(UCCore.EVENT_SUCCESS);
            } else {
                callback.onFail("fail");
            }
        }
    }

    public void sendCmd(BleRequestBody bleRequestBody) {
        if (bleRequestBody == null) {
            return;
        }
        if (bleRequestBody.h()) {
            bleRequestBody.b(this.k2);
            bleRequestBody.a(ArrayUtils.addAll(this.vrnd, this.prnd));
        }
        if (bleRequestBody.j() && !bleRequestBody.i()) {
            DigitalKeyConfig digitalKeyConfig = getDigitalKeyConfig();
            if (digitalKeyConfig.enableTimeoutRetryStrategy) {
                long finalDelayMillis = getFinalDelayMillis(digitalKeyConfig, bleRequestBody.e(), bleRequestBody.b());
                this.mHandler.sendMessageDelayed(Message.obtain(this.mHandler, ByteUtil.byteToInt(bleRequestBody.e(), bleRequestBody.b()), new BleCmdRequestTimeoutRetryBean(bleRequestBody, finalDelayMillis, digitalKeyConfig.retryCount)), finalDelayMillis);
            }
        }
        DigitalKeyService.e eVar = mService;
        if (eVar != null) {
            eVar.a(bleRequestBody);
        }
    }

    /* JADX WARN: Failed to restore switch over string. Please report as a decompilation issue */
    public void sendCtlCmdToCarByBle(@ControlCmdType.TYPE String str) {
        if (!CheckUtils.isInit(initSuccess, callBack)) {
            MyLog.e("sendCtlCmdToCarByBle()-please init DigitalKeySDK first !!");
            return;
        }
        this.currentControlCmdType = str;
        byte b2 = -1;
        try {
            switch (str.hashCode()) {
                case -600316166:
                    if (str.equals(ControlCmdType.CAR_TRUNK_UNLOCK)) {
                        b2 = 3;
                    }
                    break;
                case 230064275:
                    if (str.equals(ControlCmdType.CAR_SEARCH)) {
                        b2 = 4;
                    }
                    break;
                case 233464913:
                    if (str.equals(ControlCmdType.CAR_DOOR_LOCK)) {
                        b2 = 1;
                    }
                    break;
                case 727598689:
                    if (str.equals(ControlCmdType.CAR_TRUNK_LOCK)) {
                        b2 = 2;
                    }
                    break;
                case 1278494954:
                    if (str.equals(ControlCmdType.CAR_DOOR_UNLOCK)) {
                        b2 = 0;
                    }
                    break;
            }
            if (b2 == 0 || b2 == 1) {
                this.bleRequestBody = CommandCenter.getInstance().createRkeRndCmd((byte) 1);
            } else if (b2 == 2 || b2 == 3) {
                this.bleRequestBody = CommandCenter.getInstance().createRkeRndCmd((byte) 2);
            } else if (b2 == 4) {
                this.bleRequestBody = CommandCenter.getInstance().createRkeRndCmd((byte) 3);
            }
            if (isPhoneSupportICCE2()) {
                sendRKECmdByICCE(this.bleRequestBody);
            } else {
                sendCmd(this.bleRequestBody);
            }
            this.mHandler.sendMessageDelayed(Message.obtain(this.mHandler, 1, this.currentControlCmdType), getDigitalKeyConfig().rkeTimeOut);
        } catch (Exception e2) {
            MyLog.e(e2.getMessage());
        }
    }

    public void sendParkCmd(AIParkReq aIParkReq) {
        sendCommand(CommandCenter.getInstance().createParkCmd(aIParkReq));
    }

    public void sendParkHeart() {
        if (this.heartDisposable == null) {
            this.heartDisposable = Observable.interval(200L, TimeUnit.MILLISECONDS).observeOn(Schedulers.io()).subscribeOn(Schedulers.io()).subscribe(new Consumer() { // from class: com.uaes.key.-$$Lambda$DigitalKeySDK$Hho0rAig8qWiHxYdoMRwLJ73IjY
                public final void accept(Object obj) throws Exception {
                    this.f$0.lambda$sendParkHeart$0$DigitalKeySDK((Long) obj);
                }
            });
        }
    }

    public void setCurrentCarVin(String str) {
        if (str.length() == 17) {
            String strSubstring = str.substring(5);
            SPUtils.getInstance().setStringValue(Constants.SP_CAR_VIN, strSubstring);
            SPUtils.getInstance().setStringValue(Constants.SP_VIN, str);
            MyLog.d("apply updateDigitalKey() , current car vin in sp = " + strSubstring);
            MyLog.d("apply updateDigitalKey() , current vin in sp = " + str);
        }
    }

    public void setDefaultCalibration() {
        setPersonal(getAuxiliary(), null);
    }

    public void setDigitalKeyConfig(DigitalKeyConfig digitalKeyConfig) {
        this.mDigitalKeyConfig = digitalKeyConfig;
        if (digitalKeyConfig == null) {
            this.mDigitalKeyConfig = new DigitalKeyConfig();
        }
        SPUtils.getInstance().setStringValue(Constants.SP_DIGITAL_KEY_CONFIG, new Gson().toJson(this.mDigitalKeyConfig));
    }

    public void setPersonal(String str, Callback callback) {
        if ((TextUtils.isEmpty(str) || str.length() <= 1) && callback != null) {
            callback.onFail("message is error");
        }
        AuxiliaryInfoJson auxiliaryInfoJson = (AuxiliaryInfoJson) new Gson().fromJson(str, AuxiliaryInfoJson.class);
        if (auxiliaryInfoJson == null && callback != null) {
            callback.onFail("message format is error");
        }
        Single.just(1).subscribeOn(Schedulers.io()).observeOn(Schedulers.io()).subscribe(new m(auxiliaryInfoJson, callback));
    }

    public void setPersonalized(String str) {
        try {
            sendCommand(CommandCenter.getInstance().createPersonalizedRequestCmd(str));
        } catch (Exception unused) {
            MyLog.d("setPersonalized error, personalized: " + str);
        }
    }

    public void setVivoAuthListener(Context context, VivoAuthorizationUtils.ISwitchListener iSwitchListener) {
        if (context == null) {
            MyLog.e("setVivoAuthListener()  ->ctx不能为空");
        } else {
            VivoAuthorizationUtils.setAuthStatusListener(context, new u(iSwitchListener));
        }
    }

    public Boolean setWhiteBoxInfo(WhiteResponse whiteResponse) {
        MyLog.d(TAG, " setWhiteBoxInfo()");
        if (whiteResponse != null) {
            List<WhiteResponse.SymListBean> symList = whiteResponse.getSymList();
            if (symList.isEmpty()) {
                MyLog.e(TAG, "symList isEmpty");
            } else {
                WhiteResponse.SymListBean symListBean = symList.get(0);
                String enText = symListBean.getEnText();
                String deText = symListBean.getDeText();
                symListBean.getKemth();
                MyLog.d(TAG, "set enText:" + enText + "\n deText:" + deText);
                if (!TextUtils.isEmpty(enText) && !TextUtils.isEmpty(deText)) {
                    String stringValue = SPUtils.getInstance().getStringValue(Constants.WHITE_UUID);
                    MyLog.d(TAG, "uuid:" + stringValue);
                    if (!TextUtils.isEmpty(stringValue) && TextUtils.isEmpty(DoCrypto.getInstance().getUUID())) {
                        MyLog.d(TAG, "begin setUUID():" + stringValue);
                        DoCrypto.getInstance().setUUID(stringValue);
                    }
                    MyLog.d(TAG, " Saveinfo && doCrypto.getUUID() is " + DoCrypto.getInstance().getUUID());
                    MyLog.d(TAG, "Saveinfo aesen result = " + DoCrypto.getInstance().Saveinfo("aesen", enText));
                    MyLog.d(TAG, "Saveinfo aesde result = " + DoCrypto.getInstance().Saveinfo("aesde", deText));
                    DoCrypto.getInstance().Saveinfo("aesiv", new byte[]{1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1});
                    SPUtils.getInstance().setBooleanValue(Constants.WHITE_INIT_SUCCESS, true);
                    return Boolean.TRUE;
                }
            }
        }
        return Boolean.FALSE;
    }

    public void startBleStability(int i2) {
        if (this.isBleStabilityTest) {
            MyLog.d(TAG, "startBleStability()  正在稳定性测试中");
            return;
        }
        this.isBleStabilityTest = true;
        this.bleStabilityInterval = i2;
        MyLog.d(TAG, "startBleStability()  isCurrentBluetoothConnected:" + isCurrentBluetoothConnected() + " mHasAuthSuccess:" + this.mHasAuthSuccess);
        if (isCurrentBluetoothConnected() || this.mHasAuthSuccess) {
            disconnectBle();
        } else {
            sendStartBle();
        }
    }

    public void startSignatureRequest() {
        String stringValue = SPUtils.getInstance().getStringValue(Constants.BASE_URL);
        String stringValue2 = SPUtils.getInstance().getStringValue(Constants.SP_APP_LOGIN_TOKEN);
        if (TextUtils.isEmpty(stringValue) || TextUtils.isEmpty(stringValue2)) {
            MyLog.e("baseUrl or token is empty , please call method init  first before call method startSignatureRequest ");
            return;
        }
        this.requestCount = 0L;
        Disposable disposable = this.disposable;
        if (disposable != null) {
            disposable.dispose();
            this.disposable = null;
        }
        this.signRequest = true;
        this.disposable = this.signRequestObservable.subscribe();
    }

    public void stopBleStability(BleStabilityCallBack bleStabilityCallBack) {
        MyLog.e(TAG, "stopBleStability() ");
        if (bleStabilityCallBack == null) {
            MyLog.e(TAG, "callBack is null ");
        }
        boolean z2 = this.isBleStabilityTest;
        if (!z2) {
            MyLog.e(TAG, "未启稳定性测试");
            return;
        }
        if (this.bleStabilityCallBack == null && z2 && this.connectedCount < 1) {
            MyLog.e(TAG, "stopBleStability()  3");
            this.bleStabilityCallBack = bleStabilityCallBack;
            this.isBleStabilityTest = false;
            this.timeCount = 0;
            this.mHandler.removeMessages(3);
            returnStabilityData();
            return;
        }
        this.bleStabilityCallBack = bleStabilityCallBack;
        this.isBleStabilityTest = false;
        if (isCurrentBluetoothConnected() || this.mHasAuthSuccess) {
            MyLog.e(TAG, "stopBleStability()  1");
            sendStopBle();
        } else {
            MyLog.e(TAG, "stopBleStability()  2");
            returnStabilityData();
        }
    }

    public void stopParkHeart() {
        Disposable disposable = this.heartDisposable;
        if (disposable != null) {
            disposable.dispose();
            this.heartDisposable = null;
        }
    }

    public void unRegisterDaemonConfig(Context context, DaemonConfigBean daemonConfigBean, CommonCallBack commonCallBack) {
        if (context == null) {
            MyLog.e("registerDaemonConfig ctx param cannot be null !!");
            if (commonCallBack != null) {
                commonCallBack.onResult(false);
                return;
            }
            return;
        }
        if (daemonConfigBean == null) {
            MyLog.e("registerDaemonConfig daemonConfig param cannot be null !!");
            if (commonCallBack != null) {
                commonCallBack.onResult(false);
                return;
            }
            return;
        }
        if (this.pullLiveManager == null) {
            this.pullLiveManager = PullLiveManager.getInstance(context);
        }
        if (RomUtil.isVivo()) {
            VivoBleConfig vivoBleConfig = daemonConfigBean.vivoBleConfig;
            if (vivoBleConfig == null) {
                MyLog.e("registerDaemonConfig daemonConfig.vivoBleConfig param cannot be null !!");
                return;
            }
            ScanFilter.Builder builder = new ScanFilter.Builder();
            builder.setDeviceAddress(vivoBleConfig.MAC);
            builder.setServiceUuid(ParcelUuid.fromString(TextUtils.isEmpty(vivoBleConfig.UUID) ? "0000fff0-0000-1000-8000-00805f9b34fb" : vivoBleConfig.UUID));
            ScanFilter scanFilterBuild = builder.build();
            BleConfig bleConfig = new BleConfig();
            bleConfig.carUUID = vivoBleConfig.carUUID;
            bleConfig.custom = vivoBleConfig.custom;
            bleConfig.min_rssi = vivoBleConfig.min_rssi;
            bleConfig.carTypeCode = vivoBleConfig.carTypeCode;
            bleConfig.scanFilter = scanFilterBuild;
            this.pullLiveManager.setBleConfig(bleConfig);
        } else if (RomUtil.isMiui()) {
            this.pullLiveManager.setMIUIConfig(daemonConfigBean.miuiConfig);
        }
        this.pullLiveManager.unReBle(commonCallBack);
    }

    public void updateAuxiliary(String str, AuxiliaryInfoJson auxiliaryInfoJson, String str2, Callback callback) {
        SPUtils.getInstance().setStringValue(str, str2);
        if (callback != null) {
            callback.onSuccess("");
        }
    }

    public void updateDigitalKey(List<KeyObject> list, String str) {
        if (CheckUtils.checkList(list, callBack) && CheckUtils.check(str, callBack)) {
            return;
        }
        MyLog.e("updateDigitalKey()-入参检查未通过");
    }

    public void updateKeyStatus() {
        h.a.a(this.keyDao, callBack);
    }

    public class m implements SingleObserver<Integer> {
        public final /* synthetic */ AuxiliaryInfoJson a;
        public final /* synthetic */ Callback b;

        public m(AuxiliaryInfoJson auxiliaryInfoJson, Callback callback) {
            this.a = auxiliaryInfoJson;
            this.b = callback;
        }

        public void onError(Throwable th) {
            MyLog.e(" Auxiliary Info1 e " + th.getMessage());
            DigitalKeySDK.callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0xC4, th.getMessage()));
            Callback callback = this.b;
            if (callback != null) {
                callback.onFail("");
            }
        }

        public void onSubscribe(Disposable disposable) {
        }

        /* JADX INFO: renamed from: a, reason: merged with bridge method [inline-methods] */
        public void onSuccess(Integer num) {
            try {
                byte[] bArrHexStringToBytes = HexUtils.hexStringToBytes(this.a.personalizedData);
                byte[] bArrHexStringToBytes2 = HexUtils.hexStringToBytes(this.a.phoneBrand);
                byte[] bArrHexStringToBytes3 = HexUtils.hexStringToBytes(this.a.phoneModel);
                byte[] bArrHexStringToBytes4 = HexUtils.hexStringToBytes(this.a.calibrationData);
                NativeKeyDistanceStore.guardedSend(DigitalKeySDK.this, CommandCenter.getInstance().createMobileTerminalResponseCmd(HexUtils.hexStringToBytes(this.a.signature), bArrHexStringToBytes, bArrHexStringToBytes2, bArrHexStringToBytes3, ArrayUtils.addAll(new byte[]{(byte) bArrHexStringToBytes4.length}, bArrHexStringToBytes4)), this.b);
                Callback callback = this.b;
                if (callback != null) {
                    callback.onSuccess("");
                }
            } catch (Exception e) {
                MyLog.e(DigitalKeySDK.TAG, " Auxiliary Info e " + e.getMessage());
                DigitalKeySDK.callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0xC4, e.getMessage()));
            }
        }
    }

    private void offlineAndRtc(int i2, String str, String str2) {
        if (str2 == null) {
            getInstance().sendCmd(CommandCenter.getInstance().createForwardResASync(i2, "00"));
            return;
        }
        try {
            MyLog.d("RTC->step 2.4 解析云端加密时间为: " + str2);
            SPUtils.getInstance().setIntValue(Constants.REQUEST_SIGN_TYPE, i2);
            SPUtils.getInstance().setStringValue(Constants.REQUEST_SIGN_RND, str);
            RTCTimeSyncWrapperBean rTCTimeSyncWrapperBean = new RTCTimeSyncWrapperBean(str, str2);
            MyLog.d(TAG, "rtc存入本地:" + str);
            SPUtils.getInstance().setStringValue(Constants.SP_RTC_RND, new Gson().toJson(rTCTimeSyncWrapperBean));
            Callback callback = this.mCallBackHashMap.get(20);
            if (callback != null) {
                callback.onSuccess("");
                removeCallback(20);
            }
            sendCmd(CommandCenter.getInstance().createForwardResASync(i2, str2));
        } catch (Exception e2) {
            MyLog.e("RTC或白名单错误", e2.getMessage());
        }
    }

    private byte[] getK2(String str, byte[] bArr, byte[] bArr2) {
        byte[] bArr3 = new byte[16];
        try {
            byte[] bArrAes128_cbc_encrypt = AESUtils.aes128_cbc_encrypt(ArrayUtils.addAll(bArr, bArr2), bArr3, HexUtils.hexStringToBytes(str));
            if (bArrAes128_cbc_encrypt.length > 16) {
                this.k2 = ArrayUtils.subarray(bArrAes128_cbc_encrypt, bArrAes128_cbc_encrypt.length - 16, bArrAes128_cbc_encrypt.length);
            } else {
                this.k2 = bArrAes128_cbc_encrypt;
            }
            return this.k2;
        } catch (Exception e2) {
            MyLog.e(e2.getMessage());
            return null;
        }
    }

    public void responseRTCASync(String str, int i2, String str2) {
        Object[] objArr = new Object[1];
        objArr[0] = i2 == 1 ? "RTC" : "白名单";
        MyLog.d(String.format("RTC->step 2 异步从云端请求对数据的签名时间同步[%s]", objArr));
        MyLog.d(String.format("RTC->step 2.1 [%s]时钟同步参数 rnd = %s vin = %s", Integer.valueOf(i2), str, SPUtils.getInstance().getStringValue(Constants.SP_VIN)));
        int intValue = SPUtils.getInstance().getIntValue(Constants.REQUEST_SIGN_TYPE);
        String stringValue = SPUtils.getInstance().getStringValue(Constants.REQUEST_SIGN_RND);
        if (i2 == intValue && !TextUtils.isEmpty(stringValue)) {
            MyLog.d(" rtc 本地有缓存 , cacheType = " + intValue + "  ,cacheRnd = " + stringValue);
            String stringValue2 = SPUtils.getInstance().getStringValue(Constants.RTC_ENCRYPTEDTIME);
            StringBuilder sb = new StringBuilder();
            sb.append(" 取出保存在本地的签名值 : encryptedTime ");
            sb.append(stringValue2);
            MyLog.d(sb.toString());
            if (!TextUtils.isEmpty(stringValue2)) {
                getInstance().sendCmd(CommandCenter.getInstance().createForwardResASync(i2, stringValue2));
                MyLog.d(" 取出保存在本地的签名值 : 清空 encryptedTime");
                SPUtils.getInstance().removeValue(Constants.RTC_ENCRYPTEDTIME);
            }
        }
        MyLog.d(" rtc 请求云端接口 取签名 .... ");
        WholeCallback wholeCallback = this.mWholeCallback;
        if (wholeCallback != null) {
            wholeCallback.onCarRtcRequest(i2, str2, str);
        }
    }

    public void disconnectBle(Callback callback) {
        disconnectBle();
    }

    private boolean getAuthStatus() {
        return this.mHasAuthSuccess;
    }

    public void sendCmd(BleRequestBody bleRequestBody, BleCmdRequestTimeoutRetryBean bleCmdRequestTimeoutRetryBean) {
        if (bleRequestBody.h()) {
            bleRequestBody.b(this.k2);
            bleRequestBody.a(ArrayUtils.addAll(this.vrnd, this.prnd));
        }
        if (bleRequestBody.j()) {
            DigitalKeyConfig digitalKeyConfig = getDigitalKeyConfig();
            if (digitalKeyConfig.enableTimeoutRetryStrategy) {
                long finalDelayMillis = getFinalDelayMillis(digitalKeyConfig, bleRequestBody.e(), bleRequestBody.b());
                this.mHandler.sendMessageDelayed(Message.obtain(this.mHandler, ByteUtil.byteToInt(bleRequestBody.e(), bleRequestBody.b()), bleCmdRequestTimeoutRetryBean), finalDelayMillis);
            }
        }
        DigitalKeyService.e eVar = mService;
        if (eVar != null) {
            eVar.a(bleRequestBody);
        }
    }

    public void connectBle(PhoneType phoneType, boolean z2) {
        MyLog.d("DigitalKeySDK , phoneType = " + phoneType.toString());
        if (!CheckUtils.check(phoneType, callBack)) {
            MyLog.e("connectBle()-入参检查未通过");
            callBack.error(StatusCenter.getInstance().generateResponseByPhoneStatusCode(StatusCenter.STATUS_PHONE_CODE_5_0xC8, "connectBle()-入参检查未通过"));
            return;
        }
        this.phoneType = phoneType;
        DKConfigManager.getInstance().setPhoneType(phoneType);
        if (isPhoneSupportICCE()) {
            if (phoneType.isOpenWallet) {
                if (!TextUtils.isEmpty(phoneType.macAddress)) {
                    this.isInit = phoneType.isInit;
                    MyLog.d("ICCE手机,且已经开卡成功，无需开启本地扫描,且macAddress不为空，连接AIDL服务");
                    connectWalletAidl(phoneType.macAddress);
                } else {
                    MyLog.d("ICCE手机,且已经开卡成功，无需开启本地扫描,且macAddress为空，不需要连接AIDL服务");
                }
            } else {
                MyLog.i("-----ICCE手机但未开卡成功-开始扫描 : " + (System.currentTimeMillis() / 1000));
                DigitalKeyService.e eVar = mService;
                if (eVar != null) {
                    eVar.a(z2);
                }
            }
        } else {
            MyLog.i("-----非ICCE手机-开始扫描 : " + (System.currentTimeMillis() / 1000));
            DigitalKeyService.e eVar2 = mService;
            if (eVar2 != null) {
                eVar2.a(z2);
            }
        }
        DigitalKeyService.e eVar3 = mService;
        if (eVar3 != null) {
            eVar3.f();
        }
    }

    public void sendCtlCmdToCarByBle(String str, Callback callback) {
        sendCtlCmdToCarByBle(str);
    }

    public void connectBle(BluetoothDevice bluetoothDevice) {
        DigitalKeyService.e eVar;
        if (bluetoothDevice == null || (eVar = mService) == null) {
            return;
        }
        eVar.a(bluetoothDevice);
    }

    public int connectBle(String str) {
        WalletBleManager walletBleManager = this.walletBleManager;
        if (walletBleManager != null) {
            return walletBleManager.connectBle(str);
        }
        MyLog.d(" walletBleManager == null , please call init(..)");
        return -1;
    }
}
