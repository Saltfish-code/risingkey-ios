package o0;

import com.risingkey.app.core.network.TspApiService;
import com.risingkey.app.data.model.BaseResponse;
import com.risingkey.app.data.model.CalibrationAuxiliaryItem;
import com.risingkey.app.data.model.CalibrationGenerateResponse;
import com.risingkey.app.data.model.QueryCalibrationBody;
import java.util.LinkedHashMap;
import java.util.List;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class o1I extends AbstractC0621fG implements InterfaceC0107Ic {
    public final /* synthetic */ int I0111I;
    public int I01ollo;
    public final /* synthetic */ lIlIIIol I0I0OlIO;
    public final /* synthetic */ String I0I1OIIo;

    /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
    public /* synthetic */ o1I(lIlIIIol liliiiol, String str, R3 r3, int i) {
        super(2, r3);
        this.I0111I = i;
        this.I0I0OlIO = liliiiol;
        this.I0I1OIIo = str;
    }

    @Override // o0.InterfaceC0107Ic
    public final Object I00o(Object obj, Object obj2) {
        G4 g4 = (G4) obj;
        R3 r3 = (R3) obj2;
        switch (this.I0111I) {
            case 0:
                break;
            case 1:
                break;
        }
        return ((o1I) I0O(g4, r3)).I0OOo01(C1097oK.I00);
    }

    @Override // o0.lo0001
    public final R3 I0O(Object obj, R3 r3) {
        switch (this.I0111I) {
            case 0:
                return new o1I(this.I0I0OlIO, this.I0I1OIIo, r3, 0);
            case 1:
                return new o1I(this.I0I0OlIO, this.I0I1OIIo, r3, 1);
            default:
                return new o1I(this.I0I0OlIO, this.I0I1OIIo, r3, 2);
        }
    }

    /* JADX WARN: Code duplicated, block: B:54:0x00cf  */
    /* JADX WARN: Code duplicated, block: B:56:0x00d5  */
    /* JADX WARN: Code duplicated, block: B:59:0x00e9  */
    /* JADX WARN: Code duplicated, block: B:61:0x00f1  */
    /* JADX WARN: Code duplicated, block: B:62:0x00f6  */
    /* JADX WARN: Code duplicated, block: B:64:0x00f9  */
    /* JADX WARN: Code duplicated, block: B:67:0x0101  */
    /* JADX WARN: Code duplicated, block: B:70:0x0110  */
    /* JADX WARN: Code duplicated, block: B:81:0x014b  */
    /* JADX WARN: Code duplicated, block: B:83:0x0170  */
    /* JADX WARN: Code duplicated, block: B:85:0x0178  */
    /* JADX WARN: Type inference fix 'apply assigned field type' failed
    java.lang.UnsupportedOperationException: ArgType.getObject(), call class: class jadx.core.dex.instructions.args.ArgType$UnknownArg
    	at jadx.core.dex.instructions.args.ArgType.getObject(ArgType.java:596)
    	at jadx.core.dex.attributes.nodes.ClassTypeVarsAttr.getTypeVarsMapFor(ClassTypeVarsAttr.java:35)
    	at jadx.core.dex.nodes.utils.TypeUtils.replaceClassGenerics(TypeUtils.java:177)
    	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.insertExplicitUseCast(FixTypesVisitor.java:397)
    	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.tryFieldTypeWithNewCasts(FixTypesVisitor.java:359)
    	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.applyFieldType(FixTypesVisitor.java:309)
    	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.visit(FixTypesVisitor.java:94)
     */
    @Override // o0.lo0001
    public final Object I0OOo01(Object obj) {
        Object obj2;
        BaseResponse baseResponse;
        CalibrationGenerateResponse calibrationGenerateResponse;
        List<CalibrationAuxiliaryItem> commonCalibrationData;
        LinkedHashMap linkedHashMap;
        String sensitivityLevel;
        Integer numI10IOl;
        int iIntValue;
        String message;
        llI0 lli0;
        llI0 lli1;
        switch (this.I0111I) {
            case 0:
                H4 h4 = H4.I00I010l;
                int i = this.I01ollo;
                lIlIIIol liliiiol = this.I0I0OlIO;
                if (i == 0) {
                    O0oolO.I0OolO(obj);
                    llI0 lli2 = liliiiol.I01ollo;
                    llI0 lli3 = liliiiol.I01ollo;
                    if (!lli2.I0l0o() && lli3.I0l()) {
                        this.I01ollo = 1;
                        obj2 = h4;
                        if (lli3.I10IOl(this) != h4) {
                        }
                    }
                    return obj2;
                }
                if (i == 1) {
                    O0oolO.I0OolO(obj);
                    ((Dz) obj).getClass();
                } else {
                    if (i != 2) {
                        throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
                    }
                    O0oolO.I0OolO(obj);
                }
                baseResponse = (BaseResponse) obj;
                if (!baseResponse.isSuccess()) {
                    message = baseResponse.getMessage();
                    if (message == null) {
                        message = P0.I001oI(baseResponse.getCode(), "接口返回错误 code=");
                    }
                    throw new IllegalStateException(message.toString());
                }
                calibrationGenerateResponse = (CalibrationGenerateResponse) baseResponse.getData();
                if (calibrationGenerateResponse != null) {
                    commonCalibrationData = calibrationGenerateResponse.getCommonCalibrationData();
                } else {
                    commonCalibrationData = null;
                }
                if (commonCalibrationData == null) {
                    commonCalibrationData = D8.I00I010l;
                }
                if (!commonCalibrationData.isEmpty()) {
                    throw new IllegalStateException("云端未返回 5 档标定资料");
                }
                linkedHashMap = new LinkedHashMap();
                for (CalibrationAuxiliaryItem calibrationAuxiliaryItem : commonCalibrationData) {
                    sensitivityLevel = calibrationAuxiliaryItem.getSensitivityLevel();
                    if (sensitivityLevel == null && (numI10IOl = FF.I10IOl(sensitivityLevel)) != null && 1 <= (iIntValue = numI10IOl.intValue()) && iIntValue < 6) {
                        Integer num = new Integer(iIntValue);
                        C0169Mi c0169Mi = liliiiol.I000;
                        c0169Mi.getClass();
                        linkedHashMap.put(num, c0169Mi.I001oI(CalibrationAuxiliaryItem.Companion.serializer(), calibrationAuxiliaryItem));
                    }
                }
                if (!linkedHashMap.isEmpty()) {
                    throw new IllegalStateException("标定档位解析为空");
                }
                KB kb = liliiiol.I001oI;
                kb.getClass();
                N8 n8 = (N8) kb.I000.edit();
                n8.putString("ble_calibration_profiles", kb.I00.I001oI(new C0388am(C1573xh.I00, C1558xF.I00), linkedHashMap));
                n8.apply();
                obj2 = linkedHashMap;
                return obj2;
                TspApiService tspApiService = liliiiol.I00oOIl;
                String str = this.I0I1OIIo;
                QueryCalibrationBody queryCalibrationBody = new QueryCalibrationBody((String) null, (String) null, (String) null, str, false, 23, (AbstractC0916l5) null);
                this.I01ollo = 2;
                obj = tspApiService.generateBleCalibration(str, queryCalibrationBody, this);
                obj2 = h4;
                if (obj != h4) {
                    baseResponse = (BaseResponse) obj;
                    if (!baseResponse.isSuccess()) {
                        message = baseResponse.getMessage();
                        if (message == null) {
                            message = P0.I001oI(baseResponse.getCode(), "接口返回错误 code=");
                        }
                        throw new IllegalStateException(message.toString());
                    }
                    calibrationGenerateResponse = (CalibrationGenerateResponse) baseResponse.getData();
                    if (calibrationGenerateResponse != null) {
                        commonCalibrationData = calibrationGenerateResponse.getCommonCalibrationData();
                    } else {
                        commonCalibrationData = null;
                    }
                    if (commonCalibrationData == null) {
                        commonCalibrationData = D8.I00I010l;
                    }
                    if (!commonCalibrationData.isEmpty()) {
                        throw new IllegalStateException("云端未返回 5 档标定资料");
                    }
                    linkedHashMap = new LinkedHashMap();
                    while (r13.hasNext()) {
                        sensitivityLevel = calibrationAuxiliaryItem.getSensitivityLevel();
                        if (sensitivityLevel == null) {
                        }
                    }
                    if (!linkedHashMap.isEmpty()) {
                        throw new IllegalStateException("标定档位解析为空");
                    }
                    KB kb2 = liliiiol.I001oI;
                    kb2.getClass();
                    N8 n9 = (N8) kb2.I000.edit();
                    n9.putString("ble_calibration_profiles", kb2.I00.I001oI(new C0388am(C1573xh.I00, C1558xF.I00), linkedHashMap));
                    n9.apply();
                    obj2 = linkedHashMap;
                }
                return obj2;
            case 1:
                H4 h5 = H4.I00I010l;
                int i2 = this.I01ollo;
                if (i2 == 0) {
                    O0oolO.I0OolO(obj);
                    lIlIIIol liliiiol2 = this.I0I0OlIO;
                    if (liliiiol2 != null && (lli0 = liliiiol2.I0O01I1o) != null) {
                        this.I01ollo = 1;
                        if (lli0.I10OII("sync_fail", this.I0I1OIIo, this) == h5) {
                            return h5;
                        }
                    }
                } else {
                    if (i2 != 1) {
                        throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
                    }
                    O0oolO.I0OolO(obj);
                    Object obj3 = ((Dz) obj).I00I010l;
                }
                return C1097oK.I00;
            default:
                H4 h6 = H4.I00I010l;
                int i3 = this.I01ollo;
                if (i3 == 0) {
                    O0oolO.I0OolO(obj);
                    lIlIIIol liliiiol3 = this.I0I0OlIO;
                    if (liliiiol3 != null && (lli1 = liliiiol3.I0O01I1o) != null) {
                        this.I01ollo = 1;
                        if (lli1.I10OII("pair_fail", this.I0I1OIIo, this) == h6) {
                            return h6;
                        }
                    }
                } else {
                    if (i3 != 1) {
                        throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
                    }
                    O0oolO.I0OolO(obj);
                    Object obj4 = ((Dz) obj).I00I010l;
                }
                return C1097oK.I00;
        }
    }
}
