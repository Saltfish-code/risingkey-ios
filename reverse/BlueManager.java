package com.uaes.z_one.pub;

import android.bluetooth.BluetoothDevice;
import android.content.Context;
import android.text.TextUtils;
import com.google.gson.Gson;
import com.huawei.wallet.ble.service.IBleWalletService;
import com.uaes.key.DigitalKeySDK;
import com.uaes.key.bean.PhoneType;
import com.uaes.key.callback.CommonCallBack;
import com.uaes.key.callback.PullLiveCallback;
import com.uaes.key.config.DKConfigManager;
import com.uaes.key.core.daemon.DaemonConfigBean;
import com.uaes.key.core.daemon.PullLiveManager;
import com.uaes.key.core.daemon.VivoBleConfig;
import com.uaes.key.core.daemon.huawei.WalletBleManager;
import com.uaes.key.core.daemon.vivo.ViVoBleDetector;
import com.uaes.key.data.json.AuxiliaryInfoJson;
import com.uaes.key.data.json.WhiteResponse;
import com.uaes.z_one.pub.park.AIParkReq;
import com.uaes.z_one.utils.MyLog;
import com.vivo.car.networking.sdk.nearby.api.ICardOnClickListener;
import j.b;
import java.util.List;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class BlueManager implements b {
    public static BlueManager a;

    public static synchronized BlueManager get() {
        if (a == null) {
            synchronized (BlueManager.class) {
                if (a == null) {
                    a = new BlueManager();
                }
            }
        }
        return a;
    }

    public void activeGetTemporaryKey(String str, String str2, Callback callback) {
        DigitalKeySDK.getInstance().activeGetTemporaryKey(str, str2, callback);
    }

    public void cancelAuthorizeDialogCallback() {
        PullLiveManager.cancelAuthorizeDialogCallback();
    }

    public void cancelAuthorizeResultCallback() {
        PullLiveManager.cancelAuthorizeResultCallback();
    }

    public void clearAllBleDaemonConfig(Context context, DaemonConfigBean daemonConfigBean) {
        DigitalKeySDK.getInstance().clearAllBleDaemonConfig(context, daemonConfigBean);
    }

    public void connectBle(String str, Callback callback) {
        DigitalKeySDK.getInstance().addCallback(10, callback);
        PhoneType phoneType = DKConfigManager.getInstance().getPhoneType();
        if (phoneType.type == 1) {
            DigitalKeySDK.getInstance().connectBle(phoneType, true);
        } else {
            DigitalKeySDK.getInstance().connectBle(phoneType, false, str);
        }
    }

    public int connectBleToWallet(String str) {
        return DigitalKeySDK.getInstance().connectBle(str);
    }

    public void debugLog(ILogPrinter iLogPrinter) {
        MyLog.setPrinter(iLogPrinter);
    }

    public void deleteKey(String str, Callback callback) {
        DigitalKeySDK.getInstance().deleteKey(str, callback);
    }

    public void disconnectBle(Callback callback) {
        DigitalKeySDK.getInstance().disconnectBle(callback);
    }

    public boolean getAuthorizationStatus() {
        return PullLiveManager.getAuthorizationStatus();
    }

    public List<VivoBleConfig> getConfigs(Context context) {
        return PullLiveManager.getConfigs(context);
    }

    public String getSdkVersion() {
        return "v0.6.0";
    }

    public WalletBleManager getWalletBleManager() {
        return DigitalKeySDK.getInstance().getWalletBleManager();
    }

    public IBleWalletService getmIBleAidlService() {
        return DigitalKeySDK.getInstance().getmIBleAidlService();
    }

    public void init(Context context, WholeCallback wholeCallback) {
        DigitalKeySDK.getInstance().init(context, wholeCallback);
    }

    public void initPullLiveSDK(Context context, ICardOnClickListener iCardOnClickListener) {
        PullLiveManager.initPullLiveSDK(context, iCardOnClickListener);
    }

    public void initWhiteBox(Context context, WhiteCallBack whiteCallBack, Callback callback) {
        DigitalKeySDK.getInstance().addCallback(19, callback);
        DigitalKeySDK.getInstance().initWhiteBox(context, whiteCallBack);
    }

    public com.huawei.wallet.ble.service.Response isCanAddPass(String str) {
        return DigitalKeySDK.getInstance().isCanAddPass(str);
    }

    public boolean isRegistered(Context context, DaemonConfigBean daemonConfigBean) {
        return PullLiveManager.isRegistered(context, daemonConfigBean);
    }

    public boolean isSupportReBle(Context context) {
        return DigitalKeySDK.getInstance().isSupportReBle(context);
    }

    public void keyActivationCondition(Callback callback) {
        DigitalKeySDK.getInstance().keyActivationCondition(callback);
    }

    public void keyActivationSaveEK1(String str, Callback callback) {
        DigitalKeySDK.getInstance().keyActivationSaveEK1(str, callback);
    }

    public void offlineAndRtc(int i, String str, Callback callback) {
        DigitalKeySDK.getInstance().addCallback(20, callback);
        DigitalKeySDK.getInstance().offlineAndRtc(i, str);
    }

    public void onBleNearbyCarLocked(String str) {
        PullLiveManager.onBleNearbyCarLocked(str);
    }

    public void onBleNearbyCarUnLocked(String str) {
        PullLiveManager.onBleNearbyCarUnLocked(str);
    }

    public void queryKey(String str, Callback callback) {
        DigitalKeySDK.getInstance().queryKey(str, callback);
    }

    public void registerDaemonConfig(Context context, DaemonConfigBean daemonConfigBean, CommonCallBack commonCallBack) {
        DigitalKeySDK.getInstance().registerDaemonConfig(context, daemonConfigBean, commonCallBack);
    }

    public void saveKey(String str, Callback callback) {
        DigitalKeySDK.getInstance().saveKey(str, callback);
    }

    public void sendCtlCmdToCarByBle(String str, Callback callback) {
        DigitalKeySDK.getInstance().addCallback(21, callback);
        DigitalKeySDK.getInstance().sendCtlCmdToCarByBle(str, callback);
    }

    public void sendParkCmd(AIParkReq aIParkReq) {
        DigitalKeySDK.getInstance().sendParkCmd(aIParkReq);
    }

    public void sendParkCycleHeart(boolean z) {
        if (z) {
            DigitalKeySDK.getInstance().sendParkHeart();
        } else {
            DigitalKeySDK.getInstance().stopParkHeart();
        }
    }

    public void setAuthorizeDialogCallback(CommonCallBack commonCallBack) {
        PullLiveManager.setAuthorizeDialogCallback(commonCallBack);
    }

    public void setAuthorizeResultCallback(CommonCallBack commonCallBack) {
        PullLiveManager.setAuthorizeResultCallback(commonCallBack);
    }

    public void setDefaultCalibration() {
        DigitalKeySDK.getInstance().setDefaultCalibration();
    }

    public void setPersonal(String str, Callback callback) {
        DigitalKeySDK.getInstance().setPersonal(str, callback);
    }

    public void setPersonalized(String str) {
        DigitalKeySDK.getInstance().setPersonalized(str);
    }

    public void setPullLiveCallBack(PullLiveCallback pullLiveCallback) {
        DigitalKeySDK.setPullLiveCallBack(pullLiveCallback);
    }

    public Boolean setWhiteBoxInfo(WhiteResponse whiteResponse) {
        return DigitalKeySDK.getInstance().setWhiteBoxInfo(whiteResponse);
    }

    public void toAuthorize(boolean z) {
        PullLiveManager.toAuthorize(z);
    }

    public void unRegisterDaemonConfig(Context context, DaemonConfigBean daemonConfigBean, CommonCallBack commonCallBack) {
        DigitalKeySDK.getInstance().unRegisterDaemonConfig(context, daemonConfigBean, commonCallBack);
    }

    public void updateAuxiliary(String str, String str2, Callback callback) {
        if (TextUtils.isEmpty(str) || TextUtils.isEmpty(str2)) {
            if (callback != null) {
                callback.onFail("param is empty");
                return;
            }
            return;
        }
        AuxiliaryInfoJson auxiliaryInfoJson = (AuxiliaryInfoJson) new Gson().fromJson(str2, AuxiliaryInfoJson.class);
        if (auxiliaryInfoJson != null && !TextUtils.isEmpty(auxiliaryInfoJson.calibrationData)) {
            DigitalKeySDK.getInstance().updateAuxiliary(str, auxiliaryInfoJson, str2, callback);
        } else if (callback != null) {
            callback.onFail("parse error or json field empty");
        }
    }

    public void initPullLiveSDK(Context context, ICardOnClickListener iCardOnClickListener, ViVoBleDetector.BleDetectorListener bleDetectorListener) {
        PullLiveManager.initPullLiveSDK(context, iCardOnClickListener, bleDetectorListener);
    }

    public void connectBle(BluetoothDevice bluetoothDevice, Callback callback) {
        DigitalKeySDK.getInstance().addCallback(10, callback);
        DigitalKeySDK.getInstance().connectBle(bluetoothDevice);
    }
}
