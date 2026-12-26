package o0;

/* JADX INFO: renamed from: o0.kn, reason: case insensitive filesystem */
/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final /* synthetic */ class C0895kn extends AbstractC0192Oc implements InterfaceC0124Jc {
    public final /* synthetic */ int I0O;

    /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
    public /* synthetic */ C0895kn(int i, Object obj, Class cls, String str, String str2, int i2, int i3) {
        super(i, obj, cls, str, str2, i2, i3);
        this.I0O = 3;
    }

    @Override // o0.InterfaceC0124Jc
    public final Object I00l0lo(Object obj, Object obj2, Object obj3) {
        Object value;
        Object value2;
        switch (this.I0O) {
            case 0:
                String str = (String) obj;
                String str2 = (String) obj2;
                InterfaceC0054Ec interfaceC0054Ec = (InterfaceC0054Ec) obj3;
                AbstractC0280Uh.I0O(str, "p0");
                AbstractC0280Uh.I0O(str2, "p1");
                AbstractC0280Uh.I0O(interfaceC0054Ec, "p2");
                Fn fn = (Fn) this.I00l0lo;
                fn.getClass();
                AbstractC0280Uh.I101oO(AbstractC0643fo.I0looI(fn), null, new C0202OlOo(fn, str, str2, interfaceC0054Ec, null, 8), 3);
                break;
            case 1:
                String str3 = (String) obj;
                String str4 = (String) obj2;
                boolean zBooleanValue = ((Boolean) obj3).booleanValue();
                AbstractC0280Uh.I0O(str3, "p0");
                AbstractC0280Uh.I0O(str4, "p1");
                Fn fn2 = (Fn) this.I00l0lo;
                C0468cF c0468cF = fn2.I001oI;
                if (AbstractC1608yF.I1IIO1l(str3) || AbstractC1608yF.I1IIO1l(str4)) {
                    do {
                        value = c0468cF.getValue();
                    } while (!c0468cF.I0111I(value, C1124on.I00((C1124on) value, null, false, false, false, false, false, null, null, null, null, null, false, false, null, null, null, null, null, null, null, null, null, false, false, null, false, false, null, null, "请输入手机号和验证码", -1, 3)));
                } else if (zBooleanValue) {
                    AbstractC0280Uh.I101oO(AbstractC0643fo.I0looI(fn2), null, new C1629yn(str3, str4, null, fn2, zBooleanValue), 3);
                } else {
                    do {
                        value2 = c0468cF.getValue();
                    } while (!c0468cF.I0111I(value2, C1124on.I00((C1124on) value2, null, false, false, false, false, false, null, null, null, null, null, false, false, null, null, null, null, null, null, null, null, null, false, false, null, false, false, null, null, "请勾选最新协议", -1, 3)));
                }
                break;
            case 2:
                AbstractC0280Uh.I0O((String) obj, "p0");
                AbstractC0280Uh.I0O((String) obj2, "p1");
                AbstractC0280Uh.I0O((String) obj3, "p2");
                ((Fn) this.I00l0lo).getClass();
                break;
            default:
                AbstractC0280Uh.I0O((String) obj, "p0");
                AbstractC0280Uh.I0O((String) obj2, "p1");
                AbstractC0280Uh.I0O((String) obj3, "p2");
                ((Fn) this.I00l0lo).getClass();
                break;
        }
        return C1097oK.I00;
    }

    /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
    public C0895kn(Fn fn, int i) {
        super(3, fn, Fn.class, "requestSmsCode", "requestSmsCode(Ljava/lang/String;Ljava/lang/String;Lkotlin/jvm/functions/Function0;)V", 0, 0);
        this.I0O = i;
        switch (i) {
            case 1:
                super(3, fn, Fn.class, "loginBySms", "loginBySms(Ljava/lang/String;Ljava/lang/String;Z)V", 0, 0);
                break;
            case 2:
                super(3, fn, Fn.class, "saveDebugSigningOverride", "saveDebugSigningOverride(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V", 0, 0);
                break;
            default:
                break;
        }
    }
}
