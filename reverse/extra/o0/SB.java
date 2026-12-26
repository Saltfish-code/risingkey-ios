package o0;

import android.content.Intent;
import com.risingkey.app.core.security.NativeVault;
import java.lang.reflect.Method;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Iterator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.Executor;
import javax.net.ssl.SSLSocket;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public class SB implements oIl011oo, InterfaceC1507wE, InterfaceC0365aD, InterfaceC0479cc, I5, lO0l00I, InterfaceC1122olo, InterfaceC1447v4 {
    public static final SB I00l0lo = new SB(0);
    public static final SB I00o = new SB(1);
    public static final C1566xa I00oOIl = new C1566xa(5);
    public static final C1566xa I0111I = new C1566xa(6);
    public static final C1566xa I01ollo = new C1566xa(7);
    public static final C1566xa I0I0OlIO = new C1566xa(8);
    public static final SB I0I1OIIo = new SB(3);
    public static final C1566xa I0O = new C1566xa(11);
    public static final C1566xa I0O01I1o = new C1566xa(12);
    public static final SB I0OOo01 = new SB(6);
    public static final SB I0Oo0O = new SB(7);
    public static final C1566xa I0OolO = new C1566xa(15);
    public static final PM I0OooI11 = new PM();
    public final /* synthetic */ int I00I010l;

    public /* synthetic */ SB(int i) {
        this.I00I010l = i;
    }

    public static final boolean I01ollo() {
        Class cls = OI10100.IO0;
        try {
            if (OI10100.IO0 == null) {
                Class<?> cls2 = Class.forName("android.os.SystemProperties");
                OI10100.IO0 = cls2;
                OI10100.IO011o0 = cls2.getDeclaredMethod("getBoolean", String.class, Boolean.TYPE);
            }
            Method method = OI10100.IO011o0;
            Object objInvoke = method != null ? method.invoke(null, "debug.layout", Boolean.FALSE) : null;
            Boolean bool = objInvoke instanceof Boolean ? (Boolean) objInvoke : null;
            if (bool != null) {
                return bool.booleanValue();
            }
            return false;
        } catch (Exception unused) {
            return false;
        }
    }

    public static final Z I0I0OlIO(SB sb, String str) {
        Z z = new Z(str);
        Z.I00I010l.put(str, z);
        return z;
    }

    public static final C1641yz I0I1OIIo(C1641yz c1641yz) {
        if ((c1641yz != null ? c1641yz.I0I0OlIO : null) == null) {
            return c1641yz;
        }
        C1541wz c1541wzI00l0lo = c1641yz.I00l0lo();
        c1541wzI00l0lo.I00oOIl = null;
        return c1541wzI00l0lo.I00();
    }

    public static oloO1olO I0OOo01(String str) {
        if (str.length() % 2 != 0) {
            throw new IllegalArgumentException("Unexpected hex string: ".concat(str).toString());
        }
        int length = str.length() / 2;
        byte[] bArr = new byte[length];
        for (int i = 0; i < length; i++) {
            int i2 = i * 2;
            bArr[i] = (byte) (OIll.I0O01I1o(str.charAt(i2 + 1)) + (OIll.I0O01I1o(str.charAt(i2)) << 4));
        }
        return new oloO1olO(bArr);
    }

    public static oloO1olO I0Oo0O(String str) {
        AbstractC0280Uh.I0O(str, "<this>");
        byte[] bytes = str.getBytes(I.I00);
        AbstractC0280Uh.I0I1OIIo(bytes, "this as java.lang.String).getBytes(charset)");
        oloO1olO oloo1olo = new oloO1olO(bytes);
        oloo1olo.I00o = str;
        return oloo1olo;
    }

    public static C0271Tl I0l1OIo0(List list) {
        return new C0271Tl(list, null, (((long) Float.floatToRawIntBits(0.0f)) << 32) | (((long) Float.floatToRawIntBits(0.0f)) & 4294967295L), (((long) Float.floatToRawIntBits(Float.POSITIVE_INFINITY)) << 32) | (((long) Float.floatToRawIntBits(0.0f)) & 4294967295L));
    }

    public static boolean I0looI(String str) {
        return ("Connection".equalsIgnoreCase(str) || "Keep-Alive".equalsIgnoreCase(str) || "Proxy-Authenticate".equalsIgnoreCase(str) || "Proxy-Authorization".equalsIgnoreCase(str) || "TE".equalsIgnoreCase(str) || "Trailers".equalsIgnoreCase(str) || "Transfer-Encoding".equalsIgnoreCase(str) || "Upgrade".equalsIgnoreCase(str)) ? false : true;
    }

    public static Kt I0oIo() {
        float f = AbstractC0824jH.I000;
        return new Kt(f, AbstractC0824jH.I00I010l, f, 0);
    }

    public static C0271Tl I0oOo00(List list) {
        return new C0271Tl(list, null, (((long) Float.floatToRawIntBits(0.0f)) << 32) | (((long) Float.floatToRawIntBits(0.0f)) & 4294967295L), (((long) Float.floatToRawIntBits(0.0f)) << 32) | (((long) Float.floatToRawIntBits(Float.POSITIVE_INFINITY)) & 4294967295L));
    }

    @Override // o0.I5
    public boolean I000(SSLSocket sSLSocket) {
        return FF.I10I101(sSLSocket.getClass().getName(), "com.google.android.gms.org.conscrypt.", false);
    }

    @Override // o0.InterfaceC1507wE
    public boolean I001oI(Object obj, Object obj2) {
        return AbstractC0280Uh.I00oOIl(obj, obj2);
    }

    @Override // o0.I5
    public EE I00I010l(SSLSocket sSLSocket) {
        Class<?> cls = sSLSocket.getClass();
        Class<?> superclass = cls;
        while (!superclass.getSimpleName().equals("OpenSSLSocketImpl")) {
            superclass = superclass.getSuperclass();
            if (superclass == null) {
                throw new AssertionError("No OpenSSLSocketImpl superclass of socket of type " + cls);
            }
        }
        return new l0I1l(superclass);
    }

    @Override // o0.InterfaceC1122olo
    public byte[] I00l0lo(int i, int i2, byte[] bArr) {
        switch (this.I00I010l) {
            case 24:
                return Arrays.copyOfRange(bArr, i, i2 + i);
            default:
                byte[] bArr2 = new byte[i2];
                System.arraycopy(bArr, i, bArr2, 0, i2);
                return bArr2;
        }
    }

    @Override // o0.lO0l00I
    public void I00o(Y5 y5, int i, int[] iArr, EnumC1376tk enumC1376tk, int[] iArr2) {
        switch (this.I00I010l) {
            case 16:
                lOI00.I000(iArr, iArr2, false);
                break;
            case 17:
                lOI00.I001oI(i, iArr, iArr2, false);
                break;
            case 18:
                if (enumC1376tk != EnumC1376tk.I00I010l) {
                    lOI00.I000(iArr, iArr2, true);
                } else {
                    lOI00.I001oI(i, iArr, iArr2, false);
                }
                break;
            default:
                if (enumC1376tk != EnumC1376tk.I00I010l) {
                    lOI00.I001oI(i, iArr, iArr2, true);
                } else {
                    lOI00.I000(iArr, iArr2, false);
                }
                break;
        }
    }

    @Override // o0.InterfaceC0365aD
    public oIO1oo I00oOIl(long j, EnumC1376tk enumC1376tk, Y5 y5) {
        float fI111oI = y5.I111oI(AbstractC1067o0.I00);
        return new C0597et(new Gy(-fI111oI, 0.0f, Float.intBitsToFloat((int) (j >> 32)) + fI111oI, Float.intBitsToFloat((int) (j & 4294967295L))));
    }

    @Override // o0.oIl011oo
    public long I0111I(C1543x0 c1543x0, int i) {
        switch (this.I00I010l) {
            case 0:
                String str = ((TH) c1543x0.I00l0lo).I00.I00.I00l0lo;
                return AbstractC0398aw.I00(AbstractC0802iw.I00o(str, i), AbstractC0802iw.I00l0lo(str, i));
            default:
                return ((TH) c1543x0.I00l0lo).I01ollo(i);
        }
    }

    public List I0O(Executor executor) {
        return Collections.singletonList(new C0863k5(executor));
    }

    public List I0O01I1o() {
        return Collections.EMPTY_LIST;
    }

    public synchronized Z I0OolO(String str) {
        Z z;
        String strConcat;
        try {
            AbstractC0280Uh.I0O(str, "javaName");
            LinkedHashMap linkedHashMap = Z.I00I010l;
            z = (Z) linkedHashMap.get(str);
            if (z == null) {
                if (FF.I10I101(str, "TLS_", false)) {
                    String strSubstring = str.substring(4);
                    AbstractC0280Uh.I0I1OIIo(strSubstring, "this as java.lang.String).substring(startIndex)");
                    strConcat = "SSL_".concat(strSubstring);
                } else if (FF.I10I101(str, "SSL_", false)) {
                    String strSubstring2 = str.substring(4);
                    AbstractC0280Uh.I0I1OIIo(strSubstring2, "this as java.lang.String).substring(startIndex)");
                    strConcat = "TLS_".concat(strSubstring2);
                } else {
                    strConcat = str;
                }
                z = (Z) linkedHashMap.get(strConcat);
                if (z == null) {
                    z = new Z(str);
                }
                linkedHashMap.put(str, z);
            }
        } catch (Throwable th) {
            throw th;
        }
        return z;
    }

    public String I0OooI11() {
        String string = AbstractC1608yF.I1ol1(NativeVault.I00(0)).toString();
        if (AbstractC1608yF.I1IIO1l(string)) {
            string = "https://app-es33.z-onesoft.com/";
        }
        return string.endsWith("/") ? string : string.concat("/");
    }

    public String I0l() {
        return AbstractC1608yF.I1ol1(NativeVault.I00(4)).toString();
    }

    public String I0l0o() {
        String string = AbstractC1608yF.I1ol1(NativeVault.I00(3)).toString();
        if (AbstractC1608yF.I1IIO1l(string)) {
            string = "https://capi.risingauto.com/";
        }
        return string.endsWith("/") ? string : string.concat("/");
    }

    public boolean I0l1oI0() {
        return (AbstractC1608yF.I1IIO1l(I0l0o()) || AbstractC1608yF.I1IIO1l(I0l()) || AbstractC1608yF.I1IIO1l(AbstractC1608yF.I1ol1(NativeVault.I00(5)).toString()) || AbstractC1608yF.I1IIO1l(AbstractC1608yF.I1ol1(NativeVault.I00(6)).toString())) ? false : true;
    }

    public boolean I0l1ol1I() {
        return (AbstractC1608yF.I1IIO1l(I0OooI11()) || AbstractC1608yF.I1IIO1l(NativeVault.I00(1)) || AbstractC1608yF.I1IIO1l(NativeVault.I00(2))) ? false : true;
    }

    public Map I0oIIIl0(Intent intent, int i) {
        if (i == -1 && intent != null) {
            String[] stringArrayExtra = intent.getStringArrayExtra("androidx.activity.result.contract.extra.PERMISSIONS");
            int[] intArrayExtra = intent.getIntArrayExtra("androidx.activity.result.contract.extra.PERMISSION_GRANT_RESULTS");
            if (intArrayExtra != null && stringArrayExtra != null) {
                ArrayList arrayList = new ArrayList(intArrayExtra.length);
                for (int i2 : intArrayExtra) {
                    arrayList.add(Boolean.valueOf(i2 == 0));
                }
                ArrayList arrayListI1llOo = ll0.I1llOo(stringArrayExtra);
                Iterator it = arrayListI1llOo.iterator();
                Iterator it2 = arrayList.iterator();
                ArrayList arrayList2 = new ArrayList(Math.min(D0.IIIlI(arrayListI1llOo, 10), D0.IIIlI(arrayList, 10)));
                while (it.hasNext() && it2.hasNext()) {
                    arrayList2.add(new Pt(it.next(), it2.next()));
                }
                return Yn.I1OoO(arrayList2);
            }
        }
        return E8.I00I010l;
    }

    public String toString() {
        switch (this.I00I010l) {
            case 3:
                return "StructuralEqualityPolicy";
            case 16:
                return "AbsoluteArrangement#Left";
            case 17:
                return "AbsoluteArrangement#Right";
            case 18:
                return "Arrangement#End";
            case 19:
                return "Arrangement#Start";
            default:
                return super.toString();
        }
    }

    public SB() {
        this.I00I010l = 20;
        new C0311Wm(16);
        long[] jArr = AbstractC0363aB.I00;
        new C1233qq();
    }
}
