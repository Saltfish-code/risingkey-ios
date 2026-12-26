package o0;

import android.app.Activity;
import android.app.Application;
import android.app.NotificationManager;
import android.app.Service;
import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothDevice;
import android.bluetooth.BluetoothManager;
import android.companion.AssociationRequest;
import android.companion.BluetoothDeviceFilter;
import android.companion.CompanionDeviceManager;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.SharedPreferences;
import android.net.MacAddress;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import com.google.gson.Gson;
import com.risingkey.app.RisingKeyApplication;
import com.risingkey.app.core.network.TspApiService;
import com.risingkey.app.data.model.BaseResponse;
import com.risingkey.app.data.model.WhiteBoxInitRequest;
import dalvik.system.DexClassLoader;
import io.reactivex.annotations.SchedulerSupport;
import java.io.File;
import java.io.Serializable;
import java.lang.reflect.InvocationHandler;
import java.lang.reflect.InvocationTargetException;
import java.lang.reflect.Method;
import java.lang.reflect.Proxy;
import java.util.ArrayList;
import java.util.Collection;
import java.util.Iterator;
import java.util.List;
import java.util.Locale;
import java.util.Objects;
import java.util.Set;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicReference;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.apache.commons.lang3.StringUtils;
import org.apache.commons.lang3.time.DateUtils;

