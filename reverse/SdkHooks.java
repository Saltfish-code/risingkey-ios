package com.fanzi.ble;

import android.bluetooth.BluetoothDevice;
import android.bluetooth.BluetoothGatt;
import android.bluetooth.BluetoothGattCallback;
import android.bluetooth.le.BluetoothLeScanner;
import android.bluetooth.le.ScanCallback;
import android.bluetooth.le.ScanFilter;
import android.bluetooth.le.ScanSettings;
import android.content.Context;
import android.content.Intent;
import android.os.PowerManager;
import android.os.SystemClock;
import android.util.Log;
import com.risingkey.app.core.digitalkey.RssiBridge;
import java.lang.reflect.Field;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.locks.ReentrantLock;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class SdkHooks {
    private static final String READ = "com.saic.ACTION_BLE_READ_DATA";
    private static final String STAMP = "com.fanzi.ble.SESSION";
    private static final String STATUS = "com.saic.ACTION_BLE_STATUS";
    private static ResultScope completedGattCleanup;
    private static PowerManager.WakeLock connectionWake;
    private static Object connectionWakeAttempt;
    private static BluetoothGatt connectionWakeGatt;
    private static Object connectionWakeService;
    private static String parsedSession;
    private static final GattSession session = new GattSession();
    private static final ReentrantLock callbacks = new ReentrantLock();
    private static final ThreadLocal<String> incoming = new ThreadLocal<>();
    private static final ThreadLocal<String> statusEvent = new ThreadLocal<>();
    private static final ThreadLocal<CallbackFrames> callbackFrames = new ThreadLocal<>();
    private static final ThreadLocal<Object> resultOwner = new ThreadLocal<>();
    private static final ThreadLocal<ResultScope> resultScope = new ThreadLocal<>();

    public static void onReadRemoteRssi(Object obj, BluetoothGatt bluetoothGatt, int i, int i2) {
        RssiBridge.onRssi(i);
    }

    public static void sendReadEvent(Context context, String str, byte[] bArr) {
        Log.i("RisingKeySdkPatch", "sendReadEvent-called");
        context.sendBroadcast(new Intent(str).putExtra(str, bArr));
    }

    private static final class TransportOwner {
        volatile boolean closed;
        final BluetoothGatt gatt;
        final Object service;
        final String token;

        TransportOwner(Object obj, BluetoothGatt bluetoothGatt, String str) {
            this.service = obj;
            this.gatt = bluetoothGatt;
            this.token = str;
        }
    }

    private static final class ResultScope {
        final long generation;
        final Object service;
        final String token;

        ResultScope(Object obj, String str, long j) {
            this.service = obj;
            this.token = str;
            this.generation = j;
        }
    }

    private static final class CallbackEnd {
        final BluetoothGatt gatt;
        final String previousStatus;
        final Object service;
        final String token;

        CallbackEnd(Object obj, BluetoothGatt bluetoothGatt, String str, String str2) {
            this.service = obj;
            this.gatt = bluetoothGatt;
            this.token = str;
            this.previousStatus = str2;
        }
    }

    private static final class CallbackFrames {
        final ArrayDeque<CallbackEnd> active;
        final ArrayList<CallbackEnd> completed;

        private CallbackFrames() {
            this.active = new ArrayDeque<>();
            this.completed = new ArrayList<>();
        }
    }

    private SdkHooks() {
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static BluetoothGatt gatt(Object obj) throws ReflectiveOperationException {
        Field declaredField = obj.getClass().getDeclaredField("g");
        declaredField.setAccessible(true);
        return (BluetoothGatt) declaredField.get(obj);
    }

    private static Object service() throws Exception {
        Object obj = Class.forName("com.uaes.key.DigitalKeySDK").getField("mService").get(null);
        if (obj == null) {
            return null;
        }
        return obj.getClass().getField("a").get(obj);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static boolean currentServiceIs(Object obj) {
        try {
            return service() == obj;
        } catch (Exception | LinkageError e) {
            return false;
        }
    }

    public static void lockCallbacks() {
        callbacks.lock();
    }

    public static void unlockCallbacks() {
        callbacks.unlock();
    }

    public static void beginAttempt(Object obj) {
        callbacks.lock();
        try {
            synchronized (SdkHooks.class) {
                if (connectionWakeGatt != null) {
                    finishConnectionWake(connectionWakeAttempt);
                }
            }
            session.begin(obj);
            callbacks.unlock();
        } catch (Throwable th) {
            callbacks.unlock();
            throw th;
        }
    }

    /* JADX WARN: Multi-variable type inference failed */
    /* JADX WARN: Type inference failed for: r1v0, types: [com.fanzi.ble.SdkHooks$1] */
    /* JADX WARN: Type inference failed for: r1v10 */
    /* JADX WARN: Type inference failed for: r1v3 */
    /* JADX WARN: Type inference failed for: r1v4, types: [java.lang.String] */
    /* JADX WARN: Type inference failed for: r1v6 */
    /* JADX WARN: Type inference failed for: r1v7 */
    /* JADX WARN: Type inference failed for: r1v8 */
    /* JADX WARN: Type inference failed for: r1v9 */
    public static boolean beginGattCallback(Object obj, BluetoothGatt bluetoothGatt, int i, int i2) {
        callbacks.lock();
        CallbackFrames callbackFrames2 = callbackFrames.get();
        String strCapture = 0;
        strCapture = 0;
        strCapture = 0;
        strCapture = 0;
        strCapture = 0;
        strCapture = 0;
        if (callbackFrames2 == null) {
            callbackFrames2 = new CallbackFrames();
            callbackFrames.set(callbackFrames2);
        }
        if (i != 0 || i2 == 0) {
            try {
                synchronized (session) {
                    strCapture = session.capture(obj, bluetoothGatt, gatt(obj));
                }
            } catch (Exception e) {
            } catch (LinkageError e2) {
            }
        }
        callbackFrames2.active.push(new CallbackEnd(obj, bluetoothGatt, strCapture, statusEvent.get()));
        try {
            boolean zCurrentGatt = currentGatt(obj, bluetoothGatt, i, i2);
            if (!zCurrentGatt) {
                try {
                    finishGattFrame(callbackFrames2, false);
                } finally {
                    callbacks.unlock();
                }
            }
            return zCurrentGatt;
        } catch (Exception e3) {
            try {
                finishGattFrame(callbackFrames2, false);
                return false;
            } finally {
                callbacks.unlock();
            }
        } catch (Throwable th) {
            try {
                finishGattFrame(callbackFrames2, false);
                throw th;
            } finally {
                callbacks.unlock();
            }
        }
    }

    public static void endGattCallback() {
        try {
            finishGattFrame(callbackFrames.get(), true);
        } finally {
            callbacks.unlock();
        }
    }

    private static void finishGattFrame(CallbackFrames callbackFrames2, boolean z) {
        if (callbackFrames2 == null || callbackFrames2.active.isEmpty()) {
            throw new IllegalStateException("unpaired GATT callback");
        }
        CallbackEnd callbackEndPop = callbackFrames2.active.pop();
        if (callbackEndPop.previousStatus == null) {
            statusEvent.remove();
        } else {
            statusEvent.set(callbackEndPop.previousStatus);
        }
        if (z && callbackEndPop.token != null) {
            callbackFrames2.completed.add(callbackEndPop);
        }
        if (callbackFrames2.active.isEmpty()) {
            callbackFrames.remove();
            for (CallbackEnd callbackEnd : callbackFrames2.completed) {
                try {
                    if (gatt(callbackEnd.service) == null && currentServiceIs(callbackEnd.service)) {
                        synchronized (session) {
                            try {
                                if (session.accepts(callbackEnd.service, null, callbackEnd.token)) {
                                    completedGattCleanup = new ResultScope(callbackEnd.service, callbackEnd.token, session.generation());
                                    ForegroundReconnect.nativeGattCleanupCompleted(callbackEnd.service, callbackEnd.gatt, callbackEnd.token);
                                }
                            } catch (Throwable th) {
                                throw th;
                            }
                        }
                    }
                } catch (Exception | LinkageError e) {
                    ForegroundReconnect.trace("native_cleanup_unconfirmed");
                }
            }
        }
    }

    public static Runnable guardConnectionResult(Object obj, final Runnable runnable) {
        final long jGeneration;
        final Object objService;
        final String strQueuedToken;
        final Object objNativeResultOwner;
        synchronized (session) {
            jGeneration = session.generation();
            try {
                objService = service();
                try {
                    strQueuedToken = session.queuedToken(objService, gatt(objService));
                    try {
                        objNativeResultOwner = ForegroundReconnect.nativeResultOwner(objService, obj, strQueuedToken);
                    } catch (Exception e) {
                        ForegroundReconnect.trace("sdk_result_capture_unavailable");
                        objNativeResultOwner = null;
                    } catch (LinkageError e2) {
                        ForegroundReconnect.trace("sdk_result_capture_unavailable");
                        objNativeResultOwner = null;
                    }
                } catch (Exception | LinkageError e3) {
                    strQueuedToken = null;
                }
            } catch (Exception | LinkageError e4) {
                objService = null;
                strQueuedToken = null;
            }
        }
        final ResultScope resultScope2 = new ResultScope(objService, strQueuedToken, jGeneration);
        return new Runnable() { // from class: com.fanzi.ble.SdkHooks.1
            /* JADX WARN: Code duplicated, block: B:45:0x00cb A[PHI: r0
  0x00cb: PHI (r0v8 java.lang.ThreadLocal) = (r0v6 java.lang.ThreadLocal), (r0v14 java.lang.ThreadLocal) binds: [B:44:0x00c9, B:20:0x007a] A[DONT_GENERATE, DONT_INLINE]] */
            /* JADX WARN: Undo finally extract visitor
            java.lang.NullPointerException: Cannot invoke "Object.hashCode()" because "this.second" is null
            	at jadx.core.utils.Pair.hashCode(Pair.java:35)
            	at java.base/java.util.HashMap.hash(Unknown Source)
            	at java.base/java.util.HashMap.getNode(Unknown Source)
            	at java.base/java.util.HashMap.containsKey(Unknown Source)
            	at jadx.core.dex.visitors.finaly.traverser.state.TraverserGlobalCommonState.hasBlocksBeenCached(TraverserGlobalCommonState.java:35)
            	at jadx.core.dex.visitors.finaly.traverser.handlers.MergePathActivePathTraverserHandler.handle(MergePathActivePathTraverserHandler.java:174)
            	at jadx.core.dex.visitors.finaly.traverser.handlers.AbstractActivePathTraverserHandler.process(AbstractActivePathTraverserHandler.java:19)
            	at jadx.core.dex.visitors.finaly.traverser.TraverserController.processHandlerImplementations(TraverserController.java:43)
            	at jadx.core.dex.visitors.finaly.traverser.TraverserController.advance(TraverserController.java:156)
            	at jadx.core.dex.visitors.finaly.traverser.TraverserController.process(TraverserController.java:79)
            	at jadx.core.dex.visitors.finaly.MarkFinallyVisitor.findCommonInsns(MarkFinallyVisitor.java:404)
            	at jadx.core.dex.visitors.finaly.MarkFinallyVisitor.extractFinally(MarkFinallyVisitor.java:284)
            	at jadx.core.dex.visitors.finaly.MarkFinallyVisitor.processTryBlock(MarkFinallyVisitor.java:202)
            	at jadx.core.dex.visitors.finaly.MarkFinallyVisitor.visit(MarkFinallyVisitor.java:135)
             */
            @Override // java.lang.Runnable
            public void run() {
                ThreadLocal threadLocal;
                SdkHooks.callbacks.lock();
                Object obj2 = SdkHooks.resultOwner.get();
                ResultScope resultScope3 = (ResultScope) SdkHooks.resultScope.get();
                try {
                    try {
                        synchronized (SdkHooks.session) {
                            try {
                                if (SdkHooks.currentServiceIs(objService) && SdkHooks.session.generation() == jGeneration && (strQueuedToken == null || SdkHooks.session.accepts(objService, SdkHooks.gatt(objService), strQueuedToken))) {
                                    SdkHooks.resultOwner.set(objNativeResultOwner);
                                    SdkHooks.resultScope.set(resultScope2);
                                    runnable.run();
                                    if (obj2 == null) {
                                        SdkHooks.resultOwner.remove();
                                    } else {
                                        SdkHooks.resultOwner.set(obj2);
                                    }
                                    threadLocal = SdkHooks.resultScope;
                                    if (resultScope3 == null) {
                                        threadLocal.remove();
                                    } else {
                                        threadLocal.set(resultScope3);
                                    }
                                    SdkHooks.callbacks.unlock();
                                    return;
                                }
                                ForegroundReconnect.trace("sdk_result_ignored stale_session=true");
                                if (obj2 == null) {
                                    SdkHooks.resultOwner.remove();
                                } else {
                                    SdkHooks.resultOwner.set(obj2);
                                }
                                ThreadLocal threadLocal2 = SdkHooks.resultScope;
                                if (resultScope3 == null) {
                                    threadLocal2.remove();
                                } else {
                                    threadLocal2.set(resultScope3);
                                }
                                SdkHooks.callbacks.unlock();
                            } catch (Throwable th) {
                                throw th;
                            }
                        }
                    } catch (ReflectiveOperationException e5) {
                        ForegroundReconnect.trace("sdk_result_owner_unavailable");
                        if (obj2 == null) {
                            SdkHooks.resultOwner.remove();
                        } else {
                            SdkHooks.resultOwner.set(obj2);
                        }
                        threadLocal = SdkHooks.resultScope;
                        if (resultScope3 == null) {
                            threadLocal.remove();
                        }
                    }
                } catch (Throwable th2) {
                    if (obj2 == null) {
                        SdkHooks.resultOwner.remove();
                    } else {
                        SdkHooks.resultOwner.set(obj2);
                    }
                    ThreadLocal threadLocal3 = SdkHooks.resultScope;
                    if (resultScope3 == null) {
                        threadLocal3.remove();
                    } else {
                        threadLocal3.set(resultScope3);
                    }
                    SdkHooks.callbacks.unlock();
                    throw th2;
                }
            }
        };
    }

    static Object connectionResultOwner() {
        return resultOwner.get();
    }

    static Object connectionResultScope() {
        return resultScope.get();
    }

    static boolean resultScopeCurrent(Object obj) {
        boolean z;
        if (!(obj instanceof ResultScope)) {
            return false;
        }
        ResultScope resultScope2 = (ResultScope) obj;
        callbacks.lock();
        try {
            synchronized (session) {
                z = resultScope2.service != null && currentServiceIs(resultScope2.service) && session.generation() == resultScope2.generation && (resultScope2.token == null || session.accepts(resultScope2.service, gatt(resultScope2.service), resultScope2.token));
            }
            callbacks.unlock();
            return z;
        } catch (Exception e) {
            callbacks.unlock();
            return false;
        } catch (LinkageError e2) {
            callbacks.unlock();
            return false;
        } catch (Throwable th) {
            callbacks.unlock();
            throw th;
        }
    }

    static boolean insideGattBody() {
        CallbackFrames callbackFrames2 = callbackFrames.get();
        return (callbackFrames2 == null || callbackFrames2.active.isEmpty()) ? false : true;
    }

    static boolean transportSettled(Object obj) {
        callbacks.lock();
        try {
            if (!insideGattBody() && (obj == null || resultScopeCurrent(obj))) {
                Object objService = service();
                if (objService != null && gatt(objService) == null) {
                    synchronized (session) {
                        String strQueuedToken = session.queuedToken(objService, null);
                        if (strQueuedToken == null) {
                            callbacks.unlock();
                            return false;
                        }
                        boolean z = true;
                        if (!session.hasTransport(objService, strQueuedToken)) {
                            callbacks.unlock();
                            return true;
                        }
                        if (completedGattCleanup == null || completedGattCleanup.service != objService || completedGattCleanup.generation != session.generation() || !strQueuedToken.equals(completedGattCleanup.token)) {
                            z = false;
                        }
                        callbacks.unlock();
                        return z;
                    }
                }
                callbacks.unlock();
                return false;
            }
            callbacks.unlock();
            return false;
        } catch (Exception e) {
            callbacks.unlock();
            return false;
        } catch (LinkageError e2) {
            callbacks.unlock();
            return false;
        } catch (Throwable th) {
            callbacks.unlock();
            throw th;
        }
    }

    public static BluetoothGatt connectGatt(Context context, BluetoothDevice bluetoothDevice, boolean z, BluetoothGattCallback bluetoothGattCallback) {
        BluetoothGatt bluetoothGattConnectGatt;
        callbacks.lock();
        Object objConnectionWakeAttempt = connectionWakeAttempt(context);
        try {
            try {
                synchronized (session) {
                    try {
                        Field declaredField = context.getClass().getDeclaredField("g");
                        declaredField.setAccessible(true);
                        bluetoothGattConnectGatt = bluetoothDevice.connectGatt(context, z, bluetoothGattCallback);
                        declaredField.set(context, bluetoothGattConnectGatt);
                        session.created(context, bluetoothGattConnectGatt, SystemClock.elapsedRealtime());
                        synchronized (SdkHooks.class) {
                            if (objConnectionWakeAttempt != null) {
                                if (objConnectionWakeAttempt == connectionWakeAttempt && connectionWakeService == context) {
                                    connectionWakeGatt = bluetoothGattConnectGatt;
                                }
                            }
                        }
                        if (bluetoothGattConnectGatt == null) {
                            finishConnectionWake(objConnectionWakeAttempt);
                        }
                        ForegroundReconnect.nativeGattCreated(context, bluetoothGattConnectGatt);
                    } catch (ReflectiveOperationException e) {
                        throw new IllegalStateException("SDK GATT registration unavailable", e);
                    }
                }
                callbacks.unlock();
                return bluetoothGattConnectGatt;
            } catch (Throwable th) {
                callbacks.unlock();
                throw th;
            }
        } catch (Error | RuntimeException e2) {
            finishConnectionWake(objConnectionWakeAttempt);
            throw e2;
        }
    }

    public static boolean closeOwned(Object obj, BluetoothGatt bluetoothGatt) {
        return closeOwned(obj, bluetoothGatt, null);
    }

    /* JADX WARN: Code duplicated, block: B:60:0x00b5 A[Catch: all -> 0x00c3, TryCatch #2 {, blocks: (B:55:0x00a0, B:57:0x00ac, B:58:0x00b1, B:60:0x00b5, B:61:0x00b9), top: B:92:0x00a0, outer: #4 }] */
    public static boolean closeOwned(Object obj, BluetoothGatt bluetoothGatt, Object obj2) {
        String strCapture;
        if (obj == null || bluetoothGatt == null) {
            return false;
        }
        callbacks.lock();
        try {
            try {
                synchronized (session) {
                    BluetoothGatt bluetoothGattGatt = gatt(obj);
                    if (obj2 != null) {
                        if (!(obj2 instanceof TransportOwner)) {
                            callbacks.unlock();
                            return false;
                        }
                        TransportOwner transportOwner = (TransportOwner) obj2;
                        if (transportOwner.service == obj && transportOwner.gatt == bluetoothGatt && (bluetoothGattGatt == null || bluetoothGattGatt == bluetoothGatt)) {
                            Object objService = service();
                            if (objService != null && (objService == obj || gatt(objService) != bluetoothGatt)) {
                                String strQueuedToken = session.queuedToken(obj, bluetoothGatt);
                                if (strQueuedToken != null && !transportOwner.token.equals(strQueuedToken)) {
                                    callbacks.unlock();
                                    return false;
                                }
                                if (transportOwner.closed) {
                                    callbacks.unlock();
                                    return true;
                                }
                                strCapture = transportOwner.token;
                            }
                            callbacks.unlock();
                            return false;
                        }
                        callbacks.unlock();
                        return false;
                    }
                    strCapture = session.capture(obj, bluetoothGatt, bluetoothGattGatt);
                    if (bluetoothGattGatt != bluetoothGatt || strCapture == null) {
                        callbacks.unlock();
                        return false;
                    }
                    Field declaredField = obj.getClass().getDeclaredField("g");
                    declaredField.setAccessible(true);
                    KeyRssiMonitor.transportEnded(obj, bluetoothGatt);
                    declaredField.set(obj, null);
                    callbacks.unlock();
                    try {
                        bluetoothGatt.close();
                        callbacks.lock();
                        try {
                            synchronized (session) {
                                if (strCapture != null) {
                                    if (strCapture.equals(session.queuedToken(obj, bluetoothGatt))) {
                                        session.begin(obj);
                                    }
                                    if (obj2 instanceof TransportOwner) {
                                        ((TransportOwner) obj2).closed = true;
                                    }
                                } else if (obj2 instanceof TransportOwner) {
                                    ((TransportOwner) obj2).closed = true;
                                }
                                throw th;
                            }
                            callbacks.unlock();
                            finishTransportWake(obj, bluetoothGatt);
                            return true;
                        } catch (Throwable th) {
                            callbacks.unlock();
                            throw th;
                        }
                    } catch (Exception e) {
                        ForegroundReconnect.trace("native_wait_cancel_unavailable");
                        return false;
                    }
                }
            } catch (Throwable th2) {
                callbacks.unlock();
                throw th2;
            }
        } catch (Exception e2) {
            ForegroundReconnect.trace("native_wait_cancel_unavailable");
            callbacks.unlock();
            return false;
        }
    }

    public static boolean closeReplacedTransport(Object obj, BluetoothGatt bluetoothGatt, Object obj2) {
        if (!callbacks.isHeldByCurrentThread() || !(obj2 instanceof TransportOwner)) {
            return false;
        }
        try {
            synchronized (session) {
                TransportOwner transportOwner = (TransportOwner) obj2;
                Object objService = service();
                if (transportOwner.service == obj && transportOwner.gatt == bluetoothGatt && objService != null && objService != obj && gatt(objService) != bluetoothGatt) {
                    BluetoothGatt bluetoothGattGatt = gatt(obj);
                    if (bluetoothGattGatt != null && bluetoothGattGatt != bluetoothGatt) {
                        return false;
                    }
                    String strQueuedToken = session.queuedToken(obj, bluetoothGatt);
                    if (strQueuedToken != null && !transportOwner.token.equals(strQueuedToken)) {
                        return false;
                    }
                    if (transportOwner.closed) {
                        return true;
                    }
                    KeyRssiMonitor.transportEnded(obj, bluetoothGatt);
                    if (bluetoothGattGatt == bluetoothGatt) {
                        Field declaredField = obj.getClass().getDeclaredField("g");
                        declaredField.setAccessible(true);
                        declaredField.set(obj, null);
                    }
                    bluetoothGatt.close();
                    if (transportOwner.token.equals(session.queuedToken(obj, bluetoothGatt))) {
                        session.begin(obj);
                    }
                    transportOwner.closed = true;
                    finishTransportWake(obj, bluetoothGatt);
                    return true;
                }
                return false;
            }
        } catch (Exception | LinkageError e) {
            ForegroundReconnect.trace("native_replaced_transport_close_unavailable");
            return false;
        }
    }

    public static boolean currentServiceReplaced(Object obj) {
        if (!callbacks.isHeldByCurrentThread() || obj == null) {
            return false;
        }
        try {
            Object objService = service();
            return (objService == null || objService == obj) ? false : true;
        } catch (Exception | LinkageError e) {
            return false;
        }
    }

    public static boolean replacedTransportUncontested(Object obj, BluetoothGatt bluetoothGatt, Object obj2) {
        return requestUncontested(obj, bluetoothGatt, obj2, false);
    }

    public static boolean currentOrReplacedRequestUncontested(Object obj, BluetoothGatt bluetoothGatt, Object obj2) {
        return requestUncontested(obj, bluetoothGatt, obj2, true);
    }

    private static boolean requestUncontested(Object obj, BluetoothGatt bluetoothGatt, Object obj2, boolean z) {
        boolean z2;
        if (!callbacks.isHeldByCurrentThread() || !(obj2 instanceof TransportOwner)) {
            return false;
        }
        try {
            synchronized (session) {
                TransportOwner transportOwner = (TransportOwner) obj2;
                Object objService = service();
                BluetoothGatt bluetoothGattGatt = gatt(obj);
                z2 = transportOwner.service == obj && transportOwner.gatt == bluetoothGatt && (bluetoothGattGatt == null || bluetoothGattGatt == bluetoothGatt) && transportOwner.token.equals(session.queuedToken(obj, bluetoothGatt)) && objService != null && ((objService == obj && z) || (objService != obj && gatt(objService) == null));
            }
            return z2;
        } catch (Exception | LinkageError e) {
            return false;
        }
    }

    public static boolean ownsCurrent(Object obj, BluetoothGatt bluetoothGatt) {
        boolean z;
        try {
            synchronized (session) {
                z = currentServiceIs(obj) && session.capture(obj, bluetoothGatt, gatt(obj)) != null;
            }
            return z;
        } catch (Exception | LinkageError e) {
            return false;
        }
    }

    public static String currentTransportToken(Object obj, BluetoothGatt bluetoothGatt) {
        String strCapture;
        if (obj == null || bluetoothGatt == null) {
            return null;
        }
        try {
            synchronized (session) {
                if (!currentServiceIs(obj)) {
                    strCapture = null;
                } else {
                    strCapture = session.capture(obj, bluetoothGatt, gatt(obj));
                }
            }
            return strCapture;
        } catch (Exception | LinkageError e) {
            return null;
        }
    }

    public static Object currentTransportOwner(Object obj, BluetoothGatt bluetoothGatt) {
        callbacks.lock();
        try {
            String strCurrentTransportToken = currentTransportToken(obj, bluetoothGatt);
            return strCurrentTransportToken == null ? null : new TransportOwner(obj, bluetoothGatt, strCurrentTransportToken);
        } finally {
            callbacks.unlock();
        }
    }

    public static long currentTransportCreatedAt(Object obj, BluetoothGatt bluetoothGatt) {
        long jCurrentCreatedAt;
        if (obj == null || bluetoothGatt == null) {
            return -1L;
        }
        try {
            synchronized (session) {
                jCurrentCreatedAt = currentServiceIs(obj) ? session.currentCreatedAt(obj, bluetoothGatt, gatt(obj)) : -1L;
            }
            return jCurrentCreatedAt;
        } catch (Exception | LinkageError e) {
            return -1L;
        }
    }

    public static boolean beginPacket(Object obj, BluetoothGatt bluetoothGatt) {
        String strCapture;
        callbacks.lock();
        incoming.remove();
        statusEvent.remove();
        try {
            synchronized (session) {
                strCapture = currentServiceIs(obj) ? session.capture(obj, bluetoothGatt, gatt(obj)) : null;
            }
            if (strCapture == null) {
                callbacks.unlock();
                return false;
            }
            incoming.set(strCapture);
            statusEvent.set(strCapture);
            return true;
        } catch (Exception e) {
            callbacks.unlock();
            return false;
        } catch (Throwable th) {
            callbacks.unlock();
            throw th;
        }
    }

    public static void endPacket() {
        incoming.remove();
        statusEvent.remove();
        callbacks.unlock();
    }

    /* JADX WARN: Code duplicated, block: B:11:0x0020  */
    public static boolean acceptReadEvent(Intent intent) {
        boolean z;
        try {
            Object objService = service();
            String stringExtra = intent.getStringExtra(STAMP);
            synchronized (session) {
                if (objService == null) {
                    z = false;
                } else {
                    try {
                        if (session.accepts(objService, gatt(objService), stringExtra)) {
                            z = true;
                        } else {
                            z = false;
                        }
                    } catch (Throwable th) {
                        throw th;
                    }
                }
                if (!z) {
                    ForegroundReconnect.trace("read_event_ignored stale_session=true");
                }
                if (z && !stringExtra.equals(parsedSession)) {
                    Class<?> cls = Class.forName("d.b");
                    cls.getField("a").setBoolean(null, false);
                    cls.getField("b").set(null, new byte[0]);
                    cls.getField("c").setByte(null, (byte) 0);
                    cls.getField("d").setByte(null, (byte) 0);
                    parsedSession = stringExtra;
                }
            }
            return z;
        } catch (Exception e) {
            return false;
        }
    }

    public static void sendStatusEvent(Context context, int i) {
        ForegroundReconnect.trace("sdk_status_event state=" + i);
        Intent intentPutExtra = new Intent("com.saic.ACTION_BLE_STATUS").putExtra("com.saic.ACTION_BLE_STATUS", i);
        String str = statusEvent.get();
        statusEvent.remove();
        if (str != null) {
            try {
                synchronized (session) {
                    if (currentServiceIs(context) && session.accepts(context, gatt(context), str)) {
                        intentPutExtra.putExtra(STAMP, str);
                    }
                    return;
                }
            } catch (Exception e) {
                return;
            }
        }
        context.sendBroadcast(intentPutExtra);
    }

    /* JADX WARN: Code duplicated, block: B:14:0x0029  */
    public static boolean acceptStatusEvent(Intent intent) {
        boolean z = true;
        if (!intent.hasExtra(STAMP)) {
            return true;
        }
        try {
            Object objService = service();
            synchronized (session) {
                if (objService != null) {
                    try {
                        if (!session.accepts(objService, gatt(objService), intent.getStringExtra(STAMP))) {
                            z = false;
                        }
                    } catch (Throwable th) {
                        throw th;
                    }
                } else {
                    z = false;
                }
            }
            if (!z) {
                ForegroundReconnect.trace("status_event_ignored stale_session=true");
            }
            return z;
        } catch (Exception e) {
            return false;
        }
    }

    public static boolean currentGatt(Object obj, BluetoothGatt bluetoothGatt, int i, int i2) {
        String strCapture;
        statusEvent.remove();
        try {
            synchronized (session) {
                strCapture = currentServiceIs(obj) ? session.capture(obj, bluetoothGatt, gatt(obj)) : null;
            }
            if (strCapture == null) {
                ForegroundReconnect.trace("gatt_event_ignored stale=true status=" + i + " state=" + i2);
                return false;
            }
            if (i != 0 || (i2 >= 0 && i2 <= 3)) {
                statusEvent.set(strCapture);
            }
            if (i != 0 || i2 == 0) {
                KeyRssiMonitor.transportEnded(obj, bluetoothGatt);
            }
            if (!ForegroundReconnect.nativeTransportEvent(obj, bluetoothGatt, i, i2)) {
                return false;
            }
            if (i != 0 || i2 == 0) {
                finishTransportWake(obj, bluetoothGatt);
            }
            ForegroundReconnect.trace("gatt_event status=" + i + " state=" + i2);
            return true;
        } catch (Exception e) {
            return false;
        }
    }

    public static void startScan(BluetoothLeScanner bluetoothLeScanner, ScanCallback scanCallback) {
        Object objService;
        callbacks.lock();
        try {
            try {
                try {
                    objService = service();
                    try {
                        beginAttempt(objService);
                    } catch (Exception e) {
                    }
                } catch (Exception e2) {
                    objService = null;
                }
                holdConnectionWake(objService);
                List<ScanFilter> listFilters = VehiclePresenceMonitor.filters(sdkVin());
                if (listFilters == null) {
                    bluetoothLeScanner.startScan(scanCallback);
                    ForegroundReconnect.trace("sdk_scan filtered=false");
                } else {
                    bluetoothLeScanner.startScan(listFilters, new ScanSettings.Builder().setScanMode(2).build(), scanCallback);
                    ForegroundReconnect.trace("sdk_scan filtered=true");
                }
                callbacks.unlock();
            } catch (Error | RuntimeException e3) {
                finishConnectionWake(null);
                throw e3;
            }
        } catch (Throwable th) {
            callbacks.unlock();
            throw th;
        }
    }

    public static String sdkVin() {
        try {
            Class<?> cls = Class.forName("com.uaes.key.utils.SPUtils");
            return (String) cls.getMethod("getStringValue", String.class).invoke(cls.getMethod("getInstance", new Class[0]).invoke(null, new Object[0]), (String) Class.forName("com.uaes.key.constant.Constants").getField("SP_CAR_VIN").get(null));
        } catch (Exception e) {
            return null;
        } catch (LinkageError e2) {
            return null;
        }
    }

    private static synchronized Object holdConnectionWake(Object obj) {
        try {
            Context contextApplicationContext = ForegroundReconnect.applicationContext();
            if (contextApplicationContext == null) {
                return null;
            }
            PowerManager powerManager = (PowerManager) contextApplicationContext.getSystemService("power");
            if (connectionWake == null) {
                connectionWake = powerManager.newWakeLock(1, "fanzi:key-connection");
                connectionWake.setReferenceCounted(false);
            }
            if (connectionWake.isHeld()) {
                connectionWake.release();
            }
            connectionWakeAttempt = null;
            connectionWakeService = null;
            connectionWakeGatt = null;
            connectionWake.acquire(ReconnectPolicy.PENDING_MS);
            connectionWakeAttempt = new Object();
            connectionWakeService = obj;
            return connectionWakeAttempt;
        } catch (RuntimeException e) {
            ForegroundReconnect.trace("connection_wake_unavailable");
            return null;
        }
        throw th;
    }

    static synchronized Object connectionWakeAttempt() {
        return connectionWakeAttempt;
    }

    private static synchronized Object connectionWakeAttempt(Object obj) {
        return connectionWakeService == obj ? connectionWakeAttempt : null;
    }

    static synchronized void finishConnectionWake(Object obj) {
        if (obj != null) {
            if (obj == connectionWakeAttempt) {
                connectionWakeAttempt = null;
                connectionWakeService = null;
                connectionWakeGatt = null;
                try {
                    if (connectionWake != null && connectionWake.isHeld()) {
                        connectionWake.release();
                    }
                } catch (RuntimeException e) {
                }
            }
        }
    }

    private static synchronized void finishTransportWake(Object obj, BluetoothGatt bluetoothGatt) {
        if (obj == connectionWakeService && bluetoothGatt != null && bluetoothGatt == connectionWakeGatt) {
            finishConnectionWake(connectionWakeAttempt);
        }
    }

    static void authenticated(Object obj, BluetoothGatt bluetoothGatt) {
        callbacks.lock();
        try {
            if (ownsCurrent(obj, bluetoothGatt)) {
                finishTransportWake(obj, bluetoothGatt);
            }
        } finally {
            callbacks.unlock();
        }
    }
}
