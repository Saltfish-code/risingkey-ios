package com.fanzi.ble;

import java.lang.reflect.InvocationHandler;
import java.lang.reflect.Method;
import java.lang.reflect.Proxy;
import java.util.IdentityHashMap;
import java.util.Map;
import java.util.Objects;
import java.util.WeakHashMap;
import java.util.concurrent.TimeUnit;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class RtcRetryOwner {
    private static final String PROVIDERS = "com.zone.tsp.library.arouter.provider.";
    private static final Map<Object, Pending> pending = new IdentityHashMap();
    private static final Map<Object, Pending> replies = new WeakHashMap();
    private static final Map<Object, Long> epochs = new WeakHashMap();
    private static final ThreadLocal<Pending> dispatching = new ThreadLocal<>();

    private RtcRetryOwner() {
    }

    public static void start(Object obj, int i, String str) {
        SdkHooks.lockCallbacks();
        try {
            synchronized (RtcRetryOwner.class) {
                Snapshot snapshot = snapshot(obj);
                if (snapshot == null || str == null || str.isEmpty()) {
                    stopLocked(obj);
                    SdkHooks.unlockCallbacks();
                    return;
                }
                Pending pending2 = pending.get(obj);
                if (pending2 != null && pending2.type == i && str.equals(pending2.rnd) && pending2.matches(snapshot)) {
                    SdkHooks.unlockCallbacks();
                    return;
                }
                stopLocked(obj);
                final Pending pending3 = new Pending(obj, i, str, snapshot, epoch(obj));
                pending.put(obj, pending3);
                try {
                    Class<?> cls = Class.forName("io.reactivex.functions.Consumer");
                    Object objNewProxyInstance = Proxy.newProxyInstance(cls.getClassLoader(), new Class[]{cls}, new InvocationHandler() { // from class: com.fanzi.ble.RtcRetryOwner.1
                        @Override // java.lang.reflect.InvocationHandler
                        public Object invoke(Object obj2, Method method, Object[] objArr) {
                            if (method.getName().equals("accept")) {
                                RtcRetryOwner.tick(pending3);
                                return null;
                            }
                            if (method.getName().equals("hashCode")) {
                                return Integer.valueOf(System.identityHashCode(obj2));
                            }
                            if (method.getName().equals("equals")) {
                                return Boolean.valueOf(obj2 == objArr[0]);
                            }
                            return "RtcRetryObserver";
                        }
                    });
                    Object objInvoke = Class.forName("io.reactivex.Observable").getMethod("interval", Long.TYPE, Long.TYPE, TimeUnit.class).invoke(null, 0L, 2L, TimeUnit.SECONDS);
                    Object objInvoke2 = objInvoke.getClass().getMethod("subscribe", cls).invoke(objInvoke, objNewProxyInstance);
                    pending3.subscription = objInvoke2;
                    if (pending.get(obj) != pending3) {
                        dispose(objInvoke2);
                    }
                } catch (Exception | LinkageError e) {
                    stopLocked(obj);
                }
                SdkHooks.unlockCallbacks();
            }
        } catch (Throwable th) {
            SdkHooks.unlockCallbacks();
            throw th;
        }
    }

    public static void stop(Object obj) {
        SdkHooks.lockCallbacks();
        try {
            synchronized (RtcRetryOwner.class) {
                stopLocked(obj);
            }
            SdkHooks.unlockCallbacks();
        } catch (Throwable th) {
            SdkHooks.unlockCallbacks();
            throw th;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static void tick(Pending pending2) {
        SdkHooks.lockCallbacks();
        try {
            try {
                synchronized (RtcRetryOwner.class) {
                    if (pending.get(pending2.whole) != pending2) {
                        SdkHooks.unlockCallbacks();
                        return;
                    }
                    if (pending2.matches(snapshot(pending2.whole)) && epoch(pending2.whole) == pending2.epoch && pending2.rnd.equals(cachedRnd(pending2.whole)) && Integer.valueOf(pending2.type).equals(cachedType(pending2.whole))) {
                        if (!ForegroundReconnect.networkAvailable()) {
                            SdkHooks.unlockCallbacks();
                            return;
                        }
                        pending.remove(pending2.whole);
                        dispose(pending2.subscription);
                        dispatching.set(pending2);
                        try {
                            pending2.whole.getClass().getMethod("a", Integer.TYPE, String.class).invoke(pending2.whole, Integer.valueOf(pending2.type), pending2.rnd);
                            dispatching.remove();
                        } catch (Throwable th) {
                            dispatching.remove();
                            throw th;
                        }
                    }
                    stopLocked(pending2.whole);
                    SdkHooks.unlockCallbacks();
                    return;
                    SdkHooks.unlockCallbacks();
                }
            } catch (Exception | LinkageError e) {
                synchronized (RtcRetryOwner.class) {
                    if (pending.get(pending2.whole) == pending2) {
                        stopLocked(pending2.whole);
                    }
                }
            }
        } catch (Throwable th2) {
            SdkHooks.unlockCallbacks();
            throw th2;
        }
    }

    public static void bindReply(Object obj) {
        synchronized (RtcRetryOwner.class) {
            Pending pending2 = dispatching.get();
            if (pending2 != null) {
                replies.put(obj, pending2);
            }
        }
    }

    public static boolean acceptReply(Object obj) {
        boolean z;
        SdkHooks.lockCallbacks();
        try {
            synchronized (RtcRetryOwner.class) {
                Pending pending2 = replies.get(obj);
                z = pending2 == null || (pending2.epoch == epoch(pending2.whole) && pending2.matches(snapshot(pending2.whole)) && pending2.rnd.equals(cachedRnd(pending2.whole)) && Integer.valueOf(pending2.type).equals(cachedType(pending2.whole)));
            }
            SdkHooks.unlockCallbacks();
            return z;
        } catch (Throwable th) {
            SdkHooks.unlockCallbacks();
            throw th;
        }
    }

    private static long epoch(Object obj) {
        Long l = epochs.get(obj);
        if (l == null) {
            return 0L;
        }
        return l.longValue();
    }

    private static void stopLocked(Object obj) {
        epochs.put(obj, Long.valueOf(epoch(obj) + 1));
        Pending pendingRemove = pending.remove(obj);
        if (pendingRemove != null) {
            dispose(pendingRemove.subscription);
        }
    }

    private static void dispose(Object obj) {
        if (obj == null) {
            return;
        }
        try {
            Class.forName("io.reactivex.disposables.Disposable").getMethod("dispose", new Class[0]).invoke(obj, new Object[0]);
        } catch (Exception | LinkageError e) {
        }
    }

    private static String cachedRnd(Object obj) {
        try {
            return (String) Class.forName("com.zone.tsp.digitalkey.bluetooth.b").getMethod("a", String.class).invoke(null, obj.getClass().getField("e").get(obj));
        } catch (Exception | LinkageError e) {
            return null;
        }
    }

    private static Integer cachedType(Object obj) {
        try {
            return (Integer) Class.forName("com.zone.tsp.digitalkey.bluetooth.b").getMethod("b", String.class).invoke(null, obj.getClass().getField("e").get(obj));
        } catch (Exception | LinkageError e) {
            return null;
        }
    }

    private static Object call(Object obj, String str, Class<?>[] clsArr, Object... objArr) throws Exception {
        return obj.getClass().getMethod(str, clsArr).invoke(obj, objArr);
    }

    private static Object call(Object obj, String str) throws Exception {
        return call(obj, str, new Class[0], new Object[0]);
    }

    private static Object provider(String str) throws Exception {
        return Class.forName("com.zone.tsp.library.arouter.RouteUtil").getMethod("providerService", Class.class).invoke(null, Class.forName(str));
    }

    /* JADX WARN: Code restructure failed: missing block: B:43:0x0128, code lost:
    
        if (r9 == false) goto L44;
     */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    private static com.fanzi.ble.RtcRetryOwner.Snapshot snapshot(java.lang.Object r10) {
        /*
            Method dump skipped, instruction units count: 343
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: com.fanzi.ble.RtcRetryOwner.snapshot(java.lang.Object):com.fanzi.ble.RtcRetryOwner$Snapshot");
    }

    private static final class Snapshot {
        final Object gatt;
        final String identity;
        final Object service;
        final String token;
        final boolean wallet;

        Snapshot(String str, Object obj, Object obj2, String str2, boolean z) {
            this.identity = str;
            this.service = obj;
            this.gatt = obj2;
            this.token = str2;
            this.wallet = z;
        }
    }

    private static final class Pending {
        final long epoch;
        final String rnd;
        final Snapshot snapshot;
        Object subscription;
        final int type;
        final Object whole;

        Pending(Object obj, int i, String str, Snapshot snapshot, long j) {
            this.whole = obj;
            this.type = i;
            this.rnd = str;
            this.snapshot = snapshot;
            this.epoch = j;
        }

        boolean matches(Snapshot snapshot) {
            return snapshot != null && this.snapshot.identity.equals(snapshot.identity) && this.snapshot.service == snapshot.service && this.snapshot.gatt == snapshot.gatt && Objects.equals(this.snapshot.token, snapshot.token) && this.snapshot.wallet == snapshot.wallet;
        }
    }
}
