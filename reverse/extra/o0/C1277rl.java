package o0;

import android.graphics.BitmapFactory;
import android.os.Build;
import com.risingkey.app.core.security.NativeVault;
import com.risingkey.app.data.model.FeedbackRequest;
import java.util.Locale;
import java.util.regex.Pattern;
import org.apache.commons.lang3.StringUtils;

/* JADX INFO: renamed from: o0.rl, reason: case insensitive filesystem */
/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class C1277rl extends AbstractC0621fG implements InterfaceC0107Ic {
    public final /* synthetic */ int I0111I;
    public /* synthetic */ Object I01ollo;
    public final /* synthetic */ String I0I0OlIO;
    public final /* synthetic */ llI0 I0I1OIIo;

    /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
    public /* synthetic */ C1277rl(String str, llI0 lli0, R3 r3, int i) {
        super(2, r3);
        this.I0111I = i;
        this.I0I0OlIO = str;
        this.I0I1OIIo = lli0;
    }

    @Override // o0.InterfaceC0107Ic
    public final Object I00o(Object obj, Object obj2) {
        G4 g4 = (G4) obj;
        R3 r3 = (R3) obj2;
        switch (this.I0111I) {
            case 0:
                break;
        }
        return ((C1277rl) I0O(g4, r3)).I0OOo01(C1097oK.I00);
    }

    @Override // o0.lo0001
    public final R3 I0O(Object obj, R3 r3) {
        switch (this.I0111I) {
            case 0:
                C1277rl c1277rl = new C1277rl(this.I0I0OlIO, this.I0I1OIIo, r3, 0);
                c1277rl.I01ollo = obj;
                return c1277rl;
            default:
                C1277rl c1277rl2 = new C1277rl(this.I0I0OlIO, this.I0I1OIIo, r3, 1);
                c1277rl2.I01ollo = obj;
                return c1277rl2;
        }
    }

    @Override // o0.lo0001
    public final Object I0OOo01(Object obj) {
        Object objI00l0lo;
        AbstractC1691zz abstractC1691zz;
        Object objI00l0lo2;
        int i = this.I0111I;
        String str = this.I0I0OlIO;
        llI0 lli0 = this.I0I1OIIo;
        switch (i) {
            case 0:
                H4 h4 = H4.I00I010l;
                O0oolO.I0OolO(obj);
                if (AbstractC1608yF.I1IIO1l(str)) {
                    return null;
                }
                try {
                    llI0 lli1 = new llI0();
                    lli1.I10l1(str);
                    lli1.I0oIIIl0("GET", null);
                    C1689zx c1689zxI01ollo = lli1.I01ollo();
                    C0394as c0394as = (C0394as) lli0.I000;
                    c0394as.getClass();
                    C1641yz c1641yzI00o = new C1191py(c0394as, c1689zxI01ollo).I00o();
                    try {
                        if (c1641yzI00o.I001oI() && (abstractC1691zz = c1641yzI00o.I0I0OlIO) != null) {
                            byte[] bArrI00 = abstractC1691zz.I00();
                            objI00l0lo = BitmapFactory.decodeByteArray(bArrI00, 0, bArrI00.length);
                            break;
                        } else {
                            objI00l0lo = null;
                        }
                        c1641yzI00o.close();
                        if (objI00l0lo instanceof Cz) {
                            return null;
                        }
                        return objI00l0lo;
                    } catch (Throwable th) {
                        try {
                            throw th;
                        } catch (Throwable th2) {
                            AbstractC1284rs.I0I0OlIO(c1641yzI00o, th);
                            throw th2;
                        }
                    }
                } catch (Throwable th3) {
                    objI00l0lo = O0oolO.I00l0lo(th3);
                }
                break;
            default:
                KB kb = (KB) lli0.I001oI;
                H4 h5 = H4.I00I010l;
                O0oolO.I0OolO(obj);
                String string = AbstractC1608yF.I1ol1(str).toString();
                if (AbstractC1608yF.I1IIO1l(string)) {
                    return new Dz(O0oolO.I00l0lo(new IllegalArgumentException("请输入留言内容")));
                }
                String string2 = AbstractC1608yF.I1ol1(NativeVault.I00(7)).toString();
                if (AbstractC1608yF.I1IIO1l(string2)) {
                    string2 = "https://key.yurui.net.cn";
                }
                String strII0 = AbstractC1608yF.II0(string2, '/');
                String string3 = AbstractC1608yF.I1ol1(NativeVault.I00(8)).toString();
                if (AbstractC1608yF.I1IIO1l(string3)) {
                    return new Dz(O0oolO.I00l0lo(new IllegalStateException("后台密钥未配置")));
                }
                String string4 = AbstractC1608yF.I1ol1(kb.I00o()).toString();
                String string5 = AbstractC1608yF.I1ol1(kb.I00l0lo()).toString();
                Locale locale = Locale.ROOT;
                String upperCase = string5.toUpperCase(locale);
                AbstractC0280Uh.I0I1OIIo(upperCase, "toUpperCase(...)");
                String strI00oOIl = kb.I00oOIl();
                String string6 = AbstractC1608yF.I1ol1(Build.BRAND + StringUtils.SPACE + Build.MODEL).toString();
                String str2 = Build.VERSION.RELEASE;
                if (str2 == null) {
                    str2 = "?";
                }
                String strI001oI = ((C0169Mi) lli0.I00l0lo).I001oI(FeedbackRequest.Companion.serializer(), new FeedbackRequest(string4, upperCase, strI00oOIl, string6, "Android " + str2 + " (API " + Build.VERSION.SDK_INT + ")", "1.3.5", AbstractC1608yF.I1o(500, string)));
                String strValueOf = String.valueOf(System.currentTimeMillis());
                String strI00oOIl2 = llI0.I00oOIl(lli0);
                String strI00l0lo = llI0.I00l0lo(lli0, string3, strValueOf, strI00oOIl2, strI001oI);
                String strI00o = llI0.I00o(lli0, string3, strValueOf + StringUtils.LF + strI00oOIl2 + StringUtils.LF + strI00l0lo);
                llI0 lli2 = new llI0();
                StringBuilder sb = new StringBuilder();
                sb.append(strII0);
                sb.append("/api/v1/feedback");
                lli2.I10l1(sb.toString());
                lli2.I0l1OIo0("X-RK-Timestamp", strValueOf);
                lli2.I0l1OIo0("X-RK-Nonce", strI00oOIl2);
                lli2.I0l1OIo0("X-RK-Sign", strI00o);
                Pattern pattern = C1330so.I00I010l;
                lli2.I0oIo(AbstractC1388tw.I0111I(strI00l0lo, OIll.I10oOo1I("application/json; charset=utf-8")));
                C1689zx c1689zxI01ollo2 = lli2.I01ollo();
                try {
                    C0394as c0394as2 = (C0394as) lli0.I000;
                    c0394as2.getClass();
                    C1641yz c1641yzI00o2 = new C1191py(c0394as2, c1689zxI01ollo2).I00o();
                    try {
                        AbstractC1691zz abstractC1691zz2 = c1641yzI00o2.I0I0OlIO;
                        String strI0I0OlIO = abstractC1691zz2 != null ? abstractC1691zz2.I0I0OlIO() : null;
                        String str3 = "";
                        if (strI0I0OlIO == null) {
                            strI0I0OlIO = "";
                        }
                        if (!c1641yzI00o2.I001oI()) {
                            throw new IllegalStateException("HTTP " + c1641yzI00o2.I00oOIl);
                        }
                        String strI00 = C1641yz.I00("X-RK-Resp-Sign", c1641yzI00o2);
                        if (strI00 != null) {
                            str3 = strI00;
                        }
                        String lowerCase = AbstractC1608yF.I1ol1(str3).toString().toLowerCase(locale);
                        AbstractC0280Uh.I0I1OIIo(lowerCase, "toLowerCase(...)");
                        if (!lowerCase.equals(llI0.I00o(lli0, string3, strI00oOIl2 + StringUtils.LF + strI0I0OlIO))) {
                            throw new SecurityException("response signature mismatch");
                        }
                        objI00l0lo2 = "感谢反馈，已收到您的留言";
                        c1641yzI00o2.close();
                        return new Dz(objI00l0lo2);
                    } catch (Throwable th4) {
                        try {
                            throw th4;
                        } catch (Throwable th5) {
                            AbstractC1284rs.I0I0OlIO(c1641yzI00o2, th4);
                            throw th5;
                        }
                    }
                } catch (Throwable th6) {
                    objI00l0lo2 = O0oolO.I00l0lo(th6);
                }
                break;
        }
    }
}
