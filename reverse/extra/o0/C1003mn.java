package o0;

import android.content.Context;
import androidx.compose.foundation.layout.FillElement;
import com.risingkey.app.MainActivity;
import com.risingkey.app.core.digitalkey.DigitalKeyForegroundService;
import com.risingkey.app.data.model.CommandExecutionState;
import com.risingkey.app.data.model.LicenseStatus;
import com.risingkey.app.data.model.MileageSummary;
import com.risingkey.app.data.model.VehicleSelection;
import com.risingkey.app.data.model.VehicleStatus;
import java.util.HashMap;

/* JADX INFO: renamed from: o0.mn, reason: case insensitive filesystem */
/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class C1003mn implements InterfaceC0107Ic {
    public final /* synthetic */ int I00I010l;
    public final /* synthetic */ lIlIIIol I00l0lo;
    public final /* synthetic */ MainActivity I00o;
    public final /* synthetic */ ll01O0I I00oOIl;

    public /* synthetic */ C1003mn(lIlIIIol liliiiol, MainActivity mainActivity, ll01O0I ll01o0i, int i) {
        this.I00I010l = i;
        this.I00l0lo = liliiiol;
        this.I00o = mainActivity;
        this.I00oOIl = ll01o0i;
    }

    public static final C1124on I001oI(InterfaceC1582xq interfaceC1582xq) {
        return (C1124on) interfaceC1582xq.getValue();
    }

    /* JADX WARN: Code duplicated, block: B:164:0x051f  */
    /* JADX WARN: Code duplicated, block: B:166:0x0529  */
    /* JADX WARN: Code duplicated, block: B:181:0x059c  */
    /* JADX WARN: Code duplicated, block: B:183:0x05a6  */
    @Override // o0.InterfaceC0107Ic
    public final Object I00o(Object obj, Object obj2) {
        String canonicalName;
        Object c1021n4;
        String str;
        InterfaceC1582xq interfaceC1582xq;
        int i;
        final Fn fn;
        C1495w2 c1495w2;
        Fn fn2;
        C1495w2 c1495w3;
        InterfaceC1582xq interfaceC1582xq2;
        C1495w2 c1495w4;
        InterfaceC1582xq interfaceC1582xq3;
        Object o1o1oO1l;
        int i2;
        C1495w2 c1495w5;
        C1495w2 c1495w6;
        InterfaceC1582xq interfaceC1582xq4;
        final MainActivity mainActivity;
        boolean z;
        Object o1o1oO1l2;
        String str2;
        switch (this.I00I010l) {
            case 0:
                F2 f2 = (F2) obj;
                if ((((Number) obj2).intValue() & 3) == 2 && f2.I0ooI()) {
                    f2.I1IlooO();
                } else {
                    lIlIIIol liliiiol = this.I00l0lo;
                    C1230qn c1230qn = new C1230qn(liliiiol);
                    InterfaceC0829jM interfaceC0829jMI00 = AbstractC1052nm.I00(f2);
                    if (interfaceC0829jMI00 == null) {
                        throw new IllegalStateException("No ViewModelStoreOwner was provided via LocalViewModelStoreOwner");
                    }
                    M4 m4I00l0lo = interfaceC0829jMI00 instanceof InterfaceC0029Cd ? ((J1) ((InterfaceC0029Cd) interfaceC0829jMI00)).I00l0lo() : L4.I000;
                    C0453c0 c0453c0I00 = Py.I00(Fn.class);
                    C0324Xm c0324XmI00o = ((J1) interfaceC0829jMI00).I00o();
                    AbstractC0280Uh.I0O(m4I00l0lo, "extras");
                    O11o01 o11o01 = new O11o01(c0324XmI00o, c1230qn, m4I00l0lo);
                    HashMap map = C0453c0.I001oI;
                    Class cls = c0453c0I00.I00;
                    AbstractC0280Uh.I0O(cls, "jClass");
                    if (cls.isAnonymousClass() || cls.isLocalClass()) {
                        canonicalName = null;
                    } else if (cls.isArray()) {
                        Class<?> componentType = cls.getComponentType();
                        canonicalName = (!componentType.isPrimitive() || (str2 = (String) map.get(componentType.getName())) == null) ? null : str2.concat("Array");
                        if (canonicalName == null) {
                            canonicalName = "kotlin.Array";
                        }
                    } else {
                        canonicalName = (String) map.get(cls.getName());
                        if (canonicalName == null) {
                            canonicalName = cls.getCanonicalName();
                        }
                    }
                    if (canonicalName == null) {
                        throw new IllegalArgumentException("Local and anonymous classes can not be ViewModels");
                    }
                    final Fn fn3 = (Fn) o11o01.I0O01I1o("androidx.lifecycle.ViewModelProvider.DefaultKey:".concat(canonicalName), c0453c0I00);
                    InterfaceC1582xq interfaceC1582xqI0OooI11 = AbstractC0559e5.I0OooI11(fn3.I00I010l, f2);
                    f2.I1OlIO(1849434622);
                    Object objI111oI = f2.I111oI();
                    C1495w2 c1495w7 = C1545x2.I00;
                    if (objI111oI == c1495w7) {
                        objI111oI = AbstractC1288rw.I0OooI11(Boolean.FALSE);
                        f2.II00(objI111oI);
                    }
                    InterfaceC1582xq interfaceC1582xq5 = (InterfaceC1582xq) objI111oI;
                    Object objI00I010l = O8.I00I010l(f2, false, 1849434622);
                    if (objI00I010l == c1495w7) {
                        String string = liliiiol.I001oI.I000.getString("dismissed_notice_id", "");
                        if (string == null) {
                            string = "";
                        }
                        objI00I010l = AbstractC1288rw.I0OooI11(string);
                        f2.II00(objI00I010l);
                    }
                    InterfaceC1582xq interfaceC1582xq6 = (InterfaceC1582xq) objI00I010l;
                    Object objI00I010l2 = O8.I00I010l(f2, false, 1849434622);
                    if (objI00I010l2 == c1495w7) {
                        objI00I010l2 = AbstractC1288rw.I0OooI11(Boolean.FALSE);
                        f2.II00(objI00I010l2);
                    }
                    InterfaceC1582xq interfaceC1582xq7 = (InterfaceC1582xq) objI00I010l2;
                    f2.I0OooI11(false);
                    SB sb = new SB(11);
                    f2.I1OlIO(-1633490746);
                    final MainActivity mainActivity2 = this.I00o;
                    boolean zI0I0OlIO = f2.I0I0OlIO(mainActivity2) | f2.I0111I(interfaceC1582xqI0OooI11);
                    Object objI111oI2 = f2.I111oI();
                    if (zI0I0OlIO || objI111oI2 == c1495w7) {
                        objI111oI2 = new C1469vd(2, mainActivity2, interfaceC1582xqI0OooI11);
                        f2.II00(objI111oI2);
                    }
                    f2.I0OooI11(false);
                    Gn gnI111oI = AbstractC0643fo.I111oI(sb, (InterfaceC0080Gc) objI111oI2, f2);
                    lIlooOI0 liloooi0 = ((C1124on) interfaceC1582xqI0OooI11.getValue()).I00;
                    VehicleSelection vehicleSelection = ((C1124on) interfaceC1582xqI0OooI11.getValue()).I0l;
                    String vin = vehicleSelection != null ? vehicleSelection.getVin() : null;
                    f2.I1OlIO(-1224400529);
                    boolean zI0111I = f2.I0111I(interfaceC1582xqI0OooI11) | f2.I0I0OlIO(mainActivity2) | f2.I0I0OlIO(gnI111oI);
                    Object objI111oI3 = f2.I111oI();
                    if (zI0111I || objI111oI3 == c1495w7) {
                        str = "";
                        c1021n4 = new C1021n4(mainActivity2, gnI111oI, interfaceC1582xqI0OooI11, interfaceC1582xq7, (R3) null);
                        f2.II00(c1021n4);
                    } else {
                        str = "";
                        c1021n4 = objI111oI3;
                    }
                    f2.I0OooI11(false);
                    AbstractC0989mN.I0I1OIIo(liloooi0, vin, (InterfaceC0107Ic) c1021n4, f2);
                    InterfaceC0076Fl interfaceC0076Fl = (InterfaceC0076Fl) f2.I0O(AbstractC0948lm.I00);
                    lIlooOI0 liloooi1 = ((C1124on) interfaceC1582xqI0OooI11.getValue()).I00;
                    f2.I1OlIO(-1746271574);
                    boolean zI0111I2 = f2.I0111I(interfaceC1582xqI0OooI11) | f2.I0I0OlIO(fn3) | f2.I0I0OlIO(interfaceC0076Fl);
                    Object objI111oI4 = f2.I111oI();
                    if (zI0111I2 || objI111oI4 == c1495w7) {
                        objI111oI4 = new o0O1OI1I(interfaceC0076Fl, fn3, interfaceC1582xqI0OooI11);
                        f2.II00(objI111oI4);
                    }
                    f2.I0OooI11(false);
                    AbstractC0989mN.I00o(interfaceC0076Fl, liloooi1, (InterfaceC0080Gc) objI111oI4, f2);
                    boolean z2 = ((C1124on) interfaceC1582xqI0OooI11.getValue()).I00 == lIlooOI0.I00o || ((C1124on) interfaceC1582xqI0OooI11.getValue()).I00 == lIlooOI0.I00oOIl || ((C1124on) interfaceC1582xqI0OooI11.getValue()).I00 == lIlooOI0.I0111I;
                    f2.I1OlIO(5004770);
                    boolean zI0I0OlIO2 = f2.I0I0OlIO(fn3);
                    Object objI111oI5 = f2.I111oI();
                    if (zI0I0OlIO2 || objI111oI5 == c1495w7) {
                        final int i3 = 1;
                        objI111oI5 = new InterfaceC0054Ec() { // from class: o0.gn
                            @Override // o0.InterfaceC0054Ec
                            public final Object I00() {
                                Object value;
                                switch (i3) {
                                    case 0:
                                        fn3.I00l0lo("check", false);
                                        break;
                                    case 1:
                                        fn3.I00oOIl(lIlooOI0.I00l0lo);
                                        break;
                                    case 2:
                                        fn3.I01ollo();
                                        break;
                                    case 3:
                                        fn3.I00oOIl(lIlooOI0.I0111I);
                                        break;
                                    case 4:
                                        fn3.I00oOIl(lIlooOI0.I00o);
                                        break;
                                    case 5:
                                        fn3.I00oOIl(lIlooOI0.I00oOIl);
                                        break;
                                    case 6:
                                        fn3.I0111I(false);
                                        break;
                                    case 7:
                                        fn3.I00oOIl(lIlooOI0.I00l0lo);
                                        break;
                                    case 8:
                                        fn3.I00oOIl(lIlooOI0.I00l0lo);
                                        break;
                                    case 9:
                                        fn3.I00oOIl(lIlooOI0.I00l0lo);
                                        break;
                                    case 10:
                                        fn3.I00l0lo("check", false);
                                        break;
                                    default:
                                        lIlooOI0 liloooi2 = lIlooOI0.I00l0lo;
                                        Fn fn4 = fn3;
                                        fn4.I00oOIl(liloooi2);
                                        C0468cF c0468cF = fn4.I001oI;
                                        do {
                                            value = c0468cF.getValue();
                                        } while (!c0468cF.I0111I(value, C1124on.I00((C1124on) value, lIlooOI0.I00l0lo, false, false, false, false, true, null, null, null, null, null, false, false, null, null, null, null, null, null, null, null, null, false, false, null, false, false, null, null, null, -130, 7)));
                                        return C1097oK.I00;
                                }
                                return C1097oK.I00;
                            }
                        };
                        f2.II00(objI111oI5);
                    }
                    f2.I0OooI11(false);
                    oIO1oo.I00(z2, (InterfaceC0054Ec) objI111oI5, f2, 0);
                    FillElement fillElement = androidx.compose.foundation.layout.I00I010l.I001oI;
                    InterfaceC1054no interfaceC1054noI00I010l = oIl0oo1o.I00I010l(ol0oIO11.I00o, false);
                    int i4 = f2.I1I00ol;
                    InterfaceC0752hv interfaceC0752hvI0OOo01 = f2.I0OOo01();
                    InterfaceC1232qp interfaceC1232qpI101oO = AbstractC0643fo.I101oO(f2, fillElement);
                    InterfaceC1345t2.I000.getClass();
                    R2 r2 = C1295s2.I000;
                    f2.I1l00o();
                    if (f2.I11oIl) {
                        f2.I0O01I1o(r2);
                    } else {
                        f2.II0lOOl();
                    }
                    Dv.I0OooI11(interfaceC1054noI00I010l, f2, C1295s2.I00o);
                    Dv.I0OooI11(interfaceC0752hvI0OOo01, f2, C1295s2.I00l0lo);
                    OIOIIOOI oioiiooi = C1295s2.I00oOIl;
                    if (f2.I11oIl || !AbstractC0280Uh.I00oOIl(f2.I111oI(), Integer.valueOf(i4))) {
                        P0.I0l1ol1I(i4, f2, i4, oioiiooi);
                    }
                    Dv.I0OooI11(interfaceC1232qpI101oO, f2, C1295s2.I00I010l);
                    int iOrdinal = ((C1124on) interfaceC1582xqI0OooI11.getValue()).I00.ordinal();
                    if (iOrdinal != 0) {
                        ll01O0I ll01o0i = this.I00oOIl;
                        if (iOrdinal != 1) {
                            if (iOrdinal == 2) {
                                interfaceC1582xq = interfaceC1582xqI0OooI11;
                                i2 = 5004770;
                                f2.I1OlIO(-1228861014);
                                String displayTitle = ((C1124on) interfaceC1582xq.getValue()).I01ollo;
                                if (displayTitle == null) {
                                    VehicleSelection vehicleSelection2 = ((C1124on) interfaceC1582xq.getValue()).I0l;
                                    displayTitle = vehicleSelection2 != null ? vehicleSelection2.getDisplayTitle() : "飞凡汽车 R7";
                                } else {
                                    if (AbstractC1608yF.I1IIO1l(displayTitle)) {
                                        displayTitle = null;
                                    }
                                    if (displayTitle == null) {
                                        VehicleSelection vehicleSelection3 = ((C1124on) interfaceC1582xq.getValue()).I0l;
                                        displayTitle = vehicleSelection3 != null ? vehicleSelection3.getDisplayTitle() : "飞凡汽车 R7";
                                    }
                                }
                                MileageSummary mileageSummary = ((C1124on) interfaceC1582xq.getValue()).I0I0OlIO;
                                f2.I1OlIO(5004770);
                                boolean zI0I0OlIO3 = f2.I0I0OlIO(fn3);
                                Object objI111oI6 = f2.I111oI();
                                if (zI0I0OlIO3 || objI111oI6 == c1495w7) {
                                    c1495w5 = c1495w7;
                                    I00o i00o = new I00o(1, fn3, Fn.class, "setBatteryCapacityKwh", "setBatteryCapacityKwh(D)V", 0, 0, 9);
                                    f2.II00(i00o);
                                    objI111oI6 = i00o;
                                } else {
                                    c1495w5 = c1495w7;
                                }
                                f2.I0OooI11(false);
                                InterfaceC0080Gc interfaceC0080Gc = (InterfaceC0080Gc) ((AbstractC0192Oc) objI111oI6);
                                f2.I1OlIO(5004770);
                                boolean zI0I0OlIO4 = f2.I0I0OlIO(fn3);
                                Object objI111oI7 = f2.I111oI();
                                if (zI0I0OlIO4 || objI111oI7 == c1495w5) {
                                    final int i5 = 7;
                                    objI111oI7 = new InterfaceC0054Ec() { // from class: o0.gn
                                        @Override // o0.InterfaceC0054Ec
                                        public final Object I00() {
                                            Object value;
                                            switch (i5) {
                                                case 0:
                                                    fn3.I00l0lo("check", false);
                                                    break;
                                                case 1:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 2:
                                                    fn3.I01ollo();
                                                    break;
                                                case 3:
                                                    fn3.I00oOIl(lIlooOI0.I0111I);
                                                    break;
                                                case 4:
                                                    fn3.I00oOIl(lIlooOI0.I00o);
                                                    break;
                                                case 5:
                                                    fn3.I00oOIl(lIlooOI0.I00oOIl);
                                                    break;
                                                case 6:
                                                    fn3.I0111I(false);
                                                    break;
                                                case 7:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 8:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 9:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 10:
                                                    fn3.I00l0lo("check", false);
                                                    break;
                                                default:
                                                    lIlooOI0 liloooi2 = lIlooOI0.I00l0lo;
                                                    Fn fn4 = fn3;
                                                    fn4.I00oOIl(liloooi2);
                                                    C0468cF c0468cF = fn4.I001oI;
                                                    do {
                                                        value = c0468cF.getValue();
                                                    } while (!c0468cF.I0111I(value, C1124on.I00((C1124on) value, lIlooOI0.I00l0lo, false, false, false, false, true, null, null, null, null, null, false, false, null, null, null, null, null, null, null, null, null, false, false, null, false, false, null, null, null, -130, 7)));
                                                    return C1097oK.I00;
                                            }
                                            return C1097oK.I00;
                                        }
                                    };
                                    f2.II00(objI111oI7);
                                }
                                InterfaceC0054Ec interfaceC0054Ec = (InterfaceC0054Ec) objI111oI7;
                                f2.I0OooI11(false);
                                c1495w6 = c1495w5;
                                AbstractC0559e5.I01ollo(displayTitle, mileageSummary, interfaceC0080Gc, interfaceC0054Ec, f2, 0);
                                f2.I0OooI11(false);
                            } else if (iOrdinal == 3) {
                                interfaceC1582xq = interfaceC1582xqI0OooI11;
                                f2.I1OlIO(-1228844382);
                                String displayTitle2 = ((C1124on) interfaceC1582xq.getValue()).I01ollo;
                                if (displayTitle2 == null) {
                                    VehicleSelection vehicleSelection4 = ((C1124on) interfaceC1582xq.getValue()).I0l;
                                    displayTitle2 = vehicleSelection4 != null ? vehicleSelection4.getDisplayTitle() : "飞凡汽车 R7";
                                } else {
                                    if (AbstractC1608yF.I1IIO1l(displayTitle2)) {
                                        displayTitle2 = null;
                                    }
                                    if (displayTitle2 == null) {
                                        VehicleSelection vehicleSelection5 = ((C1124on) interfaceC1582xq.getValue()).I0l;
                                        displayTitle2 = vehicleSelection5 != null ? vehicleSelection5.getDisplayTitle() : "飞凡汽车 R7";
                                    }
                                }
                                VehicleStatus vehicleStatus = ((C1124on) interfaceC1582xq.getValue()).I0l1OIo0;
                                Double estimatedKwhPer100Km = ((C1124on) interfaceC1582xq.getValue()).I0I0OlIO.getEstimatedKwhPer100Km();
                                i2 = 5004770;
                                f2.I1OlIO(5004770);
                                fn3 = fn3;
                                boolean zI0I0OlIO5 = f2.I0I0OlIO(fn3);
                                Object objI111oI8 = f2.I111oI();
                                c1495w6 = c1495w7;
                                if (zI0I0OlIO5 || objI111oI8 == c1495w6) {
                                    final int i6 = 8;
                                    objI111oI8 = new InterfaceC0054Ec() { // from class: o0.gn
                                        @Override // o0.InterfaceC0054Ec
                                        public final Object I00() {
                                            Object value;
                                            switch (i6) {
                                                case 0:
                                                    fn3.I00l0lo("check", false);
                                                    break;
                                                case 1:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 2:
                                                    fn3.I01ollo();
                                                    break;
                                                case 3:
                                                    fn3.I00oOIl(lIlooOI0.I0111I);
                                                    break;
                                                case 4:
                                                    fn3.I00oOIl(lIlooOI0.I00o);
                                                    break;
                                                case 5:
                                                    fn3.I00oOIl(lIlooOI0.I00oOIl);
                                                    break;
                                                case 6:
                                                    fn3.I0111I(false);
                                                    break;
                                                case 7:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 8:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 9:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 10:
                                                    fn3.I00l0lo("check", false);
                                                    break;
                                                default:
                                                    lIlooOI0 liloooi2 = lIlooOI0.I00l0lo;
                                                    Fn fn4 = fn3;
                                                    fn4.I00oOIl(liloooi2);
                                                    C0468cF c0468cF = fn4.I001oI;
                                                    do {
                                                        value = c0468cF.getValue();
                                                    } while (!c0468cF.I0111I(value, C1124on.I00((C1124on) value, lIlooOI0.I00l0lo, false, false, false, false, true, null, null, null, null, null, false, false, null, null, null, null, null, null, null, null, null, false, false, null, false, false, null, null, null, -130, 7)));
                                                    return C1097oK.I00;
                                            }
                                            return C1097oK.I00;
                                        }
                                    };
                                    f2.II00(objI111oI8);
                                }
                                f2.I0OooI11(false);
                                AbstractC1288rw.I00I010l(displayTitle2, vehicleStatus, estimatedKwhPer100Km, (InterfaceC0054Ec) objI111oI8, f2, 0);
                                f2.I0OooI11(false);
                            } else {
                                if (iOrdinal != 4) {
                                    f2.I1OlIO(-1228930477);
                                    f2.I0OooI11(false);
                                    throw new C1594y1();
                                }
                                f2.I1OlIO(-1228826494);
                                C1124on c1124on = (C1124on) interfaceC1582xqI0OooI11.getValue();
                                f2.I1OlIO(5004770);
                                boolean zI0I0OlIO6 = f2.I0I0OlIO(fn3);
                                Object objI111oI9 = f2.I111oI();
                                if (zI0I0OlIO6 || objI111oI9 == c1495w7) {
                                    final int i7 = 9;
                                    objI111oI9 = new InterfaceC0054Ec() { // from class: o0.gn
                                        @Override // o0.InterfaceC0054Ec
                                        public final Object I00() {
                                            Object value;
                                            switch (i7) {
                                                case 0:
                                                    fn3.I00l0lo("check", false);
                                                    break;
                                                case 1:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 2:
                                                    fn3.I01ollo();
                                                    break;
                                                case 3:
                                                    fn3.I00oOIl(lIlooOI0.I0111I);
                                                    break;
                                                case 4:
                                                    fn3.I00oOIl(lIlooOI0.I00o);
                                                    break;
                                                case 5:
                                                    fn3.I00oOIl(lIlooOI0.I00oOIl);
                                                    break;
                                                case 6:
                                                    fn3.I0111I(false);
                                                    break;
                                                case 7:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 8:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 9:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 10:
                                                    fn3.I00l0lo("check", false);
                                                    break;
                                                default:
                                                    lIlooOI0 liloooi2 = lIlooOI0.I00l0lo;
                                                    Fn fn4 = fn3;
                                                    fn4.I00oOIl(liloooi2);
                                                    C0468cF c0468cF = fn4.I001oI;
                                                    do {
                                                        value = c0468cF.getValue();
                                                    } while (!c0468cF.I0111I(value, C1124on.I00((C1124on) value, lIlooOI0.I00l0lo, false, false, false, false, true, null, null, null, null, null, false, false, null, null, null, null, null, null, null, null, null, false, false, null, false, false, null, null, null, -130, 7)));
                                                    return C1097oK.I00;
                                            }
                                            return C1097oK.I00;
                                        }
                                    };
                                    f2.II00(objI111oI9);
                                }
                                InterfaceC0054Ec interfaceC0054Ec2 = (InterfaceC0054Ec) objI111oI9;
                                f2.I0OooI11(false);
                                f2.I1OlIO(5004770);
                                boolean zI0I0OlIO7 = f2.I0I0OlIO(fn3);
                                Object objI111oI10 = f2.I111oI();
                                if (zI0I0OlIO7 || objI111oI10 == c1495w7) {
                                    interfaceC1582xq4 = interfaceC1582xq5;
                                    interfaceC1582xq = interfaceC1582xqI0OooI11;
                                    mainActivity = mainActivity2;
                                    z = false;
                                    O1o1oO1l o1o1oO1l3 = new O1o1oO1l(0, fn3, Fn.class, "loadVehiclesAndStatus", "loadVehiclesAndStatus()V", 0, 0, 8);
                                    f2.II00(o1o1oO1l3);
                                    objI111oI10 = o1o1oO1l3;
                                } else {
                                    interfaceC1582xq4 = interfaceC1582xq5;
                                    interfaceC1582xq = interfaceC1582xqI0OooI11;
                                    mainActivity = mainActivity2;
                                    z = false;
                                }
                                f2.I0OooI11(z);
                                InterfaceC0054Ec interfaceC0054Ec3 = (InterfaceC0054Ec) ((AbstractC0192Oc) objI111oI10);
                                f2.I1OlIO(5004770);
                                boolean zI0I0OlIO8 = f2.I0I0OlIO(fn3);
                                Object objI111oI11 = f2.I111oI();
                                if (zI0I0OlIO8 || objI111oI11 == c1495w7) {
                                    I00o i00o2 = new I00o(1, fn3, Fn.class, "switchVehicle", "switchVehicle(Ljava/lang/String;)V", 0, 0, 10);
                                    f2.II00(i00o2);
                                    objI111oI11 = i00o2;
                                }
                                f2.I0OooI11(z);
                                InterfaceC0080Gc interfaceC0080Gc2 = (InterfaceC0080Gc) ((AbstractC0192Oc) objI111oI11);
                                f2.I1OlIO(5004770);
                                boolean zI0I0OlIO9 = f2.I0I0OlIO(fn3);
                                Object objI111oI12 = f2.I111oI();
                                if (zI0I0OlIO9 || objI111oI12 == c1495w7) {
                                    I00o i00o3 = new I00o(1, fn3, Fn.class, "saveLoginPhoneAndReload", "saveLoginPhoneAndReload(Ljava/lang/String;)V", 0, 0, 11);
                                    f2.II00(i00o3);
                                    objI111oI12 = i00o3;
                                }
                                f2.I0OooI11(z);
                                InterfaceC0080Gc interfaceC0080Gc3 = (InterfaceC0080Gc) ((AbstractC0192Oc) objI111oI12);
                                f2.I1OlIO(5004770);
                                boolean zI0I0OlIO10 = f2.I0I0OlIO(fn3);
                                Object objI111oI13 = f2.I111oI();
                                if (zI0I0OlIO10 || objI111oI13 == c1495w7) {
                                    I00o i00o4 = new I00o(1, fn3, Fn.class, "saveManualVin", "saveManualVin(Ljava/lang/String;)V", 0, 0, 12);
                                    f2.II00(i00o4);
                                    objI111oI13 = i00o4;
                                }
                                f2.I0OooI11(z);
                                InterfaceC0080Gc interfaceC0080Gc4 = (InterfaceC0080Gc) ((AbstractC0192Oc) objI111oI13);
                                f2.I1OlIO(5004770);
                                boolean zI0I0OlIO11 = f2.I0I0OlIO(fn3);
                                Object objI111oI14 = f2.I111oI();
                                if (zI0I0OlIO11 || objI111oI14 == c1495w7) {
                                    C0895kn c0895kn = new C0895kn(3, fn3, Fn.class, "saveDebugSigningOverride", "saveDebugSigningOverride(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V", 0, 0);
                                    f2.II00(c0895kn);
                                    objI111oI14 = c0895kn;
                                }
                                f2.I0OooI11(z);
                                InterfaceC0124Jc interfaceC0124Jc = (InterfaceC0124Jc) ((AbstractC0192Oc) objI111oI14);
                                f2.I1OlIO(5004770);
                                boolean zI0I0OlIO12 = f2.I0I0OlIO(fn3);
                                Object objI111oI15 = f2.I111oI();
                                if (zI0I0OlIO12 || objI111oI15 == c1495w7) {
                                    o1o1oO1l2 = new O1o1oO1l(0, fn3, Fn.class, "clearDebugSigningOverride", "clearDebugSigningOverride()V", 0, 0, 9);
                                    f2.II00(o1o1oO1l2);
                                } else {
                                    o1o1oO1l2 = objI111oI15;
                                }
                                f2.I0OooI11(z);
                                InterfaceC0054Ec interfaceC0054Ec4 = (InterfaceC0054Ec) ((AbstractC0192Oc) o1o1oO1l2);
                                f2.I1OlIO(5004770);
                                boolean zI0I0OlIO13 = f2.I0I0OlIO(fn3);
                                Object objI111oI16 = f2.I111oI();
                                if (zI0I0OlIO13 || objI111oI16 == c1495w7) {
                                    final int i8 = 10;
                                    objI111oI16 = new InterfaceC0054Ec() { // from class: o0.gn
                                        @Override // o0.InterfaceC0054Ec
                                        public final Object I00() {
                                            Object value;
                                            switch (i8) {
                                                case 0:
                                                    fn3.I00l0lo("check", false);
                                                    break;
                                                case 1:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 2:
                                                    fn3.I01ollo();
                                                    break;
                                                case 3:
                                                    fn3.I00oOIl(lIlooOI0.I0111I);
                                                    break;
                                                case 4:
                                                    fn3.I00oOIl(lIlooOI0.I00o);
                                                    break;
                                                case 5:
                                                    fn3.I00oOIl(lIlooOI0.I00oOIl);
                                                    break;
                                                case 6:
                                                    fn3.I0111I(false);
                                                    break;
                                                case 7:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 8:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 9:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 10:
                                                    fn3.I00l0lo("check", false);
                                                    break;
                                                default:
                                                    lIlooOI0 liloooi2 = lIlooOI0.I00l0lo;
                                                    Fn fn4 = fn3;
                                                    fn4.I00oOIl(liloooi2);
                                                    C0468cF c0468cF = fn4.I001oI;
                                                    do {
                                                        value = c0468cF.getValue();
                                                    } while (!c0468cF.I0111I(value, C1124on.I00((C1124on) value, lIlooOI0.I00l0lo, false, false, false, false, true, null, null, null, null, null, false, false, null, null, null, null, null, null, null, null, null, false, false, null, false, false, null, null, null, -130, 7)));
                                                    return C1097oK.I00;
                                            }
                                            return C1097oK.I00;
                                        }
                                    };
                                    f2.II00(objI111oI16);
                                }
                                InterfaceC0054Ec interfaceC0054Ec5 = (InterfaceC0054Ec) objI111oI16;
                                f2.I0OooI11(z);
                                f2.I1OlIO(5004770);
                                boolean zI0I0OlIO14 = f2.I0I0OlIO(fn3);
                                Object objI111oI17 = f2.I111oI();
                                if (zI0I0OlIO14 || objI111oI17 == c1495w7) {
                                    final int i9 = 11;
                                    objI111oI17 = new InterfaceC0054Ec() { // from class: o0.gn
                                        @Override // o0.InterfaceC0054Ec
                                        public final Object I00() {
                                            Object value;
                                            switch (i9) {
                                                case 0:
                                                    fn3.I00l0lo("check", false);
                                                    break;
                                                case 1:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 2:
                                                    fn3.I01ollo();
                                                    break;
                                                case 3:
                                                    fn3.I00oOIl(lIlooOI0.I0111I);
                                                    break;
                                                case 4:
                                                    fn3.I00oOIl(lIlooOI0.I00o);
                                                    break;
                                                case 5:
                                                    fn3.I00oOIl(lIlooOI0.I00oOIl);
                                                    break;
                                                case 6:
                                                    fn3.I0111I(false);
                                                    break;
                                                case 7:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 8:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 9:
                                                    fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                    break;
                                                case 10:
                                                    fn3.I00l0lo("check", false);
                                                    break;
                                                default:
                                                    lIlooOI0 liloooi2 = lIlooOI0.I00l0lo;
                                                    Fn fn4 = fn3;
                                                    fn4.I00oOIl(liloooi2);
                                                    C0468cF c0468cF = fn4.I001oI;
                                                    do {
                                                        value = c0468cF.getValue();
                                                    } while (!c0468cF.I0111I(value, C1124on.I00((C1124on) value, lIlooOI0.I00l0lo, false, false, false, false, true, null, null, null, null, null, false, false, null, null, null, null, null, null, null, null, null, false, false, null, false, false, null, null, null, -130, 7)));
                                                    return C1097oK.I00;
                                            }
                                            return C1097oK.I00;
                                        }
                                    };
                                    f2.II00(objI111oI17);
                                }
                                InterfaceC0054Ec interfaceC0054Ec6 = (InterfaceC0054Ec) objI111oI17;
                                Object objI00I010l3 = O8.I00I010l(f2, z, 5004770);
                                if (objI00I010l3 == c1495w7) {
                                    objI00I010l3 = new C0582ee(interfaceC1582xq4, 22);
                                    f2.II00(objI00I010l3);
                                }
                                InterfaceC0054Ec interfaceC0054Ec7 = (InterfaceC0054Ec) objI00I010l3;
                                f2.I0OooI11(z);
                                f2.I1OlIO(-1633490746);
                                boolean zI0I0OlIO15 = f2.I0I0OlIO(fn3) | f2.I0I0OlIO(mainActivity);
                                Object objI111oI18 = f2.I111oI();
                                if (zI0I0OlIO15 || objI111oI18 == c1495w7) {
                                    final int i10 = 1;
                                    objI111oI18 = new InterfaceC0054Ec() { // from class: o0.jn
                                        @Override // o0.InterfaceC0054Ec
                                        public final Object I00() {
                                            Object value;
                                            String strI00l0lo;
                                            Object value2;
                                            Object value3;
                                            switch (i10) {
                                                case 0:
                                                    Fn fn4 = fn3;
                                                    Context applicationContext = mainActivity.getApplicationContext();
                                                    AbstractC0280Uh.I0I1OIIo(applicationContext, "getApplicationContext(...)");
                                                    C0468cF c0468cF = fn4.I001oI;
                                                    Context applicationContext2 = applicationContext.getApplicationContext();
                                                    if (AbstractC0280Uh.I0O01I1o(applicationContext2, "android.permission.BLUETOOTH_CONNECT") == 0) {
                                                        VehicleSelection vehicleSelection6 = ((C1124on) c0468cF.getValue()).I0l;
                                                        if (vehicleSelection6 == null || (strI00l0lo = vehicleSelection6.getVin()) == null) {
                                                            strI00l0lo = fn4.I000.I001oI.I00l0lo();
                                                        }
                                                        if (AbstractC1608yF.I1IIO1l(strI00l0lo)) {
                                                            do {
                                                                value2 = c0468cF.getValue();
                                                            } while (!c0468cF.I0111I(value2, C1124on.I00((C1124on) value2, null, false, false, false, false, false, null, null, null, null, null, false, false, null, null, null, null, null, null, new CommandExecutionState.Failure("连接蓝牙钥匙", "尚未选择车辆，请先下拉刷新车辆列表", false, 4, null), null, null, false, false, null, false, false, null, null, null, -16777217, 7)));
                                                        } else {
                                                            AbstractC0280Uh.I101oO(AbstractC0643fo.I0looI(fn4), null, new C1379tn(fn4, applicationContext2, strI00l0lo, null), 3);
                                                        }
                                                    } else {
                                                        do {
                                                            value = c0468cF.getValue();
                                                        } while (!c0468cF.I0111I(value, C1124on.I00((C1124on) value, null, false, false, false, false, false, null, null, null, null, null, false, false, null, null, null, null, null, null, new CommandExecutionState.Failure("连接蓝牙钥匙", "请先授予「附近设备」蓝牙权限", false, 4, null), null, null, false, false, null, false, false, null, null, null, -16777217, 7)));
                                                    }
                                                    break;
                                                default:
                                                    Fn fn5 = fn3;
                                                    Context applicationContext3 = mainActivity.getApplicationContext();
                                                    UE ue = fn5.I00l0lo;
                                                    if (ue != null) {
                                                        ue.I001oI(null);
                                                    }
                                                    if (applicationContext3 != null) {
                                                        C0727hK c0727hK = C0727hK.I00;
                                                        C0727hK.I10();
                                                        int i11 = DigitalKeyForegroundService.I0I0OlIO;
                                                        Context applicationContext4 = applicationContext3.getApplicationContext();
                                                        AbstractC0280Uh.I0I1OIIo(applicationContext4, "getApplicationContext(...)");
                                                        AbstractC1284rs.I111oI(applicationContext4);
                                                        Context applicationContext5 = applicationContext3.getApplicationContext();
                                                        AbstractC0280Uh.I0I1OIIo(applicationContext5, "getApplicationContext(...)");
                                                        C0727hK.I0ooI = false;
                                                        C0727hK.I00o = false;
                                                        C0727hK.I0111I = false;
                                                        C0727hK.I00oOIl = -1;
                                                        C0727hK.I0l = null;
                                                        C0727hK.I0l1ol1I = "";
                                                        C0727hK.I0oIIIl0 = "";
                                                        try {
                                                            applicationContext5.getApplicationContext().getSharedPreferences("risingkey_ble_meta", 0).edit().clear().apply();
                                                        } catch (Throwable th) {
                                                            O0oolO.I00l0lo(th);
                                                        }
                                                        try {
                                                            applicationContext5.getApplicationContext().getSharedPreferences("uaes_sp_zero_one", 0).edit().remove("key_info").remove("SP_CAR_KEY_ID").apply();
                                                        } catch (Throwable th2) {
                                                            O0oolO.I00l0lo(th2);
                                                        }
                                                    }
                                                    ((KB) fn5.I000.I01ollo.I001oI).I00();
                                                    C0468cF c0468cF2 = fn5.I001oI;
                                                    do {
                                                        value3 = c0468cF2.getValue();
                                                    } while (!c0468cF2.I0111I(value3, C1124on.I00((C1124on) value3, lIlooOI0.I00I010l, false, false, false, false, false, null, null, null, null, null, false, false, D8.I00I010l, null, null, null, null, null, CommandExecutionState.Idle.INSTANCE, null, null, false, false, null, false, false, null, "已退出登录", null, -33292330, 1)));
                                                    break;
                                            }
                                            return C1097oK.I00;
                                        }
                                    };
                                    f2.II00(objI111oI18);
                                }
                                f2.I0OooI11(z);
                                interfaceC1582xq5 = interfaceC1582xq4;
                                liliiiol = liliiiol;
                                interfaceC1582xq6 = interfaceC1582xq6;
                                IE.I001oI(c1124on, interfaceC0054Ec2, interfaceC0054Ec3, interfaceC0080Gc2, interfaceC0080Gc3, interfaceC0080Gc4, interfaceC0124Jc, interfaceC0054Ec4, ll01o0i, interfaceC0054Ec5, interfaceC0054Ec6, interfaceC0054Ec7, (InterfaceC0054Ec) objI111oI18, f2, 0);
                                f2 = f2;
                                f2.I0OooI11(z);
                                fn = fn3;
                                c1495w2 = c1495w7;
                                i = 5004770;
                            }
                            c1495w2 = c1495w6;
                            fn = fn3;
                            i = i2;
                        } else {
                            interfaceC1582xq6 = interfaceC1582xq6;
                            liliiiol = liliiiol;
                            interfaceC1582xq = interfaceC1582xqI0OooI11;
                            f2.I1OlIO(-1228917856);
                            C1124on c1124on2 = (C1124on) interfaceC1582xq.getValue();
                            f2.I1OlIO(5004770);
                            boolean zI0I0OlIO16 = f2.I0I0OlIO(fn3);
                            Object objI111oI19 = f2.I111oI();
                            if (zI0I0OlIO16 || objI111oI19 == c1495w7) {
                                final int i11 = 2;
                                objI111oI19 = new InterfaceC0054Ec() { // from class: o0.gn
                                    @Override // o0.InterfaceC0054Ec
                                    public final Object I00() {
                                        Object value;
                                        switch (i11) {
                                            case 0:
                                                fn3.I00l0lo("check", false);
                                                break;
                                            case 1:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 2:
                                                fn3.I01ollo();
                                                break;
                                            case 3:
                                                fn3.I00oOIl(lIlooOI0.I0111I);
                                                break;
                                            case 4:
                                                fn3.I00oOIl(lIlooOI0.I00o);
                                                break;
                                            case 5:
                                                fn3.I00oOIl(lIlooOI0.I00oOIl);
                                                break;
                                            case 6:
                                                fn3.I0111I(false);
                                                break;
                                            case 7:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 8:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 9:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 10:
                                                fn3.I00l0lo("check", false);
                                                break;
                                            default:
                                                lIlooOI0 liloooi2 = lIlooOI0.I00l0lo;
                                                Fn fn4 = fn3;
                                                fn4.I00oOIl(liloooi2);
                                                C0468cF c0468cF = fn4.I001oI;
                                                do {
                                                    value = c0468cF.getValue();
                                                } while (!c0468cF.I0111I(value, C1124on.I00((C1124on) value, lIlooOI0.I00l0lo, false, false, false, false, true, null, null, null, null, null, false, false, null, null, null, null, null, null, null, null, null, false, false, null, false, false, null, null, null, -130, 7)));
                                                return C1097oK.I00;
                                        }
                                        return C1097oK.I00;
                                    }
                                };
                                f2.II00(objI111oI19);
                            }
                            InterfaceC0054Ec interfaceC0054Ec8 = (InterfaceC0054Ec) objI111oI19;
                            f2.I0OooI11(false);
                            f2.I1OlIO(5004770);
                            boolean zI0I0OlIO17 = f2.I0I0OlIO(fn3);
                            Object objI111oI20 = f2.I111oI();
                            if (zI0I0OlIO17 || objI111oI20 == c1495w7) {
                                c1495w4 = c1495w7;
                                objI111oI20 = new O1o1oO1l(0, fn3, Fn.class, "loadVehiclesAndStatus", "loadVehiclesAndStatus()V", 0, 0, 12);
                                f2.II00(objI111oI20);
                            } else {
                                c1495w4 = c1495w7;
                            }
                            f2.I0OooI11(false);
                            InterfaceC0054Ec interfaceC0054Ec9 = (InterfaceC0054Ec) ((AbstractC0192Oc) objI111oI20);
                            f2.I1OlIO(5004770);
                            boolean zI0I0OlIO18 = f2.I0I0OlIO(fn3);
                            Object objI111oI21 = f2.I111oI();
                            if (zI0I0OlIO18 || objI111oI21 == c1495w4) {
                                final int i12 = 3;
                                objI111oI21 = new InterfaceC0054Ec() { // from class: o0.gn
                                    @Override // o0.InterfaceC0054Ec
                                    public final Object I00() {
                                        Object value;
                                        switch (i12) {
                                            case 0:
                                                fn3.I00l0lo("check", false);
                                                break;
                                            case 1:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 2:
                                                fn3.I01ollo();
                                                break;
                                            case 3:
                                                fn3.I00oOIl(lIlooOI0.I0111I);
                                                break;
                                            case 4:
                                                fn3.I00oOIl(lIlooOI0.I00o);
                                                break;
                                            case 5:
                                                fn3.I00oOIl(lIlooOI0.I00oOIl);
                                                break;
                                            case 6:
                                                fn3.I0111I(false);
                                                break;
                                            case 7:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 8:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 9:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 10:
                                                fn3.I00l0lo("check", false);
                                                break;
                                            default:
                                                lIlooOI0 liloooi2 = lIlooOI0.I00l0lo;
                                                Fn fn4 = fn3;
                                                fn4.I00oOIl(liloooi2);
                                                C0468cF c0468cF = fn4.I001oI;
                                                do {
                                                    value = c0468cF.getValue();
                                                } while (!c0468cF.I0111I(value, C1124on.I00((C1124on) value, lIlooOI0.I00l0lo, false, false, false, false, true, null, null, null, null, null, false, false, null, null, null, null, null, null, null, null, null, false, false, null, false, false, null, null, null, -130, 7)));
                                                return C1097oK.I00;
                                        }
                                        return C1097oK.I00;
                                    }
                                };
                                f2.II00(objI111oI21);
                            }
                            InterfaceC0054Ec interfaceC0054Ec10 = (InterfaceC0054Ec) objI111oI21;
                            f2.I0OooI11(false);
                            f2.I1OlIO(5004770);
                            boolean zI0I0OlIO19 = f2.I0I0OlIO(fn3);
                            Object objI111oI22 = f2.I111oI();
                            if (zI0I0OlIO19 || objI111oI22 == c1495w4) {
                                final int i13 = 4;
                                objI111oI22 = new InterfaceC0054Ec() { // from class: o0.gn
                                    @Override // o0.InterfaceC0054Ec
                                    public final Object I00() {
                                        Object value;
                                        switch (i13) {
                                            case 0:
                                                fn3.I00l0lo("check", false);
                                                break;
                                            case 1:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 2:
                                                fn3.I01ollo();
                                                break;
                                            case 3:
                                                fn3.I00oOIl(lIlooOI0.I0111I);
                                                break;
                                            case 4:
                                                fn3.I00oOIl(lIlooOI0.I00o);
                                                break;
                                            case 5:
                                                fn3.I00oOIl(lIlooOI0.I00oOIl);
                                                break;
                                            case 6:
                                                fn3.I0111I(false);
                                                break;
                                            case 7:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 8:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 9:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 10:
                                                fn3.I00l0lo("check", false);
                                                break;
                                            default:
                                                lIlooOI0 liloooi2 = lIlooOI0.I00l0lo;
                                                Fn fn4 = fn3;
                                                fn4.I00oOIl(liloooi2);
                                                C0468cF c0468cF = fn4.I001oI;
                                                do {
                                                    value = c0468cF.getValue();
                                                } while (!c0468cF.I0111I(value, C1124on.I00((C1124on) value, lIlooOI0.I00l0lo, false, false, false, false, true, null, null, null, null, null, false, false, null, null, null, null, null, null, null, null, null, false, false, null, false, false, null, null, null, -130, 7)));
                                                return C1097oK.I00;
                                        }
                                        return C1097oK.I00;
                                    }
                                };
                                f2.II00(objI111oI22);
                            }
                            InterfaceC0054Ec interfaceC0054Ec11 = (InterfaceC0054Ec) objI111oI22;
                            f2.I0OooI11(false);
                            f2.I1OlIO(5004770);
                            boolean zI0I0OlIO20 = f2.I0I0OlIO(fn3);
                            Object objI111oI23 = f2.I111oI();
                            if (zI0I0OlIO20 || objI111oI23 == c1495w4) {
                                final int i14 = 5;
                                objI111oI23 = new InterfaceC0054Ec() { // from class: o0.gn
                                    @Override // o0.InterfaceC0054Ec
                                    public final Object I00() {
                                        Object value;
                                        switch (i14) {
                                            case 0:
                                                fn3.I00l0lo("check", false);
                                                break;
                                            case 1:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 2:
                                                fn3.I01ollo();
                                                break;
                                            case 3:
                                                fn3.I00oOIl(lIlooOI0.I0111I);
                                                break;
                                            case 4:
                                                fn3.I00oOIl(lIlooOI0.I00o);
                                                break;
                                            case 5:
                                                fn3.I00oOIl(lIlooOI0.I00oOIl);
                                                break;
                                            case 6:
                                                fn3.I0111I(false);
                                                break;
                                            case 7:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 8:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 9:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 10:
                                                fn3.I00l0lo("check", false);
                                                break;
                                            default:
                                                lIlooOI0 liloooi2 = lIlooOI0.I00l0lo;
                                                Fn fn4 = fn3;
                                                fn4.I00oOIl(liloooi2);
                                                C0468cF c0468cF = fn4.I001oI;
                                                do {
                                                    value = c0468cF.getValue();
                                                } while (!c0468cF.I0111I(value, C1124on.I00((C1124on) value, lIlooOI0.I00l0lo, false, false, false, false, true, null, null, null, null, null, false, false, null, null, null, null, null, null, null, null, null, false, false, null, false, false, null, null, null, -130, 7)));
                                                return C1097oK.I00;
                                        }
                                        return C1097oK.I00;
                                    }
                                };
                                f2.II00(objI111oI23);
                            }
                            InterfaceC0054Ec interfaceC0054Ec12 = (InterfaceC0054Ec) objI111oI23;
                            Object objI00I010l4 = O8.I00I010l(f2, false, 5004770);
                            if (objI00I010l4 == c1495w4) {
                                interfaceC1582xq3 = interfaceC1582xq5;
                                objI00I010l4 = new C0582ee(interfaceC1582xq3, 21);
                                f2.II00(objI00I010l4);
                            } else {
                                interfaceC1582xq3 = interfaceC1582xq5;
                            }
                            InterfaceC0054Ec interfaceC0054Ec13 = (InterfaceC0054Ec) objI00I010l4;
                            f2.I0OooI11(false);
                            f2.I1OlIO(-1633490746);
                            boolean zI0I0OlIO21 = f2.I0I0OlIO(fn3) | f2.I0I0OlIO(mainActivity2);
                            Object objI111oI24 = f2.I111oI();
                            if (zI0I0OlIO21 || objI111oI24 == c1495w4) {
                                final int i15 = 0;
                                objI111oI24 = new InterfaceC0054Ec() { // from class: o0.jn
                                    @Override // o0.InterfaceC0054Ec
                                    public final Object I00() {
                                        Object value;
                                        String strI00l0lo;
                                        Object value2;
                                        Object value3;
                                        switch (i15) {
                                            case 0:
                                                Fn fn4 = fn3;
                                                Context applicationContext = mainActivity2.getApplicationContext();
                                                AbstractC0280Uh.I0I1OIIo(applicationContext, "getApplicationContext(...)");
                                                C0468cF c0468cF = fn4.I001oI;
                                                Context applicationContext2 = applicationContext.getApplicationContext();
                                                if (AbstractC0280Uh.I0O01I1o(applicationContext2, "android.permission.BLUETOOTH_CONNECT") == 0) {
                                                    VehicleSelection vehicleSelection6 = ((C1124on) c0468cF.getValue()).I0l;
                                                    if (vehicleSelection6 == null || (strI00l0lo = vehicleSelection6.getVin()) == null) {
                                                        strI00l0lo = fn4.I000.I001oI.I00l0lo();
                                                    }
                                                    if (AbstractC1608yF.I1IIO1l(strI00l0lo)) {
                                                        do {
                                                            value2 = c0468cF.getValue();
                                                        } while (!c0468cF.I0111I(value2, C1124on.I00((C1124on) value2, null, false, false, false, false, false, null, null, null, null, null, false, false, null, null, null, null, null, null, new CommandExecutionState.Failure("连接蓝牙钥匙", "尚未选择车辆，请先下拉刷新车辆列表", false, 4, null), null, null, false, false, null, false, false, null, null, null, -16777217, 7)));
                                                    } else {
                                                        AbstractC0280Uh.I101oO(AbstractC0643fo.I0looI(fn4), null, new C1379tn(fn4, applicationContext2, strI00l0lo, null), 3);
                                                    }
                                                } else {
                                                    do {
                                                        value = c0468cF.getValue();
                                                    } while (!c0468cF.I0111I(value, C1124on.I00((C1124on) value, null, false, false, false, false, false, null, null, null, null, null, false, false, null, null, null, null, null, null, new CommandExecutionState.Failure("连接蓝牙钥匙", "请先授予「附近设备」蓝牙权限", false, 4, null), null, null, false, false, null, false, false, null, null, null, -16777217, 7)));
                                                }
                                                break;
                                            default:
                                                Fn fn5 = fn3;
                                                Context applicationContext3 = mainActivity2.getApplicationContext();
                                                UE ue = fn5.I00l0lo;
                                                if (ue != null) {
                                                    ue.I001oI(null);
                                                }
                                                if (applicationContext3 != null) {
                                                    C0727hK c0727hK = C0727hK.I00;
                                                    C0727hK.I10();
                                                    int i16 = DigitalKeyForegroundService.I0I0OlIO;
                                                    Context applicationContext4 = applicationContext3.getApplicationContext();
                                                    AbstractC0280Uh.I0I1OIIo(applicationContext4, "getApplicationContext(...)");
                                                    AbstractC1284rs.I111oI(applicationContext4);
                                                    Context applicationContext5 = applicationContext3.getApplicationContext();
                                                    AbstractC0280Uh.I0I1OIIo(applicationContext5, "getApplicationContext(...)");
                                                    C0727hK.I0ooI = false;
                                                    C0727hK.I00o = false;
                                                    C0727hK.I0111I = false;
                                                    C0727hK.I00oOIl = -1;
                                                    C0727hK.I0l = null;
                                                    C0727hK.I0l1ol1I = "";
                                                    C0727hK.I0oIIIl0 = "";
                                                    try {
                                                        applicationContext5.getApplicationContext().getSharedPreferences("risingkey_ble_meta", 0).edit().clear().apply();
                                                    } catch (Throwable th) {
                                                        O0oolO.I00l0lo(th);
                                                    }
                                                    try {
                                                        applicationContext5.getApplicationContext().getSharedPreferences("uaes_sp_zero_one", 0).edit().remove("key_info").remove("SP_CAR_KEY_ID").apply();
                                                    } catch (Throwable th2) {
                                                        O0oolO.I00l0lo(th2);
                                                    }
                                                }
                                                ((KB) fn5.I000.I01ollo.I001oI).I00();
                                                C0468cF c0468cF2 = fn5.I001oI;
                                                do {
                                                    value3 = c0468cF2.getValue();
                                                } while (!c0468cF2.I0111I(value3, C1124on.I00((C1124on) value3, lIlooOI0.I00I010l, false, false, false, false, false, null, null, null, null, null, false, false, D8.I00I010l, null, null, null, null, null, CommandExecutionState.Idle.INSTANCE, null, null, false, false, null, false, false, null, "已退出登录", null, -33292330, 1)));
                                                break;
                                        }
                                        return C1097oK.I00;
                                    }
                                };
                                f2.II00(objI111oI24);
                            }
                            InterfaceC0054Ec interfaceC0054Ec14 = (InterfaceC0054Ec) objI111oI24;
                            f2.I0OooI11(false);
                            f2.I1OlIO(-1633490746);
                            boolean zI0I0OlIO22 = f2.I0I0OlIO(fn3) | f2.I0I0OlIO(mainActivity2);
                            Object objI111oI25 = f2.I111oI();
                            if (zI0I0OlIO22 || objI111oI25 == c1495w4) {
                                objI111oI25 = new C1469vd(3, fn3, mainActivity2);
                                f2.II00(objI111oI25);
                            }
                            InterfaceC0080Gc interfaceC0080Gc5 = (InterfaceC0080Gc) objI111oI25;
                            f2.I0OooI11(false);
                            f2.I1OlIO(5004770);
                            boolean zI0I0OlIO23 = f2.I0I0OlIO(fn3);
                            Object objI111oI26 = f2.I111oI();
                            if (zI0I0OlIO23 || objI111oI26 == c1495w4) {
                                interfaceC1582xq5 = interfaceC1582xq3;
                                I00o i00o5 = new I00o(1, fn3, Fn.class, "renameVehicle", "renameVehicle(Ljava/lang/String;)V", 0, 0, 4);
                                f2.II00(i00o5);
                                objI111oI26 = i00o5;
                            } else {
                                interfaceC1582xq5 = interfaceC1582xq3;
                            }
                            f2.I0OooI11(false);
                            InterfaceC0080Gc interfaceC0080Gc6 = (InterfaceC0080Gc) ((AbstractC0192Oc) objI111oI26);
                            f2.I1OlIO(5004770);
                            boolean zI0I0OlIO24 = f2.I0I0OlIO(fn3);
                            Object objI111oI27 = f2.I111oI();
                            if (zI0I0OlIO24 || objI111oI27 == c1495w4) {
                                O1o1oO1l o1o1oO1l4 = new O1o1oO1l(0, fn3, Fn.class, "dismissOnboardingGuide", "dismissOnboardingGuide()V", 0, 0, 5);
                                f2.II00(o1o1oO1l4);
                                objI111oI27 = o1o1oO1l4;
                            }
                            f2.I0OooI11(false);
                            InterfaceC0054Ec interfaceC0054Ec15 = (InterfaceC0054Ec) ((AbstractC0192Oc) objI111oI27);
                            f2.I1OlIO(5004770);
                            boolean zI0I0OlIO25 = f2.I0I0OlIO(fn3);
                            Object objI111oI28 = f2.I111oI();
                            if (zI0I0OlIO25 || objI111oI28 == c1495w4) {
                                I00o i00o6 = new I00o(1, fn3, Fn.class, "executeClimatePreset", "executeClimatePreset(Z)V", 0, 0, 5);
                                f2.II00(i00o6);
                                objI111oI28 = i00o6;
                            }
                            f2.I0OooI11(false);
                            InterfaceC0080Gc interfaceC0080Gc7 = (InterfaceC0080Gc) ((AbstractC0192Oc) objI111oI28);
                            f2.I1OlIO(5004770);
                            boolean zI0I0OlIO26 = f2.I0I0OlIO(fn3);
                            Object objI111oI29 = f2.I111oI();
                            if (zI0I0OlIO26 || objI111oI29 == c1495w4) {
                                O1oI1olO o1oI1olO = new O1oI1olO(2, fn3, Fn.class, "saveClimatePreset", "saveClimatePreset(ZLcom/risingkey/app/data/model/ClimatePreset;)V", 0, 0, 3);
                                f2.II00(o1oI1olO);
                                objI111oI29 = o1oI1olO;
                            }
                            f2.I0OooI11(false);
                            InterfaceC0107Ic interfaceC0107Ic = (InterfaceC0107Ic) ((AbstractC0192Oc) objI111oI29);
                            f2.I1OlIO(5004770);
                            boolean zI0I0OlIO27 = f2.I0I0OlIO(fn3);
                            Object objI111oI30 = f2.I111oI();
                            if (zI0I0OlIO27 || objI111oI30 == c1495w4) {
                                final int i16 = 6;
                                objI111oI30 = new InterfaceC0054Ec() { // from class: o0.gn
                                    @Override // o0.InterfaceC0054Ec
                                    public final Object I00() {
                                        Object value;
                                        switch (i16) {
                                            case 0:
                                                fn3.I00l0lo("check", false);
                                                break;
                                            case 1:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 2:
                                                fn3.I01ollo();
                                                break;
                                            case 3:
                                                fn3.I00oOIl(lIlooOI0.I0111I);
                                                break;
                                            case 4:
                                                fn3.I00oOIl(lIlooOI0.I00o);
                                                break;
                                            case 5:
                                                fn3.I00oOIl(lIlooOI0.I00oOIl);
                                                break;
                                            case 6:
                                                fn3.I0111I(false);
                                                break;
                                            case 7:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 8:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 9:
                                                fn3.I00oOIl(lIlooOI0.I00l0lo);
                                                break;
                                            case 10:
                                                fn3.I00l0lo("check", false);
                                                break;
                                            default:
                                                lIlooOI0 liloooi2 = lIlooOI0.I00l0lo;
                                                Fn fn4 = fn3;
                                                fn4.I00oOIl(liloooi2);
                                                C0468cF c0468cF = fn4.I001oI;
                                                do {
                                                    value = c0468cF.getValue();
                                                } while (!c0468cF.I0111I(value, C1124on.I00((C1124on) value, lIlooOI0.I00l0lo, false, false, false, false, true, null, null, null, null, null, false, false, null, null, null, null, null, null, null, null, null, false, false, null, false, false, null, null, null, -130, 7)));
                                                return C1097oK.I00;
                                        }
                                        return C1097oK.I00;
                                    }
                                };
                                f2.II00(objI111oI30);
                            }
                            InterfaceC0054Ec interfaceC0054Ec16 = (InterfaceC0054Ec) objI111oI30;
                            f2.I0OooI11(false);
                            f2.I1OlIO(5004770);
                            boolean zI0I0OlIO28 = f2.I0I0OlIO(fn3);
                            Object objI111oI31 = f2.I111oI();
                            if (zI0I0OlIO28 || objI111oI31 == c1495w4) {
                                O1oI1olO o1oI1olO2 = new O1oI1olO(2, fn3, Fn.class, "saveSmartTravelPeriods", "saveSmartTravelPeriods(JLjava/util/List;)V", 0, 0, 4);
                                f2.II00(o1oI1olO2);
                                objI111oI31 = o1oI1olO2;
                            }
                            f2.I0OooI11(false);
                            InterfaceC0107Ic interfaceC0107Ic2 = (InterfaceC0107Ic) ((AbstractC0192Oc) objI111oI31);
                            f2.I1OlIO(5004770);
                            boolean zI0I0OlIO29 = f2.I0I0OlIO(fn3);
                            Object objI111oI32 = f2.I111oI();
                            if (zI0I0OlIO29 || objI111oI32 == c1495w4) {
                                O1oI1olO o1oI1olO3 = new O1oI1olO(2, fn3, Fn.class, "saveSmartTravelFunctions", "saveSmartTravelFunctions(JLjava/util/List;)V", 0, 0, 5);
                                f2.II00(o1oI1olO3);
                                objI111oI32 = o1oI1olO3;
                            }
                            f2.I0OooI11(false);
                            InterfaceC0107Ic interfaceC0107Ic3 = (InterfaceC0107Ic) ((AbstractC0192Oc) objI111oI32);
                            f2.I1OlIO(5004770);
                            boolean zI0I0OlIO30 = f2.I0I0OlIO(fn3);
                            Object objI111oI33 = f2.I111oI();
                            if (zI0I0OlIO30 || objI111oI33 == c1495w4) {
                                I00o i00o7 = new I00o(1, fn3, Fn.class, "executeSmartTravelScene", "executeSmartTravelScene(J)V", 0, 0, 6);
                                f2.II00(i00o7);
                                objI111oI33 = i00o7;
                            }
                            f2.I0OooI11(false);
                            InterfaceC0080Gc interfaceC0080Gc8 = (InterfaceC0080Gc) ((AbstractC0192Oc) objI111oI33);
                            f2.I1OlIO(5004770);
                            boolean zI0I0OlIO31 = f2.I0I0OlIO(fn3);
                            Object objI111oI34 = f2.I111oI();
                            if (zI0I0OlIO31 || objI111oI34 == c1495w4) {
                                I00o i00o8 = new I00o(1, fn3, Fn.class, "closeSmartTravelScene", "closeSmartTravelScene(J)V", 0, 0, 7);
                                f2.II00(i00o8);
                                objI111oI34 = i00o8;
                            }
                            f2.I0OooI11(false);
                            InterfaceC0080Gc interfaceC0080Gc9 = (InterfaceC0080Gc) ((AbstractC0192Oc) objI111oI34);
                            f2.I1OlIO(5004770);
                            boolean zI0I0OlIO32 = f2.I0I0OlIO(fn3);
                            Object objI111oI35 = f2.I111oI();
                            if (zI0I0OlIO32 || objI111oI35 == c1495w4) {
                                I00o i00o9 = new I00o(1, fn3, Fn.class, "executeCommand", "executeCommand(Lcom/risingkey/app/data/model/VehicleCommand;)V", 0, 0, 8);
                                f2.II00(i00o9);
                                objI111oI35 = i00o9;
                            }
                            f2.I0OooI11(false);
                            InterfaceC0080Gc interfaceC0080Gc10 = (InterfaceC0080Gc) ((AbstractC0192Oc) objI111oI35);
                            f2.I1OlIO(5004770);
                            boolean zI0I0OlIO33 = f2.I0I0OlIO(fn3);
                            Object objI111oI36 = f2.I111oI();
                            if (zI0I0OlIO33 || objI111oI36 == c1495w4) {
                                o1o1oO1l = new O1o1oO1l(0, fn3, Fn.class, "wakeupVehicle", "wakeupVehicle()V", 0, 0, 6);
                                f2.II00(o1o1oO1l);
                            } else {
                                o1o1oO1l = objI111oI36;
                            }
                            f2.I0OooI11(false);
                            InterfaceC0054Ec interfaceC0054Ec17 = (InterfaceC0054Ec) ((AbstractC0192Oc) o1o1oO1l);
                            f2.I1OlIO(5004770);
                            boolean zI0I0OlIO34 = f2.I0I0OlIO(fn3);
                            Object objI111oI37 = f2.I111oI();
                            if (zI0I0OlIO34 || objI111oI37 == c1495w4) {
                                objI111oI37 = new O1o1oO1l(fn3, 7);
                                f2.II00(objI111oI37);
                            }
                            f2.I0OooI11(false);
                            i = 5004770;
                            AbstractC0583ef.I00oOIl(c1124on2, interfaceC0054Ec8, interfaceC0054Ec9, interfaceC0054Ec10, interfaceC0054Ec11, interfaceC0054Ec12, ll01o0i, interfaceC0054Ec13, interfaceC0054Ec14, interfaceC0080Gc5, interfaceC0080Gc6, interfaceC0054Ec15, interfaceC0080Gc7, interfaceC0107Ic, interfaceC0054Ec16, interfaceC0107Ic2, interfaceC0107Ic3, interfaceC0080Gc8, interfaceC0080Gc9, interfaceC0080Gc10, interfaceC0054Ec17, (InterfaceC0054Ec) ((AbstractC0192Oc) objI111oI37), f2, 12582912);
                            f2 = f2;
                            f2.I0l1OIo0();
                            fn = fn3;
                            c1495w2 = c1495w4;
                        }
                    } else {
                        interfaceC1582xq6 = interfaceC1582xq6;
                        liliiiol = liliiiol;
                        interfaceC1582xq5 = interfaceC1582xq5;
                        interfaceC1582xq = interfaceC1582xqI0OooI11;
                        i = 5004770;
                        f2.I1OlIO(-1228932442);
                        C1124on c1124onI001oI = I001oI(interfaceC1582xq);
                        f2.I1OlIO(5004770);
                        fn = fn3;
                        boolean zI0I0OlIO35 = f2.I0I0OlIO(fn);
                        Object objI111oI38 = f2.I111oI();
                        c1495w2 = c1495w7;
                        if (zI0I0OlIO35 || objI111oI38 == c1495w2) {
                            objI111oI38 = new C0895kn(fn, 0);
                            f2.II00(objI111oI38);
                        }
                        f2.I0l1OIo0();
                        InterfaceC0124Jc interfaceC0124Jc2 = (InterfaceC0124Jc) ((AbstractC0192Oc) objI111oI38);
                        f2.I1OlIO(5004770);
                        boolean zI0I0OlIO36 = f2.I0I0OlIO(fn);
                        Object objI111oI39 = f2.I111oI();
                        if (zI0I0OlIO36 || objI111oI39 == c1495w2) {
                            objI111oI39 = new C0895kn(fn, 1);
                            f2.II00(objI111oI39);
                        }
                        f2.I0l1OIo0();
                        InterfaceC0124Jc interfaceC0124Jc3 = (InterfaceC0124Jc) ((AbstractC0192Oc) objI111oI39);
                        f2.I1OlIO(5004770);
                        boolean zI0I0OlIO37 = f2.I0I0OlIO(fn);
                        Object objI111oI40 = f2.I111oI();
                        if (zI0I0OlIO37 || objI111oI40 == c1495w2) {
                            objI111oI40 = new C0895kn(fn, 2);
                            f2.II00(objI111oI40);
                        }
                        f2.I0l1OIo0();
                        InterfaceC0124Jc interfaceC0124Jc4 = (InterfaceC0124Jc) ((AbstractC0192Oc) objI111oI40);
                        f2.I1OlIO(5004770);
                        boolean zI0I0OlIO38 = f2.I0I0OlIO(fn);
                        Object objI111oI41 = f2.I111oI();
                        if (zI0I0OlIO38 || objI111oI41 == c1495w2) {
                            objI111oI41 = new O1o1oO1l(fn, 10);
                            f2.II00(objI111oI41);
                        }
                        f2.I0l1OIo0();
                        AbstractC1226qj.I00l0lo(c1124onI001oI, interfaceC0124Jc2, interfaceC0124Jc3, interfaceC0124Jc4, (InterfaceC0054Ec) ((AbstractC0192Oc) objI111oI41), f2, 0);
                        f2 = f2;
                        f2.I0l1OIo0();
                    }
                    LicenseStatus licenseStatus = I001oI(interfaceC1582xq).I0oIo;
                    lIlooOI0 liloooi0I000 = I001oI(interfaceC1582xq).I000();
                    lIlooOI0 liloooi2 = lIlooOI0.I00I010l;
                    if (liloooi0I000 != liloooi2 && licenseStatus != null && licenseStatus.getShowPaywall() && (licenseStatus.getPaywallBlocking() || !I001oI(interfaceC1582xq).I0ol0)) {
                        f2.I1OlIO(562528487);
                        String str3 = I001oI(interfaceC1582xq).I0oIIIl0;
                        VehicleSelection vehicleSelectionI001oI = I001oI(interfaceC1582xq).I001oI();
                        String vin2 = vehicleSelectionI001oI != null ? vehicleSelectionI001oI.getVin() : null;
                        String str4 = vin2 == null ? str : vin2;
                        boolean z3 = I001oI(interfaceC1582xq).I0oOo00;
                        f2.I1OlIO(i);
                        boolean zI0I0OlIO39 = f2.I0I0OlIO(fn);
                        Object objI111oI42 = f2.I111oI();
                        if (zI0I0OlIO39 || objI111oI42 == c1495w2) {
                            objI111oI42 = new O1oI1olO(fn);
                            f2.II00(objI111oI42);
                        }
                        f2.I0l1OIo0();
                        InterfaceC0107Ic interfaceC0107Ic4 = (InterfaceC0107Ic) ((AbstractC0192Oc) objI111oI42);
                        f2.I1OlIO(i);
                        boolean zI0I0OlIO40 = f2.I0I0OlIO(fn);
                        Object objI111oI43 = f2.I111oI();
                        if (zI0I0OlIO40 || objI111oI43 == c1495w2) {
                            final int i17 = 0;
                            objI111oI43 = new InterfaceC0054Ec() { // from class: o0.gn
                                @Override // o0.InterfaceC0054Ec
                                public final Object I00() {
                                    Object value;
                                    switch (i17) {
                                        case 0:
                                            fn.I00l0lo("check", false);
                                            break;
                                        case 1:
                                            fn.I00oOIl(lIlooOI0.I00l0lo);
                                            break;
                                        case 2:
                                            fn.I01ollo();
                                            break;
                                        case 3:
                                            fn.I00oOIl(lIlooOI0.I0111I);
                                            break;
                                        case 4:
                                            fn.I00oOIl(lIlooOI0.I00o);
                                            break;
                                        case 5:
                                            fn.I00oOIl(lIlooOI0.I00oOIl);
                                            break;
                                        case 6:
                                            fn.I0111I(false);
                                            break;
                                        case 7:
                                            fn.I00oOIl(lIlooOI0.I00l0lo);
                                            break;
                                        case 8:
                                            fn.I00oOIl(lIlooOI0.I00l0lo);
                                            break;
                                        case 9:
                                            fn.I00oOIl(lIlooOI0.I00l0lo);
                                            break;
                                        case 10:
                                            fn.I00l0lo("check", false);
                                            break;
                                        default:
                                            lIlooOI0 liloooi3 = lIlooOI0.I00l0lo;
                                            Fn fn4 = fn;
                                            fn4.I00oOIl(liloooi3);
                                            C0468cF c0468cF = fn4.I001oI;
                                            do {
                                                value = c0468cF.getValue();
                                            } while (!c0468cF.I0111I(value, C1124on.I00((C1124on) value, lIlooOI0.I00l0lo, false, false, false, false, true, null, null, null, null, null, false, false, null, null, null, null, null, null, null, null, null, false, false, null, false, false, null, null, null, -130, 7)));
                                            return C1097oK.I00;
                                    }
                                    return C1097oK.I00;
                                }
                            };
                            f2.II00(objI111oI43);
                        }
                        InterfaceC0054Ec interfaceC0054Ec18 = (InterfaceC0054Ec) objI111oI43;
                        f2.I0l1OIo0();
                        f2.I1OlIO(i);
                        boolean zI0I0OlIO41 = f2.I0I0OlIO(fn);
                        Object objI111oI44 = f2.I111oI();
                        if (zI0I0OlIO41 || objI111oI44 == c1495w2) {
                            final int i18 = 0;
                            objI111oI44 = new InterfaceC0107Ic() { // from class: o0.hn
                                @Override // o0.InterfaceC0107Ic
                                public final Object I00o(Object obj3, Object obj4) {
                                    String vin3;
                                    switch (i18) {
                                        case 0:
                                            String str5 = (String) obj3;
                                            InterfaceC0107Ic interfaceC0107Ic5 = (InterfaceC0107Ic) obj4;
                                            AbstractC0280Uh.I0O(str5, "tier");
                                            AbstractC0280Uh.I0O(interfaceC0107Ic5, "cb");
                                            Fn fn4 = fn;
                                            String string2 = AbstractC1608yF.I1ol1(fn4.I000.I001oI.I00o()).toString();
                                            VehicleSelection vehicleSelection6 = ((C1124on) fn4.I001oI.getValue()).I0l;
                                            String string3 = (vehicleSelection6 == null || (vin3 = vehicleSelection6.getVin()) == null) ? null : AbstractC1608yF.I1ol1(vin3).toString();
                                            if (string3 == null) {
                                                string3 = "";
                                            }
                                            String str6 = string3;
                                            if (AbstractC1608yF.I1IIO1l(string2) || AbstractC1608yF.I1IIO1l(str6)) {
                                                interfaceC0107Ic5.I00o(Boolean.FALSE, "未检测到车辆 VIN，请先返回首页加载车辆");
                                            } else {
                                                AbstractC0280Uh.I101oO(AbstractC0643fo.I0looI(fn4), null, new OlOl0(fn4, string2, str6, str5, interfaceC0107Ic5, null, 5), 3);
                                            }
                                            break;
                                        default:
                                            String str7 = (String) obj3;
                                            InterfaceC0107Ic interfaceC0107Ic6 = (InterfaceC0107Ic) obj4;
                                            AbstractC0280Uh.I0O(str7, "msg");
                                            AbstractC0280Uh.I0O(interfaceC0107Ic6, "done");
                                            Fn fn5 = fn;
                                            AbstractC0280Uh.I101oO(AbstractC0643fo.I0looI(fn5), null, new O0O00Oo(fn5, str7, interfaceC0107Ic6, (R3) null), 3);
                                            break;
                                    }
                                    return C1097oK.I00;
                                }
                            };
                            f2.II00(objI111oI44);
                        }
                        InterfaceC0107Ic interfaceC0107Ic5 = (InterfaceC0107Ic) objI111oI44;
                        f2.I0l1OIo0();
                        f2.I1OlIO(i);
                        boolean zI0I0OlIO42 = f2.I0I0OlIO(fn);
                        Object objI111oI45 = f2.I111oI();
                        if (zI0I0OlIO42 || objI111oI45 == c1495w2) {
                            objI111oI45 = new O1o1oO1l(fn, 11);
                            f2.II00(objI111oI45);
                        }
                        f2.I0l1OIo0();
                        F2 f3 = f2;
                        AbstractC0989mN.I0Oo0O(licenseStatus, str3, str4, z3, interfaceC0107Ic4, interfaceC0054Ec18, interfaceC0107Ic5, (InterfaceC0054Ec) ((AbstractC0192Oc) objI111oI45), f3, 0);
                        f2 = f3;
                        f2.I0l1OIo0();
                        fn2 = fn;
                        c1495w3 = c1495w2;
                    } else if (I001oI(interfaceC1582xq).I000() == liloooi2 || licenseStatus == null || AbstractC1608yF.I1IIO1l(licenseStatus.getNoticeId()) || AbstractC1608yF.I1IIO1l(licenseStatus.getNoticeContent()) || AbstractC0280Uh.I00oOIl((String) interfaceC1582xq6.getValue(), licenseStatus.getNoticeId())) {
                        fn2 = fn;
                        c1495w3 = c1495w2;
                        f2.I1OlIO(565323788);
                        f2.I0l1OIo0();
                    } else {
                        f2.I1OlIO(563482512);
                        long jI001oI = AbstractC0514dA.I001oI();
                        f2.I1OlIO(-1746271574);
                        lIlIIIol liliiiol2 = liliiiol;
                        boolean zI0111I3 = f2.I0111I(licenseStatus) | f2.I0I0OlIO(liliiiol2);
                        Object objI111oI46 = f2.I111oI();
                        if (zI0111I3 || objI111oI46 == c1495w2) {
                            interfaceC1582xq2 = interfaceC1582xq6;
                            objI111oI46 = new C0794in(licenseStatus, liliiiol2, interfaceC1582xq2, 0);
                            f2.II00(objI111oI46);
                        } else {
                            interfaceC1582xq2 = interfaceC1582xq6;
                        }
                        f2.I0l1OIo0();
                        F2 f4 = f2;
                        fn2 = fn;
                        c1495w3 = c1495w2;
                        OIll.I00((InterfaceC0054Ec) objI111oI46, AbstractC0280Uh.I10OII(-1783203878, new C0316Xe(licenseStatus, liliiiol2, interfaceC1582xq2), f2), null, null, Z1.I000, AbstractC0280Uh.I10OII(-2133448482, new C0949ln(licenseStatus, 0), f2), AbstractC0280Uh.I10OII(-73525985, new C0949ln(licenseStatus, 1), f2), null, jI001oI, 0L, 0L, 0L, 0.0f, null, f4, 1794096, 16012);
                        f2 = f4;
                        f2.I0l1OIo0();
                    }
                    f2.I1OlIO(-1228688764);
                    if (((Boolean) interfaceC1582xq5.getValue()).booleanValue()) {
                        f2.I1OlIO(i);
                        final Fn fn4 = fn2;
                        boolean zI0I0OlIO43 = f2.I0I0OlIO(fn4);
                        Object objI111oI47 = f2.I111oI();
                        C1495w2 c1495w8 = c1495w3;
                        if (zI0I0OlIO43 || objI111oI47 == c1495w8) {
                            final int i19 = 1;
                            objI111oI47 = new InterfaceC0107Ic() { // from class: o0.hn
                                @Override // o0.InterfaceC0107Ic
                                public final Object I00o(Object obj3, Object obj4) {
                                    String vin3;
                                    switch (i19) {
                                        case 0:
                                            String str5 = (String) obj3;
                                            InterfaceC0107Ic interfaceC0107Ic6 = (InterfaceC0107Ic) obj4;
                                            AbstractC0280Uh.I0O(str5, "tier");
                                            AbstractC0280Uh.I0O(interfaceC0107Ic6, "cb");
                                            Fn fn5 = fn4;
                                            String string2 = AbstractC1608yF.I1ol1(fn5.I000.I001oI.I00o()).toString();
                                            VehicleSelection vehicleSelection6 = ((C1124on) fn5.I001oI.getValue()).I0l;
                                            String string3 = (vehicleSelection6 == null || (vin3 = vehicleSelection6.getVin()) == null) ? null : AbstractC1608yF.I1ol1(vin3).toString();
                                            if (string3 == null) {
                                                string3 = "";
                                            }
                                            String str6 = string3;
                                            if (AbstractC1608yF.I1IIO1l(string2) || AbstractC1608yF.I1IIO1l(str6)) {
                                                interfaceC0107Ic6.I00o(Boolean.FALSE, "未检测到车辆 VIN，请先返回首页加载车辆");
                                            } else {
                                                AbstractC0280Uh.I101oO(AbstractC0643fo.I0looI(fn5), null, new OlOl0(fn5, string2, str6, str5, interfaceC0107Ic6, null, 5), 3);
                                            }
                                            break;
                                        default:
                                            String str7 = (String) obj3;
                                            InterfaceC0107Ic interfaceC0107Ic7 = (InterfaceC0107Ic) obj4;
                                            AbstractC0280Uh.I0O(str7, "msg");
                                            AbstractC0280Uh.I0O(interfaceC0107Ic7, "done");
                                            Fn fn6 = fn4;
                                            AbstractC0280Uh.I101oO(AbstractC0643fo.I0looI(fn6), null, new O0O00Oo(fn6, str7, interfaceC0107Ic7, (R3) null), 3);
                                            break;
                                    }
                                    return C1097oK.I00;
                                }
                            };
                            f2.II00(objI111oI47);
                        }
                        InterfaceC0107Ic interfaceC0107Ic6 = (InterfaceC0107Ic) objI111oI47;
                        f2.I0l1OIo0();
                        f2.I1OlIO(i);
                        Object objI111oI48 = f2.I111oI();
                        if (objI111oI48 == c1495w8) {
                            objI111oI48 = new C0582ee(interfaceC1582xq5, 20);
                            f2.II00(objI111oI48);
                        }
                        f2.I0l1OIo0();
                        OIll.I00I010l(interfaceC0107Ic6, (InterfaceC0054Ec) objI111oI48, f2, 48);
                    }
                    f2.I0l1OIo0();
                    AbstractC1226qj.I00oOIl(androidx.compose.foundation.layout.I000.I00.I00(C1055np.I00, ol0oIO11.I00oOIl), f2, 0);
                    f2.I0l0o();
                }
                return C1097oK.I00;
            default:
                F2 f5 = (F2) obj;
                if ((((Number) obj2).intValue() & 3) == 2 && f5.I0ooI()) {
                    f5.I1IlooO();
                } else {
                    AbstractC0929lI.I00(AbstractC0280Uh.I10OII(1659581916, new C1003mn(this.I00l0lo, this.I00o, this.I00oOIl, 0), f5), f5, 6);
                }
                return C1097oK.I00;
        }
    }
}
