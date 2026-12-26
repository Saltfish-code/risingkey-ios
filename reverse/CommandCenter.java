package com.uaes.key.core;

import android.text.TextUtils;
import com.uaes.key.bean.ControlCmdType;
import com.uaes.key.ble.base.request.BleRequestBody;
import com.uaes.key.constant.Constants;
import com.uaes.key.utils.ByteUtil;
import com.uaes.key.utils.ConvertUtil;
import com.uaes.key.utils.HexUtils;
import com.uaes.z_one.pub.park.AIParkReq;
import com.uaes.z_one.utils.MyLog;
import e.c;
import f.b;
import org.apache.commons.lang3.ArrayUtils;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class CommandCenter {
    private static CommandCenter mInstance;
    private AIParkReq aiParkReq;
    private byte heartByte = 0;

    /* JADX INFO: renamed from: com.uaes.key.core.CommandCenter$1, reason: invalid class name */
    public static /* synthetic */ class AnonymousClass1 {
        public static final /* synthetic */ int[] $SwitchMap$com$uaes$z_one$pub$park$AIParkReq;

        static {
            int[] iArr = new int[AIParkReq.values().length];
            $SwitchMap$com$uaes$z_one$pub$park$AIParkReq = iArr;
            try {
                iArr[AIParkReq.NoRequest.ordinal()] = 1;
            } catch (NoSuchFieldError unused) {
            }
            try {
                $SwitchMap$com$uaes$z_one$pub$park$AIParkReq[AIParkReq.KeepGoingBack.ordinal()] = 2;
            } catch (NoSuchFieldError unused2) {
            }
            try {
                $SwitchMap$com$uaes$z_one$pub$park$AIParkReq[AIParkReq.KeepGoingForward.ordinal()] = 3;
            } catch (NoSuchFieldError unused3) {
            }
        }
    }

    private byte getHeartByte() {
        if (this.heartByte == 16) {
            this.heartByte = (byte) 0;
        }
        byte b = this.heartByte;
        this.heartByte = (byte) (b + 1);
        return b;
    }

    public static CommandCenter getInstance() {
        if (mInstance == null) {
            synchronized (CommandCenter.class) {
                if (mInstance == null) {
                    mInstance = new CommandCenter();
                }
            }
        }
        return mInstance;
    }

    private BleRequestBody initRequestBodyBasicInfo(byte b, byte b2, boolean z, boolean z2, boolean z3, b bVar) {
        return initRequestBodyBasicInfo(b, b2, z, z2, z3, false, bVar);
    }

    /* JADX WARN: Code duplicated, block: B:27:0x0063  */
    public BleRequestBody createAppStatsNotifyCmd(@ControlCmdType.TYPE String str) {
        byte b;
        String str2;
        MyLog.d("通知类指令 - 移动终端状态通知 -移动终端主动向车辆通知移动终端的状态信息= " + str);
        try {
            switch (str) {
                case "APP_SIGNAL_REDUCE":
                    b = Constants.LABEL_TLV_TYPE_01[0];
                    str2 = Constants.CMD_NOTIFY_APP_STATUS_0X01;
                    break;
                case "APP_SESSION_KEY_LOSS":
                    b = Constants.LABEL_TLV_TYPE_01[0];
                    str2 = Constants.CMD_NOTIFY_APP_STATUS_0X02;
                    break;
                case "APP_BLE_DISCONNECT":
                    b = Constants.LABEL_TLV_TYPE_01[0];
                    str2 = Constants.CMD_NOTIFY_APP_STATUS_0X03;
                    break;
                case "APP_STOP_MOVE":
                    b = Constants.LABEL_TLV_TYPE_01[0];
                    str2 = Constants.CMD_NOTIFY_APP_STATUS_0X04;
                    break;
                case "APP_MOVE":
                    b = Constants.LABEL_TLV_TYPE_01[0];
                    str2 = Constants.CMD_NOTIFY_APP_STATUS_0X05;
                    break;
                case "APP_OFFLINE":
                    b = Constants.LABEL_TLV_TYPE_01[0];
                    str2 = Constants.CMD_NOTIFY_APP_STATUS_0X06;
                    break;
                case "APP_ONLINE":
                    b = Constants.LABEL_TLV_TYPE_01[0];
                    str2 = Constants.CMD_NOTIFY_APP_STATUS_0X07;
                    break;
                default:
                    throw new IllegalStateException("Unexpected create CarInfo Cmd value: " + str);
            }
            b bVar = new b();
            bVar.a(c.a(b, str2));
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_03, Constants.CMD_COMMAND_ID_01, true, true, true, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createAuthResponseCmd(byte[] bArr) {
        try {
            b bVar = new b();
            byte[] bArrAddAll = ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_77, (byte) bArr.length), bArr);
            byte[] bArrHexStringToBytes = HexUtils.hexStringToBytes("000100");
            byte[] bArrAddAll2 = ArrayUtils.addAll(bArrAddAll, HexUtils.hexStringToBytes("9000"));
            String strEncodeHexString = HexUtils.encodeHexString(ConvertUtil.concatByteArrayAll(bArrHexStringToBytes, ArrayUtils.add(HexUtils.hexStringToBytes(StatusCenter.STATUS_CAR_CODE_6_0x01_RET_CMD_FAIL), (byte) bArrAddAll2.length), bArrAddAll2));
            bVar.a(strEncodeHexString);
            MyLog.d("AuthResponse is : " + strEncodeHexString);
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_01, Constants.CMD_COMMAND_ID_01, false, false, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createBluetoothStabilityTestCmd(@ControlCmdType.TYPE String str, boolean z) {
        b bVar = new b();
        str.hashCode();
        if (str.equals(ControlCmdType.BLE_STABILITY_TEST_START)) {
            bVar.a("010100");
        } else if (str.equals(ControlCmdType.BLE_STABILITY_TEST_STOP)) {
            bVar.a("020100");
        }
        return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_80, z ? Constants.CMD_COMMAND_ID_07 : Constants.CMD_COMMAND_ID_08, false, true, false, bVar);
    }

    public BleRequestBody createBluetoothStabilityTestPacketsCmd(String str) {
        b bVar = new b();
        try {
            bVar.a(c.a((byte) 3, str));
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_80, Constants.CMD_COMMAND_ID_07, false, true, false, true, bVar);
        } catch (Exception e) {
            e.printStackTrace();
            return null;
        }
    }

    /* JADX WARN: Code duplicated, block: B:24:0x0059  */
    public BleRequestBody createCarInfoCmd(@ControlCmdType.TYPE String str) {
        byte b;
        byte b2;
        String str2;
        MyLog.d("车控类指令 - 获取车辆信息 = " + str);
        try {
            int iHashCode = str.hashCode();
            if (iHashCode != -1112371851) {
                if (iHashCode != -1075221034) {
                    if (iHashCode != -230691004) {
                        if (iHashCode == 635593083 && str.equals(ControlCmdType.CAR_LOCK_STATUS)) {
                            b = 1;
                        } else {
                            b = -1;
                        }
                    } else if (str.equals(ControlCmdType.CAR_ENGINE_STATUS)) {
                        b = 2;
                    } else {
                        b = -1;
                    }
                } else if (str.equals(ControlCmdType.CAR_WINDOW_STATUS)) {
                    b = 3;
                } else {
                    b = -1;
                }
            } else if (str.equals(ControlCmdType.CAR_LAST_CMD_STATUS)) {
                b = 0;
            } else {
                b = -1;
            }
            if (b == 0) {
                b2 = Constants.LABEL_TLV_TYPE_01[0];
                str2 = Constants.CMD_CC_CARINFO_REQUEST;
            } else if (b == 1) {
                b2 = Constants.LABEL_TLV_TYPE_02[0];
                str2 = Constants.CMD_CC_CARINFO_REQUEST;
            } else if (b == 2) {
                b2 = Constants.LABEL_TLV_TYPE_03[0];
                str2 = Constants.CMD_CC_CARINFO_REQUEST;
            } else {
                if (b != 3) {
                    throw new IllegalStateException("Unexpected create CarInfo Cmd value: " + str);
                }
                b2 = Constants.LABEL_TLV_TYPE_04[0];
                str2 = Constants.CMD_CC_CARINFO_REQUEST;
            }
            b bVar = new b();
            bVar.a(c.a(b2, str2));
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_02, Constants.CMD_COMMAND_ID_05, true, true, true, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    /* JADX WARN: Code duplicated, block: B:13:0x0024  */
    public BleRequestBody createCarInfoNotifyRespCmd(@ControlCmdType.TYPE String str) {
        byte b;
        String str2;
        try {
            int iHashCode = str.hashCode();
            if (iHashCode != -1176135600) {
                if (iHashCode == 762905262 && str.equals(ControlCmdType.VEHICLE_SAFETY_ALERT_TO_ACTIVATE_APP_NOTIFICATION)) {
                    b = 1;
                } else {
                    b = -1;
                }
            } else if (str.equals(ControlCmdType.VEHICLE_CONTROL_EXECUTION_RESULT_DATA)) {
                b = 0;
            } else {
                b = -1;
            }
            if (b == 0) {
                str2 = "0103010100";
            } else {
                if (b != 1) {
                    throw new IllegalStateException("Unexpected create CarStatsNotifyResp Cmd value: " + str);
                }
                str2 = "0103020100";
            }
            b bVar = new b();
            bVar.a(HexUtils.encodeHexString(d.b.a((byte) 1)) + str2);
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_03, Constants.CMD_COMMAND_ID_03, true, false, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createCommonErrorResponseCmd(byte b, byte b2, boolean z, boolean z2, boolean z3, String str) {
        b bVar = new b();
        bVar.a("0001" + str);
        return initRequestBodyBasicInfo(b, b2, z, z2, z3, bVar);
    }

    public BleRequestBody createExtraCalibrationResponseCmd(String str, String str2) {
        try {
            b bVar = new b();
            byte[] bArrHexStringToBytes = HexUtils.hexStringToBytes(str);
            byte[] bArrHexStringToBytes2 = HexUtils.hexStringToBytes(str2);
            String strEncodeHexString = HexUtils.encodeHexString(ConvertUtil.concatByteArrayAll(d.b.a(Constants.STATUS_SUCCESS), ArrayUtils.add(Constants.LABEL_TLV_TYPE_04, (byte) (bArrHexStringToBytes.length + bArrHexStringToBytes2.length)), bArrHexStringToBytes, bArrHexStringToBytes2));
            MyLog.i("extra calibration response is: " + strEncodeHexString);
            bVar.a(strEncodeHexString);
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_02, Constants.CMD_COMMAND_ID_06, true, false, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createForwardPk1Sp01Cmd(String str, String str2) {
        if (TextUtils.isEmpty(str) || TextUtils.isEmpty(str2)) {
            MyLog.e("主机厂自定义业务通道 - 车主钥匙K1下发Step 1：pk1 或 sp01 参数不能为空");
            return null;
        }
        MyLog.i("车主钥匙K1下发Step 1：pk1 = ", str);
        MyLog.i("车主钥匙下发Step 1：sp01 = ", str2);
        try {
            b bVar = new b();
            bVar.a(c.a(Constants.LABEL_TLV_TYPE_01[0], str + str2));
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_80, Constants.CMD_COMMAND_ID_01, false, true, false, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createForwardResSync(int i) {
        try {
            String str = HexUtils.encodeHexString(d.b.a((byte) 0)) + String.format("01030%s0100", Integer.valueOf(i));
            b bVar = new b();
            bVar.a(str);
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_03, Constants.CMD_COMMAND_ID_04, i != 1, false, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createGetProcessDataResponseCmd(byte[] bArr, byte[] bArr2, byte[] bArr3, byte[] bArr4, byte[] bArr5) {
        try {
            b bVar = new b();
            byte[] bArrAddAll = ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_5A, (byte) bArr.length), bArr);
            byte[] bArrAddAll2 = ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_9F3B, (byte) bArr2.length), bArr2);
            byte[] bArrAddAll3 = ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_9F3E, (byte) bArr3.length), bArr3);
            byte[] bArrAddAll4 = bArr4.length > 127 ? ArrayUtils.addAll(ArrayUtils.add(ArrayUtils.add(Constants.LABEL_9F05, (byte) -127), (byte) bArr4.length), bArr4) : ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_9F05, (byte) bArr4.length), bArr4);
            byte[] bArrAddAll5 = ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_73, (byte) bArr5.length), bArr5);
            byte length = (byte) (bArrAddAll.length + bArrAddAll2.length + bArrAddAll3.length + bArrAddAll4.length + bArrAddAll5.length);
            byte[] bArrConcatByteArrayAll = ConvertUtil.concatByteArrayAll(bArrAddAll, bArrAddAll2, bArrAddAll3, bArrAddAll4, bArrAddAll5);
            byte[] bArrAddAll6 = bArr4.length > 127 ? ArrayUtils.addAll(ArrayUtils.add(ArrayUtils.add(Constants.LABEL_77, (byte) -127), length), bArrConcatByteArrayAll) : ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_77, length), bArrConcatByteArrayAll);
            byte[] bArrHexStringToBytes = HexUtils.hexStringToBytes("000100");
            byte[] bArrAddAll7 = ArrayUtils.addAll(bArrAddAll6, HexUtils.hexStringToBytes("9000"));
            String strEncodeHexString = HexUtils.encodeHexString(ConvertUtil.concatByteArrayAll(bArrHexStringToBytes, ArrayUtils.addAll(new byte[]{1}, ArrayUtils.addAll(bArrAddAll7.length > 127 ? ArrayUtils.addAll(new byte[]{-127}, new byte[]{(byte) bArrAddAll7.length}) : ArrayUtils.addAll((byte[]) null, new byte[]{(byte) bArrAddAll7.length}), bArrAddAll7))));
            bVar.a(strEncodeHexString);
            MyLog.d("createGetProcessDataResponseCmd payload为:" + strEncodeHexString);
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_01, Constants.CMD_COMMAND_ID_01, false, false, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createMobileTerminalResponseCmd(byte[] bArr, byte[] bArr2, byte[] bArr3, byte[] bArr4, byte[] bArr5) {
        try {
            b bVar = new b();
            String strEncodeHexString = HexUtils.encodeHexString(ConvertUtil.concatByteArrayAll(d.b.a(Constants.STATUS_SUCCESS), ArrayUtils.add(Constants.LABEL_TLV_TYPE_01, (byte) (bArr.length + bArr2.length + bArr3.length + bArr4.length + bArr5.length)), bArr, bArr2, bArr3, bArr4, bArr5));
            MyLog.i("获取移动终端信息 返回response is : " + strEncodeHexString);
            bVar.a(strEncodeHexString);
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_02, Constants.CMD_COMMAND_ID_06, true, false, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createNotSupportCmd() {
        b bVar = new b();
        bVar.a("000103");
        return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_02, Constants.CMD_COMMAND_ID_01, false, false, false, bVar);
    }

    public BleRequestBody createObtainActiveStatusCmd() {
        MyLog.d("主机厂自定义业务通道 - 车主钥匙K1下发Step 2 ：获取车辆激活状态 ");
        try {
            b bVar = new b();
            bVar.a(c.a(Constants.LABEL_TLV_TYPE_02[0], Constants.CMD_K1_ACTIVE_REQUEST));
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_80, Constants.CMD_COMMAND_ID_01, false, true, false, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createObtainPhoneICCECmd(String str) {
        try {
            byte[] bArrA = d.b.a((byte) 0);
            String str2 = HexUtils.encodeHexString(bArrA) + c.a((byte) 1, str);
            b bVar = new b();
            bVar.a(str2);
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_02, Constants.CMD_COMMAND_ID_08, false, false, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createOfflineTimesQueryCmd() {
        MyLog.d("车控类指令 - 可使用离线次数查询");
        try {
            b bVar = new b();
            bVar.a(c.a(Constants.LABEL_TLV_TYPE_01[0], Constants.CMD_CC_OFFLINE_QUERY_REQUEST));
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_02, Constants.CMD_COMMAND_ID_0A, true, true, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createOwnerK1Cmd(String str) {
        if (TextUtils.isEmpty(str)) {
            MyLog.e("主机厂自定义业务通道 - 车主钥匙K1下发Step 3：s1参数不能为空");
            return null;
        }
        try {
            b bVar = new b();
            bVar.a(c.a(Constants.LABEL_TLV_TYPE_03[0], str));
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_80, Constants.CMD_COMMAND_ID_01, false, true, false, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createParkCmd(AIParkReq aIParkReq) {
        try {
            int i = AnonymousClass1.$SwitchMap$com$uaes$z_one$pub$park$AIParkReq[aIParkReq.ordinal()];
            if (i == 1 || i == 2 || i == 3) {
                this.aiParkReq = aIParkReq;
                return null;
            }
            b bVar = new b();
            bVar.a(c.a((byte) 97, ByteUtil.byteToHex(aIParkReq.getValue())));
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_80, Constants.CMD_COMMAND_ID_80, false, true, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createParkHeartCmd() {
        try {
            b bVar = new b();
            AIParkReq aIParkReq = this.aiParkReq;
            bVar.a(c.a((byte) 2, HexUtils.encodeHexStr(new byte[]{getHeartByte(), 0, 0, 0, aIParkReq == null ? (byte) 0 : aIParkReq.getValue(), 0, 0, 0, 0, 0})));
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_80, Constants.CMD_COMMAND_ID_81, false, true, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createParkResponseCmd() {
        try {
            b bVar = new b();
            bVar.a("000100610100");
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_80, Constants.CMD_COMMAND_ID_81, false, false, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createPersonalizedRequestCmd(String str) {
        try {
            b bVar = new b();
            String strEncodeHexString = HexUtils.encodeHexString(ConvertUtil.concatByteArrayAll(ArrayUtils.add(Constants.LABEL_TLV_TYPE_01, (byte) 1), new byte[]{(byte) Integer.parseInt(str, 2)}));
            MyLog.i("personalized request is: " + strEncodeHexString);
            bVar.a(strEncodeHexString);
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_80, Constants.CMD_COMMAND_ID_10, true, true, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createQueryCarLogCmd() {
        try {
            b bVar = new b();
            bVar.a("010100");
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_80, Constants.CMD_COMMAND_ID_03, false, true, false, true, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createRangingLocation() {
        b bVar = new b();
        bVar.a("000100010100");
        return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_02, Constants.CMD_COMMAND_ID_01, false, false, false, bVar);
    }

    /* JADX WARN: Code duplicated, block: B:21:0x005f  */
    /* JADX WARN: Failed to restore switch over string. Please report as a decompilation issue */
    public BleRequestBody createRemoteVehicleControlCmd(@ControlCmdType.TYPE String str, byte[] bArr) {
        byte b;
        byte b2;
        String str2;
        String strEncodeHexString = HexUtils.encodeHexString(bArr);
        MyLog.d("车控类指令 - RKE指令 Step 2 : 参数 rkeControlCmdType = " + str + " rnd = " + strEncodeHexString);
        try {
            switch (str.hashCode()) {
                case -600316166:
                    if (!str.equals(ControlCmdType.CAR_TRUNK_UNLOCK)) {
                        b = -1;
                    } else {
                        b = 2;
                    }
                    break;
                case 230064275:
                    if (!str.equals(ControlCmdType.CAR_SEARCH)) {
                        b = -1;
                    } else {
                        b = 4;
                    }
                    break;
                case 233464913:
                    if (!str.equals(ControlCmdType.CAR_DOOR_LOCK)) {
                        b = -1;
                    } else {
                        b = 1;
                    }
                    break;
                case 727598689:
                    if (!str.equals(ControlCmdType.CAR_TRUNK_LOCK)) {
                        b = -1;
                    } else {
                        b = 3;
                    }
                    break;
                case 1278494954:
                    if (!str.equals(ControlCmdType.CAR_DOOR_UNLOCK)) {
                        b = -1;
                    } else {
                        b = 0;
                    }
                    break;
                default:
                    b = -1;
                    break;
            }
            if (b == 0) {
                b2 = Constants.LABEL_TLV_TYPE_01[0];
                str2 = Constants.CMD_CC_RKE_OPEN + HexUtils.encodeHexString(bArr);
            } else if (b == 1) {
                b2 = Constants.LABEL_TLV_TYPE_01[0];
                str2 = Constants.CMD_CC_RKE_CLOSE + HexUtils.encodeHexString(bArr);
            } else {
                if (b != 2) {
                    if (b == 3) {
                        b2 = Constants.LABEL_TLV_TYPE_02[0];
                        str2 = Constants.CMD_CC_RKE_CLOSE + HexUtils.encodeHexString(bArr);
                    } else {
                        if (b != 4) {
                            throw new IllegalStateException("Unexpected RKE Control Command value: " + str);
                        }
                        b2 = Constants.LABEL_TLV_TYPE_03[0];
                    }
                    b bVar = new b();
                    bVar.a(c.a(b2, strEncodeHexString));
                    return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_02, Constants.CMD_COMMAND_ID_03, true, true, true, false, bVar);
                }
                b2 = Constants.LABEL_TLV_TYPE_02[0];
                str2 = Constants.CMD_CC_RKE_OPEN + HexUtils.encodeHexString(bArr);
            }
            strEncodeHexString = str2;
            b bVar2 = new b();
            bVar2.a(c.a(b2, strEncodeHexString));
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_02, Constants.CMD_COMMAND_ID_03, true, true, true, false, bVar2);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createRkeRndCmd(byte b) {
        MyLog.d("车控类指令 - RKE指令 Step 1 : RKE挑战类型 = " + ((int) b));
        try {
            b bVar = new b();
            bVar.a(c.a(Constants.LABEL_TLV_TYPE_01[0], ByteUtil.byteToHex(b)));
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_02, Constants.CMD_COMMAND_ID_04, true, true, false, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    private BleRequestBody initRequestBodyBasicInfo(byte b, byte b2, boolean z, boolean z2, boolean z3, boolean z4, b bVar) {
        BleRequestBody bleRequestBody = new BleRequestBody();
        bleRequestBody.b(b);
        bleRequestBody.a(b2);
        bleRequestBody.c(z4);
        bleRequestBody.b(z);
        bleRequestBody.d(z2);
        bleRequestBody.a(z3);
        bleRequestBody.a(bVar);
        return bleRequestBody;
    }

    public BleRequestBody createCarStatsNotifyRespCmd(@ControlCmdType.TYPE String str) {
        try {
            byte b = -1;
            int iHashCode = str.hashCode();
            byte b2 = 2;
            if (iHashCode != -1987481089) {
                if (iHashCode != -721230928) {
                    if (iHashCode == 2118055082 && str.equals(ControlCmdType.VEHICLE_STATUS_CHANGE)) {
                        b = 0;
                    }
                } else if (str.equals(ControlCmdType.VEHICLE_APDU_EXECUTION_RESULT)) {
                    b = 1;
                }
            } else if (str.equals(ControlCmdType.VEHICLE_STATUS_FEEDBACK)) {
                b = 2;
            }
            if (b == 0) {
                b2 = 1;
            } else if (b != 1) {
                if (b != 2) {
                    throw new IllegalStateException("Unexpected create CarStatsNotifyResp Cmd value: " + str);
                }
                b2 = 3;
            }
            b bVar = new b();
            bVar.a(d.b.a() + c.a(b2, "00"));
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_03, Constants.CMD_COMMAND_ID_02, !str.equals(ControlCmdType.VEHICLE_STATUS_FEEDBACK), false, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    /* JADX WARN: Code duplicated, block: B:13:0x0024  */
    public BleRequestBody createRTCManualCalibrationCmd(@ControlCmdType.TYPE String str, String str2) {
        byte b;
        String strA;
        try {
            int iHashCode = str.hashCode();
            if (iHashCode != -1946121948) {
                if (iHashCode == 669391404 && str.equals(ControlCmdType.APP_ISSUE_RTC_CLOCK)) {
                    b = 1;
                } else {
                    b = -1;
                }
            } else if (str.equals(ControlCmdType.APP_REQUEST_VEHICLE_RANDOM)) {
                b = 0;
            } else {
                b = -1;
            }
            if (b != 0) {
                strA = b != 1 ? "" : c.a((byte) 2, str2);
            } else {
                strA = "010100";
            }
            b bVar = new b();
            bVar.a(strA);
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_80, Constants.CMD_COMMAND_ID_02, false, true, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }

    public BleRequestBody createForwardResASync(int i, String str) {
        String strA;
        try {
            if (i == 1) {
                strA = c.a((byte) 1, c.a((byte) 1, str));
            } else if (i == 2) {
                strA = c.a((byte) 1, c.a((byte) 2, str));
            } else if (i != 3) {
                strA = i != 4 ? "" : c.a((byte) 1, c.a((byte) 4, str));
            } else {
                strA = c.a((byte) 1, c.a((byte) 3, str));
            }
            b bVar = new b();
            bVar.a(strA);
            MyLog.d("createForwardResASync playLoad = " + strA);
            return initRequestBodyBasicInfo(Constants.CMD_MSG_ID_03, Constants.CMD_COMMAND_ID_05, i != 1, true, false, bVar);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
            return null;
        }
    }
}
