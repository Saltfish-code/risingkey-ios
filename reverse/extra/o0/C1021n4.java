package o0;

import android.content.Context;
import android.location.Address;
import android.location.Geocoder;
import android.os.Build;
import com.risingkey.app.MainActivity;
import com.risingkey.app.core.security.NativeVault;
import com.risingkey.app.data.model.DiagLogRequest;
import com.risingkey.app.data.model.VehicleSelection;
import java.util.List;
import java.util.Locale;
import java.util.regex.Pattern;
import org.apache.commons.lang3.StringUtils;

/* JADX INFO: renamed from: o0.n4, reason: case insensitive filesystem */
/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class C1021n4 extends AbstractC0621fG implements InterfaceC0107Ic {
    public final /* synthetic */ int I0111I;
    public /* synthetic */ Object I01ollo;
    public final /* synthetic */ Object I0I0OlIO;
    public final /* synthetic */ Object I0I1OIIo;
    public final /* synthetic */ Object I0O;

    /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
    public C1021n4(MainActivity mainActivity, Gn gn, InterfaceC1582xq interfaceC1582xq, InterfaceC1582xq interfaceC1582xq2, R3 r3) {
        super(2, r3);
        this.I0111I = 3;
        this.I01ollo = mainActivity;
        this.I0I0OlIO = gn;
        this.I0I1OIIo = interfaceC1582xq;
        this.I0O = interfaceC1582xq2;
    }

    @Override // o0.InterfaceC0107Ic
    public final Object I00o(Object obj, Object obj2) {
        G4 g4 = (G4) obj;
        R3 r3 = (R3) obj2;
        switch (this.I0111I) {
            case 0:
                C1021n4 c1021n4 = (C1021n4) I0O(g4, r3);
                C1097oK c1097oK = C1097oK.I00;
                c1021n4.I0OOo01(c1097oK);
                return c1097oK;
            case 1:
                return ((C1021n4) I0O(g4, r3)).I0OOo01(C1097oK.I00);
            case 2:
                return ((C1021n4) I0O(g4, r3)).I0OOo01(C1097oK.I00);
            default:
                C1021n4 c1021n5 = (C1021n4) I0O(g4, r3);
                C1097oK c1097oK2 = C1097oK.I00;
                c1021n5.I0OOo01(c1097oK2);
                return c1097oK2;
        }
    }

    @Override // o0.lo0001
    public final R3 I0O(Object obj, R3 r3) {
        switch (this.I0111I) {
            case 0:
                C1021n4 c1021n4 = new C1021n4((InterfaceC1139ow) this.I0I0OlIO, (XG) this.I0I1OIIo, (C1610yH) this.I0O, r3, 0);
                c1021n4.I01ollo = obj;
                return c1021n4;
            case 1:
                C1021n4 c1021n5 = new C1021n4((Context) this.I0I0OlIO, (Double) this.I0I1OIIo, (Double) this.I0O, r3, 1);
                c1021n5.I01ollo = obj;
                return c1021n5;
            case 2:
                C1021n4 c1021n6 = new C1021n4((llI0) this.I0I0OlIO, (String) this.I0I1OIIo, (String) this.I0O, r3, 2);
                c1021n6.I01ollo = obj;
                return c1021n6;
            default:
                return new C1021n4((MainActivity) this.I01ollo, (Gn) this.I0I0OlIO, (InterfaceC1582xq) this.I0I1OIIo, (InterfaceC1582xq) this.I0O, r3);
        }
    }

    /* JADX WARN: Code duplicated, block: B:125:0x0391  */
    @Override // o0.lo0001
    public final Object I0OOo01(Object obj) {
        Object objI00l0lo;
        String string;
        Object objI00l0lo2;
        int i = this.I0111I;
        C1097oK c1097oK = C1097oK.I00;
        Object obj2 = this.I0I1OIIo;
        int i2 = 0;
        Object obj3 = this.I0O;
        Object obj4 = this.I0I0OlIO;
        switch (i) {
            case 0:
                H4 h4 = H4.I00I010l;
                O0oolO.I0OolO(obj);
                G4 g4 = (G4) this.I01ollo;
                J4 j4 = J4.I00I010l;
                InterfaceC1139ow interfaceC1139ow = (InterfaceC1139ow) obj4;
                R3 r3 = null;
                AbstractC0280Uh.I101oO(g4, null, new C0970m4(interfaceC1139ow, (XG) obj2, r3, i2), 1);
                AbstractC0280Uh.I101oO(g4, null, new I00l0lo(interfaceC1139ow, (C1610yH) obj3, r3, 9), 1);
                return c1097oK;
            case 1:
                H4 h5 = H4.I00I010l;
                O0oolO.I0OolO(obj);
                try {
                    List<Address> fromLocation = new Geocoder((Context) obj4, Locale.CHINA).getFromLocation(((Double) obj2).doubleValue(), ((Double) obj3).doubleValue(), 1);
                    Address address = fromLocation != null ? (Address) B0.IIoI01l(fromLocation) : null;
                    if (address == null) {
                        objI00l0lo = null;
                    } else {
                        String subLocality = address.getSubLocality();
                        if (subLocality == null || AbstractC1608yF.I1IIO1l(subLocality)) {
                            subLocality = null;
                        }
                        String thoroughfare = address.getThoroughfare();
                        if (thoroughfare == null || AbstractC1608yF.I1IIO1l(thoroughfare)) {
                            thoroughfare = null;
                        }
                        String subThoroughfare = address.getSubThoroughfare();
                        if (subThoroughfare == null || AbstractC1608yF.I1IIO1l(subThoroughfare) || subThoroughfare.equals(address.getThoroughfare())) {
                            subThoroughfare = null;
                        }
                        List listIIl = B0.IIl(ll0.I1llOo(new String[]{subLocality, thoroughfare, subThoroughfare}));
                        if (listIIl.isEmpty()) {
                            String addressLine = address.getAddressLine(0);
                            if (addressLine == null || (string = AbstractC1608yF.I1ol1(AbstractC1608yF.I1O1Ooo0(addressLine, "中国")).toString()) == null) {
                                objI00l0lo = null;
                            } else {
                                objI00l0lo = AbstractC1608yF.I1o(24, string);
                            }
                        } else {
                            objI00l0lo = B0.IO1I(listIIl, "", null, null, null, 62);
                        }
                    }
                } catch (Throwable th) {
                    objI00l0lo = O0oolO.I00l0lo(th);
                }
                if (objI00l0lo instanceof Cz) {
                    return null;
                }
                return objI00l0lo;
            case 2:
                llI0 lli0 = (llI0) obj4;
                KB kb = (KB) lli0.I001oI;
                H4 h6 = H4.I00I010l;
                O0oolO.I0OolO(obj);
                String string2 = AbstractC1608yF.I1ol1(NativeVault.I00(7)).toString();
                if (AbstractC1608yF.I1IIO1l(string2)) {
                    string2 = "https://key.yurui.net.cn";
                }
                String strII0 = AbstractC1608yF.II0(string2, '/');
                String string3 = AbstractC1608yF.I1ol1(NativeVault.I00(8)).toString();
                if (AbstractC1608yF.I1IIO1l(string3)) {
                    return new Dz(O0oolO.I00l0lo(new IllegalStateException("后台密钥未配置")));
                }
                C1118ol c1118olI00I010l = llI0.I00I010l(lli0);
                String string4 = AbstractC1608yF.I1ol1(kb.I00o()).toString();
                if (AbstractC1608yF.I1IIO1l(string4)) {
                    string4 = "unknown";
                }
                String str = string4;
                String string5 = AbstractC1608yF.I1ol1(kb.I00l0lo()).toString();
                Locale locale = Locale.ROOT;
                String upperCase = string5.toUpperCase(locale);
                AbstractC0280Uh.I0I1OIIo(upperCase, "toUpperCase(...)");
                String str2 = (String) obj3;
                StringBuilder sb = new StringBuilder();
                C0727hK c0727hK = C0727hK.I00;
                sb.append(C0727hK.I0OolO());
                if (!AbstractC1608yF.I1IIO1l(str2)) {
                    sb.append(" | note=");
                    sb.append(AbstractC1608yF.I1o(160, str2));
                }
                String string6 = sb.toString();
                String strI1o = AbstractC1608yF.I1o(12000, C0727hK.I0l1OIo0((Context) lli0.I00, 80));
                String strI00oOIl = kb.I00oOIl();
                String string7 = AbstractC1608yF.I1ol1(Build.BRAND + StringUtils.SPACE + Build.MODEL).toString();
                String str3 = Build.VERSION.RELEASE;
                if (str3 == null) {
                    str3 = "?";
                }
                String strI001oI = ((C0169Mi) lli0.I00l0lo).I001oI(DiagLogRequest.Companion.serializer(), new DiagLogRequest(str, upperCase, strI00oOIl, string7, "Android " + str3 + " (API " + Build.VERSION.SDK_INT + ")", "1.3.5", (String) obj2, c1118olI00I010l.I00, c1118olI00I010l.I000, c1118olI00I010l.I001oI, c1118olI00I010l.I00I010l, c1118olI00I010l.I00l0lo, string6, strI1o));
                String strValueOf = String.valueOf(System.currentTimeMillis());
                String strI00oOIl2 = llI0.I00oOIl(lli0);
                String strI00l0lo = llI0.I00l0lo(lli0, string3, strValueOf, strI00oOIl2, strI001oI);
                String strI00o = llI0.I00o(lli0, string3, strValueOf + StringUtils.LF + strI00oOIl2 + StringUtils.LF + strI00l0lo);
                llI0 lli1 = new llI0();
                StringBuilder sb2 = new StringBuilder();
                sb2.append(strII0);
                sb2.append("/api/v1/diag-log");
                lli1.I10l1(sb2.toString());
                lli1.I0l1OIo0("X-RK-Timestamp", strValueOf);
                lli1.I0l1OIo0("X-RK-Nonce", strI00oOIl2);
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
                        if (strI0I0OlIO == null) {
                            strI0I0OlIO = "";
                        }
                        if (!c1641yzI00o.I001oI()) {
                            throw new IllegalStateException("HTTP " + c1641yzI00o.I00oOIl);
                        }
                        String strI00 = C1641yz.I00("X-RK-Resp-Sign", c1641yzI00o);
                        String lowerCase = AbstractC1608yF.I1ol1(strI00 == null ? "" : strI00).toString().toLowerCase(locale);
                        AbstractC0280Uh.I0I1OIIo(lowerCase, "toLowerCase(...)");
                        if (!lowerCase.equals(llI0.I00o(lli0, string3, strI00oOIl2 + StringUtils.LF + strI0I0OlIO))) {
                            throw new SecurityException("响应验签失败");
                        }
                        objI00l0lo2 = "诊断日志已加密上传到后台";
                        c1641yzI00o.close();
                        return new Dz(objI00l0lo2);
                    } catch (Throwable th2) {
                        try {
                            throw th2;
                        } catch (Throwable th3) {
                            AbstractC1284rs.I0I0OlIO(c1641yzI00o, th2);
                            throw th3;
                        }
                    }
                } catch (Throwable th4) {
                    objI00l0lo2 = O0oolO.I00l0lo(th4);
                }
                break;
            default:
                Gn gn = (Gn) obj4;
                InterfaceC1582xq interfaceC1582xq = (InterfaceC1582xq) obj3;
                MainActivity mainActivity = (MainActivity) this.I01ollo;
                H4 h7 = H4.I00I010l;
                O0oolO.I0OolO(obj);
                InterfaceC1582xq interfaceC1582xq2 = (InterfaceC1582xq) obj2;
                if (((C1124on) interfaceC1582xq2.getValue()).I00 == lIlooOI0.I00l0lo) {
                    VehicleSelection vehicleSelection = ((C1124on) interfaceC1582xq2.getValue()).I0l;
                    String vin = vehicleSelection != null ? vehicleSelection.getVin() : null;
                    String str4 = vin != null ? vin : "";
                    int i3 = Build.VERSION.SDK_INT;
                    boolean z = AbstractC0280Uh.I0O01I1o(mainActivity, "android.permission.BLUETOOTH_CONNECT") == 0;
                    boolean z2 = AbstractC0280Uh.I0O01I1o(mainActivity, "android.permission.BLUETOOTH_SCAN") == 0;
                    boolean z3 = i3 >= 33 && AbstractC0280Uh.I0O01I1o(mainActivity, "android.permission.POST_NOTIFICATIONS") != 0;
                    if (z && z2) {
                        int i4 = MainActivity.I0looI;
                        mainActivity.I0I0OlIO(str4);
                        if (!((Boolean) interfaceC1582xq.getValue()).booleanValue() && z3) {
                            interfaceC1582xq.setValue(Boolean.TRUE);
                            gn.I1llOo(new String[]{"android.permission.POST_NOTIFICATIONS"});
                        }
                    } else if (!((Boolean) interfaceC1582xq.getValue()).booleanValue()) {
                        interfaceC1582xq.setValue(Boolean.TRUE);
                        C0540dm c0540dm = new C0540dm(10);
                        c0540dm.add("android.permission.BLUETOOTH_SCAN");
                        c0540dm.add("android.permission.BLUETOOTH_CONNECT");
                        if (z3) {
                            c0540dm.add("android.permission.POST_NOTIFICATIONS");
                        }
                        gn.I1llOo(AbstractC0826jJ.I111oI(c0540dm).toArray(new String[0]));
                    }
                }
                return c1097oK;
        }
    }

    /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
    public /* synthetic */ C1021n4(Object obj, Object obj2, Object obj3, R3 r3, int i) {
        super(2, r3);
        this.I0111I = i;
        this.I0I0OlIO = obj;
        this.I0I1OIIo = obj2;
        this.I0O = obj3;
    }
}