/* JADX INFO: renamed from: o0.hK, reason: case insensitive filesystem */
/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class C0727hK {
    public static volatile QJ I000 = null;
    public static volatile Service I001oI = null;
    public static volatile Object I00I010l = null;
    public static volatile String I00l0lo = "none";
    public static volatile boolean I00o = false;
    public static volatile int I00oOIl = -1;
    public static volatile boolean I0111I;
    public static final Q3 I0I0OlIO;
    public static volatile String I0I1OIIo;
    public static volatile String I0O;
    public static volatile boolean I0O01I1o;
    public static volatile looO1ll I0OOo01;
    public static volatile boolean I0Oo0O;
    public static volatile long I0OolO;
    public static volatile Context I0OooI11;
    public static volatile String I0l;
    public static volatile boolean I0l0o;
    public static final ArrayList I0l1OIo0;
    public static final Object I0l1oI0;
    public static volatile String I0l1ol1I;
    public static volatile String I0looI;
    public static volatile String I0oIIIl0;
    public static final C0468cF I0oIo;
    public static final C0468cF I0oOo00;
    public static boolean I0ol0;
    public static final C0423bK I0oo1o;
    public static boolean I0ooI;
    public static int I10;
    public static final YJ I101oO;
    public static boolean I10I101;
    public static volatile boolean I10IOl;
    public static final C0646fr I10Iloo;
    public static boolean I10OII;
    public static final C0423bK I10l1;
    public static final RunnableC1202q8 I10oOo1I;
    public static final C0423bK I110I;
    public static final C0727hK I00 = new C0727hK();
    public static final Handler I01ollo = new Handler(Looper.getMainLooper());

    static {
        XF xfI000 = O0oolO.I000();
        B5 b5 = AbstractC1599y6.I00;
        I0I0OlIO = AbstractC1284rs.I000(AbstractC0267Th.I101oO(xfI000, ExecutorC1548x5.I00o));
        I0l1OIo0 = new ArrayList();
        I0l1oI0 = new Object();
        I0l1ol1I = "";
        I0looI = "";
        I0oIIIl0 = "";
        C0468cF c0468cFI10OII = AbstractC0826jJ.I10OII(null);
        I0oIo = c0468cFI10OII;
        I0oOo00 = c0468cFI10OII;
        int i = 1;
        I0oo1o = new C0423bK(i);
        I101oO = new YJ();
        I10Iloo = new C0646fr(12);
        I10l1 = new C0423bK(3);
        I10oOo1I = new RunnableC1202q8(i);
        I110I = new C0423bK(2);
    }

    /* JADX WARN: Code duplicated, block: B:101:0x0270  */
    /* JADX WARN: Code duplicated, block: B:120:0x0127 A[EXC_TOP_SPLITTER, SYNTHETIC] */
    /* JADX WARN: Code duplicated, block: B:124:0x01aa A[EDGE_INSN: B:124:0x01aa->B:61:0x01aa BREAK  A[LOOP:0: B:58:0x01a0->B:60:0x01a7], SYNTHETIC] */
    /* JADX WARN: Code duplicated, block: B:128:? A[RETURN, SYNTHETIC] */
    /* JADX WARN: Code duplicated, block: B:28:0x0103  */
    /* JADX WARN: Code duplicated, block: B:31:0x011a A[RETURN] */
    /* JADX WARN: Code duplicated, block: B:33:0x011d  */
    /* JADX WARN: Code duplicated, block: B:37:0x0143 A[Catch: all -> 0x0146, TryCatch #2 {all -> 0x0146, blocks: (B:35:0x0127, B:37:0x0143, B:43:0x014c), top: B:120:0x0127 }] */
    /* JADX WARN: Code duplicated, block: B:40:0x0148  */
    /* JADX WARN: Code duplicated, block: B:42:0x014b  */
    /* JADX WARN: Code duplicated, block: B:48:0x015d  */
    /* JADX WARN: Code duplicated, block: B:52:0x0168  */
    /* JADX WARN: Code duplicated, block: B:54:0x0185  */
    /* JADX WARN: Code duplicated, block: B:55:0x018e  */
    /* JADX WARN: Code duplicated, block: B:57:0x019f  */
    /* JADX WARN: Code duplicated, block: B:60:0x01a7 A[LOOP:0: B:58:0x01a0->B:60:0x01a7, LOOP_END] */
    /* JADX WARN: Code duplicated, block: B:74:0x0214 A[Catch: all -> 0x0219, TRY_LEAVE, TryCatch #3 {all -> 0x0219, blocks: (B:72:0x0208, B:74:0x0214), top: B:122:0x0208 }] */
    /* JADX WARN: Code duplicated, block: B:78:0x021b  */
    /* JADX WARN: Code duplicated, block: B:7:0x001d  */
    /* JADX WARN: Code duplicated, block: B:82:0x0225  */
    /* JADX WARN: Code duplicated, block: B:85:0x022a  */
    /* JADX WARN: Code duplicated, block: B:86:0x022d  */
    /* JADX WARN: Code duplicated, block: B:89:0x023f  */
    /* JADX WARN: Code duplicated, block: B:90:0x0242  */
    /* JADX WARN: Code duplicated, block: B:93:0x0248  */
    /* JADX WARN: Code duplicated, block: B:94:0x024b  */
    /* JADX WARN: Code duplicated, block: B:97:0x0251  */
    public static final Object I00(final Context context, QJ qj, lIlIIIol liliiiol, S3 s3) throws IllegalAccessException, ClassNotFoundException, InvocationTargetException {
        C0574eK c0574eK;
        final Class<?> cls;
        lIlIIIol liliiiol2;
        QJ qj2;
        C1195q1 c1195q1;
        Object obj;
        lIlIIIol liliiiol3;
        QJ qj3;
        Pt pt;
        boolean zBooleanValue;
        String str;
        Object objI00l0lo;
        boolean z;
        Object obj2;
        String strI1o;
        String lowerCase;
        StringBuilder sb;
        int length;
        CharSequence charSequenceSubSequence;
        int i;
        Object objInvoke;
        String str2;
        Object objI00l0lo2;
        boolean z2;
        Object obj3;
        String str3;
        String str4;
        String str5;
        String str6;
        String str7;
        String str8;
        String str9;
        Object obj4;
        QJ qj4;
        Class<?> cls2;
        Object objInvoke2;
        kotlinx.serialization.json.I000 i000;
        String string;
        if (s3 instanceof C0574eK) {
            c0574eK = (C0574eK) s3;
            int i2 = c0574eK.I0O01I1o;
            if ((i2 & Integer.MIN_VALUE) != 0) {
                c0574eK.I0O01I1o = i2 - Integer.MIN_VALUE;
            } else {
                c0574eK = new C0574eK(s3);
            }
        } else {
            c0574eK = new C0574eK(s3);
        }
        Object objI0OOo01 = c0574eK.I0O;
        H4 h4 = H4.I00I010l;
        int i3 = c0574eK.I0O01I1o;
        int i4 = 0;
        int i5 = 1;
        boolean z3 = false;
        if (i3 != 0) {
            if (i3 == 1) {
                c1195q1 = c0574eK.I0I1OIIo;
                obj = c0574eK.I0I0OlIO;
                Class<?> cls3 = (Class) c0574eK.I01ollo;
                lIlIIIol liliiiol4 = (lIlIIIol) c0574eK.I0111I;
                qj2 = c0574eK.I00oOIl;
                O0oolO.I0OolO(objI0OOo01);
                cls = cls3;
                liliiiol2 = liliiiol4;
            } else if (i3 == 2) {
                Object obj5 = c0574eK.I0I0OlIO;
                Class<?> cls4 = (Class) c0574eK.I01ollo;
                liliiiol3 = (lIlIIIol) c0574eK.I0111I;
                qj3 = c0574eK.I00oOIl;
                O0oolO.I0OolO(objI0OOo01);
                cls = cls4;
                obj = obj5;
                pt = (Pt) objI0OOo01;
                if (pt == null) {
                    pt = new Pt(Boolean.FALSE, "timeout");
                }
                zBooleanValue = ((Boolean) pt.I00I010l).booleanValue();
                str = (String) pt.I00l0lo;
                if (zBooleanValue) {
                    return "already-ready";
                }
                if (str.length() < 32) {
                    try {
                        Class<?> cls5 = Class.forName("com.bangcle.everisk100.core.DoCrypto", true, qj3.I00);
                        objInvoke = cls5.getMethod("getUUID", null).invoke(cls5.getMethod("getInstance", null).invoke(null, null), null);
                        if (objInvoke instanceof String) {
                            str2 = (String) objInvoke;
                        } else {
                            str2 = null;
                        }
                        if (str2 == null) {
                            str2 = "";
                        }
                        objI00l0lo = AbstractC1608yF.I1ol1(str2).toString();
                    } catch (Throwable th) {
                        objI00l0lo = O0oolO.I00l0lo(th);
                    }
                    z = objI00l0lo instanceof Cz;
                    obj2 = objI00l0lo;
                    if (z) {
                        obj2 = "";
                    }
                    strI1o = (String) obj2;
                    if (strI1o.length() < 32) {
                        lowerCase = FF.I10(liliiiol3.I001oI.I00oOIl(), "-", "").toLowerCase(Locale.ROOT);
                        AbstractC0280Uh.I0I1OIIo(lowerCase, "toLowerCase(...)");
                        if (32 <= lowerCase.length()) {
                            charSequenceSubSequence = lowerCase.subSequence(0, lowerCase.length());
                        } else {
                            sb = new StringBuilder(32);
                            sb.append((CharSequence) lowerCase);
                            length = 32 - lowerCase.length();
                            if (1 <= length) {
                                i = 1;
                                while (true) {
                                    sb.append('0');
                                    if (i != length) {
                                        break;
                                    }
                                    i++;
                                }
                            }
                            charSequenceSubSequence = sb;
                        }
                        strI1o = AbstractC1608yF.I1o(32, charSequenceSubSequence.toString());
                    }
                    str = strI1o;
                    try {
                        Class<?> cls6 = Class.forName("com.bangcle.everisk100.core.DoCrypto", true, qj3.I00);
                        cls6.getMethod("setUUID", String.class).invoke(cls6.getMethod("getInstance", null).invoke(null, null), str);
                    } catch (Throwable th2) {
                        O0oolO.I00l0lo(th2);
                    }
                    try {
                        Object objInvoke3 = Class.forName("com.uaes.key.utils.SPUtils", true, qj3.I00).getMethod("getInstance", null).invoke(null, null);
                        objInvoke3.getClass().getMethod("setStringValue", String.class, String.class).invoke(objInvoke3, "WHITE_UUID", str);
                    } catch (Throwable th3) {
                        O0oolO.I00l0lo(th3);
                    }
                }
                String str10 = str;
                try {
                    objInvoke2 = cls.getMethod("getSdkVersion", null).invoke(obj, null);
                    if (objInvoke2 != null) {
                        objI00l0lo2 = objInvoke2.toString();
                    } else {
                        objI00l0lo2 = null;
                    }
                } catch (Throwable th4) {
                    objI00l0lo2 = O0oolO.I00l0lo(th4);
                }
                z2 = objI00l0lo2 instanceof Cz;
                obj3 = objI00l0lo2;
                if (z2) {
                    obj3 = null;
                }
                str3 = (String) obj3;
                if (str3 == null) {
                    str4 = "";
                } else {
                    str4 = str3;
                }
                TspApiService tspApiService = liliiiol3.I00oOIl;
                String strI00oOIl = liliiiol3.I001oI.I00oOIl();
                str5 = Build.BRAND;
                if (str5 == null) {
                    str6 = "Android";
                } else {
                    str6 = str5;
                }
                str7 = Build.MODEL;
                if (str7 == null) {
                    str8 = "Android";
                } else {
                    str8 = str7;
                }
                str9 = Build.VERSION.RELEASE;
                if (str9 == null) {
                    str9 = "14";
                }
                WhiteBoxInitRequest whiteBoxInitRequest = new WhiteBoxInitRequest(strI00oOIl, str6, str8, str10, "android", str9, str4, "v0.0");
                c0574eK.I00oOIl = qj3;
                c0574eK.I0111I = cls;
                c0574eK.I01ollo = obj;
                c0574eK.I0I0OlIO = null;
                c0574eK.I0O01I1o = 3;
                objI0OOo01 = tspApiService.initWhiteBox(whiteBoxInitRequest, c0574eK);
                if (objI0OOo01 == h4) {
                    return h4;
                }
                obj4 = obj;
                qj4 = qj3;
                cls2 = cls;
            } else {
                if (i3 != 3) {
                    throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
                }
                obj4 = c0574eK.I01ollo;
                cls2 = (Class) c0574eK.I0111I;
                qj4 = c0574eK.I00oOIl;
                O0oolO.I0OolO(objI0OOo01);
            }
            BaseResponse baseResponse = (BaseResponse) objI0OOo01;
            i000 = (kotlinx.serialization.json.I000) baseResponse.getData();
            if (i000 != null || (string = i000.toString()) == null) {
                return AbstractC0551dy.I0111I("cloud-wb-empty:", baseResponse.getMessage());
            }
            Class<?> cls7 = Class.forName("com.uaes.key.data.json.WhiteResponse", true, qj4.I00);
            Object objInvoke4 = cls2.getMethod("setWhiteBoxInfo", cls7).invoke(obj4, new Gson().fromJson(string, (Class) cls7));
            Boolean bool = objInvoke4 instanceof Boolean ? (Boolean) objInvoke4 : null;
            return "cloud-provisioned=" + (bool != null ? bool.booleanValue() : false);
        }
        O0oolO.I0OolO(objI0OOo01);
        DexClassLoader dexClassLoader = qj.I00;
        cls = Class.forName("com.uaes.z_one.pub.BlueManager", true, dexClassLoader);
        final Object objInvoke5 = cls.getMethod("get", null).invoke(null, null);
        final Class<?> cls8 = Class.forName("com.uaes.z_one.pub.WhiteCallBack", false, dexClassLoader);
        final Class<?> cls9 = Class.forName("com.uaes.z_one.pub.Callback", false, dexClassLoader);
        C1195q1 c1195q1I00I010l = AbstractC0559e5.I00I010l();
        final Object objNewProxyInstance = Proxy.newProxyInstance(dexClassLoader, new Class[]{cls8}, new SJ(i5));
        final Object objNewProxyInstance2 = Proxy.newProxyInstance(dexClassLoader, new Class[]{cls9}, new TJ(c1195q1I00I010l, i4));
        final C1195q1 c1195q1I00I010l2 = AbstractC0559e5.I00I010l();
        I01ollo.post(new Runnable() { // from class: o0.UJ
            @Override // java.lang.Runnable
            public final void run() {
                Object objI00l0lo3;
                Class cls10 = cls;
                Class cls11 = cls8;
                Class cls12 = cls9;
                Object obj6 = objInvoke5;
                Context context2 = context;
                Object obj7 = objNewProxyInstance;
                Object obj8 = objNewProxyInstance2;
                C1195q1 c1195q2 = c1195q1I00I010l2;
                try {
                    cls10.getMethod("initWhiteBox", Context.class, cls11, cls12).invoke(obj6, context2, obj7, obj8);
                    objI00l0lo3 = Boolean.valueOf(c1195q2.I1Io(Boolean.TRUE));
                } catch (Throwable th5) {
                    objI00l0lo3 = O0oolO.I00l0lo(th5);
                }
                Throwable thI00 = Dz.I00(objI00l0lo3);
                if (thI00 != null) {
                    C0727hK c0727hK = C0727hK.I00;
                    C0727hK.I001oI("initWhiteBox invoke err: " + thI00.getClass().getSimpleName() + ":" + thI00.getMessage());
                    c1195q2.I1Io(Boolean.FALSE);
                }
            }
        });
        c0574eK.I00oOIl = qj;
        liliiiol2 = liliiiol;
        c0574eK.I0111I = liliiiol2;
        c0574eK.I01ollo = cls;
        c0574eK.I0I0OlIO = objInvoke5;
        c0574eK.I0I1OIIo = c1195q1I00I010l;
        c0574eK.I0O01I1o = 1;
        if (c1195q1I00I010l2.II00(c0574eK) == h4) {
            return h4;
        }
        qj2 = qj;
        c1195q1 = c1195q1I00I010l;
        obj = objInvoke5;
        C0505d1 c0505d1 = new C0505d1(c1195q1, z3 ? 1 : 0, 11);
        c0574eK.I00oOIl = qj2;
        c0574eK.I0111I = liliiiol2;
        c0574eK.I01ollo = cls;
        c0574eK.I0I0OlIO = obj;
        c0574eK.I0I1OIIo = null;
        c0574eK.I0O01I1o = 2;
        objI0OOo01 = IE.I0OOo01(10000L, c0505d1, c0574eK);
        if (objI0OOo01 == h4) {
            return h4;
        }
        liliiiol3 = liliiiol2;
        qj3 = qj2;
        pt = (Pt) objI0OOo01;
        if (pt == null) {
            pt = new Pt(Boolean.FALSE, "timeout");
        }
        zBooleanValue = ((Boolean) pt.I00I010l).booleanValue();
        str = (String) pt.I00l0lo;
        if (zBooleanValue) {
            return "already-ready";
        }
        if (str.length() < 32) {
            Class<?> cls10 = Class.forName("com.bangcle.everisk100.core.DoCrypto", true, qj3.I00);
            objInvoke = cls10.getMethod("getUUID", null).invoke(cls10.getMethod("getInstance", null).invoke(null, null), null);
            if (objInvoke instanceof String) {
                str2 = (String) objInvoke;
            } else {
                str2 = null;
            }
            if (str2 == null) {
                str2 = "";
            }
            objI00l0lo = AbstractC1608yF.I1ol1(str2).toString();
            z = objI00l0lo instanceof Cz;
            obj2 = objI00l0lo;
            if (z) {
                obj2 = "";
            }
            strI1o = (String) obj2;
            if (strI1o.length() < 32) {
                lowerCase = FF.I10(liliiiol3.I001oI.I00oOIl(), "-", "").toLowerCase(Locale.ROOT);
                AbstractC0280Uh.I0I1OIIo(lowerCase, "toLowerCase(...)");
                if (32 <= lowerCase.length()) {
                    charSequenceSubSequence = lowerCase.subSequence(0, lowerCase.length());
                } else {
                    sb = new StringBuilder(32);
                    sb.append((CharSequence) lowerCase);
                    length = 32 - lowerCase.length();
                    if (1 <= length) {
                        i = 1;
                        while (true) {
                            sb.append('0');
                            if (i != length) {
                                break;
                                break;
                            }
                            i++;
                        }
                    }
                    charSequenceSubSequence = sb;
                }
                strI1o = AbstractC1608yF.I1o(32, charSequenceSubSequence.toString());
            }
            str = strI1o;
            Class<?> cls11 = Class.forName("com.bangcle.everisk100.core.DoCrypto", true, qj3.I00);
            cls11.getMethod("setUUID", String.class).invoke(cls11.getMethod("getInstance", null).invoke(null, null), str);
            Object objInvoke6 = Class.forName("com.uaes.key.utils.SPUtils", true, qj3.I00).getMethod("getInstance", null).invoke(null, null);
            objInvoke6.getClass().getMethod("setStringValue", String.class, String.class).invoke(objInvoke6, "WHITE_UUID", str);
        }
        String str11 = str;
        objInvoke2 = cls.getMethod("getSdkVersion", null).invoke(obj, null);
        if (objInvoke2 != null) {
            objI00l0lo2 = objInvoke2.toString();
        } else {
            objI00l0lo2 = null;
        }
        z2 = objI00l0lo2 instanceof Cz;
        obj3 = objI00l0lo2;
        if (z2) {
            obj3 = null;
        }
        str3 = (String) obj3;
        if (str3 == null) {
            str4 = "";
        } else {
            str4 = str3;
        }
        TspApiService tspApiService2 = liliiiol3.I00oOIl;
        String strI00oOIl2 = liliiiol3.I001oI.I00oOIl();
        str5 = Build.BRAND;
        if (str5 == null) {
            str6 = "Android";
        } else {
            str6 = str5;
        }
        str7 = Build.MODEL;
        if (str7 == null) {
            str8 = "Android";
        } else {
            str8 = str7;
        }
        str9 = Build.VERSION.RELEASE;
        if (str9 == null) {
            str9 = "14";
        }
        WhiteBoxInitRequest whiteBoxInitRequest2 = new WhiteBoxInitRequest(strI00oOIl2, str6, str8, str11, "android", str9, str4, "v0.0");
        c0574eK.I00oOIl = qj3;
        c0574eK.I0111I = cls;
        c0574eK.I01ollo = obj;
        c0574eK.I0I0OlIO = null;
        c0574eK.I0O01I1o = 3;
        objI0OOo01 = tspApiService2.initWhiteBox(whiteBoxInitRequest2, c0574eK);
        if (objI0OOo01 == h4) {
            return h4;
        }
        obj4 = obj;
        qj4 = qj3;
        cls2 = cls;
        BaseResponse baseResponse2 = (BaseResponse) objI0OOo01;
        i000 = (kotlinx.serialization.json.I000) baseResponse2.getData();
        if (i000 != null) {
        }
        return AbstractC0551dy.I0111I("cloud-wb-empty:", baseResponse2.getMessage());
    }

    public static final void I000(String str, boolean z) {
        List listIOlo;
        synchronized (I0l1oI0) {
            I0l0o = false;
            ArrayList arrayList = I0l1OIo0;
            listIOlo = B0.IOlo(arrayList);
            arrayList.clear();
        }
        Iterator it = listIOlo.iterator();
        while (it.hasNext()) {
            try {
                ((InterfaceC0107Ic) it.next()).I00o(Boolean.valueOf(z), str);
            } catch (Throwable th) {
                O0oolO.I00l0lo(th);
            }
        }
    }

    public static void I001oI(String str) {
        AbstractC0280Uh.I0O(str, "message");
    }

    public static void I00I010l(Context context) {
        Context applicationContext;
        I0oIo.I01ollo(null);
        if ((context == null || (applicationContext = context.getApplicationContext()) == null) && (applicationContext = I0OooI11) == null) {
            return;
        }
        try {
            NotificationManager notificationManager = (NotificationManager) applicationContext.getSystemService(NotificationManager.class);
            if (notificationManager != null) {
                notificationManager.cancel(4109);
            }
        } catch (Throwable th) {
            O0oolO.I00l0lo(th);
        }
    }

    public static String I00l0lo(Context context) {
        Object objI00l0lo;
        AbstractC0280Uh.I0O(context, "context");
        try {
            String strI0I1OIIo = I0I1OIIo(context);
            if (strI0I1OIIo != null) {
                I0ooI = false;
                return "blocked: ".concat(strI0I1OIIo);
            }
            if (I00oOIl(context) != 12) {
                I0ooI = false;
                return "skipped: not bonded yet";
            }
            QJ qj = I000;
            if (qj == null) {
                throw new IllegalStateException("SDK not loaded");
            }
            List list = AbstractC0778iK.I00;
            Class clsI000 = AbstractC0778iK.I000(qj.I00);
            if (I00I010l == null) {
                clsI000.getMethod("getInstance", null).invoke(null, null);
            }
            Class<?> cls = Class.forName("com.uaes.key.config.DKConfigManager", true, qj.I00);
            Object objInvoke = cls.getMethod("getInstance", null).invoke(null, null);
            cls.getMethod("setPhoneType", Class.forName("com.uaes.key.bean.PhoneType", true, qj.I00)).invoke(objInvoke, cls.getMethod("getPhoneType", null).invoke(objInvoke, null));
            I0OooI11 = context.getApplicationContext();
            try {
                Context context2 = I0OooI11;
                AbstractC0280Uh.I01ollo(context2);
                SharedPreferences.Editor editorEdit = context2.getSharedPreferences("uaes_sp_zero_one", 0).edit();
                Context context3 = I0OooI11;
                AbstractC0280Uh.I01ollo(context3);
                String strI0looI = I0looI(context3);
                if (strI0looI != null) {
                    editorEdit.putString("SP_CAR_KEY_ID", strI0looI);
                }
                Context context4 = I0OooI11;
                AbstractC0280Uh.I01ollo(context4);
                String strI0oIIIl0 = I0oIIIl0(context4);
                if (strI0oIIIl0 != null) {
                    editorEdit.putString("SP_CAR_VIN", strI0oIIIl0);
                }
                editorEdit.apply();
            } catch (Throwable th) {
                O0oolO.I00l0lo(th);
            }
            I01ollo.removeCallbacks(I101oO);
            I0ooI = true;
            I10 = 0;
            I00o = false;
            I0111I = false;
            I00oOIl = -1;
            I00o();
            objI00l0lo = "direct retry loop started";
        } catch (Throwable th2) {
            objI00l0lo = O0oolO.I00l0lo(th2);
        }
        Throwable thI00 = Dz.I00(objI00l0lo);
        if (thI00 != null) {
            objI00l0lo = "connectSmpDirect failed: " + thI00.getClass().getSimpleName() + ": " + thI00.getMessage();
        }
        return (String) objI00l0lo;
    }

    public static void I00o() {
        Context context;
        QJ qj;
        Object objI00l0lo;
        BluetoothAdapter adapter;
        if (!I0ooI || I00o || I0111I || I00oOIl == 2 || (context = I0OooI11) == null || (qj = I000) == null) {
            return;
        }
        try {
            List list = AbstractC0778iK.I00;
            Class clsI000 = AbstractC0778iK.I000(qj.I00);
            Object objInvoke = I00I010l;
            if (objInvoke == null) {
                objInvoke = clsI000.getMethod("getInstance", null).invoke(null, null);
            }
            BluetoothManager bluetoothManager = (BluetoothManager) context.getSystemService(BluetoothManager.class);
            if (bluetoothManager == null || (adapter = bluetoothManager.getAdapter()) == null) {
                throw new IllegalStateException("BluetoothAdapter unavailable");
            }
            String strI0l1ol1I = I0l1ol1I(context);
            if (strI0l1ol1I == null) {
                throw new IllegalStateException("当前车辆蓝牙钥匙尚未同步完成");
            }
            BluetoothDevice remoteDevice = adapter.getRemoteDevice(strI0l1ol1I);
            Method method = clsI000.getMethod("connectBle", BluetoothDevice.class);
            int i = I10 + 1;
            I10 = i;
            I00l0lo = "direct-attempt-" + i;
            if (I10 == 1) {
                I001oI("directAttempt #1 -> connectBle(" + strI0l1ol1I + ")");
            }
            objI00l0lo = method.invoke(objInvoke, remoteDevice);
            Throwable thI00 = Dz.I00(objI00l0lo);
            if (thI00 != null) {
                I00l0lo = "direct-error:" + thI00.getClass().getSimpleName() + ":" + thI00.getMessage();
            }
            if (I10 < 12 && !I00o && !I0111I && I00oOIl != 2) {
                Handler handler = I01ollo;
                YJ yj = I101oO;
                handler.removeCallbacks(yj);
                handler.postDelayed(yj, 6000L);
                return;
            }
            if (I00o || I0111I || I00oOIl == 2) {
                return;
            }
            I0ooI = false;
            I00l0lo = P0.I001oI(I10, "direct-gave-up:");
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
    }

    public static int I00oOIl(Context context) {
        Object objI00l0lo;
        BluetoothManager bluetoothManager;
        BluetoothAdapter adapter;
        AbstractC0280Uh.I0O(context, "context");
        try {
            String strI0l1ol1I = I0l1ol1I(context);
            if (strI0l1ol1I != null && (bluetoothManager = (BluetoothManager) context.getApplicationContext().getSystemService(BluetoothManager.class)) != null && (adapter = bluetoothManager.getAdapter()) != null) {
                objI00l0lo = Integer.valueOf(adapter.getRemoteDevice(strI0l1ol1I).getBondState());
                if (objI00l0lo instanceof Cz) {
                    objI00l0lo = 10;
                }
                return ((Number) objI00l0lo).intValue();
            }
            return 10;
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
    }

    public static C0524dK I0111I() {
        Object objI00l0lo;
        try {
            objI00l0lo = Boolean.valueOf(I0Oo0O());
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
        Object obj = Boolean.FALSE;
        if (objI00l0lo instanceof Cz) {
            objI00l0lo = obj;
        }
        boolean zBooleanValue = ((Boolean) objI00l0lo).booleanValue();
        boolean z = false;
        if (!zBooleanValue) {
            I0111I = false;
            I00o = false;
        }
        if (I00o && zBooleanValue) {
            z = true;
        }
        return new C0524dK(zBooleanValue, z, I10IOl);
    }

    public static boolean I01ollo(Context context, String str) {
        Object objI00l0lo;
        try {
            boolean z = false;
            SharedPreferences sharedPreferences = context.getApplicationContext().getSharedPreferences("uaes_sp_zero_one", 0);
            Set<String> set = J8.I00I010l;
            Set<String> stringSet = sharedPreferences.getStringSet("key_info", set);
            if (stringSet != null) {
                set = stringSet;
            }
            if (set.isEmpty()) {
                return false;
            }
            if (AbstractC1608yF.I1IIO1l(str)) {
                z = true;
                break;
            }
            Set<String> set2 = set;
            if (!(set2 instanceof Collection) || !set2.isEmpty()) {
                for (String str2 : set2) {
                    AbstractC0280Uh.I01ollo(str2);
                    if (AbstractC1608yF.I10OII(str2, str, true)) {
                        z = true;
                        break;
                    }
                }
            }
            objI00l0lo = Boolean.valueOf(z);
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
        Object obj = Boolean.FALSE;
        if (objI00l0lo instanceof Cz) {
            objI00l0lo = obj;
        }
        return ((Boolean) objI00l0lo).booleanValue();
    }

    public static String I0I1OIIo(Context context) {
        Context applicationContext;
        KB kb;
        if ((context != null && (applicationContext = context.getApplicationContext()) != null) || (applicationContext = I0OooI11) != null) {
            RisingKeyApplication risingKeyApplication = applicationContext instanceof RisingKeyApplication ? (RisingKeyApplication) applicationContext : null;
            if (risingKeyApplication != null && (kb = risingKeyApplication.I00().I001oI) != null) {
                if (kb.I000.getBoolean("ble_fused_tombstone", false)) {
                    return "蓝牙数字钥匙已被管理员熔断停用";
                }
                long jCurrentTimeMillis = System.currentTimeMillis();
                long j = kb.I000.getLong("last_license_verified_ms", 0L);
                if (j > 0 && jCurrentTimeMillis - j > ((long) AbstractC1388tw.I00l0lo(kb.I000.getInt("ble_offline_max_days", 7), 1, 30)) * DateUtils.MILLIS_PER_DAY) {
                    return O8.I00oOIl("已超过 ", AbstractC1388tw.I00l0lo(kb.I000.getInt("ble_offline_max_days", 7), 1, 30), " 天未联网验证授权，请联网打开 App 自动续验");
                }
            }
        }
        return null;
    }

    public static boolean I0O(Context context) {
        Object objI00l0lo;
        BluetoothAdapter adapter;
        AbstractC0280Uh.I0O(context, "context");
        try {
            BluetoothManager bluetoothManager = (BluetoothManager) context.getApplicationContext().getSystemService(BluetoothManager.class);
            boolean z = false;
            if (bluetoothManager != null && (adapter = bluetoothManager.getAdapter()) != null && adapter.isEnabled()) {
                z = true;
            }
            objI00l0lo = Boolean.valueOf(z);
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
        Object obj = Boolean.FALSE;
        if (objI00l0lo instanceof Cz) {
            objI00l0lo = obj;
        }
        return ((Boolean) objI00l0lo).booleanValue();
    }

    public static boolean I0O01I1o(Context context) {
        Object objI00l0lo;
        try {
            CompanionDeviceManager companionDeviceManager = (CompanionDeviceManager) context.getApplicationContext().getSystemService(CompanionDeviceManager.class);
            boolean z = false;
            if (companionDeviceManager == null) {
                return false;
            }
            String strI0l1ol1I = I0l1ol1I(context);
            if (Build.VERSION.SDK_INT >= 33) {
                List myAssociations = companionDeviceManager.getMyAssociations();
                AbstractC0280Uh.I0I1OIIo(myAssociations, "getMyAssociations(...)");
                if (strI0l1ol1I == null || AbstractC1608yF.I1IIO1l(strI0l1ol1I)) {
                    if (!myAssociations.isEmpty()) {
                        z = true;
                        break;
                    }
                } else if (!myAssociations.isEmpty()) {
                    Iterator it = myAssociations.iterator();
                    while (it.hasNext()) {
                        MacAddress deviceMacAddress = I1o1O.I000(it.next()).getDeviceMacAddress();
                        if (FF.I0oOo00(deviceMacAddress != null ? deviceMacAddress.toString() : null, strI0l1ol1I)) {
                            z = true;
                            break;
                        }
                    }
                }
            } else {
                List<String> associations = companionDeviceManager.getAssociations();
                AbstractC0280Uh.I0I1OIIo(associations, "getAssociations(...)");
                if (strI0l1ol1I == null || AbstractC1608yF.I1IIO1l(strI0l1ol1I)) {
                    if (!associations.isEmpty()) {
                        z = true;
                        break;
                    }
                } else if (!associations.isEmpty()) {
                    Iterator<T> it2 = associations.iterator();
                    while (it2.hasNext()) {
                        if (FF.I0oOo00((String) it2.next(), strI0l1ol1I)) {
                            z = true;
                            break;
                        }
                    }
                }
            }
            objI00l0lo = Boolean.valueOf(z);
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
        Object obj = Boolean.FALSE;
        if (objI00l0lo instanceof Cz) {
            objI00l0lo = obj;
        }
        return ((Boolean) objI00l0lo).booleanValue();
    }

    public static boolean I0OOo01() {
        return (I00I010l == null || I001oI == null) ? false : true;
    }

    public static boolean I0Oo0O() {
        Object objI00l0lo;
        List<BluetoothDevice> connectedDevices;
        try {
            String strI0l1ol1I = I0l1ol1I(I0OooI11);
            boolean z = false;
            if (strI0l1ol1I == null) {
                return false;
            }
            Context context = I0OooI11;
            BluetoothManager bluetoothManager = context != null ? (BluetoothManager) context.getSystemService(BluetoothManager.class) : null;
            if (bluetoothManager != null && (connectedDevices = bluetoothManager.getConnectedDevices(7)) != null && !connectedDevices.isEmpty()) {
                Iterator<T> it = connectedDevices.iterator();
                while (it.hasNext()) {
                    if (FF.I0oOo00(((BluetoothDevice) it.next()).getAddress(), strI0l1ol1I)) {
                        z = true;
                        break;
                    }
                }
            }
            objI00l0lo = Boolean.valueOf(z);
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
        Object obj = Boolean.FALSE;
        if (objI00l0lo instanceof Cz) {
            objI00l0lo = obj;
        }
        return ((Boolean) objI00l0lo).booleanValue();
    }

    public static String I0OolO() {
        Object objI00l0lo;
        QJ qj = I000;
        if (qj != null) {
            try {
                List list = AbstractC0778iK.I00;
                objI00l0lo = Boolean.valueOf(AbstractC0778iK.I000(qj.I00).getField("initSuccess").getBoolean(null));
            } catch (Throwable th) {
                objI00l0lo = O0oolO.I00l0lo(th);
            }
        } else {
            objI00l0lo = null;
        }
        Boolean bool = (Boolean) (objI00l0lo instanceof Cz ? null : objI00l0lo);
        String str = I00l0lo;
        boolean z = I00o;
        int i = I00oOIl;
        boolean z2 = I0111I;
        boolean z3 = I001oI != null;
        String str2 = I0l;
        if (str2 == null) {
            str2 = SchedulerSupport.NONE;
        }
        String str3 = I0looI;
        String str4 = I0l1ol1I;
        String str5 = I0oIIIl0;
        StringBuilder sb = new StringBuilder("event=");
        sb.append(str);
        sb.append(" initSuccess=");
        sb.append(bool);
        sb.append(" auth=");
        sb.append(z);
        sb.append(" ble=");
        sb.append(i);
        sb.append(" connected=");
        sb.append(z2);
        sb.append(" attempts=0 service=");
        sb.append(z3);
        sb.append(" mac=");
        O8.I0l1oI0(sb, str2, " wb=[", str3, "] sync=[");
        sb.append(str4);
        sb.append("] pair=[");
        sb.append(str5);
        sb.append("]");
        return sb.toString();
    }

    public static String I0OooI11(String str) {
        String upperCase = FF.I10(FF.I10(AbstractC1608yF.I1ol1(str).toString(), ":", ""), "-", "").toUpperCase(Locale.ROOT);
        AbstractC0280Uh.I0I1OIIo(upperCase, "toUpperCase(...)");
        Pattern patternCompile = Pattern.compile("^[0-9A-F]{12}$");
        AbstractC0280Uh.I0I1OIIo(patternCompile, "compile(...)");
        if (!patternCompile.matcher(upperCase).matches()) {
            return null;
        }
        int length = upperCase.length();
        int i = 0;
        ArrayList arrayList = new ArrayList((length / 2) + (length % 2 == 0 ? 0 : 1));
        while (i >= 0 && i < length) {
            int i2 = i + 2;
            CharSequence charSequenceSubSequence = upperCase.subSequence(i, (i2 < 0 || i2 > length) ? length : i2);
            AbstractC0280Uh.I0O(charSequenceSubSequence, "it");
            arrayList.add(charSequenceSubSequence.toString());
            i = i2;
        }
        return B0.IO1I(arrayList, ":", null, null, null, 62);
    }

    public static void I0l(String str, String str2) {
        String string = AbstractC1608yF.I1ol1(str).toString();
        if (AbstractC1608yF.I1IIO1l(string)) {
            return;
        }
        int i = 0;
        while (true) {
            if (i >= string.length()) {
                if (string.length() >= 6) {
                    break;
                }
                string = AbstractC1608yF.I1O(6, string);
                break;
            } else if (!Character.isDigit(string.charAt(i))) {
                break;
            } else {
                i++;
            }
        }
        I0oIo.I01ollo(string);
        I00l0lo = "pairingCode:" + string;
        I001oI("pairingCode received (" + str2 + "): " + string);
        Context context = I0OooI11;
        if (context == null) {
            return;
        }
        I01ollo.post(new OO0IO(7, context, string));
    }

    public static String I0l0o(Context context) {
        Object objI00l0lo;
        AbstractC0280Uh.I0O(context, "context");
        try {
            final int i = 0;
            SharedPreferences sharedPreferences = context.getSharedPreferences("uaes_sp_zero_one", 0);
            Set<String> setKeySet = sharedPreferences.getAll().keySet();
            boolean z = sharedPreferences.getBoolean("WHITE_INIT_SUCCESS", false);
            Set<String> stringSet = sharedPreferences.getStringSet("key_info", J8.I00I010l);
            int size = stringSet != null ? stringSet.size() : 0;
            QJ qjI00 = I000;
            if (qjI00 == null) {
                qjI00 = AbstractC0778iK.I00(context);
                I000 = qjI00;
            }
            List list = AbstractC0778iK.I00;
            AbstractC0778iK.I000(qjI00.I00).getMethod("getInstance", null).invoke(null, null);
            Class<?> cls = Class.forName("com.uaes.z_one.pub.WhiteCallBack", false, qjI00.I00);
            final AtomicInteger atomicInteger = new AtomicInteger(0);
            Object objNewProxyInstance = Proxy.newProxyInstance(qjI00.I00, new Class[]{cls}, new InvocationHandler() { // from class: o0.RJ
                @Override // java.lang.reflect.InvocationHandler
                public final Object invoke(Object obj, Method method, Object[] objArr) {
                    int i2 = i;
                    Serializable serializable = atomicInteger;
                    switch (i2) {
                        case 0:
                            ((AtomicInteger) serializable).incrementAndGet();
                            break;
                        default:
                            My my = (My) serializable;
                            if (AbstractC0280Uh.I00oOIl(method.getName(), "onSuccess")) {
                                my.I00I010l = "success";
                            }
                            if (AbstractC0280Uh.I00oOIl(method.getName(), "onFail")) {
                                my.I00I010l = "fail";
                            }
                            break;
                    }
                    return null;
                }
            });
            Class<?> cls2 = Class.forName("com.uaes.z_one.pub.Callback", false, qjI00.I00);
            final My my = new My();
            final int i2 = 1;
            Object objNewProxyInstance2 = Proxy.newProxyInstance(qjI00.I00, new Class[]{cls2}, new InvocationHandler() { // from class: o0.RJ
                @Override // java.lang.reflect.InvocationHandler
                public final Object invoke(Object obj, Method method, Object[] objArr) {
                    int i3 = i2;
                    Serializable serializable = my;
                    switch (i3) {
                        case 0:
                            ((AtomicInteger) serializable).incrementAndGet();
                            break;
                        default:
                            My my2 = (My) serializable;
                            if (AbstractC0280Uh.I00oOIl(method.getName(), "onSuccess")) {
                                my2.I00I010l = "success";
                            }
                            if (AbstractC0280Uh.I00oOIl(method.getName(), "onFail")) {
                                my2.I00I010l = "fail";
                            }
                            break;
                    }
                    return null;
                }
            });
            Class<?> cls3 = Class.forName("com.uaes.z_one.pub.BlueManager", true, qjI00.I00);
            Object objInvoke = cls3.getMethod("initWhiteBox", Context.class, cls, cls2).invoke(cls3.getMethod("get", null).invoke(null, null), context.getApplicationContext(), objNewProxyInstance, objNewProxyInstance2);
            Object objInvoke2 = Class.forName("com.uaes.key.utils.SPUtils", true, qjI00.I00).getMethod("getInstance", null).invoke(null, null);
            Object objInvoke3 = objInvoke2.getClass().getMethod("getBooleanValue", String.class).invoke(objInvoke2, "WHITE_INIT_SUCCESS");
            Boolean bool = objInvoke3 instanceof Boolean ? (Boolean) objInvoke3 : null;
            boolean zBooleanValue = bool != null ? bool.booleanValue() : false;
            Object objInvoke4 = objInvoke2.getClass().getMethod("getKeyInfo", null).invoke(objInvoke2, null);
            Set set = objInvoke4 instanceof Set ? (Set) objInvoke4 : null;
            objI00l0lo = "whiteBox=" + objInvoke + " callback=" + my.I00I010l + " callbackCount=" + atomicInteger.get() + " directKeys=" + setKeySet.size() + " directWhite=" + z + " directKeyInfo=" + size + " whiteInit=" + zBooleanValue + " keyInfoCount=" + (set != null ? set.size() : 0);
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
        Throwable thI00 = Dz.I00(objI00l0lo);
        if (thI00 != null) {
            objI00l0lo = "whiteBox failed: " + thI00.getClass().getSimpleName() + ": " + thI00.getMessage();
        }
        return (String) objI00l0lo;
    }

    public static String I0l1OIo0(Context context, int i) {
        Object objI00l0lo;
        AbstractC0280Uh.I0O(context, "context");
        try {
            File file = new File(context.getApplicationContext().getFilesDir(), "risingkey-ble.log");
            objI00l0lo = "(暂无本地蓝牙日志)";
            if (!file.exists()) {
                return "(暂无本地蓝牙日志)";
            }
            List listIOlO11 = B0.IOlO11(i, AbstractC0190Oa.I11oIl(file));
            if (!listIOlO11.isEmpty()) {
                objI00l0lo = B0.IO1I(listIOlO11, StringUtils.LF, null, null, null, 62);
            }
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
        Throwable thI00 = Dz.I00(objI00l0lo);
        if (thI00 != null) {
            objI00l0lo = P0.I0oo1o("(读取日志失败: ", thI00.getMessage(), ")");
        }
        return (String) objI00l0lo;
    }

    /* JADX WARN: Code duplicated, block: B:49:0x00c4  */
    /* JADX WARN: Code restructure failed: missing block: B:11:0x0030, code lost:
    
        r13 = r13.getApplicationContext();
     */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public static java.lang.String I0l1ol1I(android.content.Context r13) {
        /*
            Method dump skipped, instruction units count: 351
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: o0.C0727hK.I0l1ol1I(android.content.Context):java.lang.String");
    }

    /* JADX WARN: Code duplicated, block: B:42:0x00a4  */
    public static String I0looI(Context context) {
        Object objI00l0lo;
        String str;
        String str2;
        Object next;
        String str3;
        KB kb;
        Context applicationContext = context.getApplicationContext();
        try {
            SharedPreferences sharedPreferences = applicationContext.getSharedPreferences("uaes_sp_zero_one", 0);
            Set<String> set = J8.I00I010l;
            Set<String> stringSet = sharedPreferences.getStringSet("key_info", set);
            if (stringSet != null) {
                set = stringSet;
            }
            RisingKeyApplication risingKeyApplication = applicationContext instanceof RisingKeyApplication ? (RisingKeyApplication) applicationContext : null;
            String strI00l0lo = (risingKeyApplication == null || (kb = risingKeyApplication.I00().I001oI) == null) ? null : kb.I00l0lo();
            if (strI00l0lo == null) {
                strI00l0lo = "";
            }
            if (AbstractC1608yF.I1IIO1l(strI00l0lo)) {
                str = (String) B0.IIll1(set);
            } else {
                Iterator<T> it = set.iterator();
                do {
                    if (!it.hasNext()) {
                        next = null;
                        break;
                    }
                    next = it.next();
                    str3 = (String) next;
                    AbstractC0280Uh.I01ollo(str3);
                } while (!AbstractC1608yF.I10OII(str3, strI00l0lo, true));
                str = (String) next;
                if (str == null) {
                    str = (String) B0.IIll1(set);
                }
            }
            if (str == null) {
                return null;
            }
            Pattern patternCompile = Pattern.compile("\"keyId\"\\s*:\\s*\"([^\"]+)\"");
            AbstractC0280Uh.I0I1OIIo(patternCompile, "compile(...)");
            Matcher matcher = patternCompile.matcher(str);
            AbstractC0280Uh.I0I1OIIo(matcher, "matcher(...)");
            C0491co c0491coI000 = AbstractC0499cw.I000(matcher, 0, str);
            if (c0491coI000 == null || (str2 = (String) B0.IO0(1, c0491coI000.I00())) == null) {
                objI00l0lo = null;
            } else {
                boolean zI1IIO1l = AbstractC1608yF.I1IIO1l(str2);
                objI00l0lo = str2;
                if (zI1IIO1l) {
                    objI00l0lo = null;
                }
            }
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
        return (String) (objI00l0lo instanceof Cz ? null : objI00l0lo);
    }

    /* JADX WARN: Code duplicated, block: B:30:0x0075  */
    public static String I0oIIIl0(Context context) {
        Object objI00l0lo;
        String str;
        KB kb;
        Context applicationContext = context.getApplicationContext();
        RisingKeyApplication risingKeyApplication = applicationContext instanceof RisingKeyApplication ? (RisingKeyApplication) applicationContext : null;
        String strI00l0lo = (risingKeyApplication == null || (kb = risingKeyApplication.I00().I001oI) == null) ? null : kb.I00l0lo();
        if (strI00l0lo == null) {
            strI00l0lo = "";
        }
        if (!AbstractC1608yF.I1IIO1l(strI00l0lo)) {
            return strI00l0lo;
        }
        try {
            SharedPreferences sharedPreferences = applicationContext.getSharedPreferences("uaes_sp_zero_one", 0);
            Set<String> set = J8.I00I010l;
            Set<String> stringSet = sharedPreferences.getStringSet("key_info", set);
            if (stringSet != null) {
                set = stringSet;
            }
            String str2 = (String) B0.IIll1(set);
            if (str2 == null) {
                return null;
            }
            Pattern patternCompile = Pattern.compile("\"vin\"\\s*:\\s*\"([^\"]+)\"");
            AbstractC0280Uh.I0I1OIIo(patternCompile, "compile(...)");
            Matcher matcher = patternCompile.matcher(str2);
            AbstractC0280Uh.I0I1OIIo(matcher, "matcher(...)");
            C0491co c0491coI000 = AbstractC0499cw.I000(matcher, 0, str2);
            if (c0491coI000 == null || (str = (String) B0.IO0(1, c0491coI000.I00())) == null) {
                objI00l0lo = null;
            } else {
                boolean zI1IIO1l = AbstractC1608yF.I1IIO1l(str);
                objI00l0lo = str;
                if (zI1IIO1l) {
                    objI00l0lo = null;
                }
            }
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
        return (String) (objI00l0lo instanceof Cz ? null : objI00l0lo);
    }

    /* JADX WARN: Failed to restore switch over string. Please report as a decompilation issue */
    public static Serializable I0oIo(String str) {
        String str2;
        AbstractC0280Uh.I0O(str, "command");
        try {
            String strI0I1OIIo = I0I1OIIo(I0OooI11);
            if (strI0I1OIIo != null) {
                throw new IllegalStateException(strI0I1OIIo.toString());
            }
            if (!I00o || !I0Oo0O()) {
                throw new IllegalStateException("蓝牙钥匙尚未完成连接与认证");
            }
            QJ qj = I000;
            if (qj == null) {
                throw new IllegalStateException("SDK 未加载");
            }
            List list = AbstractC0778iK.I00;
            Class clsI000 = AbstractC0778iK.I000(qj.I00);
            Object objInvoke = I00I010l;
            if (objInvoke == null) {
                objInvoke = clsI000.getMethod("getInstance", null).invoke(null, null);
            }
            String lowerCase = str.toLowerCase(Locale.ROOT);
            AbstractC0280Uh.I0I1OIIo(lowerCase, "toLowerCase(...)");
            switch (lowerCase.hashCode()) {
                case -1466191658:
                    if (lowerCase.equals("trunk_lock")) {
                        str2 = "CAR_TRUNK_LOCK";
                        Object obj = Class.forName("com.uaes.key.bean.ControlCmdType", true, qj.I00).getField(str2).get(null);
                        AbstractC0280Uh.I0I0OlIO(obj, "null cannot be cast to non-null type kotlin.String");
                        clsI000.getMethod("sendCtlCmdToCarByBle", String.class).invoke(objInvoke, (String) obj);
                        I00l0lo = "sent:".concat(str2);
                        return "sent ".concat(str2);
                    }
                    break;
                case -906336856:
                    if (lowerCase.equals("search")) {
                        str2 = "CAR_SEARCH";
                        Object obj2 = Class.forName("com.uaes.key.bean.ControlCmdType", true, qj.I00).getField(str2).get(null);
                        AbstractC0280Uh.I0I0OlIO(obj2, "null cannot be cast to non-null type kotlin.String");
                        clsI000.getMethod("sendCtlCmdToCarByBle", String.class).invoke(objInvoke, (String) obj2);
                        I00l0lo = "sent:".concat(str2);
                        return "sent ".concat(str2);
                    }
                    break;
                case -840442044:
                    if (lowerCase.equals("unlock")) {
                        str2 = "CAR_DOOR_UNLOCK";
                        Object obj3 = Class.forName("com.uaes.key.bean.ControlCmdType", true, qj.I00).getField(str2).get(null);
                        AbstractC0280Uh.I0I0OlIO(obj3, "null cannot be cast to non-null type kotlin.String");
                        clsI000.getMethod("sendCtlCmdToCarByBle", String.class).invoke(objInvoke, (String) obj3);
                        I00l0lo = "sent:".concat(str2);
                        return "sent ".concat(str2);
                    }
                    break;
                case -3896273:
                    if (lowerCase.equals("trunk_unlock")) {
                        str2 = "CAR_TRUNK_UNLOCK";
                        Object obj4 = Class.forName("com.uaes.key.bean.ControlCmdType", true, qj.I00).getField(str2).get(null);
                        AbstractC0280Uh.I0I0OlIO(obj4, "null cannot be cast to non-null type kotlin.String");
                        clsI000.getMethod("sendCtlCmdToCarByBle", String.class).invoke(objInvoke, (String) obj4);
                        I00l0lo = "sent:".concat(str2);
                        return "sent ".concat(str2);
                    }
                    break;
                case 3327275:
                    if (lowerCase.equals("lock")) {
                        str2 = "CAR_DOOR_LOCK";
                        Object obj5 = Class.forName("com.uaes.key.bean.ControlCmdType", true, qj.I00).getField(str2).get(null);
                        AbstractC0280Uh.I0I0OlIO(obj5, "null cannot be cast to non-null type kotlin.String");
                        clsI000.getMethod("sendCtlCmdToCarByBle", String.class).invoke(objInvoke, (String) obj5);
                        I00l0lo = "sent:".concat(str2);
                        return "sent ".concat(str2);
                    }
                    break;
            }
            throw new IllegalStateException("unknown command: ".concat(str).toString());
        } catch (Throwable th) {
            return O0oolO.I00l0lo(th);
        }
    }

    public static String I0oo1o(Context context) {
        Object objI00l0lo;
        AbstractC0280Uh.I0O(context, "context");
        try {
            CompanionDeviceManager companionDeviceManager = (CompanionDeviceManager) context.getSystemService(CompanionDeviceManager.class);
            if (companionDeviceManager == null) {
                throw new IllegalStateException("CompanionDeviceManager unavailable");
            }
            String strI0l1ol1I = I0l1ol1I(context);
            if (strI0l1ol1I == null) {
                return "observe skipped: no active ble mac";
            }
            companionDeviceManager.startObservingDevicePresence(strI0l1ol1I);
            objI00l0lo = "observing=".concat(strI0l1ol1I);
            Throwable thI00 = Dz.I00(objI00l0lo);
            if (thI00 != null) {
                objI00l0lo = "observe failed: " + thI00.getClass().getSimpleName() + ": " + thI00.getMessage();
            }
            return (String) objI00l0lo;
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
    }

    public static String I0ooI() {
        Object objI00l0lo;
        try {
            I10IOl = true;
            I10Iloo.getClass();
            I01ollo.removeCallbacks(I10oOo1I);
            objI00l0lo = "native PEPS proximity active";
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
        Throwable thI00 = Dz.I00(objI00l0lo);
        if (thI00 != null) {
            objI00l0lo = "startProximity failed: " + thI00.getClass().getSimpleName() + ": " + thI00.getMessage();
        }
        return (String) objI00l0lo;
    }

    public static void I10() {
        I10IOl = false;
        I10Iloo.getClass();
        I01ollo.removeCallbacks(I10oOo1I);
    }

    public static void I101oO(Context context, String str, InterfaceC0107Ic interfaceC0107Ic) {
        AbstractC0280Uh.I0O(context, "context");
        Context applicationContext = context.getApplicationContext();
        I0OooI11 = applicationContext;
        String strI0I1OIIo = I0I1OIIo(applicationContext);
        if (strI0I1OIIo != null) {
            I0l1ol1I = strI0I1OIIo;
            try {
                interfaceC0107Ic.I00o(Boolean.FALSE, strI0I1OIIo);
                return;
            } catch (Throwable th) {
                O0oolO.I00l0lo(th);
                return;
            }
        }
        String strI0l1ol1I = I0l1ol1I(applicationContext);
        if (I0OOo01()) {
            AbstractC0280Uh.I01ollo(applicationContext);
            if (I01ollo(applicationContext, str) && strI0l1ol1I != null && !AbstractC1608yF.I1IIO1l(strI0l1ol1I)) {
                I0l1ol1I = P0.I0oo1o("蓝牙钥匙已就绪（", strI0l1ol1I, "）");
                try {
                    interfaceC0107Ic.I00o(Boolean.TRUE, I0l1ol1I);
                    return;
                } catch (Throwable th2) {
                    O0oolO.I00l0lo(th2);
                    return;
                }
            }
        }
        synchronized (I0l1oI0) {
            I0l1OIo0.add(interfaceC0107Ic);
            if (I0l0o) {
                return;
            }
            I0l0o = true;
            AbstractC0280Uh.I101oO(I0I0OlIO, null, new Iq(applicationContext, str, null), 3);
        }
    }

    public final String I0I0OlIO(Context context) {
        Object objI00l0lo;
        Throwable cause;
        AbstractC0280Uh.I0O(context, "context");
        String strI0I1OIIo = I0I1OIIo(context);
        if (strI0I1OIIo != null) {
            return "blocked: ".concat(strI0I1OIIo);
        }
        try {
            I0OooI11 = context.getApplicationContext();
            String strI0l0o = I0l0o(context);
            QJ qjI00 = I000;
            if (qjI00 == null) {
                qjI00 = AbstractC0778iK.I00(context);
                I000 = qjI00;
            }
            List list = AbstractC0778iK.I00;
            Class clsI000 = AbstractC0778iK.I000(qjI00.I00);
            boolean z = true;
            try {
                Class<?> cls = Class.forName("com.alibaba.android.arouter.launcher.ARouter", true, qjI00.I00);
                cls.getMethod("openDebug", null).invoke(null, null);
                cls.getMethod("init", Application.class).invoke(null, context.getApplicationContext());
            } catch (Throwable th) {
                O0oolO.I00l0lo(th);
            }
            try {
                Class.forName("com.fanzi.ble.ForegroundReconnect", true, qjI00.I00).getMethod("install", Application.class).invoke(null, context.getApplicationContext());
            } catch (Throwable th2) {
                O0oolO.I00l0lo(th2);
            }
            I00I010l = clsI000.getMethod("getInstance", null).invoke(null, null);
            Class<?> cls2 = Class.forName("com.uaes.z_one.pub.WholeCallback", false, qjI00.I00);
            final AtomicReference atomicReference = new AtomicReference(null);
            final AtomicReference atomicReference2 = new AtomicReference(null);
            Object objNewProxyInstance = Proxy.newProxyInstance(qjI00.I00, new Class[]{cls2}, new InvocationHandler() { // from class: o0.aK
                /* JADX WARN: Can't fix incorrect switch cases order, some code will duplicate */
                /* JADX WARN: Code duplicated, block: B:192:0x0278  */
                /* JADX WARN: Code duplicated, block: B:20:0x003e  */
                /* JADX WARN: Code duplicated, block: B:57:0x00cc  */
                /* JADX WARN: Failed to restore switch over string. Please report as a decompilation issue */
                /* JADX WARN: Instruction removed from duplicated block: B:192:0x0278, please report this as an issue */
                @Override // java.lang.reflect.InvocationHandler
                public final Object invoke(Object obj, Method method, Object[] objArr) {
                    String str;
                    KB kb;
                    String string;
                    AtomicReference atomicReference3 = atomicReference;
                    AtomicReference atomicReference4 = atomicReference2;
                    C0727hK c0727hK = this;
                    String name = method.getName();
                    if (name != null) {
                        switch (name.hashCode()) {
                            case -1719908997:
                                if (name.equals("onAuthStatusChanged")) {
                                    Object obj2 = (objArr == null || objArr.length == 0) ? null : objArr[0];
                                    Boolean bool = obj2 instanceof Boolean ? (Boolean) obj2 : null;
                                    atomicReference4.set(bool);
                                    C0727hK.I00o = AbstractC0280Uh.I00oOIl(bool, Boolean.TRUE);
                                    if (C0727hK.I00o) {
                                        C0727hK.I0ooI = false;
                                        C0727hK.I01ollo.removeCallbacks(C0727hK.I101oO);
                                    }
                                    C0727hK.I00l0lo = "onAuthStatusChanged:" + bool;
                                    C0727hK.I001oI("onAuthStatusChanged:" + bool);
                                }
                                break;
                            case -1272736456:
                                if (name.equals("gattConnectError")) {
                                    String name2 = method.getName();
                                    AbstractC0280Uh.I0I1OIIo(name2, "getName(...)");
                                    C0727hK.I00l0lo = name2;
                                    C0727hK.I001oI("SDK event=" + method.getName());
                                    method.getName();
                                }
                                break;
                            case -856104457:
                                if (name.equals("cmdResult")) {
                                    String name3 = method.getName();
                                    AbstractC0280Uh.I0I1OIIo(name3, "getName(...)");
                                    C0727hK.I00l0lo = name3;
                                    C0727hK.I001oI("SDK event=" + method.getName());
                                    method.getName();
                                }
                                break;
                            case -471022160:
                                if (name.equals("onVersionConsultReady")) {
                                    String name4 = method.getName();
                                    AbstractC0280Uh.I0I1OIIo(name4, "getName(...)");
                                    C0727hK.I00l0lo = name4;
                                    C0727hK.I001oI("SDK event=" + method.getName());
                                    method.getName();
                                }
                                break;
                            case -419030973:
                                if (name.equals("onCarRtcRequest")) {
                                    Object objI1o1O = objArr != null ? ll0.I1o1O(objArr, 0) : null;
                                    Number number = objI1o1O instanceof Number ? (Number) objI1o1O : null;
                                    int iIntValue = number != null ? number.intValue() : 0;
                                    Object objI1o1O2 = objArr != null ? ll0.I1o1O(objArr, 1) : null;
                                    String str2 = objI1o1O2 instanceof String ? (String) objI1o1O2 : null;
                                    Object objI1o1O3 = objArr != null ? ll0.I1o1O(objArr, 2) : null;
                                    String str3 = objI1o1O3 instanceof String ? (String) objI1o1O3 : null;
                                    C0727hK.I00l0lo = "onCarRtcRequest:remain=".concat(str2 == null ? "?" : str2);
                                    if (str2 == null) {
                                        str2 = "?";
                                    }
                                    boolean z2 = str3 == null || AbstractC1608yF.I1IIO1l(str3);
                                    StringBuilder sb = new StringBuilder("onCarRtcRequest type=");
                                    sb.append(iIntValue);
                                    sb.append(" remain=");
                                    sb.append(str2);
                                    sb.append(" hasRnd=");
                                    sb.append(!z2);
                                    C0727hK.I001oI(sb.toString());
                                    if (str3 != null && !AbstractC1608yF.I1IIO1l(str3)) {
                                        String str4 = str3.equals(C0727hK.I0I1OIIo) ? C0727hK.I0O : null;
                                        if (str4 != null && !AbstractC1608yF.I1IIO1l(str4)) {
                                            C0727hK.I01ollo.post(new WJ(iIntValue, 0, str4));
                                        } else if (!C0727hK.I0O01I1o) {
                                            C0727hK.I0O01I1o = true;
                                            AbstractC0280Uh.I101oO(C0727hK.I0I0OlIO, null, new C0625fK(str3, iIntValue, null), 3);
                                        }
                                    }
                                }
                                break;
                            case 3237136:
                                if (name.equals("init")) {
                                    Object obj3 = (objArr == null || objArr.length == 0) ? null : objArr[0];
                                    atomicReference3.set(obj3 instanceof Boolean ? (Boolean) obj3 : null);
                                }
                                break;
                            case 62386306:
                                if (name.equals("isSupportJustWork")) {
                                    return Boolean.FALSE;
                                }
                                break;
                            case 96784904:
                                if (name.equals("error")) {
                                    String name5 = method.getName();
                                    AbstractC0280Uh.I0I1OIIo(name5, "getName(...)");
                                    C0727hK.I00l0lo = name5;
                                    C0727hK.I001oI("SDK event=" + method.getName());
                                    method.getName();
                                }
                                break;
                            case 137988397:
                                if (name.equals("bleStatus")) {
                                    Object obj4 = (objArr == null || objArr.length == 0) ? null : objArr[0];
                                    Integer num = obj4 instanceof Integer ? (Integer) obj4 : null;
                                    C0727hK.I00oOIl = num != null ? num.intValue() : -1;
                                    C0727hK.I0111I = C0727hK.I00oOIl == 2;
                                    if (C0727hK.I00oOIl == 0 || C0727hK.I00oOIl == 3) {
                                        C0727hK.I00o = false;
                                    }
                                    C0727hK.I00l0lo = P0.I001oI(C0727hK.I00oOIl, "bleStatus:");
                                    C0727hK.I001oI("bleStatus:" + C0727hK.I00oOIl);
                                    if (C0727hK.I00oOIl == 0 && C0727hK.I0ooI && !C0727hK.I00o) {
                                        Handler handler = C0727hK.I01ollo;
                                        YJ yj = C0727hK.I101oO;
                                        handler.removeCallbacks(yj);
                                        handler.postDelayed(yj, 6000L);
                                    }
                                }
                                break;
                            case 221992297:
                                if (name.equals("onNotifyAppCarInfo")) {
                                    Object obj5 = (objArr == null || objArr.length == 0) ? null : objArr[0];
                                    String str5 = obj5 instanceof String ? (String) obj5 : null;
                                    C0727hK.I00l0lo = "onNotifyAppCarInfo";
                                    C0727hK.I001oI("onNotifyAppCarInfo len=" + (str5 != null ? str5.length() : 0));
                                    Context context2 = C0727hK.I0OooI11;
                                    RisingKeyApplication risingKeyApplication = context2 instanceof RisingKeyApplication ? (RisingKeyApplication) context2 : null;
                                    if (risingKeyApplication == null || (kb = risingKeyApplication.I00().I001oI) == null) {
                                        str = null;
                                    } else {
                                        str = (String) kb.I000().get(Integer.valueOf(AbstractC1388tw.I00l0lo(kb.I000.getInt("ble_calibration_level", 3), 1, 5)));
                                        if (str == null || AbstractC1608yF.I1IIO1l(str)) {
                                            str = null;
                                        }
                                    }
                                    if (str != null) {
                                        String str6 = !AbstractC1608yF.I1IIO1l(str) ? str : null;
                                        if (str6 != null) {
                                            str5 = str6;
                                        }
                                    }
                                    if (str5 != null && !AbstractC1608yF.I1IIO1l(str5)) {
                                        C0727hK.I01ollo.post(new RunnableC0763i5(c0727hK, 4, str5, str));
                                    }
                                }
                                break;
                            case 808510824:
                                if (name.equals("onBluetoothPaired")) {
                                    C0727hK.I00I010l(C0727hK.I0OooI11);
                                    C0727hK.I00l0lo = "onBluetoothPaired";
                                }
                                break;
                            case 975736021:
                                if (name.equals("pairingCode")) {
                                    if (objArr == null) {
                                        string = null;
                                    } else {
                                        Object obj6 = objArr.length == 0 ? null : objArr[0];
                                        if (obj6 != null) {
                                            string = obj6.toString();
                                        } else {
                                            string = null;
                                        }
                                    }
                                    if (string == null) {
                                        string = "";
                                    }
                                    C0727hK.I0l(string, "wholeCallback");
                                }
                                break;
                            case 2081044214:
                                if (name.equals("onPairFailed")) {
                                    String name6 = method.getName();
                                    AbstractC0280Uh.I0I1OIIo(name6, "getName(...)");
                                    C0727hK.I00l0lo = name6;
                                    C0727hK.I001oI("SDK event=" + method.getName());
                                    method.getName();
                                }
                                break;
                        }
                    }
                    Class<?> returnType = method.getReturnType();
                    if (AbstractC0280Uh.I00oOIl(returnType, Boolean.TYPE)) {
                        return Boolean.FALSE;
                    }
                    if (AbstractC0280Uh.I00oOIl(returnType, Integer.TYPE)) {
                        return 0;
                    }
                    return AbstractC0280Uh.I00oOIl(returnType, Long.TYPE) ? 0L : null;
                }
            });
            Context applicationContext = context.getApplicationContext();
            AbstractC0280Uh.I0I1OIIo(applicationContext, "getApplicationContext(...)");
            C0473cK c0473cK = new C0473cK(applicationContext, qjI00);
            Class<?> cls3 = Class.forName("com.uaes.z_one.pub.BlueManager", true, qjI00.I00);
            cls3.getMethod("init", Context.class, cls2).invoke(cls3.getMethod("get", null).invoke(null, null), c0473cK, objNewProxyInstance);
            if (!I10I101) {
                Intent intentRegisterReceiver = context.getApplicationContext().registerReceiver(I110I, new IntentFilter("com.saic.ACTION_BLE_READ_DATA"), 2);
                I10I101 = true;
                Objects.toString(intentRegisterReceiver);
            }
            if (!I0ol0) {
                try {
                    context.getApplicationContext().registerReceiver(I0oo1o, new IntentFilter("com.saic.ACTION_BLE_KEY_PAIR"), 2);
                    I0ol0 = true;
                } catch (Throwable th3) {
                    O0oolO.I00l0lo(th3);
                }
            }
            Object obj = atomicReference.get();
            if (I001oI == null) {
                z = false;
            }
            objI00l0lo = "white=[" + strI0l0o + "] initResult=" + obj + " auth=" + atomicReference2 + ".get() service=" + z;
        } catch (Throwable th4) {
            objI00l0lo = O0oolO.I00l0lo(th4);
        }
        Throwable thI00 = Dz.I00(objI00l0lo);
        if (thI00 != null) {
            InvocationTargetException invocationTargetException = thI00 instanceof InvocationTargetException ? (InvocationTargetException) thI00 : null;
            if (invocationTargetException != null && (cause = invocationTargetException.getCause()) != null) {
                thI00 = cause;
            }
            String simpleName = thI00.getClass().getSimpleName();
            String message = thI00.getMessage();
            Throwable cause2 = thI00.getCause();
            String simpleName2 = cause2 != null ? cause2.getClass().getSimpleName() : null;
            Throwable cause3 = thI00.getCause();
            String message2 = cause3 != null ? cause3.getMessage() : null;
            StringBuilder sbI0O = AbstractC0551dy.I0O("initSdk failed: ", simpleName, ": ", message, "; cause=");
            sbI0O.append(simpleName2);
            sbI0O.append(":");
            sbI0O.append(message2);
            objI00l0lo = sbI0O.toString();
        }
        return (String) objI00l0lo;
    }

    public final void I0l1oI0(Activity activity, InterfaceC0080Gc interfaceC0080Gc) {
        Object objI00l0lo;
        try {
            CompanionDeviceManager companionDeviceManager = (CompanionDeviceManager) activity.getSystemService(CompanionDeviceManager.class);
            if (companionDeviceManager == null) {
                throw new IllegalStateException("CompanionDeviceManager unavailable");
            }
            String strI0l1ol1I = I0l1ol1I(activity);
            if (strI0l1ol1I == null) {
                throw new IllegalStateException("当前车辆蓝牙钥匙尚未同步，请先登录并同步钥匙");
            }
            BluetoothDeviceFilter bluetoothDeviceFilterBuild = new BluetoothDeviceFilter.Builder().setAddress(strI0l1ol1I).build();
            AbstractC0280Uh.I0I1OIIo(bluetoothDeviceFilterBuild, "build(...)");
            AssociationRequest associationRequestBuild = new AssociationRequest.Builder().addDeviceFilter(bluetoothDeviceFilterBuild).setSingleDevice(true).build();
            AbstractC0280Uh.I0I1OIIo(associationRequestBuild, "build(...)");
            companionDeviceManager.associate(associationRequestBuild, new C0676gK(interfaceC0080Gc, activity, this), new Handler(Looper.getMainLooper()));
            objI00l0lo = C1097oK.I00;
            Throwable thI00 = Dz.I00(objI00l0lo);
            if (thI00 != null) {
                interfaceC0080Gc.I0I0OlIO("association failed: " + thI00.getClass().getSimpleName() + ": " + thI00.getMessage());
            }
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
    }

    public final void I0oOo00(int i, String str) {
        Object objI00l0lo;
        try {
            QJ qj = I000;
            if (qj == null) {
                throw new IllegalStateException("SDK not loaded");
            }
            Class<?> cls = Class.forName("com.uaes.z_one.pub.BlueManager", true, qj.I00);
            Object objInvoke = cls.getMethod("get", null).invoke(null, null);
            Class<?> cls2 = Class.forName("com.uaes.z_one.pub.Callback", false, qj.I00);
            cls.getMethod("offlineAndRtc", Integer.TYPE, String.class, cls2).invoke(objInvoke, Integer.valueOf(i), str, Proxy.newProxyInstance(qj.I00, new Class[]{cls2}, new SJ(this)));
            I001oI("offlineAndRtc invoked type=" + i);
            objI00l0lo = C1097oK.I00;
            Throwable thI00 = Dz.I00(objI00l0lo);
            if (thI00 != null) {
                I001oI("offlineAndRtc error:".concat(thI00.getClass().getSimpleName()));
            }
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
    }

    public final void I0ol0(String str, final String str2, final InterfaceC0107Ic interfaceC0107Ic) {
        Object objI00l0lo;
        try {
            QJ qj = I000;
            if (qj == null) {
                throw new IllegalStateException("SDK not loaded");
            }
            Class<?> cls = Class.forName("com.uaes.z_one.pub.BlueManager", true, qj.I00);
            Object objInvoke = cls.getMethod("get", null).invoke(null, null);
            Class<?> cls2 = Class.forName("com.uaes.z_one.pub.Callback", false, qj.I00);
            cls.getMethod("setPersonal", String.class, cls2).invoke(objInvoke, str, Proxy.newProxyInstance(qj.I00, new Class[]{cls2}, new InvocationHandler(this) { // from class: o0.VJ
                /* JADX WARN: Code duplicated, block: B:17:0x0056  */
                @Override // java.lang.reflect.InvocationHandler
                public final Object invoke(Object obj, Method method, Object[] objArr) {
                    String string;
                    String str3 = str2;
                    InterfaceC0107Ic interfaceC0107Ic2 = interfaceC0107Ic;
                    String name = method.getName();
                    if (AbstractC0280Uh.I00oOIl(name, "onSuccess")) {
                        C0727hK.I00l0lo = P0.I0oo1o("setPersonal:ok(", str3, ")");
                        C0727hK.I001oI("setPersonal onSuccess (" + str3 + ")");
                        if (interfaceC0107Ic2 != null) {
                            C0727hK.I01ollo.post(new XJ(interfaceC0107Ic2, 0));
                            return null;
                        }
                    } else if (AbstractC0280Uh.I00oOIl(name, "onFail")) {
                        if (objArr == null) {
                            string = null;
                        } else {
                            Object obj2 = objArr.length == 0 ? null : objArr[0];
                            if (obj2 != null) {
                                string = obj2.toString();
                            } else {
                                string = null;
                            }
                        }
                        if (string == null) {
                            string = "";
                        }
                        C0727hK.I00l0lo = P0.I0oo1o("setPersonal:fail(", str3, ")");
                        C0727hK.I001oI("setPersonal onFail (" + str3 + "):" + string);
                        if (interfaceC0107Ic2 != null) {
                            C0727hK.I01ollo.post(new OO0IO(5, interfaceC0107Ic2, string));
                        }
                    }
                    return null;
                }
            }));
            I001oI("setPersonal invoked (" + str2 + ")");
            objI00l0lo = Integer.valueOf(Log.i("RisingKeyUaes", "setPersonal invoked (" + str2 + ")"));
            Throwable thI00 = Dz.I00(objI00l0lo);
            if (thI00 != null) {
                I001oI("setPersonal error (" + str2 + "):" + thI00.getClass().getSimpleName());
                if (interfaceC0107Ic != null) {
                    I01ollo.post(new OO0IO(4, interfaceC0107Ic, thI00));
                }
            }
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
    }
}
