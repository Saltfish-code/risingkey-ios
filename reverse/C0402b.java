package o0;

import android.os.Build;
import com.risingkey.app.core.security.NativeVault;
import java.nio.charset.Charset;
import java.security.InvalidKeyException;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.util.Arrays;
import java.util.Base64;
import java.util.List;
import java.util.Locale;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import org.apache.commons.lang3.StringUtils;

/* JADX INFO: renamed from: o0.b, reason: case insensitive filesystem */
/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class C0402b implements InterfaceC0059Eh {
    public final /* synthetic */ int I00;
    public final SB I000;
    public final KB I001oI;

    public /* synthetic */ C0402b(SB sb, KB kb, int i) {
        this.I00 = i;
        this.I000 = sb;
        this.I001oI = kb;
    }

    /* JADX WARN: Code duplicated, block: B:70:0x02b6  */
    @Override // o0.InterfaceC0059Eh
    public final C1641yz I00(C1340sy c1340sy) throws NoSuchAlgorithmException, InvalidKeyException {
        C0291Vf c0291VfI00;
        KB kb;
        C1689zx c1689zx;
        int i;
        String strI00oOIl;
        String strValueOf;
        String strI0111I;
        String strEncodeToString;
        int i2 = this.I00;
        int i3 = 0;
        SB sb = this.I000;
        KB kb2 = this.I001oI;
        C0291Vf c0291VfI01 = null;
        switch (i2) {
            case 0:
                C1689zx c1689zx2 = c1340sy.I00l0lo;
                C0291Vf c0291VfI02 = (C0291Vf) c1689zx2.I001oI;
                String strI0l0o = sb.I0l0o();
                AbstractC0280Uh.I0O(strI0l0o, "<this>");
                try {
                    C0278Uf c0278Uf = new C0278Uf();
                    c0278Uf.I00I010l(null, strI0l0o);
                    c0291VfI00 = c0278Uf.I00();
                    break;
                } catch (IllegalArgumentException unused) {
                    c0291VfI00 = null;
                }
                if (c0291VfI00 != null) {
                    C0278Uf c0278UfI00o = c0291VfI02.I00o();
                    c0278UfI00o.I00o(c0291VfI00.I00);
                    c0278UfI00o.I001oI(c0291VfI00.I00I010l);
                    c0278UfI00o.I00l0lo(c0291VfI00.I00l0lo);
                    c0291VfI02 = c0278UfI00o.I00();
                }
                AbstractC1015mz abstractC1015mz = (AbstractC1015mz) c1689zx2.I00l0lo;
                if (abstractC1015mz instanceof C1668zc) {
                    C1668zc c1668zc = (C1668zc) abstractC1015mz;
                    List list = c1668zc.I000;
                    List list2 = c1668zc.I00;
                    int size = list2.size();
                    strValueOf = "";
                    strI00oOIl = strValueOf;
                    i = 1;
                    int i4 = 0;
                    while (i4 < size) {
                        KB kb3 = kb2;
                        C1689zx c1689zx3 = c1689zx2;
                        String strI00oOIl2 = C1495w2.I00oOIl((String) list2.get(i4), 0, 0, 3);
                        if (strI00oOIl2.equals("data")) {
                            strI00oOIl = C1495w2.I00oOIl((String) list.get(i4), 0, 0, 3);
                        } else if (strI00oOIl2.equals("timestamp")) {
                            strValueOf = C1495w2.I00oOIl((String) list.get(i4), 0, 0, 3);
                        }
                        i4++;
                        c1689zx2 = c1689zx3;
                        kb2 = kb3;
                    }
                    kb = kb2;
                    c1689zx = c1689zx2;
                } else {
                    kb = kb2;
                    c1689zx = c1689zx2;
                    i = 1;
                    String strI0111I2 = c0291VfI02.I0111I("data");
                    strI00oOIl = strI0111I2 == null ? "" : strI0111I2;
                    String strI0111I3 = c0291VfI02.I0111I("timestamp");
                    strValueOf = strI0111I3 == null ? "" : strI0111I3;
                }
                String str = strI00oOIl;
                if (AbstractC1608yF.I1IIO1l(strValueOf)) {
                    strValueOf = String.valueOf(System.currentTimeMillis());
                }
                String str2 = strValueOf;
                String strI000 = c0291VfI02.I000();
                String strI00I010l = c0291VfI02.I00I010l();
                if (strI00I010l == null) {
                    strI0111I = strI000;
                } else {
                    String str3 = !AbstractC1608yF.I1IIO1l(strI00I010l) ? strI00I010l : null;
                    if (str3 == null || (strI0111I = P0.I0111I(strI000, "?", str3)) == null) {
                        strI0111I = strI000;
                    }
                }
                String strI00oOIl3 = kb.I00oOIl();
                llI0 lli0I000 = c1689zx.I000();
                lli0I000.I00 = c0291VfI02;
                lli0I000.I0l1OIo0("timestamp", str2);
                lli0I000.I0l1OIo0("brandCode", "4");
                lli0I000.I0l1OIo0("app-type", "roewe");
                lli0I000.I0l1OIo0("appKey", "rw-app");
                lli0I000.I0l1OIo0("versionCode", "4.3.0");
                lli0I000.I0l1OIo0("bbsVersion", "20260915");
                lli0I000.I0l1OIo0("os", "android");
                String str4 = Build.VERSION.RELEASE;
                if (str4 == null) {
                    str4 = "14";
                }
                lli0I000.I0l1OIo0("osVersion", str4);
                lli0I000.I0l1OIo0("Model", "ehs");
                lli0I000.I0l1OIo0("channelID", "R");
                lli0I000.I0l1OIo0("x-client-id", "APP");
                lli0I000.I0l1OIo0("DeviceID", strI00oOIl3);
                lli0I000.I0l1OIo0("Uuid", strI00oOIl3);
                lli0I000.I0l1OIo0("risk-version", "1119");
                if (!AbstractC1608yF.I1IIO1l(AbstractC1608yF.I1ol1(NativeVault.I00(5)).toString())) {
                    String string = AbstractC1608yF.I1ol1(NativeVault.I00(5)).toString();
                    AbstractC0280Uh.I0O(str, "data");
                    AbstractC0280Uh.I0O(string, "privateKey");
                    String strIO1I = B0.IO1I(B0.IOOo(C0.III(strI0111I, str2, str, "roewe"), C0553e.I00l0lo), "", null, null, null, 62);
                    Mac mac = Mac.getInstance("HmacSHA256");
                    Charset charset = I.I00;
                    byte[] bytes = string.getBytes(charset);
                    AbstractC0280Uh.I0I1OIIo(bytes, "getBytes(...)");
                    mac.init(new SecretKeySpec(bytes, "HmacSHA256"));
                    byte[] bytes2 = strIO1I.getBytes(charset);
                    AbstractC0280Uh.I0I1OIIo(bytes2, "getBytes(...)");
                    String strEncodeToString2 = Base64.getUrlEncoder().withoutPadding().encodeToString(mac.doFinal(bytes2));
                    AbstractC0280Uh.I0I1OIIo(strEncodeToString2, "encodeToString(...)");
                    ((C0108Id) lli0I000.I001oI).I00("sign", strEncodeToString2);
                }
                if (!AbstractC1608yF.I1IIO1l(AbstractC1608yF.I1ol1(NativeVault.I00(6)).toString())) {
                    String string2 = AbstractC1608yF.I1ol1(NativeVault.I00(6)).toString();
                    AbstractC0280Uh.I0O(string2, "salt");
                    String str5 = strI000 + "#rw-app#" + str2 + "#" + string2;
                    MessageDigest messageDigest = MessageDigest.getInstance("MD5");
                    byte[] bytes3 = str5.getBytes(I.I00);
                    AbstractC0280Uh.I0I1OIIo(bytes3, "getBytes(...)");
                    byte[] bArrDigest = messageDigest.digest(bytes3);
                    AbstractC0280Uh.I01ollo(bArrDigest);
                    StringBuilder sb2 = new StringBuilder();
                    sb2.append((CharSequence) "");
                    int length = bArrDigest.length;
                    int i5 = 0;
                    int i6 = 0;
                    while (i5 < length) {
                        byte b = bArrDigest[i5];
                        int i7 = i6 + 1;
                        int i8 = i;
                        if (i7 > i8) {
                            sb2.append((CharSequence) "");
                        }
                        sb2.append((CharSequence) String.format("%02x", Arrays.copyOf(new Object[]{Byte.valueOf(b)}, i8)));
                        i5++;
                        i6 = i7;
                        i = i8;
                    }
                    sb2.append((CharSequence) "");
                    String string3 = sb2.toString();
                    AbstractC0280Uh.I0O(string3, "value");
                    ((C0108Id) lli0I000.I001oI).I00("sign", string3);
                }
                String strI00I010l2 = kb.I00I010l();
                if (!AbstractC1608yF.I1IIO1l(strI00I010l2)) {
                    lli0I000.I0l1OIo0("token", strI00I010l2);
                }
                return c1340sy.I000(lli0I000.I01ollo());
            default:
                C1689zx c1689zx4 = c1340sy.I00l0lo;
                C0291Vf c0291VfI03 = (C0291Vf) c1689zx4.I001oI;
                String strI0OooI11 = sb.I0OooI11();
                AbstractC0280Uh.I0O(strI0OooI11, "<this>");
                try {
                    C0278Uf c0278Uf2 = new C0278Uf();
                    c0278Uf2.I00I010l(null, strI0OooI11);
                    c0291VfI01 = c0278Uf2.I00();
                    break;
                } catch (IllegalArgumentException unused2) {
                }
                if (c0291VfI01 != null) {
                    C0278Uf c0278UfI00o2 = c0291VfI03.I00o();
                    c0278UfI00o2.I00o(c0291VfI01.I00);
                    c0278UfI00o2.I001oI(c0291VfI01.I00I010l);
                    c0278UfI00o2.I00l0lo(c0291VfI01.I00l0lo);
                    c0291VfI03 = c0278UfI00o2.I00();
                }
                String strValueOf2 = String.valueOf(System.currentTimeMillis());
                SecureRandom secureRandom = AbstractC0675gJ.I00;
                AbstractC0280Uh.I0O(strValueOf2, "timestamp");
                StringBuilder sb3 = new StringBuilder(strValueOf2.length() + 20);
                sb3.append(strValueOf2);
                for (int i9 = 20; i3 < i9; i9 = 20) {
                    sb3.append("abcdefghijklmnopqrstuvwxyz0123456789".charAt(AbstractC0675gJ.I00.nextInt(36)));
                    i3++;
                }
                String string4 = sb3.toString();
                AbstractC0280Uh.I0I1OIIo(string4, "toString(...)");
                String strI001 = c0291VfI03.I000();
                String strI00 = NativeVault.I00(1);
                String strI01 = NativeVault.I00(2);
                if (AbstractC1608yF.I1IIO1l(strI00) || AbstractC1608yF.I1IIO1l(strI01)) {
                    strEncodeToString = "";
                } else {
                    SecureRandom secureRandom2 = AbstractC0675gJ.I00;
                    String str6 = c1689zx4.I000;
                    AbstractC0280Uh.I0O(str6, "method");
                    String upperCase = str6.toUpperCase(Locale.ROOT);
                    AbstractC0280Uh.I0I1OIIo(upperCase, "toUpperCase(...)");
                    String strIO1I2 = B0.IO1I(C0.III(string4, strValueOf2, upperCase, strI001, strI00), StringUtils.LF, null, null, null, 62);
                    Mac mac2 = Mac.getInstance("HmacSHA256");
                    Charset charset2 = I.I00;
                    byte[] bytes4 = strI01.getBytes(charset2);
                    AbstractC0280Uh.I0I1OIIo(bytes4, "getBytes(...)");
                    mac2.init(new SecretKeySpec(bytes4, "HmacSHA256"));
                    byte[] bytes5 = strIO1I2.getBytes(charset2);
                    AbstractC0280Uh.I0I1OIIo(bytes5, "getBytes(...)");
                    strEncodeToString = Base64.getEncoder().encodeToString(mac2.doFinal(bytes5));
                    AbstractC0280Uh.I0I1OIIo(strEncodeToString, "encodeToString(...)");
                }
                String strI0111I4 = kb2.I0111I();
                String strI00l0lo = kb2.I00l0lo();
                String strI00oOIl4 = kb2.I00oOIl();
                llI0 lli0I001 = c1689zx4.I000();
                lli0I001.I00 = c0291VfI03;
                lli0I001.I0l1OIo0("x-token", strI0111I4);
                lli0I001.I0l1OIo0("x-timestamp", strValueOf2);
                lli0I001.I0l1OIo0("x-nonce", string4);
                lli0I001.I0l1OIo0("x-appkey", strI00);
                lli0I001.I0l1OIo0("x-sign", strEncodeToString);
                lli0I001.I0l1OIo0("path", strI001);
                lli0I001.I0l1OIo0("vin", strI00l0lo);
                lli0I001.I0l1OIo0("t-devicetype", "2");
                lli0I001.I0l1OIo0("t-deviceid", strI00oOIl4);
                String str7 = Build.VERSION.RELEASE;
                lli0I001.I0l1OIo0("t-deviceversion", str7 == null ? "14" : str7);
                lli0I001.I0l1OIo0("t-devicename", "iPhone16,1");
                lli0I001.I0l1OIo0("t-channel", "APP");
                lli0I001.I0l1OIo0("t-usertype", "2");
                lli0I001.I0l1OIo0("t-username", "yzc");
                lli0I001.I0l1OIo0("t-name", "R_Tag");
                lli0I001.I0l1OIo0("t-devicescreen", "1");
                lli0I001.I0l1OIo0("t-osversion", "1");
                lli0I001.I0l1OIo0("t-platform", "Android");
                lli0I001.I0l1OIo0("t_vehicletype", "1");
                lli0I001.I0l1OIo0("t-bmdeviceid", "");
                lli0I001.I0l1OIo0("os-version", "111");
                lli0I001.I0l1OIo0("x-source", "app");
                lli0I001.I0l1OIo0("x-v", "1.0");
                lli0I001.I0l1OIo0("sdk-version-name", "2.5.0");
                lli0I001.I0l1OIo0("sdk-version-code", "793");
                String string5 = kb2.I000.getString("tenant_code", "");
                String str8 = string5 != null ? string5 : "";
                if (AbstractC1608yF.I1IIO1l(str8)) {
                    str8 = "R_Tenant";
                }
                lli0I001.I0l1OIo0("t-tenantcode", str8);
                return c1340sy.I000(lli0I001.I01ollo());
        }
    }
}
