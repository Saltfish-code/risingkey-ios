package com.risingkey.app.core.security;

import android.content.Context;
import com.risingkey.app.RisingKeyApplication;
import o0.AbstractC0280Uh;
import o0.Cz;
import o0.O0oolO;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class NativeVault {
    public static volatile boolean I00;

    static {
        Object objI00l0lo;
        try {
            System.loadLibrary("nkcore");
            objI00l0lo = Boolean.TRUE;
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
        Object obj = Boolean.FALSE;
        if (objI00l0lo instanceof Cz) {
            objI00l0lo = obj;
        }
        I00 = ((Boolean) objI00l0lo).booleanValue();
    }

    public static String I00(int i) {
        Object objI00l0lo;
        if (!I00) {
            return "";
        }
        try {
            objI00l0lo = nGet(i);
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
        return (String) (objI00l0lo instanceof Cz ? "" : objI00l0lo);
    }

    public static void I000(RisingKeyApplication risingKeyApplication) {
        if (I00) {
            try {
                Context applicationContext = risingKeyApplication.getApplicationContext();
                AbstractC0280Uh.I0I1OIIo(applicationContext, "getApplicationContext(...)");
                nInit(applicationContext);
            } catch (Throwable th) {
                O0oolO.I00l0lo(th);
            }
        }
    }

    private static final native String nGet(int i);

    private static final native void nInit(Context context);
}
