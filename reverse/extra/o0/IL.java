package o0;

import com.risingkey.app.core.network.CapiApiService;
import com.risingkey.app.core.network.TspApiService;
import com.risingkey.app.data.model.BaseResponse;
import com.risingkey.app.data.model.CapiVehicleStatusRequest;
import com.risingkey.app.data.model.OcrInfoBean;
import com.risingkey.app.data.model.TspApiException;
import com.risingkey.app.data.model.VehicleDriverState;
import com.risingkey.app.data.model.VehicleInfo;
import com.risingkey.app.data.model.VehicleInfoAC;
import com.risingkey.app.data.model.VehicleInfoBasic;
import com.risingkey.app.data.model.VehicleInfoCharge;
import com.risingkey.app.data.model.VehicleInfoDoor;
import com.risingkey.app.data.model.VehicleInfoHVBattery;
import com.risingkey.app.data.model.VehicleInfoLock;
import com.risingkey.app.data.model.VehicleInfoPeriod;
import com.risingkey.app.data.model.VehicleInfoPowertrain;
import com.risingkey.app.data.model.VehicleInfoSeat;
import com.risingkey.app.data.model.VehicleInfoSimulation;
import com.risingkey.app.data.model.VehicleInfoSteeringWheel;
import com.risingkey.app.data.model.VehicleInfoWarning;
import com.risingkey.app.data.model.VehicleInfoWindow;
import com.risingkey.app.data.model.VehicleListModelsKt;
import com.risingkey.app.data.model.VehicleSelection;
import com.risingkey.app.data.model.VehicleSelectionSource;
import com.risingkey.app.data.model.VehicleStatus;
import com.risingkey.app.data.model.VinRequest;
import java.io.Serializable;
import java.security.SecureRandom;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Objects;
import java.util.Set;
import org.apache.commons.lang3.BooleanUtils;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class IL {
    public final TspApiService I00;
    public final CapiApiService I000;
    public final llI0 I001oI;
    public final KB I00I010l;
    public final SB I00l0lo;
    public volatile long I00o;

    public IL(TspApiService tspApiService, CapiApiService capiApiService, llI0 lli0, KB kb, SB sb) {
        this.I00 = tspApiService;
        this.I000 = capiApiService;
        this.I001oI = lli0;
        this.I00I010l = kb;
        this.I00l0lo = sb;
    }

    public static kotlinx.serialization.json.I00 I00oOIl(kotlinx.serialization.json.I000 i000) {
        kotlinx.serialization.json.I00 i00;
        Object next;
        if (i000 instanceof kotlinx.serialization.json.I00) {
            return (kotlinx.serialization.json.I00) i000;
        }
        if (i000 instanceof kotlinx.serialization.json.I001oI) {
            Iterator it = C0.III("list", "vehicles", "vehicleList", "carList", "data", "rows", "userVehicles").iterator();
            do {
                if (!it.hasNext()) {
                    i00 = null;
                    break;
                }
                Object obj = ((kotlinx.serialization.json.I001oI) i000).get((String) it.next());
                i00 = obj instanceof kotlinx.serialization.json.I00 ? (kotlinx.serialization.json.I00) obj : null;
            } while (i00 == null);
            if (i00 != null) {
                return i00;
            }
            Iterator it2 = ((kotlinx.serialization.json.I001oI) i000).I00I010l.values().iterator();
            do {
                if (!it2.hasNext()) {
                    next = null;
                    break;
                }
                next = it2.next();
            } while (!(((kotlinx.serialization.json.I000) next) instanceof kotlinx.serialization.json.I00));
            if (next instanceof kotlinx.serialization.json.I00) {
                return (kotlinx.serialization.json.I00) next;
            }
        }
        return null;
    }

    /* JADX WARN: Code duplicated, block: B:7:0x001f  */
    public final Object I00(String str, S3 s3) {
        C1664zL c1664zL;
        if (s3 instanceof C1664zL) {
            c1664zL = (C1664zL) s3;
            int i = c1664zL.I01ollo;
            if ((i & Integer.MIN_VALUE) != 0) {
                c1664zL.I01ollo = i - Integer.MIN_VALUE;
            } else {
                c1664zL = new C1664zL(this, s3);
            }
        } else {
            c1664zL = new C1664zL(this, s3);
        }
        Object vehicleStatus = c1664zL.I00oOIl;
        H4 h4 = H4.I00I010l;
        int i2 = c1664zL.I01ollo;
        try {
            if (i2 == 0) {
                O0oolO.I0OolO(vehicleStatus);
                CapiApiService capiApiService = this.I000;
                CapiVehicleStatusRequest capiVehicleStatusRequest = new CapiVehicleStatusRequest(AbstractC0826jJ.I1o(str));
                c1664zL.I01ollo = 1;
                vehicleStatus = capiApiService.getVehicleStatus(capiVehicleStatusRequest, c1664zL);
                if (vehicleStatus == h4) {
                    return h4;
                }
            } else {
                if (i2 != 1) {
                    throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
                }
                O0oolO.I0OolO(vehicleStatus);
            }
            kotlinx.serialization.json.I001oI i001oI = (kotlinx.serialization.json.I001oI) vehicleStatus;
            Object obj = i001oI.get("err_resp");
            kotlinx.serialization.json.I001oI i001oI2 = obj instanceof kotlinx.serialization.json.I001oI ? (kotlinx.serialization.json.I001oI) obj : null;
            String strI10l1 = OIll.I10l1(i001oI, "code", "err_code", "errCode", "resultCode");
            if (strI10l1 == null) {
                strI10l1 = i001oI2 != null ? OIll.I10l1(i001oI2, "code") : null;
            }
            String strI10l2 = OIll.I10l1(i001oI, "message", "err_message", "errMsg", "msg");
            if (strI10l2 == null) {
                strI10l2 = i001oI2 != null ? OIll.I10l1(i001oI2, "msg", "message") : null;
            }
            Object obj2 = i001oI.get("data");
            kotlinx.serialization.json.I00 i00 = obj2 instanceof kotlinx.serialization.json.I00 ? (kotlinx.serialization.json.I00) obj2 : null;
            Set setKeySet = i001oI.I00I010l.keySet();
            if (i00 != null) {
                i00.I00I010l.size();
            }
            Objects.toString(setKeySet);
            if (strI10l1 != null && !strI10l1.equals("200") && !strI10l1.equals("0") && i00 == null) {
                Integer numI10IOl = FF.I10IOl(strI10l1);
                int iIntValue = numI10IOl != null ? numI10IOl.intValue() : -1;
                if (strI10l2 == null) {
                    strI10l2 = "获取 CAPI 车况失败";
                }
                throw new TspApiException(iIntValue, "[code=" + strI10l1 + "] " + strI10l2);
            }
            kotlinx.serialization.json.I000 i000 = i00 != null ? (kotlinx.serialization.json.I000) B0.IIoI01l(i00) : null;
            kotlinx.serialization.json.I001oI i001oI3 = i000 instanceof kotlinx.serialization.json.I001oI ? (kotlinx.serialization.json.I001oI) i000 : null;
            if (i001oI3 == null) {
                if (strI10l2 == null) {
                    strI10l2 = "CAPI 车况返回为空";
                }
                throw new TspApiException(-1, strI10l2);
            }
            String strI10l3 = OIll.I10l1(i001oI3, "soc");
            Double dI0oIo = strI10l3 != null ? EF.I0oIo(strI10l3) : null;
            String strI10l4 = OIll.I10l1(i001oI3, "remainingMileage");
            Double dI0oIo2 = strI10l4 != null ? EF.I0oIo(strI10l4) : null;
            String strI10l5 = OIll.I10l1(i001oI3, "totalMileage");
            return new VehicleStatus((Integer) null, (Integer) null, (Long) null, (Long) null, (Long) null, (String) null, (VehicleInfoBasic) null, new VehicleInfoPeriod(dI0oIo, dI0oIo, (Double) null, (Double) null, (Double) null, dI0oIo2, (Double) null, (Double) null, strI10l5 != null ? EF.I0oIo(strI10l5) : null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Long) null, (Long) null, (Long) null, (Long) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Double) null, (Integer) null, (Long) null, -292, 15, (AbstractC0916l5) null), (VehicleInfoAC) null, (VehicleInfoDoor) null, (VehicleInfoLock) null, (VehicleInfoSimulation) null, (VehicleInfoHVBattery) null, (VehicleInfoWarning) null, (VehicleInfoWindow) null, (VehicleInfoSeat) null, (VehicleInfoSteeringWheel) null, (VehicleInfoPowertrain) null, (VehicleInfoCharge) null, 524158, (AbstractC0916l5) null);
        } catch (Throwable th) {
            return O0oolO.I00l0lo(th);
        }
    }

    /* JADX WARN: Code duplicated, block: B:7:0x0013  */
    public final Object I000(String str, S3 s3) {
        AL al;
        if (s3 instanceof AL) {
            al = (AL) s3;
            int i = al.I01ollo;
            if ((i & Integer.MIN_VALUE) != 0) {
                al.I01ollo = i - Integer.MIN_VALUE;
            } else {
                al = new AL(this, s3);
            }
        } else {
            al = new AL(this, s3);
        }
        Object carStatus = al.I00oOIl;
        H4 h4 = H4.I00I010l;
        int i2 = al.I01ollo;
        try {
            if (i2 == 0) {
                O0oolO.I0OolO(carStatus);
                if (AbstractC1608yF.I1IIO1l(this.I00I010l.I0111I())) {
                    return new VehicleDriverState(null);
                }
                TspApiService tspApiService = this.I00;
                al.I01ollo = 1;
                carStatus = tspApiService.getCarStatus(str, al);
                if (carStatus == h4) {
                    return h4;
                }
            } else {
                if (i2 != 1) {
                    throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
                }
                O0oolO.I0OolO(carStatus);
            }
            return (VehicleDriverState) OIll.I1OoO((BaseResponse) carStatus);
        } catch (Throwable th) {
            return O0oolO.I00l0lo(th);
        }
    }

    /* JADX WARN: Code duplicated, block: B:7:0x0015  */
    /* JADX WARN: Code restructure failed: missing block: B:46:0x00c7, code lost:
    
        if (r10 == r2) goto L47;
     */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final java.lang.Object I001oI(java.lang.String r10, o0.S3 r11) throws java.lang.Throwable {
        /*
            Method dump skipped, instruction units count: 240
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: o0.IL.I001oI(java.lang.String, o0.S3):java.lang.Object");
    }

    /* JADX WARN: Code duplicated, block: B:7:0x0015  */
    /* JADX WARN: Code restructure failed: missing block: B:29:0x0061, code lost:
    
        if (r7 == r2) goto L30;
     */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final java.io.Serializable I00I010l(o0.S3 r7) {
        /*
            r6 = this;
            o0.KB r0 = r6.I00I010l
            boolean r1 = r7 instanceof o0.CL
            if (r1 == 0) goto L15
            r1 = r7
            o0.CL r1 = (o0.CL) r1
            int r2 = r1.I01ollo
            r3 = -2147483648(0xffffffff80000000, float:-0.0)
            r4 = r2 & r3
            if (r4 == 0) goto L15
            int r2 = r2 - r3
            r1.I01ollo = r2
            goto L1a
        L15:
            o0.CL r1 = new o0.CL
            r1.<init>(r6, r7)
        L1a:
            java.lang.Object r7 = r1.I00oOIl
            o0.H4 r2 = o0.H4.I00I010l
            int r3 = r1.I01ollo
            r4 = 2
            r5 = 1
            if (r3 == 0) goto L38
            if (r3 == r5) goto L34
            if (r3 != r4) goto L2c
            o0.O0oolO.I0OolO(r7)     // Catch: java.lang.Throwable -> L70
            goto L64
        L2c:
            java.lang.IllegalStateException r6 = new java.lang.IllegalStateException
            java.lang.String r7 = "call to 'resume' before 'invoke' with coroutine"
            r6.<init>(r7)
            throw r6
        L34:
            o0.O0oolO.I0OolO(r7)     // Catch: java.lang.Throwable -> L70
            goto L4e
        L38:
            o0.O0oolO.I0OolO(r7)
            java.lang.String r7 = r0.I00I010l()     // Catch: java.lang.Throwable -> L70
            boolean r7 = o0.AbstractC1608yF.I1IIO1l(r7)     // Catch: java.lang.Throwable -> L70
            if (r7 != 0) goto L51
            r1.I01ollo = r5     // Catch: java.lang.Throwable -> L70
            java.io.Serializable r7 = r6.I00l0lo(r1)     // Catch: java.lang.Throwable -> L70
            if (r7 != r2) goto L4e
            goto L63
        L4e:
            o0.Pt r7 = (o0.Pt) r7     // Catch: java.lang.Throwable -> L70
            return r7
        L51:
            java.lang.String r7 = r0.I0111I()     // Catch: java.lang.Throwable -> L70
            boolean r7 = o0.AbstractC1608yF.I1IIO1l(r7)     // Catch: java.lang.Throwable -> L70
            if (r7 != 0) goto L67
            r1.I01ollo = r4     // Catch: java.lang.Throwable -> L70
            java.io.Serializable r7 = r6.I00o(r1)     // Catch: java.lang.Throwable -> L70
            if (r7 != r2) goto L64
        L63:
            return r2
        L64:
            o0.Pt r7 = (o0.Pt) r7     // Catch: java.lang.Throwable -> L70
            return r7
        L67:
            com.risingkey.app.data.model.TspApiException r6 = new com.risingkey.app.data.model.TspApiException     // Catch: java.lang.Throwable -> L70
            java.lang.String r7 = "未登录，请先完成短信登录"
            r0 = -1
            r6.<init>(r0, r7)     // Catch: java.lang.Throwable -> L70
            throw r6     // Catch: java.lang.Throwable -> L70
        L70:
            r6 = move-exception
            o0.Cz r6 = o0.O0oolO.I00l0lo(r6)
            return r6
        */
        throw new UnsupportedOperationException("Method not decompiled: o0.IL.I00I010l(o0.S3):java.io.Serializable");
    }

    /* JADX WARN: Code duplicated, block: B:47:0x009f  */
    /* JADX WARN: Code duplicated, block: B:7:0x001b  */
    public final Serializable I00l0lo(S3 s3) throws TspApiException {
        DL dl;
        Object objI00l0lo;
        List list;
        String strI10l1;
        String string;
        Boolean boolI00;
        VehicleInfo vehicleInfo;
        Object next;
        Object next2;
        VehicleSelection selection;
        VehicleSelection selection2;
        Set setKeySet;
        Integer numI10IOl;
        KB kb = this.I00I010l;
        P8 p8 = kb.I000;
        if (s3 instanceof DL) {
            dl = (DL) s3;
            int i = dl.I01ollo;
            if ((i & Integer.MIN_VALUE) != 0) {
                dl.I01ollo = i - Integer.MIN_VALUE;
            } else {
                dl = new DL(this, s3);
            }
        } else {
            dl = new DL(this, s3);
        }
        Object userVehiclesV2 = dl.I00oOIl;
        H4 h4 = H4.I00I010l;
        int i2 = dl.I01ollo;
        int iIntValue = -1;
        if (i2 == 0) {
            O0oolO.I0OolO(userVehiclesV2);
            SB sb = this.I00l0lo;
            if (!sb.I0l1oI0()) {
                throw new IllegalStateException("缺少旧 capi 密钥配置，无法请求 getUserVehiclesV2");
            }
            String string2 = p8.getString("user_id", "");
            if (string2 == null) {
                string2 = "";
            }
            String str = !AbstractC1608yF.I1IIO1l(string2) ? string2 : null;
            if (str == null) {
                throw new TspApiException(-1, "缺少 userId，请退出后重新登录");
            }
            String strI00o = kb.I00o();
            if (AbstractC1608yF.I1IIO1l(strI00o)) {
                String string3 = p8.getString("encrypted_mobile", "");
                String str2 = string3 != null ? string3 : "";
                if (AbstractC1608yF.I1IIO1l(str2) || AbstractC1608yF.I1IIO1l(sb.I0l())) {
                    strI00o = null;
                } else {
                    try {
                        SecureRandom secureRandom = C0452c.I00;
                        objI00l0lo = C0452c.I00(str2, sb.I0l());
                    } catch (Throwable th) {
                        objI00l0lo = O0oolO.I00l0lo(th);
                    }
                    if (objI00l0lo instanceof Cz) {
                        objI00l0lo = null;
                    }
                    strI00o = (String) objI00l0lo;
                    if (strI00o == null || AbstractC1608yF.I1IIO1l(strI00o)) {
                        strI00o = null;
                    }
                }
            }
            if (strI00o == null) {
                throw new TspApiException(-1, "缺少登录手机号（无法加密 phone 参数），请退出后重新登录");
            }
            SecureRandom secureRandom2 = C0452c.I00;
            String strI000 = C0452c.I000(strI00o, sb.I0l());
            LinkedHashMap linkedHashMap = new LinkedHashMap();
            C0141Kg c0141Kg = AbstractC0073Fi.I00;
            String string4 = new kotlinx.serialization.json.I001oI(linkedHashMap).toString();
            dl.I01ollo = 1;
            userVehiclesV2 = this.I000.getUserVehiclesV2(string4, "4", dl);
            if (userVehiclesV2 == h4) {
                return h4;
            }
        } else {
            if (i2 != 1) {
                throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
            }
            O0oolO.I0OolO(userVehiclesV2);
        }
        kotlinx.serialization.json.I001oI i001oI = (kotlinx.serialization.json.I001oI) userVehiclesV2;
        Object obj = i001oI.get("err_resp");
        kotlinx.serialization.json.I001oI i001oI2 = obj instanceof kotlinx.serialization.json.I001oI ? (kotlinx.serialization.json.I001oI) obj : null;
        String strI10l2 = OIll.I10l1(i001oI, "err_code", "errCode", "errorCode", "code", "resultCode", "respCode");
        String strI10l3 = strI10l2;
        if (strI10l2 == null) {
            strI10l3 = i001oI2 != null ? OIll.I10l1(i001oI2, "code") : null;
        }
        String strI10l4 = OIll.I10l1(i001oI, "err_message", "err_msg", "errMessage", "errMsg", "errorMsg", "message", "msg", "respMsg");
        if (strI10l4 == null) {
            strI10l4 = i001oI2 != null ? OIll.I10l1(i001oI2, "msg", "desc", "message") : null;
        }
        kotlinx.serialization.json.I000 i000 = (kotlinx.serialization.json.I000) i001oI.get("data");
        if (i001oI2 != null && i000 == null) {
            if (strI10l3 != null && (numI10IOl = FF.I10IOl(strI10l3)) != null) {
                iIntValue = numI10IOl.intValue();
            }
            Object num = strI10l3;
            if (strI10l3 == null) {
                num = new Integer(iIntValue);
            }
            if (strI10l4 == null) {
                strI10l4 = "获取车辆列表失败";
            }
            throw new TspApiException(iIntValue, "[code=" + num + "] " + strI10l4);
        }
        if (strI10l3 != null && !strI10l3.equals("0") && !strI10l3.equals("200") && i000 == null) {
            Integer numI10IOl2 = FF.I10IOl(strI10l3);
            iIntValue = numI10IOl2 != null ? numI10IOl2.intValue() : -1;
            if (strI10l4 == null) {
                strI10l4 = "获取车辆列表失败";
            }
            throw new TspApiException(iIntValue, "[code=" + strI10l3 + "] " + strI10l4);
        }
        kotlinx.serialization.json.I00 i00I00oOIl = I00oOIl(i000);
        if (i00I00oOIl == null) {
            list = D8.I00I010l;
        } else {
            ArrayList arrayList = new ArrayList();
            for (kotlinx.serialization.json.I000 i001 : i00I00oOIl.I00I010l) {
                kotlinx.serialization.json.I001oI i001oI3 = i001 instanceof kotlinx.serialization.json.I001oI ? (kotlinx.serialization.json.I001oI) i001 : null;
                if (i001oI3 == null || (strI10l1 = OIll.I10l1(i001oI3, "vin", "vehicleVin", "vinCode")) == null || (string = AbstractC1608yF.I1ol1(strI10l1).toString()) == null) {
                    vehicleInfo = null;
                } else {
                    String upperCase = string.toUpperCase(Locale.ROOT);
                    AbstractC0280Uh.I0I1OIIo(upperCase, "toUpperCase(...)");
                    String strI10l5 = OIll.I10l1(i001oI3, "licensePlate", "plateNo", "plateNumber", "carNo", "plate", "vehicleNo");
                    String strI10l6 = OIll.I10l1(i001oI3, "saleModelName", "modelName", "vehicleModelName", "seriesName", "carModelName", "vehicleName");
                    String strI10l7 = OIll.I10l1(i001oI3, "paintColor", "colorName", "color", "vehicleColor");
                    String strI10l8 = OIll.I10l1(i001oI3, "roleName", "userRoleName", "ownerTypeName");
                    String[] strArr = {"currentVehicleFlag", "isDefault", "defaultFlag", "isCurrent", "selected"};
                    int i3 = 0;
                    while (true) {
                        if (i3 >= 5) {
                            boolI00 = null;
                            break;
                        }
                        Object obj2 = i001oI3.get(strArr[i3]);
                        kotlinx.serialization.json.I00I010l i00I010l = obj2 instanceof kotlinx.serialization.json.I00I010l ? (kotlinx.serialization.json.I00I010l) obj2 : null;
                        if (i00I010l != null) {
                            boolI00 = AbstractC0073Fi.I00(i00I010l);
                            if (boolI00 != null) {
                                break;
                            }
                            Integer numI001oI = AbstractC0073Fi.I001oI(i00I010l);
                            if (numI001oI != null) {
                                boolI00 = Boolean.valueOf(numI001oI.intValue() == 1);
                                break;
                            }
                            String strI001 = AbstractC0073Fi.I000(i00I010l);
                            if (FF.I0oOo00(strI001, BooleanUtils.TRUE) || AbstractC0280Uh.I00oOIl(strI001, "1")) {
                                boolI00 = Boolean.TRUE;
                                break;
                            }
                            if (FF.I0oOo00(strI001, BooleanUtils.FALSE) || AbstractC0280Uh.I00oOIl(strI001, "0")) {
                                boolI00 = Boolean.FALSE;
                                break;
                            }
                        }
                        i3++;
                    }
                    vehicleInfo = new VehicleInfo(upperCase, strI10l5, strI10l6, (String) null, (String) null, strI10l7, (String) null, boolI00 != null ? boolI00.booleanValue() : false, (Integer) null, strI10l8, (Integer) null, (Integer) null, false, (Integer) null, (Integer) null, (String) null, (Long) null, (String) null, (String) null, (String) null, (String) null, (String) null, (OcrInfoBean) null, (String) null, (String) null, false, 67108184, (AbstractC0916l5) null);
                }
                if (vehicleInfo != null) {
                    arrayList.add(vehicleInfo);
                }
            }
            list = arrayList;
        }
        kotlinx.serialization.json.I00 i00I00oOIl2 = I00oOIl(i000);
        Set set = J8.I00I010l;
        if (i00I00oOIl2 != null) {
            Object objIIoI01l = B0.IIoI01l(i00I00oOIl2);
            kotlinx.serialization.json.I001oI i001oI4 = objIIoI01l instanceof kotlinx.serialization.json.I001oI ? (kotlinx.serialization.json.I001oI) objIIoI01l : null;
            if (i001oI4 != null && (setKeySet = i001oI4.I00I010l.keySet()) != null) {
                set = setKeySet;
            }
        }
        Set setKeySet2 = i001oI.I00I010l.keySet();
        list.size();
        Objects.toString(setKeySet2);
        set.toString();
        String strI00l0lo = kb.I00l0lo();
        Iterator it = list.iterator();
        do {
            if (!it.hasNext()) {
                next = null;
                break;
            }
            next = it.next();
        } while (!((VehicleInfo) next).getCurrentVehicleFlag());
        VehicleInfo vehicleInfo2 = (VehicleInfo) next;
        if (vehicleInfo2 == null || (selection2 = VehicleListModelsKt.toSelection(vehicleInfo2, VehicleSelectionSource.SERVER_LIST)) == null) {
            Iterator it2 = list.iterator();
            do {
                if (!it2.hasNext()) {
                    next2 = null;
                    break;
                }
                next2 = it2.next();
            } while (!FF.I0oOo00(((VehicleInfo) next2).getVin(), strI00l0lo));
            VehicleInfo vehicleInfo3 = (VehicleInfo) next2;
            VehicleSelection selection3 = vehicleInfo3 != null ? VehicleListModelsKt.toSelection(vehicleInfo3, VehicleSelectionSource.SERVER_LIST) : null;
            if (selection3 == null) {
                VehicleInfo vehicleInfo4 = (VehicleInfo) B0.IIoI01l(list);
                selection = vehicleInfo4 != null ? VehicleListModelsKt.toSelection(vehicleInfo4, VehicleSelectionSource.SERVER_LIST) : null;
            } else {
                selection = selection3;
            }
        } else {
            selection = selection2;
        }
        if (selection != null) {
            kb.I0OOo01(selection);
        }
        if (selection == null) {
            selection = kb.I0I0OlIO();
        }
        return new Pt(list, selection);
    }

    /* JADX WARN: Code duplicated, block: B:7:0x0013  */
    public final Serializable I00o(S3 s3) {
        EL el;
        VehicleSelection vehicleSelectionI0I0OlIO;
        Object next;
        if (s3 instanceof EL) {
            el = (EL) s3;
            int i = el.I01ollo;
            if ((i & Integer.MIN_VALUE) != 0) {
                el.I01ollo = i - Integer.MIN_VALUE;
            } else {
                el = new EL(this, s3);
            }
        } else {
            el = new EL(this, s3);
        }
        Object currentVehicles = el.I00oOIl;
        H4 h4 = H4.I00I010l;
        int i2 = el.I01ollo;
        if (i2 == 0) {
            O0oolO.I0OolO(currentVehicles);
            el.I01ollo = 1;
            currentVehicles = this.I00.getCurrentVehicles(el);
            if (currentVehicles == h4) {
                return h4;
            }
        } else {
            if (i2 != 1) {
                throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
            }
            O0oolO.I0OolO(currentVehicles);
        }
        List list = (List) OIll.I1OoO((BaseResponse) currentVehicles);
        Iterator it = list.iterator();
        do {
            vehicleSelectionI0I0OlIO = null;
            if (!it.hasNext()) {
                next = null;
                break;
            }
            next = it.next();
        } while (!((VehicleInfo) next).getCurrentVehicleFlag());
        VehicleInfo vehicleInfo = (VehicleInfo) next;
        VehicleSelection selection = vehicleInfo != null ? VehicleListModelsKt.toSelection(vehicleInfo, VehicleSelectionSource.SERVER_LIST) : null;
        if (selection == null) {
            VehicleInfo vehicleInfo2 = (VehicleInfo) B0.IIoI01l(list);
            if (vehicleInfo2 != null) {
                vehicleSelectionI0I0OlIO = VehicleListModelsKt.toSelection(vehicleInfo2, VehicleSelectionSource.SERVER_LIST);
            }
        } else {
            vehicleSelectionI0I0OlIO = selection;
        }
        KB kb = this.I00I010l;
        if (vehicleSelectionI0I0OlIO != null) {
            kb.I0OOo01(vehicleSelectionI0I0OlIO);
        }
        if (vehicleSelectionI0I0OlIO == null) {
            vehicleSelectionI0I0OlIO = kb.I0I0OlIO();
        }
        return new Pt(list, vehicleSelectionI0I0OlIO);
    }

    /* JADX WARN: Code duplicated, block: B:53:0x00df  */
    /* JADX WARN: Code duplicated, block: B:54:0x00e0  */
    /* JADX WARN: Code duplicated, block: B:59:0x00e9 A[Catch: all -> 0x0106, TryCatch #2 {all -> 0x0106, blocks: (B:51:0x00db, B:55:0x00e1, B:59:0x00e9, B:60:0x00f8, B:50:0x00d6, B:37:0x009f, B:40:0x00a4, B:36:0x009b, B:26:0x0051, B:28:0x006b, B:61:0x00fe, B:62:0x0105), top: B:70:0x0023 }] */
    /* JADX WARN: Code duplicated, block: B:8:0x0014  */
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
    public final Object I0111I(String str, S3 s3) {
        FL fl;
        String upperCase;
        Throwable th;
        Object objI00l0lo;
        Throwable th2;
        IL il;
        String str2;
        String str3;
        Object objI00l0lo2;
        if (s3 instanceof FL) {
            fl = (FL) s3;
            int i = fl.I0I1OIIo;
            if ((i & Integer.MIN_VALUE) != 0) {
                fl.I0I1OIIo = i - Integer.MIN_VALUE;
            } else {
                fl = new FL(this, s3);
            }
        } else {
            fl = new FL(this, s3);
        }
        FL fl2 = fl;
        Object vehicleDetail = fl2.I01ollo;
        H4 h4 = H4.I00I010l;
        int i2 = fl2.I0I1OIIo;
        VehicleSelection vehicleSelection = null;
        Object obj = null;
        try {
            if (i2 == 0) {
                O0oolO.I0OolO(vehicleDetail);
                upperCase = AbstractC1608yF.I1ol1(str).toString().toUpperCase(Locale.ROOT);
                AbstractC0280Uh.I0I1OIIo(upperCase, "toUpperCase(...)");
                if (upperCase.length() < 6) {
                    throw new IllegalArgumentException("请输入有效的 VIN");
                }
                if (!AbstractC1608yF.I1IIO1l(this.I00I010l.I0111I())) {
                    try {
                        TspApiService tspApiService = this.I00;
                        VinRequest vinRequest = new VinRequest(upperCase);
                        fl2.I00oOIl = this;
                        fl2.I0111I = upperCase;
                        fl2.I0I1OIIo = 1;
                        vehicleDetail = tspApiService.getVehicleDetail(vinRequest, fl2);
                        if (vehicleDetail == h4) {
                        }
                    } catch (Throwable th3) {
                        th = th3;
                        objI00l0lo = O0oolO.I00l0lo(th);
                    }
                    return h4;
                }
                str3 = upperCase;
                if (vehicleSelection == null) {
                    vehicleSelection = new VehicleSelection(str3, (String) null, (String) null, (String) null, (String) null, VehicleSelectionSource.MANUAL_FALLBACK, 30, (AbstractC0916l5) null);
                }
                this.I00I010l.I0OOo01(vehicleSelection);
                return vehicleSelection;
            }
            if (i2 != 1) {
                if (i2 != 2) {
                    throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
                }
                str2 = fl2.I0111I;
                il = fl2.I00oOIl;
                try {
                    O0oolO.I0OolO(vehicleDetail);
                    objI00l0lo2 = VehicleListModelsKt.toSelection((VehicleInfo) OIll.I1OoO((BaseResponse) vehicleDetail), VehicleSelectionSource.MANUAL_FALLBACK);
                } catch (Throwable th4) {
                    th2 = th4;
                    objI00l0lo2 = O0oolO.I00l0lo(th2);
                }
                IL il2 = il;
                upperCase = str2;
                this = il2;
                if (objI00l0lo2 instanceof Cz) {
                    obj = objI00l0lo2;
                }
                vehicleSelection = (VehicleSelection) obj;
                str3 = upperCase;
                if (vehicleSelection == null) {
                    vehicleSelection = new VehicleSelection(str3, (String) null, (String) null, (String) null, (String) null, VehicleSelectionSource.MANUAL_FALLBACK, 30, (AbstractC0916l5) null);
                }
                this.I00I010l.I0OOo01(vehicleSelection);
                return vehicleSelection;
            }
            String str4 = fl2.I0111I;
            IL il3 = fl2.I00oOIl;
            try {
                O0oolO.I0OolO(vehicleDetail);
                upperCase = str4;
                this = il3;
            } catch (Throwable th5) {
                th = th5;
                upperCase = str4;
                this = il3;
                objI00l0lo = O0oolO.I00l0lo(th);
            }
            objI00l0lo = VehicleListModelsKt.toSelection((VehicleInfo) OIll.I1OoO((BaseResponse) vehicleDetail), VehicleSelectionSource.MANUAL_FALLBACK);
            boolean z = objI00l0lo instanceof Cz;
            Object obj2 = objI00l0lo;
            if (z) {
                obj2 = null;
            }
            VehicleSelection vehicleSelection2 = (VehicleSelection) obj2;
            if (vehicleSelection2 == null) {
                try {
                    TspApiService tspApiService2 = this.I00;
                    VinRequest vinRequest2 = new VinRequest(upperCase);
                    fl2.I00oOIl = this;
                    fl2.I0111I = upperCase;
                    fl2.I0I1OIIo = 2;
                    vehicleDetail = tspApiService2.getSimpleVehicleInfo(vinRequest2, fl2);
                    if (vehicleDetail != h4) {
                        String str5 = upperCase;
                        il = this;
                        str2 = str5;
                        objI00l0lo2 = VehicleListModelsKt.toSelection((VehicleInfo) OIll.I1OoO((BaseResponse) vehicleDetail), VehicleSelectionSource.MANUAL_FALLBACK);
                        IL il4 = il;
                        upperCase = str2;
                        this = il4;
                        if (objI00l0lo2 instanceof Cz) {
                            obj = objI00l0lo2;
                        }
                        vehicleSelection = (VehicleSelection) obj;
                        str3 = upperCase;
                    }
                    return h4;
                } catch (Throwable th6) {
                    th2 = th6;
                    String str6 = upperCase;
                    il = this;
                    str2 = str6;
                    objI00l0lo2 = O0oolO.I00l0lo(th2);
                }
            } else {
                str3 = upperCase;
                vehicleSelection = vehicleSelection2;
            }
            if (vehicleSelection == null) {
                vehicleSelection = new VehicleSelection(str3, (String) null, (String) null, (String) null, (String) null, VehicleSelectionSource.MANUAL_FALLBACK, 30, (AbstractC0916l5) null);
            }
            this.I00I010l.I0OOo01(vehicleSelection);
            return vehicleSelection;
        } catch (Throwable th7) {
            return O0oolO.I00l0lo(th7);
        }
    }

    /* JADX WARN: Code duplicated, block: B:7:0x001b  */
    /* JADX WARN: Code restructure failed: missing block: B:35:0x00b8, code lost:
    
        if (r1 == r5) goto L36;
     */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final java.io.Serializable I01ollo(java.lang.String r20, java.util.List r21, o0.S3 r22) {
        /*
            Method dump skipped, instruction units count: 263
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: o0.IL.I01ollo(java.lang.String, java.util.List, o0.S3):java.io.Serializable");
    }

    /* JADX WARN: Code duplicated, block: B:33:0x0097 A[Catch: all -> 0x0123, TryCatch #0 {all -> 0x0123, blocks: (B:13:0x0034, B:46:0x00e3, B:48:0x00eb, B:51:0x00fd, B:52:0x0114, B:53:0x0115, B:18:0x0049, B:29:0x0082, B:31:0x008b, B:33:0x0097, B:37:0x00a9, B:40:0x00b4, B:41:0x00ca, B:42:0x00cb, B:55:0x011a, B:56:0x0122, B:21:0x0054, B:23:0x0060, B:25:0x006c), top: B:60:0x0028 }] */
    /* JADX WARN: Code duplicated, block: B:45:0x00e2  */
    /* JADX WARN: Code duplicated, block: B:48:0x00eb A[Catch: all -> 0x0123, TryCatch #0 {all -> 0x0123, blocks: (B:13:0x0034, B:46:0x00e3, B:48:0x00eb, B:51:0x00fd, B:52:0x0114, B:53:0x0115, B:18:0x0049, B:29:0x0082, B:31:0x008b, B:33:0x0097, B:37:0x00a9, B:40:0x00b4, B:41:0x00ca, B:42:0x00cb, B:55:0x011a, B:56:0x0122, B:21:0x0054, B:23:0x0060, B:25:0x006c), top: B:60:0x0028 }] */
    /* JADX WARN: Code duplicated, block: B:50:0x00fb  */
    /* JADX WARN: Code duplicated, block: B:53:0x0115 A[Catch: all -> 0x0123, TryCatch #0 {all -> 0x0123, blocks: (B:13:0x0034, B:46:0x00e3, B:48:0x00eb, B:51:0x00fd, B:52:0x0114, B:53:0x0115, B:18:0x0049, B:29:0x0082, B:31:0x008b, B:33:0x0097, B:37:0x00a9, B:40:0x00b4, B:41:0x00ca, B:42:0x00cb, B:55:0x011a, B:56:0x0122, B:21:0x0054, B:23:0x0060, B:25:0x006c), top: B:60:0x0028 }] */
    /* JADX WARN: Code duplicated, block: B:55:0x011a A[Catch: all -> 0x0123, TryCatch #0 {all -> 0x0123, blocks: (B:13:0x0034, B:46:0x00e3, B:48:0x00eb, B:51:0x00fd, B:52:0x0114, B:53:0x0115, B:18:0x0049, B:29:0x0082, B:31:0x008b, B:33:0x0097, B:37:0x00a9, B:40:0x00b4, B:41:0x00ca, B:42:0x00cb, B:55:0x011a, B:56:0x0122, B:21:0x0054, B:23:0x0060, B:25:0x006c), top: B:60:0x0028 }] */
    /* JADX WARN: Code duplicated, block: B:7:0x001b  */
    public final Object I0I0OlIO(long j, String str, S3 s3) {
        HL hl;
        String str2;
        long j2;
        Object objI10IOl;
        long j3;
        BaseResponse baseResponse;
        String message;
        IL il = this;
        if (s3 instanceof HL) {
            hl = (HL) s3;
            int i = hl.I0O;
            if ((i & Integer.MIN_VALUE) != 0) {
                hl.I0O = i - Integer.MIN_VALUE;
            } else {
                hl = new HL(il, s3);
            }
        } else {
            hl = new HL(il, s3);
        }
        Object objWakeupVehicle = hl.I0I0OlIO;
        H4 h4 = H4.I00I010l;
        int i2 = hl.I0O;
        try {
            if (i2 != 0) {
                if (i2 == 1) {
                    j2 = hl.I01ollo;
                    il = hl.I0111I;
                    str2 = (String) hl.I00oOIl;
                    O0oolO.I0OolO(objWakeupVehicle);
                    objI10IOl = ((Dz) objWakeupVehicle).I00I010l;
                } else {
                    if (i2 != 2) {
                        throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
                    }
                    j3 = hl.I01ollo;
                    il = (IL) hl.I00oOIl;
                    O0oolO.I0OolO(objWakeupVehicle);
                }
                baseResponse = (BaseResponse) objWakeupVehicle;
                if (baseResponse.isSuccess()) {
                    il.I00o = j3;
                    return C1097oK.I00;
                }
                int code = baseResponse.getCode();
                int code2 = baseResponse.getCode();
                message = baseResponse.getMessage();
                if (message == null) {
                    message = "唤醒车辆失败";
                }
                throw new TspApiException(code, "[code=" + code2 + "] " + message);
            }
            O0oolO.I0OolO(objWakeupVehicle);
            if (!AbstractC1608yF.I1IIO1l(il.I00I010l.I0111I()) || AbstractC1608yF.I1IIO1l(il.I00I010l.I00I010l())) {
                str2 = str;
                j2 = j;
                if (!AbstractC1608yF.I1IIO1l(il.I00I010l.I0111I())) {
                    throw new TspApiException(-1, "尚未获取到 Zone/TSP token，无法发送唤醒指令");
                }
                long j4 = j2 - il.I00o;
                if (il.I00o <= 0 && j4 < 30000) {
                    long j5 = (30000 - j4) / 1000;
                    if (j5 < 1) {
                        j5 = 1;
                    }
                    throw new IllegalStateException("唤醒过于频繁，请 " + j5 + " 秒后再试");
                }
                TspApiService tspApiService = il.I00;
                VinRequest vinRequest = new VinRequest(str2);
                hl.I00oOIl = il;
                hl.I0111I = null;
                hl.I01ollo = j2;
                hl.I0O = 2;
                objWakeupVehicle = tspApiService.wakeupVehicle(vinRequest, hl);
                if (objWakeupVehicle != h4) {
                    j3 = j2;
                    baseResponse = (BaseResponse) objWakeupVehicle;
                    if (baseResponse.isSuccess()) {
                        il.I00o = j3;
                        return C1097oK.I00;
                    }
                    int code3 = baseResponse.getCode();
                    int code4 = baseResponse.getCode();
                    message = baseResponse.getMessage();
                    if (message == null) {
                        message = "唤醒车辆失败";
                    }
                    throw new TspApiException(code3, "[code=" + code4 + "] " + message);
                }
            } else {
                llI0 lli0 = il.I001oI;
                str2 = str;
                hl.I00oOIl = str2;
                hl.I0111I = il;
                hl.I01ollo = j;
                hl.I0O = 1;
                objI10IOl = lli0.I10IOl(hl);
                if (objI10IOl != h4) {
                    j2 = j;
                }
            }
            return h4;
            O0oolO.I0OolO(objI10IOl);
            if (!AbstractC1608yF.I1IIO1l(il.I00I010l.I0111I())) {
                throw new TspApiException(-1, "尚未获取到 Zone/TSP token，无法发送唤醒指令");
            }
            long j6 = j2 - il.I00o;
            if (il.I00o <= 0) {
            }
            TspApiService tspApiService2 = il.I00;
            VinRequest vinRequest2 = new VinRequest(str2);
            hl.I00oOIl = il;
            hl.I0111I = null;
            hl.I01ollo = j2;
            hl.I0O = 2;
            objWakeupVehicle = tspApiService2.wakeupVehicle(vinRequest2, hl);
            if (objWakeupVehicle != h4) {
                j3 = j2;
                baseResponse = (BaseResponse) objWakeupVehicle;
                if (baseResponse.isSuccess()) {
                    il.I00o = j3;
                    return C1097oK.I00;
                }
                int code5 = baseResponse.getCode();
                int code6 = baseResponse.getCode();
                message = baseResponse.getMessage();
                if (message == null) {
                    message = "唤醒车辆失败";
                }
                throw new TspApiException(code5, "[code=" + code6 + "] " + message);
            }
            return h4;
        } catch (Throwable th) {
            return O0oolO.I00l0lo(th);
        }
    }
}
