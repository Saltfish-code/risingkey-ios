package com.fanzi.ble;

import android.app.Activity;
import android.content.Context;
import android.graphics.drawable.AnimationDrawable;
import android.graphics.drawable.Drawable;
import android.os.Handler;
import android.os.PowerManager;
import android.os.SystemClock;
import android.view.View;
import java.lang.ref.WeakReference;
import java.lang.reflect.InvocationHandler;
import java.lang.reflect.Method;
import java.lang.reflect.Proxy;
import java.util.ArrayList;
import java.util.Map;
import java.util.WeakHashMap;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class ConnectingIndicator {
    private static final Map<Object, Session> sessions = new WeakHashMap();

    public static void begin(Object obj, Handler handler) {
        cancel(obj);
        Session session = new Session(obj, handler);
        sessions.put(obj, session);
        if (canRender(obj)) {
            session.suspended = false;
            handler.postDelayed(session, 1000L);
        } else {
            session.pause(obj);
        }
        session.observeLifecycle(obj);
        ForegroundReconnect.trace("indicator_start");
    }

    public static void onActivityResumed(Activity activity) {
        for (Session session : new ArrayList(sessions.values())) {
            if (sameActivity(session.fragment.get(), activity)) {
                session.resumeLater();
            }
        }
    }

    public static void onActivityPaused(Activity activity) {
        for (Session session : new ArrayList(sessions.values())) {
            Object obj = session.fragment.get();
            if (sameActivity(obj, activity)) {
                session.pause(obj);
            }
        }
    }

    public static void screenOff() {
        for (Session session : new ArrayList(sessions.values())) {
            session.pause(session.fragment.get());
        }
    }

    public static void cancel(Object obj) {
        Session sessionRemove = sessions.remove(obj);
        if (sessionRemove != null) {
            sessionRemove.handler.removeCallbacks(sessionRemove);
            sessionRemove.removeObserver();
            ForegroundReconnect.trace("indicator_stop");
        }
    }

    private static final class Session implements Runnable {
        final WeakReference<Object> fragment;
        final Handler handler;
        WeakReference<Object> lifecycle;
        Object observer;
        String vin;
        long deadline = SystemClock.elapsedRealtime() + ReconnectPolicy.PENDING_MS;
        boolean suspended = true;

        Session(Object obj, Handler handler) {
            this.fragment = new WeakReference<>(obj);
            this.handler = handler;
            try {
                this.vin = ConnectingIndicator.selectedVin();
            } catch (Exception e) {
            } catch (LinkageError e2) {
            }
        }

        @Override // java.lang.Runnable
        public void run() {
            Object obj = this.fragment.get();
            if (obj != null && ConnectingIndicator.sessions.get(obj) == this) {
                try {
                    if (ConnectingIndicator.call(obj, "getView") == null) {
                        ConnectingIndicator.cancel(obj);
                        return;
                    }
                    if (!ConnectingIndicator.canRender(obj)) {
                        pause(obj);
                        return;
                    }
                    if (this.suspended) {
                        this.suspended = false;
                        this.deadline = SystemClock.elapsedRealtime() + ReconnectPolicy.PENDING_MS;
                    }
                    String strSelectedVin = ConnectingIndicator.selectedVin();
                    Object objInvoke = Class.forName("com.zone.tsp.library.arouter.RouteUtil").getMethod("providerService", Class.class).invoke(null, Class.forName("com.zone.tsp.digitalkey.provider.IBluetoothFunctionProvider"));
                    boolean zEquals = Boolean.TRUE.equals(ConnectingIndicator.call(objInvoke, "isBluetoothConnecting"));
                    boolean zEquals2 = Boolean.TRUE.equals(ConnectingIndicator.call(objInvoke, "isBluetoothConnected"));
                    if (this.vin != null && this.vin.equals(strSelectedVin) && zEquals && !zEquals2 && SystemClock.elapsedRealtime() < this.deadline) {
                        ConnectingIndicator.restoreFrame(ConnectingIndicator.call(obj, "getView"));
                        this.handler.postDelayed(this, 1000L);
                        return;
                    }
                    ConnectingIndicator.cancel(obj);
                    try {
                        if (ConnectingIndicator.call(obj, "getView") != null) {
                            ConnectingIndicator.call(obj, "l");
                        }
                    } catch (Exception e) {
                    } catch (LinkageError e2) {
                    }
                } catch (Exception e3) {
                } catch (LinkageError e4) {
                }
            }
        }

        void pause(Object obj) {
            this.suspended = true;
            this.handler.removeCallbacks(this);
            try {
                ConnectingIndicator.stopFrame(ConnectingIndicator.call(obj, "getView"));
            } catch (Exception e) {
            } catch (LinkageError e2) {
            }
        }

        void resumeLater() {
            if (this.suspended) {
                this.handler.removeCallbacks(this);
                this.handler.post(this);
            }
        }

        void observeLifecycle(Object obj) {
            try {
                Object objCall = ConnectingIndicator.call(obj, "getLifecycle");
                Class<?> cls = Class.forName("androidx.lifecycle.LifecycleEventObserver");
                this.observer = Proxy.newProxyInstance(cls.getClassLoader(), new Class[]{cls}, new InvocationHandler() { // from class: com.fanzi.ble.ConnectingIndicator.Session.1
                    @Override // java.lang.reflect.InvocationHandler
                    public Object invoke(Object obj2, Method method, Object[] objArr) {
                        Object obj3;
                        String name = method.getName();
                        if ("equals".equals(name)) {
                            return Boolean.valueOf(obj2 == objArr[0]);
                        }
                        if ("hashCode".equals(name)) {
                            return Integer.valueOf(System.identityHashCode(obj2));
                        }
                        if ("toString".equals(name)) {
                            return "连接图标生命周期";
                        }
                        if (!"onStateChanged".equals(name) || (obj3 = Session.this.fragment.get()) == null || ConnectingIndicator.sessions.get(obj3) != Session.this) {
                            return null;
                        }
                        String strValueOf = String.valueOf(objArr[1]);
                        if ("ON_RESUME".equals(strValueOf) && ConnectingIndicator.canRender(obj3)) {
                            Session.this.resumeLater();
                        } else if ("ON_PAUSE".equals(strValueOf) || "ON_STOP".equals(strValueOf)) {
                            Session.this.pause(obj3);
                        } else if ("ON_DESTROY".equals(strValueOf)) {
                            Session.this.pause(obj3);
                            ConnectingIndicator.cancel(obj3);
                        }
                        return null;
                    }
                });
                this.lifecycle = new WeakReference<>(objCall);
                objCall.getClass().getMethod("addObserver", Class.forName("androidx.lifecycle.LifecycleObserver")).invoke(objCall, this.observer);
            } catch (Exception | LinkageError e) {
                removeObserver();
            }
        }

        void removeObserver() {
            try {
                Object obj = this.lifecycle == null ? null : this.lifecycle.get();
                if (obj != null && this.observer != null) {
                    obj.getClass().getMethod("removeObserver", Class.forName("androidx.lifecycle.LifecycleObserver")).invoke(obj, this.observer);
                }
            } catch (Exception e) {
            } catch (LinkageError e2) {
            }
            this.lifecycle = null;
            this.observer = null;
        }
    }

    private static boolean sameActivity(Object obj, Activity activity) {
        if (obj != null) {
            try {
                return call(obj, "getActivity") == activity;
            } catch (Exception | LinkageError e) {
                return false;
            }
        }
        return false;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static boolean canRender(Object obj) {
        PowerManager powerManager;
        try {
            if (Boolean.TRUE.equals(call(obj, "isResumed")) && Boolean.TRUE.equals(call(obj, "isVisible"))) {
                Object objCall = call(obj, "getActivity");
                return (objCall instanceof Context) && (powerManager = (PowerManager) ((Context) objCall).getSystemService("power")) != null && powerManager.isInteractive();
            }
            return false;
        } catch (Exception | LinkageError e) {
            return false;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static void stopFrame(Object obj) throws Exception {
        View viewIcon = icon(obj);
        if (viewIcon != null && (viewIcon.getBackground() instanceof AnimationDrawable)) {
            ((AnimationDrawable) viewIcon.getBackground()).stop();
        }
    }

    private static View icon(Object obj) throws Exception {
        if (!(obj instanceof View)) {
            return null;
        }
        return ((View) obj).findViewById(Class.forName("com.zone.tsp.rising.auto.R$id").getField("car_img_blue_animation").getInt(null));
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static void restoreFrame(Object obj) throws Exception {
        View viewIcon = icon(obj);
        if (viewIcon == null) {
            return;
        }
        Drawable background = viewIcon.getBackground();
        if (background instanceof AnimationDrawable) {
            AnimationDrawable animationDrawable = (AnimationDrawable) background;
            if (viewIcon.getVisibility() != 0 || !animationDrawable.isRunning()) {
                viewIcon.setVisibility(0);
                if (!animationDrawable.isRunning()) {
                    animationDrawable.start();
                }
                ForegroundReconnect.trace("indicator_resynced");
            }
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static String selectedVin() throws Exception {
        Object objCall = call(Class.forName("com.zone.tsp.carsdk.manager.c").getField("a").get(null), "b");
        if (objCall == null) {
            return null;
        }
        return (String) call(objCall, "getVin");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static Object call(Object obj, String str) throws Exception {
        return obj.getClass().getMethod(str, new Class[0]).invoke(obj, new Object[0]);
    }
}
