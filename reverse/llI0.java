package o0;

import android.content.Context;
import android.os.Build;
import android.os.PowerManager;
import android.text.Layout;
import android.text.TextUtils;
import android.util.Base64;
import com.risingkey.app.core.network.CapiApiService;
import com.risingkey.app.data.model.CapiGetVCodePayload;
import com.risingkey.app.data.model.CapiLoginUserData;
import com.risingkey.app.data.model.CapiQuickLoginDataPayload;
import com.risingkey.app.data.model.CapiQuickLoginResult;
import com.risingkey.app.data.model.CapiTokenSwapResult;
import com.risingkey.app.data.model.EncryptedEnvelope;
import com.risingkey.app.data.model.LoginInfo;
import com.risingkey.app.data.model.TspApiException;
import java.io.Serializable;
import java.lang.annotation.Annotation;
import java.lang.reflect.Proxy;
import java.lang.reflect.Type;
import java.nio.charset.Charset;
import java.security.SecureRandom;
import java.text.Bidi;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import org.apache.commons.lang3.BooleanUtils;
import org.apache.commons.lang3.StringUtils;
import org.bouncycastle.pqc.crypto.rainbow.util.GF2Field;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class llI0 implements Vt {
    public Object I00;
    public Object I000;
    public Object I001oI;
    public Object I00I010l;
    public Object I00l0lo;

    public llI0(Map map) {
        AbstractC0280Uh.I0O(map, "initialState");
        this.I00 = new LinkedHashMap(map);
        this.I000 = new LinkedHashMap();
        this.I001oI = new LinkedHashMap();
        this.I00I010l = new LinkedHashMap();
        this.I00l0lo = new B1(this, 2);
    }

    public static final C1118ol I00I010l(llI0 lli0) {
        Object objI00l0lo;
        Context applicationContext = ((Context) lli0.I00).getApplicationContext();
        C0727hK c0727hK = C0727hK.I00;
        boolean z = false;
        boolean z2 = C0727hK.I0l1ol1I(applicationContext) != null;
        AbstractC0280Uh.I01ollo(applicationContext);
        boolean z3 = C0727hK.I00oOIl(applicationContext) == 12;
        C0524dK c0524dKI0111I = C0727hK.I0111I();
        boolean zI0O01I1o = C0727hK.I0O01I1o(applicationContext);
        try {
            PowerManager powerManager = (PowerManager) applicationContext.getSystemService(PowerManager.class);
            if (powerManager != null && powerManager.isIgnoringBatteryOptimizations(applicationContext.getPackageName())) {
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
        boolean zBooleanValue = ((Boolean) objI00l0lo).booleanValue();
        C0727hK c0727hK2 = C0727hK.I00;
        return new C1118ol(z2, z3, c0524dKI0111I.I000, zI0O01I1o, zBooleanValue, AbstractC1608yF.I1o(160, C0727hK.I0OolO()));
    }

    public static final String I00l0lo(llI0 lli0, String str, String str2, String str3, String str4) {
        Charset charset = I.I00;
        byte[] bytes = str4.getBytes(charset);
        AbstractC0280Uh.I0I1OIIo(bytes, "getBytes(...)");
        AbstractC0280Uh.I0O(str, "secret");
        AbstractC0280Uh.I0O(str2, "ts");
        AbstractC0280Uh.I0O(str3, "nonce");
        byte[] bytes2 = str.getBytes(charset);
        AbstractC0280Uh.I0I1OIIo(bytes2, "getBytes(...)");
        byte[] bytes3 = ("rk-enc-v1\n" + str2 + StringUtils.LF + str3).getBytes(charset);
        AbstractC0280Uh.I0I1OIIo(bytes3, "getBytes(...)");
        byte[] bArrI1OoO = AbstractC0826jJ.I1OoO(bytes2, bytes3);
        byte[] bArr = new byte[bytes.length];
        int i = 0;
        int i2 = 0;
        while (i < bytes.length) {
            byte[] bArrI1OoO2 = AbstractC0826jJ.I1OoO(bArrI1OoO, new byte[]{(byte) ((i2 >>> 24) & GF2Field.MASK), (byte) ((i2 >>> 16) & GF2Field.MASK), (byte) ((i2 >>> 8) & GF2Field.MASK), (byte) (i2 & GF2Field.MASK)});
            int iMin = Math.min(bArrI1OoO2.length, bytes.length - i);
            for (int i3 = 0; i3 < iMin; i3++) {
                int i4 = i + i3;
                bArr[i4] = (byte) (bytes[i4] ^ bArrI1OoO2[i3]);
            }
            i += iMin;
            i2++;
        }
        String strEncodeToString = Base64.encodeToString(bArr, 2);
        C0169Mi c0169Mi = (C0169Mi) lli0.I00l0lo;
        AbstractC0280Uh.I01ollo(strEncodeToString);
        return c0169Mi.I001oI(EncryptedEnvelope.Companion.serializer(), new EncryptedEnvelope("v1", strEncodeToString));
    }

    public static final String I00o(llI0 lli0, String str, String str2) {
        Charset charset = I.I00;
        byte[] bytes = str.getBytes(charset);
        AbstractC0280Uh.I0I1OIIo(bytes, "getBytes(...)");
        byte[] bytes2 = str2.getBytes(charset);
        AbstractC0280Uh.I0I1OIIo(bytes2, "getBytes(...)");
        byte[] bArrI1OoO = AbstractC0826jJ.I1OoO(bytes, bytes2);
        StringBuilder sb = new StringBuilder();
        sb.append((CharSequence) "");
        int i = 0;
        for (byte b : bArrI1OoO) {
            i++;
            if (i > 1) {
                sb.append((CharSequence) "");
            }
            sb.append((CharSequence) String.format("%02x", Arrays.copyOf(new Object[]{Byte.valueOf(b)}, 1)));
        }
        sb.append((CharSequence) "");
        return sb.toString();
    }

    public static final String I00oOIl(llI0 lli0) {
        byte[] bArr = new byte[12];
        ((SecureRandom) lli0.I00I010l).nextBytes(bArr);
        StringBuilder sb = new StringBuilder();
        sb.append((CharSequence) "");
        int i = 0;
        for (byte b : bArr) {
            i++;
            if (i > 1) {
                sb.append((CharSequence) "");
            }
            sb.append((CharSequence) String.format("%02x", Arrays.copyOf(new Object[]{Byte.valueOf(b)}, 1)));
        }
        sb.append((CharSequence) "");
        return sb.toString();
    }

    /* JADX WARN: Type inference failed for: r0v1, types: [java.lang.Object, o0.Xk] */
    @Override // o0.Vt
    public float I00() {
        return ((Number) this.I001oI.getValue()).floatValue();
    }

    @Override // o0.Vt
    public boolean I000() {
        ArrayList arrayList = (ArrayList) this.I00l0lo;
        int size = arrayList.size();
        for (int i = 0; i < size; i++) {
            if (((Ut) arrayList.get(i)).I00.I000()) {
                return true;
            }
        }
        return false;
    }

    /* JADX WARN: Type inference failed for: r0v1, types: [java.lang.Object, o0.Xk] */
    @Override // o0.Vt
    public float I001oI() {
        return ((Number) this.I00I010l.getValue()).floatValue();
    }

    /* JADX WARN: Code duplicated, block: B:25:0x0076  */
    public Bidi I0111I(int i) {
        Bidi bidi;
        Layout layout = (Layout) this.I00;
        ArrayList arrayList = (ArrayList) this.I000;
        ArrayList arrayList2 = (ArrayList) this.I001oI;
        boolean[] zArr = (boolean[]) this.I00I010l;
        if (zArr[i]) {
            return (Bidi) arrayList2.get(i);
        }
        int iIntValue = i == 0 ? 0 : ((Number) arrayList.get(i - 1)).intValue();
        int iIntValue2 = ((Number) arrayList.get(i)).intValue();
        int i2 = iIntValue2 - iIntValue;
        char[] cArr = (char[]) this.I00l0lo;
        if (cArr == null || cArr.length < i2) {
            cArr = new char[i2];
        }
        char[] cArr2 = cArr;
        TextUtils.getChars(layout.getText(), iIntValue, iIntValue2, cArr2, 0);
        if (Bidi.requiresBidi(cArr2, 0, i2)) {
            bidi = new Bidi(cArr2, 0, null, 0, i2, layout.getParagraphDirection(layout.getLineForOffset(I0OooI11(i))) == -1 ? 1 : 0);
            if (bidi.getRunCount() == 1) {
                bidi = null;
            }
        } else {
            bidi = null;
        }
        arrayList2.set(i, bidi);
        zArr[i] = true;
        if (bidi != null) {
            char[] cArr3 = (char[]) this.I00l0lo;
            cArr2 = cArr2 == cArr3 ? null : cArr3;
        }
        this.I00l0lo = cArr2;
        return bidi;
    }

    public C1689zx I01ollo() {
        Map mapUnmodifiableMap;
        C0291Vf c0291Vf = (C0291Vf) this.I00;
        if (c0291Vf == null) {
            throw new IllegalStateException("url == null");
        }
        String str = (String) this.I000;
        C0138Kd c0138KdI00l0lo = ((C0108Id) this.I001oI).I00l0lo();
        AbstractC1015mz abstractC1015mz = (AbstractC1015mz) this.I00I010l;
        LinkedHashMap linkedHashMap = (LinkedHashMap) this.I00l0lo;
        byte[] bArr = OK.I00;
        AbstractC0280Uh.I0O(linkedHashMap, "<this>");
        if (linkedHashMap.isEmpty()) {
            mapUnmodifiableMap = E8.I00I010l;
        } else {
            mapUnmodifiableMap = Collections.unmodifiableMap(new LinkedHashMap(linkedHashMap));
            AbstractC0280Uh.I0I1OIIo(mapUnmodifiableMap, "{\n    Collections.unmodi…(LinkedHashMap(this))\n  }");
        }
        return new C1689zx(c0291Vf, str, c0138KdI00l0lo, abstractC1015mz, mapUnmodifiableMap);
    }

    public InterfaceC1128ooIO I0I0OlIO(Type type, Annotation[] annotationArr) {
        Objects.requireNonNull(type, "returnType == null");
        Objects.requireNonNull(annotationArr, "annotations == null");
        List list = (List) this.I00l0lo;
        int iIndexOf = list.indexOf(null) + 1;
        int size = list.size();
        for (int i = iIndexOf; i < size; i++) {
            InterfaceC1128ooIO interfaceC1128ooIOI00 = ((ooII) list.get(i)).I00(type, annotationArr);
            if (interfaceC1128ooIOI00 != null) {
                return interfaceC1128ooIOI00;
            }
        }
        StringBuilder sb = new StringBuilder("Could not locate call adapter for ");
        sb.append(type);
        sb.append(".\n  Tried:");
        int size2 = list.size();
        while (iIndexOf < size2) {
            sb.append("\n   * ");
            sb.append(((ooII) list.get(iIndexOf)).getClass().getName());
            iIndexOf++;
        }
        throw new IllegalArgumentException(sb.toString());
    }

    /* JADX WARN: Code duplicated, block: B:7:0x0013  */
    public Object I0I1OIIo(String str, String str2, String str3, S3 s3) throws Throwable {
        C1178pl c1178pl;
        if (s3 instanceof C1178pl) {
            c1178pl = (C1178pl) s3;
            int i = c1178pl.I01ollo;
            if ((i & Integer.MIN_VALUE) != 0) {
                c1178pl.I01ollo = i - Integer.MIN_VALUE;
            } else {
                c1178pl = new C1178pl(this, s3);
            }
        } else {
            c1178pl = new C1178pl(this, s3);
        }
        Object objI11oIl = c1178pl.I00oOIl;
        H4 h4 = H4.I00I010l;
        int i2 = c1178pl.I01ollo;
        if (i2 == 0) {
            O0oolO.I0OolO(objI11oIl);
            B5 b5 = AbstractC1599y6.I00;
            ExecutorC1548x5 executorC1548x5 = ExecutorC1548x5.I00o;
            C1228ql c1228ql = new C1228ql(str, str2, str3, this, null);
            c1178pl.I01ollo = 1;
            objI11oIl = AbstractC0280Uh.I11oIl(executorC1548x5, c1228ql, c1178pl);
            if (objI11oIl == h4) {
                return h4;
            }
        } else {
            if (i2 != 1) {
                throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
            }
            O0oolO.I0OolO(objI11oIl);
        }
        return ((Dz) objI11oIl).I00I010l;
    }

    public Object I0O(Class cls) {
        if (!cls.isInterface()) {
            throw new IllegalArgumentException("API declarations must be interfaces.");
        }
        ArrayDeque arrayDeque = new ArrayDeque(1);
        arrayDeque.add(cls);
        while (!arrayDeque.isEmpty()) {
            Class cls2 = (Class) arrayDeque.removeFirst();
            if (cls2.getTypeParameters().length != 0) {
                StringBuilder sb = new StringBuilder("Type parameters are unsupported on ");
                sb.append(cls2.getName());
                if (cls2 != cls) {
                    sb.append(" which is an interface of ");
                    sb.append(cls.getName());
                }
                throw new IllegalArgumentException(sb.toString());
            }
            Collections.addAll(arrayDeque, cls2.getInterfaces());
        }
        return Proxy.newProxyInstance(cls.getClassLoader(), new Class[]{cls}, new Ez(this, cls));
    }

    public void I0O01I1o() {
        if (!((SB) this.I00I010l).I0l1oI0()) {
            throw new IllegalStateException("尚未配置旧 capi 登录密钥，请在 local.properties 填写 FEIFAN_LEGACY_AES_KEY / FEIFAN_LEGACY_SIGN_KEY / FEIFAN_LEGACY_SOCIAL_SALT 后重新编译");
        }
    }

    public float I0OOo01(int i, boolean z) {
        Layout layout = (Layout) this.I00;
        int lineEnd = layout.getLineEnd(layout.getLineForOffset(i));
        if (i > lineEnd) {
            i = lineEnd;
        }
        return z ? layout.getPrimaryHorizontal(i) : layout.getSecondaryHorizontal(i);
    }

    public float I0Oo0O(int i, boolean z, boolean z2) {
        int i2;
        int i3;
        Layout layout = (Layout) this.I00;
        if (!z2) {
            return I0OOo01(i, z);
        }
        int iI1I00ol = OIll.I1I00ol(layout, i, z2);
        int lineStart = layout.getLineStart(iI1I00ol);
        int lineEnd = layout.getLineEnd(iI1I00ol);
        if (i != lineStart && i != lineEnd) {
            return I0OOo01(i, z);
        }
        if (i == 0 || i == layout.getText().length()) {
            return I0OOo01(i, z);
        }
        int iI0OolO = I0OolO(i, z2);
        boolean z3 = layout.getParagraphDirection(layout.getLineForOffset(I0OooI11(iI0OolO))) == -1;
        int iI0l1ol1I = I0l1ol1I(lineEnd, lineStart);
        int iI0OooI11 = I0OooI11(iI0OolO);
        int i4 = lineStart - iI0OooI11;
        int i5 = iI0l1ol1I - iI0OooI11;
        Bidi bidiI0111I = I0111I(iI0OolO);
        Bidi bidiCreateLineBidi = bidiI0111I != null ? bidiI0111I.createLineBidi(i4, i5) : null;
        if (bidiCreateLineBidi == null || bidiCreateLineBidi.getRunCount() == 1) {
            boolean zIsRtlCharAt = layout.isRtlCharAt(lineStart);
            if (z || z3 == zIsRtlCharAt) {
                z3 = !z3;
            }
            return i == lineStart ? z3 : !z3 ? layout.getLineLeft(iI1I00ol) : layout.getLineRight(iI1I00ol);
        }
        int runCount = bidiCreateLineBidi.getRunCount();
        C1426uk[] c1426ukArr = new C1426uk[runCount];
        for (int i6 = 0; i6 < runCount; i6++) {
            c1426ukArr[i6] = new C1426uk(bidiCreateLineBidi.getRunStart(i6) + lineStart, bidiCreateLineBidi.getRunLimit(i6) + lineStart, bidiCreateLineBidi.getRunLevel(i6) % 2 == 1);
        }
        int runCount2 = bidiCreateLineBidi.getRunCount();
        byte[] bArr = new byte[runCount2];
        for (int i7 = 0; i7 < runCount2; i7++) {
            bArr[i7] = (byte) bidiCreateLineBidi.getRunLevel(i7);
        }
        Bidi.reorderVisually(bArr, 0, c1426ukArr, 0, runCount);
        if (i == lineStart) {
            int i8 = 0;
            while (true) {
                if (i8 >= runCount) {
                    i3 = -1;
                    break;
                }
                if (c1426ukArr[i8].I00 == i) {
                    i3 = i8;
                    break;
                }
                i8++;
            }
            boolean z4 = (z || z3 == c1426ukArr[i3].I001oI) ? !z3 : z3;
            if (i3 == 0 && z4) {
                return layout.getLineLeft(iI1I00ol);
            }
            if (i3 != runCount - 1 || z4) {
                return z4 ? layout.getPrimaryHorizontal(c1426ukArr[i3 - 1].I00) : layout.getPrimaryHorizontal(c1426ukArr[i3 + 1].I00);
            }
            return layout.getLineRight(iI1I00ol);
        }
        int iI0l1ol1I2 = i > iI0l1ol1I ? I0l1ol1I(i, lineStart) : i;
        int i9 = 0;
        while (true) {
            if (i9 >= runCount) {
                i2 = -1;
                break;
            }
            if (c1426ukArr[i9].I000 == iI0l1ol1I2) {
                i2 = i9;
                break;
            }
            i9++;
        }
        boolean z5 = (z || z3 == c1426ukArr[i2].I001oI) ? z3 : !z3;
        if (i2 == 0 && z5) {
            return layout.getLineLeft(iI1I00ol);
        }
        if (i2 != runCount - 1 || z5) {
            return z5 ? layout.getPrimaryHorizontal(c1426ukArr[i2 - 1].I000) : layout.getPrimaryHorizontal(c1426ukArr[i2 + 1].I000);
        }
        return layout.getLineRight(iI1I00ol);
    }

    public int I0OolO(int i, boolean z) {
        ArrayList arrayList = (ArrayList) this.I000;
        int iII11 = C0.II11(arrayList, Integer.valueOf(i));
        int i2 = iII11 < 0 ? -(iII11 + 1) : iII11 + 1;
        if (z && i2 > 0) {
            int i3 = i2 - 1;
            if (i == ((Number) arrayList.get(i3)).intValue()) {
                return i3;
            }
        }
        return i2;
    }

    public int I0OooI11(int i) {
        if (i == 0) {
            return 0;
        }
        return ((Number) ((ArrayList) this.I000).get(i - 1)).intValue();
    }

    public boolean I0l() {
        return !AbstractC1608yF.I1IIO1l(((KB) this.I001oI).I00I010l());
    }

    public boolean I0l0o() {
        return !AbstractC1608yF.I1IIO1l(((KB) this.I001oI).I0111I());
    }

    public void I0l1OIo0(String str, String str2) {
        AbstractC0280Uh.I0O(str2, "value");
        C0108Id c0108Id = (C0108Id) this.I001oI;
        c0108Id.getClass();
        OIll.I0l1ol1I(str);
        OIll.I0oIo(str2, str);
        c0108Id.I0OolO(str);
        c0108Id.I000(str, str2);
    }

    public boolean I0l1oI0() {
        KB kb = (KB) this.I001oI;
        return (AbstractC1608yF.I1IIO1l(kb.I00I010l()) && AbstractC1608yF.I1IIO1l(kb.I0111I())) ? false : true;
    }

    public int I0l1ol1I(int i, int i2) {
        while (i > i2) {
            char cCharAt = ((Layout) this.I00).getText().charAt(i - 1);
            if (cCharAt != ' ' && cCharAt != '\n' && cCharAt != 5760 && ((AbstractC0280Uh.I0OolO(cCharAt, 8192) < 0 || AbstractC0280Uh.I0OolO(cCharAt, 8202) > 0 || cCharAt == 8199) && cCharAt != 8287 && cCharAt != 12288)) {
                return i;
            }
            i--;
        }
        return i;
    }

    /* JADX WARN: Code duplicated, block: B:106:0x01d4  */
    /* JADX WARN: Code duplicated, block: B:109:0x01d9 A[DONT_INVERT] */
    /* JADX WARN: Code duplicated, block: B:110:0x01db A[Catch: all -> 0x026c, TRY_ENTER, TryCatch #0 {all -> 0x026c, blocks: (B:13:0x0030, B:36:0x00ce, B:38:0x00db, B:40:0x00df, B:43:0x00f7, B:45:0x0103, B:48:0x011f, B:50:0x012f, B:56:0x0153, B:59:0x0158, B:62:0x015e, B:65:0x0166, B:67:0x016c, B:71:0x0174, B:73:0x017c, B:75:0x0181, B:77:0x0186, B:79:0x018c, B:80:0x0190, B:83:0x0197, B:85:0x019d, B:88:0x01a4, B:91:0x01b2, B:93:0x01b8, B:120:0x0238, B:121:0x023d, B:102:0x01cb, B:110:0x01db, B:111:0x01e0, B:113:0x01f7, B:118:0x0201, B:119:0x0213, B:122:0x023e, B:55:0x014f, B:18:0x0041, B:20:0x0046, B:25:0x0071, B:29:0x007a, B:32:0x0080, B:123:0x0264, B:124:0x026b, B:52:0x013b), top: B:128:0x0028, inners: #1 }] */
    /* JADX WARN: Code duplicated, block: B:112:0x01f5  */
    /* JADX WARN: Code duplicated, block: B:118:0x0201 A[Catch: all -> 0x026c, TryCatch #0 {all -> 0x026c, blocks: (B:13:0x0030, B:36:0x00ce, B:38:0x00db, B:40:0x00df, B:43:0x00f7, B:45:0x0103, B:48:0x011f, B:50:0x012f, B:56:0x0153, B:59:0x0158, B:62:0x015e, B:65:0x0166, B:67:0x016c, B:71:0x0174, B:73:0x017c, B:75:0x0181, B:77:0x0186, B:79:0x018c, B:80:0x0190, B:83:0x0197, B:85:0x019d, B:88:0x01a4, B:91:0x01b2, B:93:0x01b8, B:120:0x0238, B:121:0x023d, B:102:0x01cb, B:110:0x01db, B:111:0x01e0, B:113:0x01f7, B:118:0x0201, B:119:0x0213, B:122:0x023e, B:55:0x014f, B:18:0x0041, B:20:0x0046, B:25:0x0071, B:29:0x007a, B:32:0x0080, B:123:0x0264, B:124:0x026b, B:52:0x013b), top: B:128:0x0028, inners: #1 }] */
    /* JADX WARN: Code duplicated, block: B:119:0x0213 A[Catch: all -> 0x026c, TryCatch #0 {all -> 0x026c, blocks: (B:13:0x0030, B:36:0x00ce, B:38:0x00db, B:40:0x00df, B:43:0x00f7, B:45:0x0103, B:48:0x011f, B:50:0x012f, B:56:0x0153, B:59:0x0158, B:62:0x015e, B:65:0x0166, B:67:0x016c, B:71:0x0174, B:73:0x017c, B:75:0x0181, B:77:0x0186, B:79:0x018c, B:80:0x0190, B:83:0x0197, B:85:0x019d, B:88:0x01a4, B:91:0x01b2, B:93:0x01b8, B:120:0x0238, B:121:0x023d, B:102:0x01cb, B:110:0x01db, B:111:0x01e0, B:113:0x01f7, B:118:0x0201, B:119:0x0213, B:122:0x023e, B:55:0x014f, B:18:0x0041, B:20:0x0046, B:25:0x0071, B:29:0x007a, B:32:0x0080, B:123:0x0264, B:124:0x026b, B:52:0x013b), top: B:128:0x0028, inners: #1 }] */
    /* JADX WARN: Code duplicated, block: B:8:0x001a  */
    /* JADX WARN: Instruction removed from duplicated block: B:118:0x0201, please report this as an issue */
    /* JADX WARN: Instruction removed from duplicated block: B:119:0x0213, please report this as an issue */
    public Object I0looI(String str, String str2, boolean z, S3 s3) {
        ll1Io ll1io;
        String string;
        llI0 lli0;
        Object objI00l0lo;
        CapiQuickLoginResult capiQuickLoginResult;
        String token;
        boolean z2;
        String str3;
        Object num;
        Integer numI10IOl;
        if (s3 instanceof ll1Io) {
            ll1io = (ll1Io) s3;
            int i = ll1io.I0I1OIIo;
            if ((i & Integer.MIN_VALUE) != 0) {
                ll1io.I0I1OIIo = i - Integer.MIN_VALUE;
            } else {
                ll1io = new ll1Io(this, s3);
            }
        } else {
            ll1io = new ll1Io(this, s3);
        }
        ll1Io ll1io2 = ll1io;
        Object objQuickLoginByVcodeV3 = ll1io2.I01ollo;
        H4 h4 = H4.I00I010l;
        int i2 = ll1io2.I0I1OIIo;
        int iIntValue = -1;
        boolean z3 = true;
        try {
            if (i2 == 0) {
                O0oolO.I0OolO(objQuickLoginByVcodeV3);
                I0O01I1o();
                if (!z) {
                    throw new TspApiException(-1, "请勾选最新协议");
                }
                string = AbstractC1608yF.I1ol1(str).toString();
                String strI00oOIl = ((KB) this.I001oI).I00oOIl();
                SecureRandom secureRandom = C0452c.I00;
                String strI000 = C0452c.I000(string, ((SB) this.I00I010l).I0l());
                String str4 = Build.BRAND;
                String str5 = str4 == null ? "Android" : str4;
                String str6 = Build.MODEL;
                String str7 = str6 == null ? "Android" : str6;
                String str8 = Build.VERSION.RELEASE;
                if (str8 == null) {
                    str8 = "14";
                }
                String strI001oI = ((C0169Mi) this.I00l0lo).I001oI(CapiQuickLoginDataPayload.Companion.serializer(), new CapiQuickLoginDataPayload((String) null, (String) null, (String) null, strI00oOIl, str5, str7, str8, strI000, "", (String) null, (String) null, (String) null, strI00oOIl, AbstractC1608yF.I1ol1(str2).toString(), 3591, (AbstractC0916l5) null));
                String strValueOf = String.valueOf(System.currentTimeMillis());
                CapiApiService capiApiService = (CapiApiService) this.I000;
                ll1io2.I00oOIl = this;
                ll1io2.I0111I = string;
                ll1io2.I0I1OIIo = 1;
                objQuickLoginByVcodeV3 = capiApiService.quickLoginByVcodeV3(string, "4", strI001oI, "4", strValueOf, ll1io2);
                if (objQuickLoginByVcodeV3 == h4) {
                    return h4;
                }
                lli0 = this;
            } else {
                if (i2 != 1) {
                    throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
                }
                String str9 = ll1io2.I0111I;
                lli0 = ll1io2.I00oOIl;
                O0oolO.I0OolO(objQuickLoginByVcodeV3);
                string = str9;
            }
            kotlinx.serialization.json.I001oI i001oI = (kotlinx.serialization.json.I001oI) objQuickLoginByVcodeV3;
            Object obj = i001oI.get("err_resp");
            kotlinx.serialization.json.I001oI i001oI2 = obj instanceof kotlinx.serialization.json.I001oI ? (kotlinx.serialization.json.I001oI) obj : null;
            String strI10l1 = OIll.I10l1(i001oI, "err_code", "errCode", "errorCode", "code", "resultCode", "respCode");
            String strI10l2 = strI10l1;
            if (strI10l1 == null) {
                strI10l2 = i001oI2 != null ? OIll.I10l1(i001oI2, "code") : null;
            }
            String strI10l3 = OIll.I10l1(i001oI, "err_message", "err_msg", "errMessage", "errMsg", "errorMsg", "message", "msg", "respMsg");
            if (strI10l3 == null) {
                strI10l3 = i001oI2 != null ? OIll.I10l1(i001oI2, "msg", "desc", "message") : null;
            }
            kotlinx.serialization.json.I000 i000 = (kotlinx.serialization.json.I000) i001oI.get("data");
            if (i000 instanceof kotlinx.serialization.json.I001oI) {
                try {
                    objI00l0lo = (CapiQuickLoginResult) ((C0169Mi) lli0.I00l0lo).I00(CapiQuickLoginResult.Companion.serializer(), i000);
                } catch (Throwable th) {
                    objI00l0lo = O0oolO.I00l0lo(th);
                }
                if (objI00l0lo instanceof Cz) {
                    objI00l0lo = null;
                }
                capiQuickLoginResult = (CapiQuickLoginResult) objI00l0lo;
            } else {
                capiQuickLoginResult = null;
            }
            CapiLoginUserData loginData = capiQuickLoginResult != null ? capiQuickLoginResult.getLoginData() : null;
            if (loginData == null || (token = loginData.getToken()) == null || AbstractC1608yF.I1IIO1l(token)) {
                token = null;
            }
            Set setKeySet = i001oI.I00I010l.keySet();
            if (capiQuickLoginResult != null) {
                capiQuickLoginResult.getPass();
            }
            if (capiQuickLoginResult != null) {
                capiQuickLoginResult.isDulp();
            }
            String mvCode = capiQuickLoginResult != null ? capiQuickLoginResult.getMvCode() : null;
            if (mvCode != null) {
                AbstractC1608yF.I1IIO1l(mvCode);
            }
            Objects.toString(setKeySet);
            if (token != null) {
                ((KB) lli0.I001oI).I0O(token, loginData.getUserId(), string, loginData.getMobile());
                return new LoginInfo((String) null, (String) null, (String) null, token, (String) null, loginData.getUserId(), loginData.getMobile(), (String) null, 151, (AbstractC0916l5) null);
            }
            if (strI10l2 != null && (numI10IOl = FF.I10IOl(strI10l2)) != null) {
                iIntValue = numI10IOl.intValue();
            }
            if (capiQuickLoginResult != null ? AbstractC0280Uh.I00oOIl(capiQuickLoginResult.isDulp(), Boolean.FALSE) : false) {
                String mvCode2 = capiQuickLoginResult.getMvCode();
                if (mvCode2 == null || AbstractC1608yF.I1IIO1l(mvCode2)) {
                    if (strI10l3 != null) {
                        z2 = true;
                    } else {
                        z2 = true;
                    }
                    num = strI10l2;
                    if (z2) {
                        if (strI10l2 != null) {
                            z3 = false;
                        }
                        if (z3) {
                            str3 = "短信登录失败 (keys=" + B0.IO1I(i001oI.I00I010l.keySet(), ",", null, null, null, 62) + ")";
                        } else {
                            str3 = "[code=" + strI10l2 + "] 短信登录失败";
                        }
                    } else {
                        if (strI10l2 == null) {
                            num = new Integer(iIntValue);
                        }
                        str3 = "[code=" + num + "] " + strI10l3;
                    }
                } else {
                    str3 = "该手机号尚未注册（首次登录，服务端返回 mv_code）；当前客户端只支持已注册账号登录。";
                }
            } else {
                if (strI10l3 != null || AbstractC1608yF.I1IIO1l(strI10l3)) {
                    z2 = true;
                } else {
                    z2 = false;
                }
                num = strI10l2;
                if (z2) {
                    if (strI10l2 == null) {
                        num = new Integer(iIntValue);
                    }
                    str3 = "[code=" + num + "] " + strI10l3;
                } else {
                    if (strI10l2 != null && !AbstractC1608yF.I1IIO1l(strI10l2)) {
                        z3 = false;
                    }
                    if (z3) {
                        str3 = "[code=" + strI10l2 + "] 短信登录失败";
                    } else {
                        str3 = "短信登录失败 (keys=" + B0.IO1I(i001oI.I00I010l.keySet(), ",", null, null, null, 62) + ")";
                    }
                }
            }
            throw new TspApiException(iIntValue, str3);
        } catch (Throwable th2) {
            return O0oolO.I00l0lo(th2);
        }
    }

    public void I0oIIIl0(String str, AbstractC1015mz abstractC1015mz) {
        AbstractC0280Uh.I0O(str, "method");
        if (str.length() <= 0) {
            throw new IllegalArgumentException("method.isEmpty() == true");
        }
        if (abstractC1015mz == null) {
            if (str.equals("POST") || str.equals("PUT") || str.equals("PATCH") || str.equals("PROPPATCH") || str.equals("REPORT")) {
                throw new IllegalArgumentException(P0.I0oo1o("method ", str, " must have a request body.").toString());
            }
        } else if (!AbstractC1284rs.I0oIo(str)) {
            throw new IllegalArgumentException(P0.I0oo1o("method ", str, " must not have a request body.").toString());
        }
        this.I000 = str;
        this.I00I010l = abstractC1015mz;
    }

    public void I0oIo(C0964lz c0964lz) {
        I0oIIIl0("POST", c0964lz);
    }

    /* JADX WARN: Code duplicated, block: B:7:0x0015  */
    public Object I0oOo00(String str, String str2, String str3, String str4, S3 s3) throws Throwable {
        C1327sl c1327sl;
        if (s3 instanceof C1327sl) {
            c1327sl = (C1327sl) s3;
            int i = c1327sl.I01ollo;
            if ((i & Integer.MIN_VALUE) != 0) {
                c1327sl.I01ollo = i - Integer.MIN_VALUE;
            } else {
                c1327sl = new C1327sl(this, s3);
            }
        } else {
            c1327sl = new C1327sl(this, s3);
        }
        Object objI11oIl = c1327sl.I00oOIl;
        H4 h4 = H4.I00I010l;
        int i2 = c1327sl.I01ollo;
        if (i2 == 0) {
            O0oolO.I0OolO(objI11oIl);
            B5 b5 = AbstractC1599y6.I00;
            ExecutorC1548x5 executorC1548x5 = ExecutorC1548x5.I00o;
            C1377tl c1377tl = new C1377tl(str, this, str2, str3, str4, null);
            c1327sl.I01ollo = 1;
            objI11oIl = AbstractC0280Uh.I11oIl(executorC1548x5, c1377tl, c1327sl);
            if (objI11oIl == h4) {
                return h4;
            }
        } else {
            if (i2 != 1) {
                throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
            }
            O0oolO.I0OolO(objI11oIl);
        }
        return ((Dz) objI11oIl).I00I010l;
    }

    public V3 I0ol0(Type type, Annotation[] annotationArr, Annotation[] annotationArr2) {
        Objects.requireNonNull(type, "type == null");
        Objects.requireNonNull(annotationArr2, "methodAnnotations == null");
        List list = (List) this.I00I010l;
        int iIndexOf = list.indexOf(null) + 1;
        int size = list.size();
        for (int i = iIndexOf; i < size; i++) {
            V3 v3I00 = ((U3) list.get(i)).I00(type, annotationArr, annotationArr2, this);
            if (v3I00 != null) {
                return v3I00;
            }
        }
        StringBuilder sb = new StringBuilder("Could not locate RequestBody converter for ");
        sb.append(type);
        sb.append(".\n  Tried:");
        int size2 = list.size();
        while (iIndexOf < size2) {
            sb.append("\n   * ");
            sb.append(((U3) list.get(iIndexOf)).getClass().getName());
            iIndexOf++;
        }
        throw new IllegalArgumentException(sb.toString());
    }

    /* JADX WARN: Code duplicated, block: B:8:0x001a  */
    public Object I0oo1o(String str, String str2, S3 s3) {
        ll1llo ll1lloVar;
        Boolean boolValueOf;
        String strI000;
        Integer numI10IOl;
        String strI001;
        if (s3 instanceof ll1llo) {
            ll1lloVar = (ll1llo) s3;
            int i = ll1lloVar.I01ollo;
            if ((i & Integer.MIN_VALUE) != 0) {
                ll1lloVar.I01ollo = i - Integer.MIN_VALUE;
            } else {
                ll1lloVar = new ll1llo(this, s3);
            }
        } else {
            ll1lloVar = new ll1llo(this, s3);
        }
        ll1llo ll1lloVar2 = ll1lloVar;
        Object objGraphicVerificationV2 = ll1lloVar2.I00oOIl;
        H4 h4 = H4.I00I010l;
        int i2 = ll1lloVar2.I01ollo;
        int iIntValue = -1;
        try {
            if (i2 == 0) {
                O0oolO.I0OolO(objGraphicVerificationV2);
                I0O01I1o();
                String string = AbstractC1608yF.I1ol1(str).toString();
                if (string.length() < 11) {
                    throw new TspApiException(-1, "请输入正确的 11 位手机号");
                }
                if (AbstractC1608yF.I1IIO1l(str2)) {
                    throw new TspApiException(-1, "请先完成安全滑块验证");
                }
                SecureRandom secureRandom = C0452c.I00;
                String strI001oI = ((C0169Mi) this.I00l0lo).I001oI(CapiGetVCodePayload.Companion.serializer(), new CapiGetVCodePayload((String) null, C0452c.I000(string, ((SB) this.I00I010l).I0l()), AbstractC1608yF.I1ol1(str2).toString(), 1, (AbstractC0916l5) null));
                String strValueOf = String.valueOf(System.currentTimeMillis());
                CapiApiService capiApiService = (CapiApiService) this.I000;
                ll1lloVar2.I01ollo = 1;
                objGraphicVerificationV2 = capiApiService.graphicVerificationV2(string, "4", strI001oI, "4", strValueOf, ll1lloVar2);
                if (objGraphicVerificationV2 == h4) {
                    return h4;
                }
            } else {
                if (i2 != 1) {
                    throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
                }
                O0oolO.I0OolO(objGraphicVerificationV2);
            }
            kotlinx.serialization.json.I001oI i001oI = (kotlinx.serialization.json.I001oI) objGraphicVerificationV2;
            Object obj = i001oI.get("err_resp");
            kotlinx.serialization.json.I001oI i001oI2 = obj instanceof kotlinx.serialization.json.I001oI ? (kotlinx.serialization.json.I001oI) obj : null;
            String strI10l1 = OIll.I10l1(i001oI, "err_code", "errCode", "errorCode", "code", "resultCode", "respCode");
            if (strI10l1 == null) {
                strI10l1 = i001oI2 != null ? OIll.I10l1(i001oI2, "code") : null;
            }
            String strI10l2 = OIll.I10l1(i001oI, "err_message", "err_msg", "errMessage", "errMsg", "errorMsg", "message", "msg", "respMsg");
            if (strI10l2 == null) {
                strI10l2 = i001oI2 != null ? OIll.I10l1(i001oI2, "msg", "desc", "message") : null;
            }
            Object obj2 = i001oI.get("data");
            kotlinx.serialization.json.I001oI i001oI3 = obj2 instanceof kotlinx.serialization.json.I001oI ? (kotlinx.serialization.json.I001oI) obj2 : null;
            kotlinx.serialization.json.I000 i000 = i001oI3 != null ? (kotlinx.serialization.json.I000) i001oI3.get("isSend") : null;
            kotlinx.serialization.json.I00I010l i00I010l = i000 instanceof kotlinx.serialization.json.I00I010l ? (kotlinx.serialization.json.I00I010l) i000 : null;
            if (i00I010l == null || (strI001 = AbstractC0073Fi.I000(i00I010l)) == null) {
                kotlinx.serialization.json.I000 i001 = i001oI3 != null ? (kotlinx.serialization.json.I000) i001oI3.get("send") : null;
                kotlinx.serialization.json.I00I010l i00I010l2 = i001 instanceof kotlinx.serialization.json.I00I010l ? (kotlinx.serialization.json.I00I010l) i001 : null;
                boolValueOf = (i00I010l2 == null || (strI000 = AbstractC0073Fi.I000(i00I010l2)) == null) ? null : Boolean.valueOf(strI000.equalsIgnoreCase(BooleanUtils.TRUE));
            } else {
                boolValueOf = Boolean.valueOf(strI001.equalsIgnoreCase(BooleanUtils.TRUE));
            }
            String strI10l3 = i001oI3 != null ? OIll.I10l1(i001oI3, "errMsg", "err_msg", "msg", "message") : null;
            Objects.toString(i001oI.I00I010l.keySet());
            if (i001oI2 == null && !AbstractC0280Uh.I00oOIl(boolValueOf, Boolean.FALSE)) {
                return C1097oK.I00;
            }
            if (strI10l3 != null) {
                strI10l2 = strI10l3;
            } else if (strI10l2 == null) {
                strI10l2 = "发送验证码失败 (code=" + (strI10l1 == null ? new Integer(-1) : strI10l1) + ")";
            }
            if (strI10l1 != null && (numI10IOl = FF.I10IOl(strI10l1)) != null) {
                iIntValue = numI10IOl.intValue();
            }
            throw new TspApiException(iIntValue, strI10l2);
        } catch (Throwable th) {
            return O0oolO.I00l0lo(th);
        }
    }

    public V3 I0ooI(Type type, Annotation[] annotationArr) {
        Objects.requireNonNull(type, "type == null");
        Objects.requireNonNull(annotationArr, "annotations == null");
        List list = (List) this.I00I010l;
        int iIndexOf = list.indexOf(null) + 1;
        int size = list.size();
        for (int i = iIndexOf; i < size; i++) {
            V3 v3I000 = ((U3) list.get(i)).I000(type, annotationArr, this);
            if (v3I000 != null) {
                return v3I000;
            }
        }
        StringBuilder sb = new StringBuilder("Could not locate ResponseBody converter for ");
        sb.append(type);
        sb.append(".\n  Tried:");
        int size2 = list.size();
        while (iIndexOf < size2) {
            sb.append("\n   * ");
            sb.append(((U3) list.get(iIndexOf)).getClass().getName());
            iIndexOf++;
        }
        throw new IllegalArgumentException(sb.toString());
    }

    public void I10(Object obj, String str) {
        AbstractC0280Uh.I0O(str, "key");
        ((LinkedHashMap) this.I00).put(str, obj);
        InterfaceC1632yq interfaceC1632yq = (InterfaceC1632yq) ((LinkedHashMap) this.I001oI).get(str);
        if (interfaceC1632yq != null) {
            ((C0468cF) interfaceC1632yq).I01ollo(obj);
        }
        InterfaceC1632yq interfaceC1632yq2 = (InterfaceC1632yq) ((LinkedHashMap) this.I00I010l).get(str);
        if (interfaceC1632yq2 != null) {
            ((C0468cF) interfaceC1632yq2).I01ollo(obj);
        }
    }

    public void I101oO(Type type, Annotation[] annotationArr) {
        Objects.requireNonNull(type, "type == null");
        List list = (List) this.I00I010l;
        int size = list.size();
        for (int i = 0; i < size; i++) {
            ((U3) list.get(i)).getClass();
        }
    }

    /* JADX WARN: Code duplicated, block: B:7:0x0013  */
    public Object I10I101(String str, S3 s3) throws Throwable {
        C1427ul c1427ul;
        if (s3 instanceof C1427ul) {
            c1427ul = (C1427ul) s3;
            int i = c1427ul.I01ollo;
            if ((i & Integer.MIN_VALUE) != 0) {
                c1427ul.I01ollo = i - Integer.MIN_VALUE;
            } else {
                c1427ul = new C1427ul(this, s3);
            }
        } else {
            c1427ul = new C1427ul(this, s3);
        }
        Object objI11oIl = c1427ul.I00oOIl;
        H4 h4 = H4.I00I010l;
        int i2 = c1427ul.I01ollo;
        int i3 = 1;
        if (i2 == 0) {
            O0oolO.I0OolO(objI11oIl);
            B5 b5 = AbstractC1599y6.I00;
            ExecutorC1548x5 executorC1548x5 = ExecutorC1548x5.I00o;
            C1277rl c1277rl = new C1277rl(str, this, null, i3);
            c1427ul.I01ollo = 1;
            objI11oIl = AbstractC0280Uh.I11oIl(executorC1548x5, c1277rl, c1427ul);
            if (objI11oIl == h4) {
                return h4;
            }
        } else {
            if (i2 != 1) {
                throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
            }
            O0oolO.I0OolO(objI11oIl);
        }
        return ((Dz) objI11oIl).I00I010l;
    }

    /* JADX WARN: Code duplicated, block: B:7:0x0019  */
    /* JADX WARN: Code duplicated, block: B:83:0x0166 A[Catch: all -> 0x01ba, TryCatch #1 {all -> 0x01ba, blocks: (B:12:0x002c, B:22:0x005d, B:24:0x006a, B:26:0x006e, B:29:0x0086, B:31:0x0092, B:34:0x00ae, B:36:0x00be, B:38:0x00c8, B:46:0x00e6, B:49:0x00eb, B:52:0x00f1, B:54:0x00f7, B:58:0x00ff, B:60:0x0107, B:63:0x010f, B:64:0x0113, B:67:0x011a, B:69:0x0120, B:72:0x0128, B:76:0x0131, B:77:0x0136, B:84:0x018b, B:85:0x0190, B:79:0x014d, B:82:0x0154, B:83:0x0166, B:86:0x0191, B:88:0x019b, B:92:0x01ae, B:45:0x00e2, B:17:0x003b, B:19:0x0048, B:93:0x01b2, B:94:0x01b9, B:42:0x00ce), top: B:100:0x0026, inners: #0 }] */
    /* JADX WARN: Instruction removed from duplicated block: B:83:0x0166, please report this as an issue */
    public Serializable I10IOl(S3 s3) {
        ll1oo ll1ooVar;
        Object objI00l0lo;
        CapiTokenSwapResult capiTokenSwapResult;
        String zoneToken;
        String str;
        Integer numI10IOl;
        KB kb = (KB) this.I001oI;
        if (s3 instanceof ll1oo) {
            ll1ooVar = (ll1oo) s3;
            int i = ll1ooVar.I0I0OlIO;
            if ((i & Integer.MIN_VALUE) != 0) {
                ll1ooVar.I0I0OlIO = i - Integer.MIN_VALUE;
            } else {
                ll1ooVar = new ll1oo(this, s3);
            }
        } else {
            ll1ooVar = new ll1oo(this, s3);
        }
        Object objSwapToken = ll1ooVar.I0111I;
        H4 h4 = H4.I00I010l;
        int i2 = ll1ooVar.I0I0OlIO;
        int iIntValue = -1;
        try {
            if (i2 == 0) {
                O0oolO.I0OolO(objSwapToken);
                I0O01I1o();
                if (AbstractC1608yF.I1IIO1l(kb.I00I010l())) {
                    throw new TspApiException(-1, "未登录旧 capi，无法换取 TSP token");
                }
                String strI00oOIl = kb.I00oOIl();
                CapiApiService capiApiService = (CapiApiService) this.I000;
                ll1ooVar.I00oOIl = this;
                ll1ooVar.I0I0OlIO = 1;
                objSwapToken = capiApiService.swapToken("2", strI00oOIl, ll1ooVar);
                if (objSwapToken == h4) {
                    return h4;
                }
            } else {
                if (i2 != 1) {
                    throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
                }
                this = ll1ooVar.I00oOIl;
                O0oolO.I0OolO(objSwapToken);
            }
            kotlinx.serialization.json.I001oI i001oI = (kotlinx.serialization.json.I001oI) objSwapToken;
            Object obj = i001oI.get("err_resp");
            kotlinx.serialization.json.I001oI i001oI2 = obj instanceof kotlinx.serialization.json.I001oI ? (kotlinx.serialization.json.I001oI) obj : null;
            String strI10l1 = OIll.I10l1(i001oI, "err_code", "errCode", "errorCode", "code", "resultCode", "respCode");
            String strI10l2 = strI10l1;
            if (strI10l1 == null) {
                strI10l2 = i001oI2 != null ? OIll.I10l1(i001oI2, "code") : null;
            }
            String strI10l3 = OIll.I10l1(i001oI, "err_message", "err_msg", "errMessage", "errMsg", "errorMsg", "message", "msg", "respMsg");
            if (strI10l3 == null) {
                strI10l3 = i001oI2 != null ? OIll.I10l1(i001oI2, "msg", "desc", "message") : null;
            }
            Object obj2 = i001oI.get("data");
            kotlinx.serialization.json.I001oI i001oI3 = obj2 instanceof kotlinx.serialization.json.I001oI ? (kotlinx.serialization.json.I001oI) obj2 : null;
            if (i001oI3 != null) {
                try {
                    objI00l0lo = (CapiTokenSwapResult) ((C0169Mi) this.I00l0lo).I00(CapiTokenSwapResult.Companion.serializer(), i001oI3);
                } catch (Throwable th) {
                    objI00l0lo = O0oolO.I00l0lo(th);
                }
                if (objI00l0lo instanceof Cz) {
                    objI00l0lo = null;
                }
                capiTokenSwapResult = (CapiTokenSwapResult) objI00l0lo;
            } else {
                capiTokenSwapResult = null;
            }
            if (capiTokenSwapResult == null || (zoneToken = capiTokenSwapResult.getZoneToken()) == null || AbstractC1608yF.I1IIO1l(zoneToken)) {
                zoneToken = null;
            }
            Set setKeySet = i001oI.I00I010l.keySet();
            String swapToken = capiTokenSwapResult != null ? capiTokenSwapResult.getSwapToken() : null;
            if (swapToken != null) {
                AbstractC1608yF.I1IIO1l(swapToken);
            }
            Objects.toString(setKeySet);
            if (zoneToken != null) {
                KB kb2 = (KB) this.I001oI;
                String zoneUserId = capiTokenSwapResult.getZoneUserId();
                if (zoneUserId == null) {
                    String string = ((KB) this.I001oI).I000.getString("user_id", "");
                    zoneUserId = string == null ? "" : string;
                }
                kb2.I0O01I1o(zoneToken, null, zoneUserId, null);
                return zoneToken;
            }
            if (strI10l2 != null && (numI10IOl = FF.I10IOl(strI10l2)) != null) {
                iIntValue = numI10IOl.intValue();
            }
            if (strI10l3 != null) {
                Object num = strI10l2;
                if (!AbstractC1608yF.I1IIO1l(strI10l3)) {
                    if (strI10l2 == null) {
                        num = new Integer(iIntValue);
                    }
                    str = "[code=" + num + "] " + strI10l3;
                } else if (strI10l2 != null || AbstractC1608yF.I1IIO1l(strI10l2)) {
                    str = "换取 Zone/TSP token 失败 (keys=" + B0.IO1I(i001oI.I00I010l.keySet(), ",", null, null, null, 62) + ")";
                } else {
                    str = "[code=" + strI10l2 + "] 换取 Zone/TSP token 失败";
                }
            } else if (strI10l2 != null) {
                str = "换取 Zone/TSP token 失败 (keys=" + B0.IO1I(i001oI.I00I010l.keySet(), ",", null, null, null, 62) + ")";
            } else {
                str = "换取 Zone/TSP token 失败 (keys=" + B0.IO1I(i001oI.I00I010l.keySet(), ",", null, null, null, 62) + ")";
            }
            throw new TspApiException(iIntValue, str);
        } catch (Throwable th2) {
            return O0oolO.I00l0lo(th2);
        }
    }

    public void I10Iloo(Class cls, Object obj) {
        AbstractC0280Uh.I0O(cls, "type");
        if (obj == null) {
            ((LinkedHashMap) this.I00l0lo).remove(cls);
            return;
        }
        if (((LinkedHashMap) this.I00l0lo).isEmpty()) {
            this.I00l0lo = new LinkedHashMap();
        }
        LinkedHashMap linkedHashMap = (LinkedHashMap) this.I00l0lo;
        Object objCast = cls.cast(obj);
        AbstractC0280Uh.I01ollo(objCast);
        linkedHashMap.put(cls, objCast);
    }

    /* JADX WARN: Code duplicated, block: B:7:0x0013  */
    public Object I10OII(String str, String str2, S3 s3) throws Throwable {
        C1477vl c1477vl;
        if (s3 instanceof C1477vl) {
            c1477vl = (C1477vl) s3;
            int i = c1477vl.I01ollo;
            if ((i & Integer.MIN_VALUE) != 0) {
                c1477vl.I01ollo = i - Integer.MIN_VALUE;
            } else {
                c1477vl = new C1477vl(this, s3);
            }
        } else {
            c1477vl = new C1477vl(this, s3);
        }
        Object objI11oIl = c1477vl.I00oOIl;
        H4 h4 = H4.I00I010l;
        int i2 = c1477vl.I01ollo;
        if (i2 == 0) {
            O0oolO.I0OolO(objI11oIl);
            B5 b5 = AbstractC1599y6.I00;
            ExecutorC1548x5 executorC1548x5 = ExecutorC1548x5.I00o;
            C1021n4 c1021n4 = new C1021n4(this, str, str2, (R3) null, 2);
            c1477vl.I01ollo = 1;
            objI11oIl = AbstractC0280Uh.I11oIl(executorC1548x5, c1021n4, c1477vl);
            if (objI11oIl == h4) {
                return h4;
            }
        } else {
            if (i2 != 1) {
                throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
            }
            O0oolO.I0OolO(objI11oIl);
        }
        return ((Dz) objI11oIl).I00I010l;
    }

    public void I10l1(String str) {
        AbstractC0280Uh.I0O(str, "url");
        if (FF.I10I101(str, "ws:", true)) {
            String strSubstring = str.substring(3);
            AbstractC0280Uh.I0I1OIIo(strSubstring, "this as java.lang.String).substring(startIndex)");
            str = "http:".concat(strSubstring);
        } else if (FF.I10I101(str, "wss:", true)) {
            String strSubstring2 = str.substring(4);
            AbstractC0280Uh.I0I1OIIo(strSubstring2, "this as java.lang.String).substring(startIndex)");
            str = "https:".concat(strSubstring2);
        }
        AbstractC0280Uh.I0O(str, "<this>");
        C0278Uf c0278Uf = new C0278Uf();
        c0278Uf.I00I010l(null, str);
        this.I00 = c0278Uf.I00();
    }

    public llI0(lIO1 lio1, C0674gI c0674gI, List list, Y5 y5, InterfaceC0530dc interfaceC0530dc) {
        int i;
        String strSubstring;
        lIO1 lio2 = lio1;
        C0674gI c0674gI2 = c0674gI;
        this.I00 = lio2;
        this.I000 = list;
        EnumC0438bl enumC0438bl = EnumC0438bl.I00l0lo;
        this.I001oI = AbstractC0643fo.I0ol0(enumC0438bl, new Pp(this, 1));
        this.I00I010l = AbstractC0643fo.I0ol0(enumC0438bl, new Pp(this, 0));
        Xt xt = c0674gI2.I000;
        lIO1 lio3 = lIOIoI.I00;
        ArrayList arrayList = lio2.I00oOIl;
        String str = lio2.I00l0lo;
        D8 d8 = D8.I00I010l;
        List listIOOo = arrayList != null ? B0.IOOo(arrayList, new C0553e(7)) : d8;
        ArrayList arrayList2 = new ArrayList();
        lOIo loio = new lOIo();
        int size = listIOOo.size();
        int i2 = 0;
        int i3 = 0;
        while (i2 < size) {
            lIO lio = (lIO) listIOOo.get(i2);
            Xt xtI00 = xt.I00((Xt) lio.I00);
            int i4 = lio.I000;
            int i5 = lio.I001oI;
            if (i4 > i5) {
                AbstractC0214Pg.I00("Reversed range is not supported");
            }
            while (i3 < i4 && !loio.isEmpty()) {
                lIO lio4 = (lIO) loio.last();
                listIOOo = listIOOo;
                int i6 = lio4.I001oI;
                d8 = d8;
                Object obj = lio4.I00;
                if (i4 < i6) {
                    arrayList2.add(new lIO(i3, i4, obj));
                    i3 = i4;
                } else {
                    int i7 = size;
                    arrayList2.add(new lIO(i3, i6, obj));
                    i3 = lio4.I001oI;
                    while (!loio.isEmpty() && i3 == ((lIO) loio.last()).I001oI) {
                        loio.removeLast();
                    }
                    size = i7;
                }
            }
            List list2 = listIOOo;
            D8 d9 = d8;
            int i8 = size;
            if (i3 < i4) {
                arrayList2.add(new lIO(i3, i4, xt));
                i3 = i4;
            }
            lIO lio5 = (lIO) (loio.isEmpty() ? null : loio.I00l0lo[loio.I0O01I1o(C0.II1O1(loio) + loio.I00I010l)]);
            if (lio5 != null) {
                int i9 = lio5.I001oI;
                Object obj2 = lio5.I00;
                int i10 = lio5.I000;
                if (i10 == i4 && i9 == i5) {
                    loio.removeLast();
                    loio.addLast(new lIO(i4, i5, ((Xt) obj2).I00(xtI00)));
                } else if (i10 == i9) {
                    arrayList2.add(new lIO(i10, i9, obj2));
                    loio.removeLast();
                    loio.addLast(new lIO(i4, i5, xtI00));
                } else if (i9 >= i5) {
                    loio.addLast(new lIO(i4, i5, ((Xt) obj2).I00(xtI00)));
                } else {
                    throw new IllegalArgumentException();
                }
            } else {
                loio.addLast(new lIO(i4, i5, xtI00));
            }
            i2++;
            listIOOo = list2;
            d8 = d9;
            size = i8;
        }
        D8 d10 = d8;
        while (i3 <= str.length() && !loio.isEmpty()) {
            lIO lio6 = (lIO) loio.last();
            Object obj3 = lio6.I00;
            int i11 = lio6.I001oI;
            arrayList2.add(new lIO(i3, i11, obj3));
            while (!loio.isEmpty() && i11 == ((lIO) loio.last()).I001oI) {
                loio.removeLast();
            }
            i3 = i11;
        }
        if (i3 < str.length()) {
            arrayList2.add(new lIO(i3, str.length(), xt));
        }
        if (arrayList2.isEmpty()) {
            i = 0;
            arrayList2.add(new lIO(0, 0, xt));
        } else {
            i = 0;
        }
        ArrayList arrayList3 = new ArrayList(arrayList2.size());
        int size2 = arrayList2.size();
        int i12 = i;
        while (i12 < size2) {
            lIO lio7 = (lIO) arrayList2.get(i12);
            int i13 = lio7.I000;
            int i14 = lio7.I001oI;
            if (i13 != i14) {
                strSubstring = str.substring(i13, i14);
                AbstractC0280Uh.I0I1OIIo(strSubstring, "substring(...)");
            } else {
                strSubstring = "";
            }
            List listI00 = lIOIoI.I00(lio2, i13, i14, O1lo.I0l1OIo0);
            lIO1 lio8 = new lIO1(strSubstring, listI00 == null ? d10 : listI00);
            Xt xt2 = (Xt) lio7.I00;
            if (xt2.I000 == Integer.MIN_VALUE) {
                xt2 = new Xt(xt2.I00, xt.I000, xt2.I001oI, xt2.I00I010l, xt2.I00l0lo, xt2.I00o, xt2.I00oOIl, xt2.I0111I, xt2.I01ollo);
            }
            C0674gI c0674gI3 = new C0674gI(c0674gI2.I00, xt.I00(xt2));
            List list3 = lio8.I00I010l;
            List list4 = list3 == null ? d10 : list3;
            List list5 = (List) this.I000;
            ArrayList arrayList4 = new ArrayList(list5.size());
            int size3 = list5.size();
            int i15 = 0;
            while (i15 < size3) {
                lIO lio9 = (lIO) list5.get(i15);
                Xt xt3 = xt;
                int i16 = lio9.I000;
                C0674gI c0674gI4 = c0674gI3;
                int i17 = lio9.I001oI;
                if (lIOIoI.I000(i13, i14, i16, i17)) {
                    if (i13 > i16 || i17 > i14) {
                        AbstractC0214Pg.I00("placeholder can not overlap with paragraph.");
                    }
                    arrayList4.add(new lIO(i16 - i13, i17 - i13, lio9.I00));
                }
                i15++;
                list5 = list5;
                c0674gI3 = c0674gI4;
                xt = xt3;
            }
            arrayList3.add(new Ut(new Oo0OI0o(strSubstring, c0674gI3, list4, arrayList4, interfaceC0530dc, y5), i13, i14));
            i12++;
            lio2 = lio1;
            c0674gI2 = c0674gI;
            str = str;
        }
        this.I00l0lo = arrayList3;
    }

    public llI0() {
        this.I00l0lo = new LinkedHashMap();
        this.I000 = "GET";
        this.I001oI = new C0108Id(0);
    }
}
