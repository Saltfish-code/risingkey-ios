package o0;

import com.risingkey.app.core.security.NativeVault;
import com.risingkey.app.data.model.ClaimBonusRequest;
import com.risingkey.app.data.model.LicenseStatus;
import java.util.Locale;
import java.util.regex.Pattern;
import org.apache.commons.lang3.StringUtils;

/* JADX INFO: renamed from: o0.ql, reason: case insensitive filesystem */
/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class C1228ql extends AbstractC0621fG implements InterfaceC0107Ic {
    public /* synthetic */ Object I0111I;
    public final /* synthetic */ String I01ollo;
    public final /* synthetic */ String I0I0OlIO;
    public final /* synthetic */ String I0I1OIIo;
    public final /* synthetic */ llI0 I0O;

    /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
    public C1228ql(String str, String str2, String str3, llI0 lli0, R3 r3) {
        super(2, r3);
        this.I01ollo = str;
        this.I0I0OlIO = str2;
        this.I0I1OIIo = str3;
        this.I0O = lli0;
    }

    @Override // o0.InterfaceC0107Ic
    public final Object I00o(Object obj, Object obj2) {
        return ((C1228ql) I0O((G4) obj, (R3) obj2)).I0OOo01(C1097oK.I00);
    }

    @Override // o0.lo0001
    public final R3 I0O(Object obj, R3 r3) {
        C1228ql c1228ql = new C1228ql(this.I01ollo, this.I0I0OlIO, this.I0I1OIIo, this.I0O, r3);
        c1228ql.I0111I = obj;
        return c1228ql;
    }

    @Override // o0.lo0001
    public final Object I0OOo01(Object obj) {
        Object objI00l0lo;
        llI0 lli0 = this.I0O;
        C0169Mi c0169Mi = (C0169Mi) lli0.I00l0lo;
        H4 h4 = H4.I00I010l;
        O0oolO.I0OolO(obj);
        String string = AbstractC1608yF.I1ol1(this.I01ollo).toString();
        String string2 = AbstractC1608yF.I1ol1(this.I0I0OlIO).toString();
        Locale locale = Locale.ROOT;
        String upperCase = string2.toUpperCase(locale);
        AbstractC0280Uh.I0I1OIIo(upperCase, "toUpperCase(...)");
        if (AbstractC1608yF.I1IIO1l(string) || AbstractC1608yF.I1IIO1l(upperCase)) {
            return new Dz(O0oolO.I00l0lo(new IllegalArgumentException("缺少手机号或车架号")));
        }
        String string3 = AbstractC1608yF.I1ol1(NativeVault.I00(7)).toString();
        if (AbstractC1608yF.I1IIO1l(string3)) {
            string3 = "https://key.yurui.net.cn";
        }
        String strII0 = AbstractC1608yF.II0(string3, '/');
        String string4 = AbstractC1608yF.I1ol1(NativeVault.I00(8)).toString();
        if (AbstractC1608yF.I1IIO1l(string4)) {
            return new Dz(O0oolO.I00l0lo(new IllegalStateException("后台密钥未配置")));
        }
        String strI001oI = c0169Mi.I001oI(ClaimBonusRequest.Companion.serializer(), new ClaimBonusRequest(string, upperCase, this.I0I1OIIo));
        String strValueOf = String.valueOf(System.currentTimeMillis());
        String strI00oOIl = llI0.I00oOIl(lli0);
        String strI00l0lo = llI0.I00l0lo(lli0, string4, strValueOf, strI00oOIl, strI001oI);
        String strI00o = llI0.I00o(lli0, string4, strValueOf + StringUtils.LF + strI00oOIl + StringUtils.LF + strI00l0lo);
        llI0 lli1 = new llI0();
        StringBuilder sb = new StringBuilder();
        sb.append(strII0);
        sb.append("/api/v1/claim-bonus");
        lli1.I10l1(sb.toString());
        lli1.I0l1OIo0("X-RK-Timestamp", strValueOf);
        lli1.I0l1OIo0("X-RK-Nonce", strI00oOIl);
        lli1.I0l1OIo0("X-RK-Sign", strI00o);
        Pattern pattern = C1330so.I00I010l;
        lli1.I0oIo(AbstractC1388tw.I0111I(strI00l0lo, OIll.I10oOo1I("application/json; charset=utf-8")));
        C1689zx c1689zxI01ollo = lli1.I01ollo();
        try {
            C0394as c0394as = (C0394as) lli0.I000;
            c0394as.getClass();
            C1641yz c1641yzI00o = new C1191py(c0394as, c1689zxI01ollo).I00o();
            try {
                AbstractC1691zz abstractC1691zz = c1641yzI00o.I0I0OlIO;
                String strI0I0OlIO = abstractC1691zz != null ? abstractC1691zz.I0I0OlIO() : null;
                String str = "";
                if (strI0I0OlIO == null) {
                    strI0I0OlIO = "";
                }
                if (!c1641yzI00o.I001oI()) {
                    throw new IllegalStateException("HTTP " + c1641yzI00o.I00oOIl);
                }
                String strI00 = C1641yz.I00("X-RK-Resp-Sign", c1641yzI00o);
                if (strI00 != null) {
                    str = strI00;
                }
                String lowerCase = AbstractC1608yF.I1ol1(str).toString().toLowerCase(locale);
                AbstractC0280Uh.I0I1OIIo(lowerCase, "toLowerCase(...)");
                if (!lowerCase.equals(llI0.I00o(lli0, string4, strI00oOIl + StringUtils.LF + strI0I0OlIO))) {
                    throw new SecurityException("response signature mismatch");
                }
                objI00l0lo = (LicenseStatus) c0169Mi.I000(strI0I0OlIO, LicenseStatus.Companion.serializer());
                c1641yzI00o.close();
                return new Dz(objI00l0lo);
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
    }
}
