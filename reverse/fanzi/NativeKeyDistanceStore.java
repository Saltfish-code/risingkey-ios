package com.fanzi.ble;

import android.bluetooth.BluetoothGatt;
import android.content.Context;
import java.lang.reflect.InvocationHandler;
import java.lang.reflect.Method;
import java.lang.reflect.Proxy;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.Collections;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.WeakHashMap;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class NativeKeyDistanceStore implements KeyDistanceController.Gateway {
    private static final String CALLBACK = "com.uaes.z_one.pub.Callback";
    private static final String HELPER = "com.zone.tsp.digitalkey.helper.SensitivitySettingHelper";
    private static final String SDK = "com.uaes.key.DigitalKeySDK";
    private static final Map<Object, SendOwner> requests = Collections.synchronizedMap(new WeakHashMap());
    private static final ThreadLocal<SendOwner> writing = new ThreadLocal<>();
    private final String accountVehicleIdentity;
    private final String identity;

    public NativeKeyDistanceStore(Context context) {
        ForegroundReconnect.CurrentKeyEvidence currentKeyEvidence = ForegroundReconnect.currentKeyEvidence();
        this.identity = currentKeyEvidence.identity;
        this.accountVehicleIdentity = currentKeyEvidence.accountVehicleIdentity;
    }

    @Override // com.fanzi.ble.KeyDistanceController.Gateway
    public KeyDistanceController.Connection connection() {
        ForegroundReconnect.CurrentKeyEvidence currentKeyEvidence = ForegroundReconnect.currentKeyEvidence();
        String strQualificationReason = qualificationReason(currentKeyEvidence);
        boolean z = strQualificationReason.length() == 0;
        String str = currentKeyEvidence.identity;
        String str2 = currentKeyEvidence.accountVehicleIdentity;
        String str3 = currentKeyEvidence.sessionToken;
        BluetoothGatt bluetoothGatt = currentKeyEvidence.gatt;
        boolean z2 = currentKeyEvidence.ordinary;
        boolean z3 = currentKeyEvidence.paired;
        boolean z4 = currentKeyEvidence.authenticated;
        if (z || !currentKeyEvidence.eligible) {
            strQualificationReason = currentKeyEvidence.reason;
        }
        return new KeyDistanceController.Connection(str, str2, str3, bluetoothGatt, z, z2, z3, z4, strQualificationReason);
    }

    @Override // com.fanzi.ble.KeyDistanceController.Gateway
    public KeyDistanceController.Setting read() throws Exception {
        requireIdentity();
        Object objHelper = helper();
        int iIntValue = ((Number) invoke(objHelper, "a", Boolean.valueOf(((Number) invoke(objHelper, "a", new Object[0])).intValue() == 1))).intValue();
        int iIntValue2 = ((Number) invoke(objHelper, "g", new Object[0])).intValue();
        requireIdentity();
        return new KeyDistanceController.Setting(iIntValue, iIntValue2);
    }

    @Override // com.fanzi.ble.KeyDistanceController.Gateway
    public void write(KeyDistanceController.Setting setting) throws Exception {
        requireIdentity();
        try {
            material(setting);
            Object objHelper = helper();
            invoke(objHelper, "d", Integer.valueOf(setting.level));
            requireIdentity();
            invoke(objHelper, "e", Integer.valueOf(setting.type));
            requireIdentity();
        } catch (KeyDistanceController.MaterialException e) {
            throw e;
        } catch (Exception e2) {
            throw new KeyDistanceController.MaterialException("material_unavailable");
        }
    }

    @Override // com.fanzi.ble.KeyDistanceController.Gateway
    public String materialVersion() throws Exception {
        requireIdentity();
        String str = (String) invoke(helper(), "b", new Object[0]);
        String strDefaultMaterial = defaultMaterial();
        String str2 = (String) invoke(helper(), "c", new Object[0]);
        requireIdentity();
        byte[] bArrDigest = MessageDigest.getInstance("SHA-256").digest((str + '\n' + strDefaultMaterial + '\n' + str2).getBytes(StandardCharsets.UTF_8));
        StringBuilder sb = new StringBuilder();
        for (byte b : bArrDigest) {
            sb.append(String.format(Locale.ROOT, "%02x", Integer.valueOf(b & 255)));
        }
        return sb.toString();
    }

    @Override // com.fanzi.ble.KeyDistanceController.Gateway
    public String material(KeyDistanceController.Setting setting) throws Exception {
        requireIdentity();
        String strDefaultMaterial = setting.type == 2 ? defaultMaterial() : (String) invoke(helper(), "a", Integer.valueOf(setting.level));
        if (empty(strDefaultMaterial) && setting.type == 1 && setting.level == 3) {
            strDefaultMaterial = defaultMaterial();
        }
        validatePersonalization(validateMaterial(strDefaultMaterial));
        requireIdentity();
        return strDefaultMaterial;
    }

    private String defaultMaterial() throws Exception {
        Object objInvoke = Class.forName("com.uaes.key.utils.SPUtils").getMethod("getInstance", new Class[0]).invoke(null, new Object[0]);
        Class<?> cls = Class.forName("com.uaes.key.constant.Constants");
        String str = (String) invoke(objInvoke, "getStringValue", cls.getField("SP_CAR_VIN").get(null));
        ForegroundReconnect.CurrentKeyEvidence currentKeyEvidenceRequireIdentity = requireIdentity();
        if (currentKeyEvidenceRequireIdentity.vin == null || !currentKeyEvidenceRequireIdentity.vin.equals(str)) {
            throw new IllegalStateException("资料车辆不匹配");
        }
        String str2 = (String) invoke(objInvoke, "getStringValue", cls.getField("SP_CAR_KEY_ID").get(null));
        String str3 = empty(str2) ? null : (String) invoke(objInvoke, "getStringValue", str2);
        return empty(str3) ? (String) invoke(objInvoke, "getStringValue", str) : str3;
    }

    private static Object validateMaterial(String str) throws Exception {
        if (empty(str)) {
            throw new IllegalStateException("缺少原生资料");
        }
        Object objNewInstance = Class.forName("com.google.gson.Gson").getConstructor(new Class[0]).newInstance(new Object[0]);
        Class<?> cls = Class.forName("com.uaes.key.data.json.AuxiliaryInfoJson");
        Object objInvoke = invoke(objNewInstance, "fromJson", str, cls);
        if (objInvoke == null) {
            throw new IllegalStateException("原生资料无效");
        }
        String[] strArr = {"signature", "personalizedData", "phoneBrand", "phoneModel", "calibrationData"};
        for (int i = 0; i < 5; i++) {
            String str2 = strArr[i];
            Object obj = cls.getField(str2).get(objInvoke);
            if (!(obj instanceof String)) {
                throw new IllegalStateException("原生资料不完整");
            }
            String str3 = (String) obj;
            if (str3.length() == 0 || (str3.length() & 1) != 0 || !str3.matches("[0-9a-fA-F]+")) {
                throw new IllegalStateException("原生资料不完整");
            }
            if ("personalizedData".equals(str2) && str3.length() != 2) {
                throw new IllegalStateException("原生开关资料无效");
            }
        }
        return objInvoke;
    }

    private void validatePersonalization(Object obj) throws Exception {
        int i;
        String str = (String) invoke(helper(), "c", new Object[0]);
        if (empty(str)) {
            Object objValidateMaterial = validateMaterial(defaultMaterial());
            i = Integer.parseInt((String) objValidateMaterial.getClass().getField("personalizedData").get(objValidateMaterial), 16);
        } else {
            if (!str.matches("[01]{8}")) {
                throw new KeyDistanceController.MaterialException("personalization_unavailable");
            }
            i = Integer.parseInt(str, 2);
        }
        if (Integer.parseInt((String) obj.getClass().getField("personalizedData").get(obj), 16) != i) {
            throw new KeyDistanceController.MaterialException("personalization_mismatch");
        }
    }

    @Override // com.fanzi.ble.KeyDistanceController.Gateway
    public void send(String str, KeyDistanceController.Connection connection, KeyDistanceController.Guard guard, KeyDistanceController.Completion completion) throws Exception {
        requireIdentity();
        validatePersonalization(validateMaterial(str));
        if (!guard.allows()) {
            completion.completed(false);
            return;
        }
        Class<?> cls = Class.forName(CALLBACK);
        invoke(Class.forName(SDK).getMethod("getInstance", new Class[0]).invoke(null, new Object[0]), "setPersonal", str, Proxy.newProxyInstance(cls.getClassLoader(), new Class[]{cls}, new SendOwner(connection, guard, completion)));
    }

    private ForegroundReconnect.CurrentKeyEvidence requireIdentity() {
        ForegroundReconnect.CurrentKeyEvidence currentKeyEvidence = ForegroundReconnect.currentKeyEvidence();
        if (this.identity == null || !this.identity.equals(currentKeyEvidence.identity) || this.accountVehicleIdentity == null || !this.accountVehicleIdentity.equals(currentKeyEvidence.accountVehicleIdentity) || !strictEligible(currentKeyEvidence)) {
            throw new IllegalStateException("设置会话已失效");
        }
        return currentKeyEvidence;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static boolean strictEligible(ForegroundReconnect.CurrentKeyEvidence currentKeyEvidence) {
        return qualificationReason(currentKeyEvidence).length() == 0;
    }

    private static String qualificationReason(ForegroundReconnect.CurrentKeyEvidence currentKeyEvidence) {
        if (!currentKeyEvidence.eligible || !currentKeyEvidence.ordinary || currentKeyEvidence.identity == null || currentKeyEvidence.vin == null) {
            return "key_ineligible";
        }
        String str = "settings_vehicle_unavailable";
        try {
            Object objInvoke = invoke(Class.forName("com.zone.tsp.carsdk.manager.c").getField("a").get(null), "b", new Object[0]);
            if (objInvoke != null && currentKeyEvidence.vin.equals(invoke(objInvoke, "getVin", new Object[0]))) {
                if (!Boolean.TRUE.equals(invoke(invoke(Class.forName("com.zone.tsp.vehiclecontrol.command.VehicleCommandMenu").getField("BLUETOOTH").get(null), "getCommand", new Object[0]), "isPrivilegeOfInit", new Object[0]))) {
                    return "settings_privilege_unavailable";
                }
                Object objInvoke2 = invoke(Class.forName("com.zone.tsp.vehiclecontrol.instance.VehicleInstance").getMethod("getInstance", new Class[0]).invoke(null, new Object[0]), "getFullFunctionsIdentifyList", new Object[0]);
                if ((objInvoke2 instanceof List) && ((List) objInvoke2).contains("S30V")) {
                    Object objHelper = helper();
                    if (((Number) invoke(objHelper, "a", new Object[0])).intValue() == 0) {
                        return "settings_calibration_unavailable";
                    }
                    str = "settings_material_unavailable";
                    return empty((String) invoke(objHelper, "b", new Object[0])) ? "settings_material_unavailable" : "";
                }
                return "settings_features_unavailable";
            }
            return "settings_vehicle_unavailable";
        } catch (Exception | LinkageError e) {
            return str;
        }
    }

    private static Object helper() throws Exception {
        return Class.forName(HELPER).getField("a").get(null);
    }

    public static void guardedSend(Object obj, Object obj2, Object obj3) throws Exception {
        SendOwner sendOwnerOwner = owner(obj3);
        if (sendOwnerOwner == null) {
            invoke(obj, "sendCmd", obj2);
        } else if (obj2 == null || !sendOwnerOwner.allows()) {
            sendOwnerOwner.failed = true;
        } else {
            requests.put(obj2, sendOwnerOwner);
            invoke(obj, "sendCmd", obj2);
        }
    }

    public static void guardedPoolSend(Object obj, Object obj2, Object obj3) throws Exception {
        SendOwner sendOwner = requests.get(obj2);
        if (sendOwner == null) {
            invoke(obj, "a", obj2, obj3);
            return;
        }
        if (!sendOwner.allows()) {
            sendOwner.failed = true;
            return;
        }
        SendOwner sendOwner2 = writing.get();
        writing.set(sendOwner);
        try {
            invoke(obj, "a", obj2, obj3);
        } finally {
            ThreadLocal<SendOwner> threadLocal = writing;
            if (sendOwner2 == null) {
                threadLocal.remove();
            } else {
                threadLocal.set(sendOwner2);
            }
        }
    }

    public static boolean guardedWrite(final Object obj, final Object obj2) throws Exception {
        final SendOwner sendOwner = writing.get();
        if (sendOwner == null) {
            return Boolean.TRUE.equals(invoke(obj, "writeCharacteristic", obj2));
        }
        boolean zAtBoundary = sendOwner.guard.atBoundary(new KeyDistanceController.Boundary() { // from class: com.fanzi.ble.NativeKeyDistanceStore.1
            @Override // com.fanzi.ble.KeyDistanceController.Boundary
            public boolean run() throws Exception {
                SdkHooks.lockCallbacks();
                try {
                    if (obj == sendOwner.expected.transport && sendOwner.sameCurrent()) {
                        boolean zEquals = Boolean.TRUE.equals(NativeKeyDistanceStore.invoke(obj, "writeCharacteristic", obj2));
                        if (zEquals) {
                            sendOwner.writes++;
                        }
                        return zEquals;
                    }
                    return false;
                } finally {
                    SdkHooks.unlockCallbacks();
                }
            }
        });
        if (!zAtBoundary) {
            sendOwner.failed = true;
        }
        return zAtBoundary;
    }

    private static SendOwner owner(Object obj) {
        if (obj == null || !Proxy.isProxyClass(obj.getClass())) {
            return null;
        }
        InvocationHandler invocationHandler = Proxy.getInvocationHandler(obj);
        if (invocationHandler instanceof SendOwner) {
            return (SendOwner) invocationHandler;
        }
        return null;
    }

    private static final class SendOwner implements InvocationHandler {
        final KeyDistanceController.Completion completion;
        final KeyDistanceController.Connection expected;
        volatile boolean failed;
        final KeyDistanceController.Guard guard;
        volatile int writes;

        SendOwner(KeyDistanceController.Connection connection, KeyDistanceController.Guard guard, KeyDistanceController.Completion completion) {
            this.expected = connection;
            this.guard = guard;
            this.completion = completion;
        }

        boolean sameCurrent() {
            ForegroundReconnect.CurrentKeyEvidence currentKeyEvidence = ForegroundReconnect.currentKeyEvidence();
            return currentKeyEvidence.authenticated && NativeKeyDistanceStore.strictEligible(currentKeyEvidence) && currentKeyEvidence.ordinary && currentKeyEvidence.paired && this.expected.transport == currentKeyEvidence.gatt && this.expected.identity != null && this.expected.identity.equals(currentKeyEvidence.identity) && this.expected.sessionToken != null && this.expected.sessionToken.equals(currentKeyEvidence.sessionToken);
        }

        boolean allows() {
            return this.guard.allows() && sameCurrent();
        }

        @Override // java.lang.reflect.InvocationHandler
        public Object invoke(Object obj, Method method, Object[] objArr) {
            String name = method.getName();
            if ("equals".equals(name)) {
                return Boolean.valueOf(obj == objArr[0]);
            }
            if ("hashCode".equals(name)) {
                return Integer.valueOf(System.identityHashCode(obj));
            }
            if ("toString".equals(name)) {
                return "距离设置发送回调";
            }
            if (!"onSuccess".equals(name)) {
                if ("onFail".equals(name)) {
                    this.completion.completed(false);
                    return null;
                }
                return null;
            }
            this.completion.completed(!this.failed && this.writes > 0 && allows());
            return null;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static Object invoke(Object obj, String str, Object... objArr) throws Exception {
        for (Method method : obj.getClass().getMethods()) {
            if (method.getName().equals(str) && method.getParameterTypes().length == objArr.length) {
                Class<?>[] parameterTypes = method.getParameterTypes();
                boolean z = true;
                for (int i = 0; i < parameterTypes.length; i++) {
                    if (objArr[i] == null) {
                        if (parameterTypes[i].isPrimitive()) {
                            z = false;
                        }
                    } else if (parameterTypes[i].isPrimitive()) {
                        if ((parameterTypes[i] != Integer.TYPE || !(objArr[i] instanceof Integer)) && (parameterTypes[i] != Boolean.TYPE || !(objArr[i] instanceof Boolean))) {
                            z = false;
                        }
                    } else if (!parameterTypes[i].isInstance(objArr[i])) {
                        z = false;
                    }
                }
                if (z) {
                    return method.invoke(obj, objArr);
                }
            }
        }
        throw new NoSuchMethodException(str);
    }

    private static boolean empty(String str) {
        return str == null || str.length() == 0;
    }
}
