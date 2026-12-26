package com.uaes.key.core;

import android.text.TextUtils;
import android.util.ArrayMap;
import com.uaes.key.bean.Response;
import com.uaes.key.bean.ResponseStatus;
import java.util.Map;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class StatusCenter {
    private static final int CATEGORY_CODE_0_COMMON = 0;
    private static final int CATEGORY_CODE_1_BLE_COMMUNICATION = 1;
    private static final int CATEGORY_CODE_2_SAFETY_REMINDER = 2;
    private static final int CATEGORY_CODE_3_VEHICLE_INFORMATION_NOTIFICATION = 3;
    private static final int CATEGORY_CODE_4_VEHICLE_CONTROL_RESULT_NOTIFICATION = 4;
    public static final int CATEGORY_CODE_5_BUSINESS_FUNCTION = 5;
    private static final int CATEGORY_CODE_6_CAR_SIDE = 6;
    private static final int CATEGORY_CODE_7_SERVER_COMMUNICATION = 7;
    private static final int CATEGORY_CODE_8_SDK_CHECK_ERROR = 8;
    public static final String STATUS_CAR_CODE_6_0x01_RET_CMD_FAIL = "01";
    public static final String STATUS_CAR_CODE_6_0x02_RET_REQ_MESSAGE = "02";
    public static final String STATUS_CAR_CODE_6_0x03_RET_REQ_COMMAND = "03";
    public static final String STATUS_CAR_CODE_6_0x04_RET_KPRE = "04";
    public static final String STATUS_CAR_CODE_6_0x05_RET_BUSY = "05";
    public static final String STATUS_CAR_CODE_6_0x06_RET_ERR_FORMAT = "06";
    public static final String STATUS_CAR_CODE_6_0x07_RET_ERR_PARAM = "07";
    public static final String STATUS_CAR_CODE_6_0x08_RET_AUTH = "08";
    public static final String STATUS_CAR_CODE_6_0x09_RET_TIMEOUT = "09";
    public static final String STATUS_CAR_CODE_6_0x0A_RET_WAITING = "0A";
    public static final String STATUS_CAR_CODE_6_0x10_COMM_FRAME_ORDER_ERR = "10";
    public static final String STATUS_CAR_CODE_6_0x11_COMM_TRANSPORT_TIMEOUT = "11";
    public static final String STATUS_CAR_CODE_6_0x12_COMM_PACKET_LEN_ERR = "12";
    public static final String STATUS_CAR_CODE_6_0x13_COMM_ERR_CRC = "13";
    public static final String STATUS_CAR_CODE_6_0x14_COMM_PKG_LOST_NEED_RESEND = "14";
    public static final String STATUS_CAR_CODE_6_0x15_COMM_PKG_NO_SPACE = "15";
    public static final String STATUS_CAR_CODE_6_0x16_COMM_MSG_NO_ANSWER = "16";
    public static final String STATUS_CAR_CODE_6_0x17_COMM_MSG_WAITING = "17";
    public static final String STATUS_CAR_CODE_6_0x20_HSM_ERROR_PAR = "20";
    public static final String STATUS_CAR_CODE_6_0x21_HSM_ERROR_PAR_EMPTY = "21";
    public static final String STATUS_CAR_CODE_6_0x22_HSM_ERROR_PAR_LEN = "22";
    public static final String STATUS_CAR_CODE_6_0x30_HSM_ERROR_NVM_NO_ID = "30";
    public static final String STATUS_CAR_CODE_6_0x31_HSM_ERROR_NVM_ERASE = "31";
    public static final String STATUS_CAR_CODE_6_0x32_HSM_ERROR_NVM_AREA = "32";
    public static final String STATUS_CAR_CODE_6_0x33_HSM_ERROR_NVM_DATA = "33";
    public static final String STATUS_CAR_CODE_6_0x34_HSM_ERROR_NVM_NO_SPACE = "34";
    public static final String STATUS_CAR_CODE_6_0x35_HSM_ERROR_NVM_DATA_LEN = "35";
    public static final String STATUS_CAR_CODE_6_0x36_HSM_ERROR_NVM_NO_CMPK = "36";
    public static final String STATUS_CAR_CODE_6_0x37_HSM_REEOR_NVM_ERR_CMPK = "37";
    public static final String STATUS_CAR_CODE_6_0x40_HSM_ERROR_ICCE_TAG = "40";
    public static final String STATUS_CAR_CODE_6_0x41_HSM_ERROR_ICCE_LEN = "41";
    public static final String STATUS_CAR_CODE_6_0x42_HSM_ERROR_ICCE_PADING = "42";
    public static final String STATUS_CAR_CODE_6_0x43_HSM_ERROR_ICCE_PADING_LEN = "43";
    public static final String STATUS_CAR_CODE_6_0x44_HSM_ERROR_ICCE_CARD_CNT = "44";
    public static final String STATUS_CAR_CODE_6_0x45_HSM_ERROR_ICCE_RAND = "45";
    public static final String STATUS_CAR_CODE_6_0x46_HSM_ERROR_ICCE_SIGN = "46";
    public static final String STATUS_CAR_CODE_6_0x47_HSM_ERROR_ICCE_SW = "47";
    public static final String STATUS_CAR_CODE_6_0x48_HSM_ERROR_ICCE_ECC_VERIFY = "48";
    public static final String STATUS_CAR_CODE_6_0x49_HSM_ERROR_ICCE_KEY1_LOAD = "49";
    public static final String STATUS_CAR_CODE_6_0x4A_HSM_ERROR_ICCE_DK_NO_START = "4A";
    public static final String STATUS_CAR_CODE_6_0x4B_HSM_ERROR_ICCE_DK_TIMER_OVER = "4B";
    public static final String STATUS_CAR_CODE_6_0x4C_HSM_ERROR_ICCE_WHITE_LIST_UPDATA_TIMEOUT = "4C";
    public static final String STATUS_CAR_CODE_6_0x4D_HSM_ERROR_ICCE_TYPE_UTC = "4D";
    public static final String STATUS_CAR_CODE_6_0x50_HSM_ERROR_WHITE_LIST_NO_DATA = "50";
    public static final String STATUS_CAR_CODE_6_0x51_HSM_ERROR_WHITE_LIST_LOCK = "51";
    public static final String STATUS_CAR_CODE_6_0x52_HSM_ERROR_WHITE_LIST_OFFLINE_OVER = "52";
    public static final String STATUS_CAR_CODE_6_0x53_HSM_ERROR_WHITE_LIST_NO_OWNER = "53";
    public static final String STATUS_CAR_CODE_6_0x54_HSM_ERROR_WHITE_LIST_ERROR_OWNER = "54";
    public static final String STATUS_CAR_CODE_6_0x60_COMM_MSG_CONNECT_NUM_EXPIRED = "18";
    public static final String STATUS_CAR_CODE_6_0x60_HSM_ERROR_APP_AUTH_STATUS = "60";
    public static final String STATUS_PHONE_CODE_1_0x01 = "STATUS_PHONE_CODE_1_0x01";
    public static final String STATUS_PHONE_CODE_1_0x02 = "STATUS_PHONE_CODE_1_0x02";
    public static final String STATUS_PHONE_CODE_1_0x03 = "STATUS_PHONE_CODE_1_0x03";
    public static final String STATUS_PHONE_CODE_1_0x04 = "STATUS_PHONE_CODE_1_0x04";
    public static final String STATUS_PHONE_CODE_1_0x05 = "STATUS_PHONE_CODE_1_0x05";
    public static final String STATUS_PHONE_CODE_1_0x06 = "STATUS_PHONE_CODE_1_0x06";
    public static final String STATUS_PHONE_CODE_2_0x01 = "STATUS_PHONE_CODE_2_0x01";
    public static final String STATUS_PHONE_CODE_2_0x02 = "STATUS_PHONE_CODE_2_0x02";
    public static final String STATUS_PHONE_CODE_2_0x03 = "STATUS_PHONE_CODE_2_0x03";
    public static final String STATUS_PHONE_CODE_2_0x04 = "STATUS_PHONE_CODE_2_0x04";
    public static final String STATUS_PHONE_CODE_2_0x05 = "STATUS_PHONE_CODE_2_0x05";
    public static final String STATUS_PHONE_CODE_2_0x06 = "STATUS_PHONE_CODE_2_0x06";
    public static final String STATUS_PHONE_CODE_2_0x07 = "STATUS_PHONE_CODE_2_0x07";
    public static final String STATUS_PHONE_CODE_3_0X01_VEHICLE_STATUS_DATA = "STATUS_PHONE_CODE_3_0X01_VEHICLE_STATUS_DATA";
    public static final String STATUS_PHONE_CODE_3_0X02_VEHICLE_SAFE_ALARM = "STATUS_PHONE_CODE_3_0X02_VEHICLE_SAFE_ALARM";
    public static final String STATUS_PHONE_CODE_3_0X03_BLUETOOTH_STABILITY_TEST = "STATUS_PHONE_CODE_3_0X03_BLUETOOTH_STABILITY_TEST";
    public static final String STATUS_PHONE_CODE_4_0X00_VEHICLE_CONTROL_EXECUTION_RESULT = "STATUS_PHONE_CODE_4_0X00_VEHICLE_CONTROL_EXECUTION_RESULT";
    public static final String STATUS_PHONE_CODE_4_0X01_VEHICLE_CONTROL_EXECUTION_RESULT = "STATUS_PHONE_CODE_4_0X01_VEHICLE_CONTROL_EXECUTION_RESULT";
    public static final String STATUS_PHONE_CODE_5_0x01 = "STATUS_PHONE_CODE_5_0x01";
    public static final String STATUS_PHONE_CODE_5_0x02 = "STATUS_PHONE_CODE_5_0x02";
    public static final String STATUS_PHONE_CODE_5_0x03 = "STATUS_PHONE_CODE_5_0x03";
    public static final String STATUS_PHONE_CODE_5_0x04 = "STATUS_PHONE_CODE_5_0x04";
    public static final String STATUS_PHONE_CODE_5_0x05 = "STATUS_PHONE_CODE_5_0x05";
    public static final String STATUS_PHONE_CODE_5_0x06 = "STATUS_PHONE_CODE_5_0x06";
    public static final String STATUS_PHONE_CODE_5_0x07 = "STATUS_PHONE_CODE_5_0x07";
    public static final String STATUS_PHONE_CODE_5_0x08 = "STATUS_PHONE_CODE_5_0x08";
    public static final String STATUS_PHONE_CODE_5_0x09 = "STATUS_PHONE_CODE_5_0x09";
    public static final String STATUS_PHONE_CODE_5_0x0A = "STATUS_PHONE_CODE_5_0x0A";
    public static final String STATUS_PHONE_CODE_5_0x10 = "STATUS_PHONE_CODE_5_0x10";
    public static final String STATUS_PHONE_CODE_5_0x11 = "STATUS_PHONE_CODE_5_0x11";
    public static final String STATUS_PHONE_CODE_5_0x12 = "STATUS_PHONE_CODE_5_0x12";
    public static final String STATUS_PHONE_CODE_5_0x13 = "STATUS_PHONE_CODE_5_0x13";
    public static final String STATUS_PHONE_CODE_5_0x14 = "STATUS_PHONE_CODE_5_0x14";
    public static final String STATUS_PHONE_CODE_5_0x20 = "STATUS_PHONE_CODE_5_0x20";
    public static final String STATUS_PHONE_CODE_5_0x21 = "STATUS_PHONE_CODE_5_0x21";
    public static final String STATUS_PHONE_CODE_5_0x22 = "STATUS_PHONE_CODE_5_0x22";
    public static final String STATUS_PHONE_CODE_5_0x23 = "STATUS_PHONE_CODE_5_0x23";
    public static final String STATUS_PHONE_CODE_5_0x30 = "STATUS_PHONE_CODE_5_0x30";
    public static final String STATUS_PHONE_CODE_5_0x31 = "STATUS_PHONE_CODE_5_0x31";
    public static final String STATUS_PHONE_CODE_5_0xC0 = "STATUS_PHONE_CODE_5_0xC0";
    public static final String STATUS_PHONE_CODE_5_0xC1 = "STATUS_PHONE_CODE_5_0xC1";
    public static final String STATUS_PHONE_CODE_5_0xC2 = "STATUS_PHONE_CODE_5_0xC2";
    public static final String STATUS_PHONE_CODE_5_0xC3 = "STATUS_PHONE_CODE_5_0xC3";
    public static final String STATUS_PHONE_CODE_5_0xC4 = "STATUS_PHONE_CODE_5_0xC4";
    public static final String STATUS_PHONE_CODE_5_0xC5 = "STATUS_PHONE_CODE_5_0xC5";
    public static final String STATUS_PHONE_CODE_5_0xC6 = "STATUS_PHONE_CODE_5_0xC6";
    public static final String STATUS_PHONE_CODE_5_0xC7 = "STATUS_PHONE_CODE_5_0xC7";
    public static final String STATUS_PHONE_CODE_5_0xC8 = "STATUS_PHONE_CODE_5_0xC8";
    public static final String STATUS_PHONE_CODE_5_0xC9 = "STATUS_PHONE_CODE_5_0xC9";
    public static final String STATUS_PHONE_CODE_5_0xCA = "STATUS_PHONE_CODE_5_0xCA";
    public static final String STATUS_PHONE_CODE_5_0xCB = "STATUS_PHONE_CODE_5_0xCB";
    public static final String STATUS_PHONE_CODE_5_0xCC = "STATUS_PHONE_CODE_5_0xCC";
    public static final String STATUS_PHONE_CODE_5_0xCD = "STATUS_PHONE_CODE_5_0xCD";
    public static final String STATUS_PHONE_CODE_5_0xCE = "STATUS_PHONE_CODE_5_0xCE";
    public static final String STATUS_PHONE_CODE_5_0xCF = "STATUS_PHONE_CODE_5_0xCF";
    public static final String STATUS_PHONE_CODE_5_0xD0 = "STATUS_PHONE_CODE_5_0xD0";
    public static final String STATUS_PHONE_CODE_5_0xD1 = "STATUS_PHONE_CODE_5_0xD1";
    public static final String STATUS_PHONE_CODE_5_0xD2 = "STATUS_PHONE_CODE_5_0xD2";
    public static final String STATUS_PHONE_CODE_5_0xD3 = "STATUS_PHONE_CODE_5_0xD3";
    public static final String STATUS_PHONE_CODE_5_0xD4 = "STATUS_PHONE_CODE_5_0xD4";
    public static final String STATUS_PHONE_CODE_5_0xD5 = "STATUS_PHONE_CODE_5_0xD5";
    public static final String STATUS_PHONE_CODE_5_0xD6 = "STATUS_PHONE_CODE_5_0xD6";
    public static final String STATUS_PHONE_CODE_7_0x01 = "STATUS_PHONE_CODE_7_0x01";
    public static final String STATUS_PHONE_CODE_7_0x02 = "STATUS_PHONE_CODE_7_0x02";
    public static final String STATUS_PHONE_CODE_7_0x03 = "STATUS_PHONE_CODE_7_0x03";
    public static final String STATUS_PHONE_CODE_7_0x04 = "STATUS_PHONE_CODE_7_0x04";
    public static final String STATUS_SUCCESS_CODE_0_0X00 = "STATUS_SUCCESS_CODE_0_0X00";
    private static StatusCenter mInstance;
    private static final Map<String, ResponseStatus> responseCarStatuses;
    private static final Map<String, ResponseStatus> responsePhoneStatuses;

    static {
        ArrayMap arrayMap = new ArrayMap();
        responseCarStatuses = arrayMap;
        arrayMap.put(STATUS_SUCCESS_CODE_0_0X00, new ResponseStatus(0, (byte) 0, "成功", "成功"));
        arrayMap.put(STATUS_CAR_CODE_6_0x01_RET_CMD_FAIL, new ResponseStatus(6, (byte) 1, "未知错误类型"));
        arrayMap.put(STATUS_CAR_CODE_6_0x02_RET_REQ_MESSAGE, new ResponseStatus(6, (byte) 2, "不支持该Message的请求"));
        arrayMap.put(STATUS_CAR_CODE_6_0x03_RET_REQ_COMMAND, new ResponseStatus(6, (byte) 3, "不支持该Command的请求"));
        arrayMap.put(STATUS_CAR_CODE_6_0x04_RET_KPRE, new ResponseStatus(6, (byte) 4, "无权限"));
        arrayMap.put(STATUS_CAR_CODE_6_0x05_RET_BUSY, new ResponseStatus(6, (byte) 5, "系统忙"));
        arrayMap.put(STATUS_CAR_CODE_6_0x06_RET_ERR_FORMAT, new ResponseStatus(6, (byte) 6, "请求格式错误"));
        arrayMap.put("07", new ResponseStatus(6, (byte) 7, "Payload TLV参数解析错误"));
        arrayMap.put(STATUS_CAR_CODE_6_0x08_RET_AUTH, new ResponseStatus(6, (byte) 8, "设备认证失败或认证状态失效"));
        arrayMap.put(STATUS_CAR_CODE_6_0x09_RET_TIMEOUT, new ResponseStatus(6, (byte) 9, "响应超时"));
        arrayMap.put(STATUS_CAR_CODE_6_0x0A_RET_WAITING, new ResponseStatus(6, (byte) 10, "指令已收到、等待执行结果"));
        arrayMap.put(STATUS_CAR_CODE_6_0x10_COMM_FRAME_ORDER_ERR, new ResponseStatus(6, (byte) 16, "帧序列错误"));
        arrayMap.put(STATUS_CAR_CODE_6_0x11_COMM_TRANSPORT_TIMEOUT, new ResponseStatus(6, (byte) 17, "传输超时"));
        arrayMap.put(STATUS_CAR_CODE_6_0x12_COMM_PACKET_LEN_ERR, new ResponseStatus(6, (byte) 18, "包长度错误"));
        arrayMap.put(STATUS_CAR_CODE_6_0x13_COMM_ERR_CRC, new ResponseStatus(6, (byte) 19, "CRC检验失败"));
        arrayMap.put(STATUS_CAR_CODE_6_0x14_COMM_PKG_LOST_NEED_RESEND, new ResponseStatus(6, (byte) 20, "丢包要求重传"));
        arrayMap.put(STATUS_CAR_CODE_6_0x15_COMM_PKG_NO_SPACE, new ResponseStatus(6, (byte) 21, "存储空间不足"));
        arrayMap.put(STATUS_CAR_CODE_6_0x16_COMM_MSG_NO_ANSWER, new ResponseStatus(6, (byte) 22, "无需回复"));
        arrayMap.put(STATUS_CAR_CODE_6_0x17_COMM_MSG_WAITING, new ResponseStatus(6, (byte) 23, "级联包未接收部分"));
        arrayMap.put(STATUS_CAR_CODE_6_0x20_HSM_ERROR_PAR, new ResponseStatus(6, (byte) 32, "参数异常"));
        arrayMap.put(STATUS_CAR_CODE_6_0x21_HSM_ERROR_PAR_EMPTY, new ResponseStatus(6, (byte) 33, "参数为空"));
        arrayMap.put(STATUS_CAR_CODE_6_0x22_HSM_ERROR_PAR_LEN, new ResponseStatus(6, (byte) 34, "入参的长度"));
        arrayMap.put(STATUS_CAR_CODE_6_0x30_HSM_ERROR_NVM_NO_ID, new ResponseStatus(6, (byte) 48, "未找到指定ID的数据"));
        arrayMap.put(STATUS_CAR_CODE_6_0x31_HSM_ERROR_NVM_ERASE, new ResponseStatus(6, (byte) 49, "页擦除失败"));
        arrayMap.put(STATUS_CAR_CODE_6_0x32_HSM_ERROR_NVM_AREA, new ResponseStatus(6, (byte) 50, "flash读写操作越界"));
        arrayMap.put(STATUS_CAR_CODE_6_0x33_HSM_ERROR_NVM_DATA, new ResponseStatus(6, (byte) 51, "flash数据错误"));
        arrayMap.put(STATUS_CAR_CODE_6_0x34_HSM_ERROR_NVM_NO_SPACE, new ResponseStatus(6, (byte) 52, "地址空间不足"));
        arrayMap.put(STATUS_CAR_CODE_6_0x35_HSM_ERROR_NVM_DATA_LEN, new ResponseStatus(6, (byte) 53, "数据长度错误"));
        arrayMap.put(STATUS_CAR_CODE_6_0x36_HSM_ERROR_NVM_NO_CMPK, new ResponseStatus(6, (byte) 54, "密钥不存在"));
        arrayMap.put(STATUS_CAR_CODE_6_0x37_HSM_REEOR_NVM_ERR_CMPK, new ResponseStatus(6, (byte) 55, "密钥被破坏"));
        arrayMap.put(STATUS_CAR_CODE_6_0x40_HSM_ERROR_ICCE_TAG, new ResponseStatus(6, (byte) 64, "APDU中的TAG错误"));
        arrayMap.put(STATUS_CAR_CODE_6_0x41_HSM_ERROR_ICCE_LEN, new ResponseStatus(6, (byte) 65, "APDU中的LEN错误"));
        arrayMap.put(STATUS_CAR_CODE_6_0x42_HSM_ERROR_ICCE_PADING, new ResponseStatus(6, (byte) 66, "Pading错误"));
        arrayMap.put(STATUS_CAR_CODE_6_0x43_HSM_ERROR_ICCE_PADING_LEN, new ResponseStatus(6, (byte) 67, "pading后的有效数据长度不符合"));
        arrayMap.put(STATUS_CAR_CODE_6_0x44_HSM_ERROR_ICCE_CARD_CNT, new ResponseStatus(6, (byte) 68, "卡片计数器值小于等于当前值"));
        arrayMap.put(STATUS_CAR_CODE_6_0x45_HSM_ERROR_ICCE_RAND, new ResponseStatus(6, (byte) 69, "随机数校验失败"));
        arrayMap.put(STATUS_CAR_CODE_6_0x46_HSM_ERROR_ICCE_SIGN, new ResponseStatus(6, (byte) 70, "签名验签失败"));
        arrayMap.put(STATUS_CAR_CODE_6_0x47_HSM_ERROR_ICCE_SW, new ResponseStatus(6, (byte) 71, "状态字不为9000"));
        arrayMap.put(STATUS_CAR_CODE_6_0x48_HSM_ERROR_ICCE_ECC_VERIFY, new ResponseStatus(6, (byte) 72, "ECC验签失败"));
        arrayMap.put(STATUS_CAR_CODE_6_0x49_HSM_ERROR_ICCE_KEY1_LOAD, new ResponseStatus(6, (byte) 73, "当前K1存在，不需要下载钥匙"));
        arrayMap.put(STATUS_CAR_CODE_6_0x4A_HSM_ERROR_ICCE_DK_NO_START, new ResponseStatus(6, (byte) 74, "当前钥匙未开始"));
        arrayMap.put(STATUS_CAR_CODE_6_0x4B_HSM_ERROR_ICCE_DK_TIMER_OVER, new ResponseStatus(6, (byte) 75, "钥匙已过期"));
        arrayMap.put(STATUS_CAR_CODE_6_0x4C_HSM_ERROR_ICCE_WHITE_LIST_UPDATA_TIMEOUT, new ResponseStatus(6, (byte) 76, "白名单更新超过一个小时"));
        arrayMap.put(STATUS_CAR_CODE_6_0x4D_HSM_ERROR_ICCE_TYPE_UTC, new ResponseStatus(6, (byte) 77, "UTC格"));
        arrayMap.put(STATUS_CAR_CODE_6_0x50_HSM_ERROR_WHITE_LIST_NO_DATA, new ResponseStatus(6, (byte) 80, "当前白名单不存在，必须走白名单更新流程"));
        arrayMap.put(STATUS_CAR_CODE_6_0x51_HSM_ERROR_WHITE_LIST_LOCK, new ResponseStatus(6, (byte) 81, "当前白名单已冻结"));
        arrayMap.put(STATUS_CAR_CODE_6_0x52_HSM_ERROR_WHITE_LIST_OFFLINE_OVER, new ResponseStatus(6, (byte) 82, "当前白名单离线次数已使用完"));
        arrayMap.put(STATUS_CAR_CODE_6_0x53_HSM_ERROR_WHITE_LIST_NO_OWNER, new ResponseStatus(6, (byte) 83, "当前车主未注册;分享人认证时才会报这个错误"));
        arrayMap.put(STATUS_CAR_CODE_6_0x54_HSM_ERROR_WHITE_LIST_ERROR_OWNER, new ResponseStatus(6, (byte) 84, "当前分享人不是该车主的分享"));
        arrayMap.put(STATUS_CAR_CODE_6_0x60_HSM_ERROR_APP_AUTH_STATUS, new ResponseStatus(6, (byte) 96, "当前安全状态不满足"));
        arrayMap.put(STATUS_CAR_CODE_6_0x60_COMM_MSG_CONNECT_NUM_EXPIRED, new ResponseStatus(6, (byte) 24, "当前车辆蓝牙连接已超限，请确认后再试"));
        ArrayMap arrayMap2 = new ArrayMap();
        responsePhoneStatuses = arrayMap2;
        arrayMap2.put(STATUS_SUCCESS_CODE_0_0X00, new ResponseStatus(0, (byte) 0, "成功", "成功"));
        arrayMap2.put(STATUS_PHONE_CODE_1_0x01, new ResponseStatus(1, (byte) 1, "扫面设备超时", "扫面设备超时"));
        arrayMap2.put(STATUS_PHONE_CODE_1_0x02, new ResponseStatus(1, (byte) 2, "连接失败", "连接失败"));
        arrayMap2.put(STATUS_PHONE_CODE_1_0x03, new ResponseStatus(1, (byte) 3, "连接断开", "连接断开"));
        arrayMap2.put(STATUS_PHONE_CODE_1_0x04, new ResponseStatus(1, (byte) 4, "配对失败", "配对失败"));
        arrayMap2.put(STATUS_PHONE_CODE_1_0x05, new ResponseStatus(1, (byte) 5, "蓝牙兼容性异常：品牌、操作系统、蓝牙版本", "蓝牙兼容性异常：品牌、操作系统、蓝牙版本"));
        arrayMap2.put(STATUS_PHONE_CODE_1_0x06, new ResponseStatus(1, (byte) 6, "手机设置MTU长度车端不接受", "手机设置MTU长度车端不接受"));
        arrayMap2.put(STATUS_PHONE_CODE_2_0x01, new ResponseStatus(2, (byte) 1, "自动闭锁时，车未熄火", "自动闭锁时，车未熄火"));
        arrayMap2.put(STATUS_PHONE_CODE_2_0x02, new ResponseStatus(2, (byte) 2, "自动闭锁时，车窗、天窗未关闭", "自动闭锁时，车窗、天窗未关闭"));
        arrayMap2.put(STATUS_PHONE_CODE_2_0x03, new ResponseStatus(2, (byte) 3, "自动闭锁时，后备箱未关闭", "自动闭锁时，后备箱未关闭"));
        arrayMap2.put(STATUS_PHONE_CODE_2_0x04, new ResponseStatus(2, (byte) 4, "自动闭锁时，车门未关闭", "自动闭锁时，车门未关闭"));
        arrayMap2.put(STATUS_PHONE_CODE_2_0x05, new ResponseStatus(2, (byte) 5, "自动闭锁时，手刹未关闭", "自动闭锁时，手刹未关闭"));
        arrayMap2.put(STATUS_PHONE_CODE_2_0x06, new ResponseStatus(2, (byte) 6, "人离开车，物理钥匙留在车内", "人离开车，物理钥匙留在车内"));
        arrayMap2.put(STATUS_PHONE_CODE_2_0x07, new ResponseStatus(2, (byte) 7, "车辆状态异常提醒（根据车端定义）", "车辆状态异常提醒（根据车端定义）"));
        arrayMap2.put(STATUS_PHONE_CODE_3_0X01_VEHICLE_STATUS_DATA, new ResponseStatus(3, (byte) 1, "车辆状态数据", "车辆状态数据"));
        arrayMap2.put(STATUS_PHONE_CODE_3_0X02_VEHICLE_SAFE_ALARM, new ResponseStatus(3, (byte) 2, "车辆安全提醒", "车辆安全提醒以便拉活APP通知"));
        arrayMap2.put(STATUS_PHONE_CODE_3_0X03_BLUETOOTH_STABILITY_TEST, new ResponseStatus(3, (byte) 3, "蓝牙稳定性测试", "蓝牙稳定性测试"));
        arrayMap2.put(STATUS_PHONE_CODE_4_0X00_VEHICLE_CONTROL_EXECUTION_RESULT, new ResponseStatus(4, (byte) 0, "车控执行结果成功", "正常"));
        arrayMap2.put(STATUS_PHONE_CODE_4_0X01_VEHICLE_CONTROL_EXECUTION_RESULT, new ResponseStatus(4, (byte) 1, "车控执行结果失败", "车控执行结果失败"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x01, new ResponseStatus(5, (byte) 1, "系统类-未知错误类型", "系统类-未知错误类型"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x02, new ResponseStatus(5, (byte) 2, "系统类-不支持该Message的请求", "系统类-不支持该Message的请求"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x03, new ResponseStatus(5, (byte) 3, "系统类-不支持该Command的请求", "系统类-不支持该Command的请求"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x04, new ResponseStatus(5, (byte) 4, "系统类-无权限", "系统类-无权限"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x05, new ResponseStatus(5, (byte) 5, "系统类-系统忙", "系统类-系统忙"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x06, new ResponseStatus(5, (byte) 6, "系统类-请求格式错误", "系统类-请求格式错误"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x07, new ResponseStatus(5, (byte) 7, "系统类-PayloadTLV参数解析错误", "系统类-PayloadTLV参数解析错误"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x08, new ResponseStatus(5, (byte) 8, "系统类-设备认证失败/设备认证状态失效", "系统类 - 设备认证失败 / 设备认证状态失效"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x09, new ResponseStatus(5, (byte) 9, "系统类-响应超时", "系统类-响应超时"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x0A, new ResponseStatus(5, (byte) 10, "系统类-指令已收到，等待执行结果", "系统类-指令已收到，等待执行结果"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x10, new ResponseStatus(5, (byte) 16, "通信类-帧序列号错误", "通信类-帧序列号错误"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x11, new ResponseStatus(5, (byte) 17, "通信类-传输超时", "通信类-传输超时"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x12, new ResponseStatus(5, (byte) 18, "通信类-长度不符", "通信类-长度不符"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x13, new ResponseStatus(5, (byte) 19, "通信类-CRC校验错误", "通信类-CRC校验错误"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x14, new ResponseStatus(5, (byte) 20, "通信类-丢包，请求重发", "通信类-丢包，请求重发"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x20, new ResponseStatus(5, (byte) 32, "主密钥下发异常-手机不在车内", "主密钥下发异常-手机不在车内"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x21, new ResponseStatus(5, (byte) 33, "主密钥下发异常-钥匙不在车内", "主密钥下发异常-钥匙不在车内"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x22, new ResponseStatus(5, (byte) 34, "主密钥下发异常-点火档位错误", "主密钥下发异常-点火档位错误"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x23, new ResponseStatus(5, (byte) 35, "主密钥下发异常-后台记录主密钥已下发成功", "车控失主密钥下发异常 - 后台记录主密钥已下发成功"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x30, new ResponseStatus(5, (byte) 48, "定位功能异常-手机发送广播失败", "定位功能异常-手机发送广播失败"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0x31, new ResponseStatus(5, (byte) 49, "定位功能异常-连接信号受到干扰、降频", "定位功能异常-连接信号受到干扰、降频"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xC0, new ResponseStatus(5, (byte) -64, "SDK业务异常-本地数据操作失败", "SDK业务异常-本地数据操作失败"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xC1, new ResponseStatus(5, (byte) -63, "SDK业务异常-华为开卡失败", "SDK业务异常-华为开卡失败"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xC2, new ResponseStatus(5, (byte) -62, "SDK业务异常-未查询到当前手机存在可用钥匙，请检查是否已经钥匙激活或下载", "SDK业务异常-未查询到当前手机存在可用钥匙，请检查是否已经钥匙激活或下载"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xC3, new ResponseStatus(5, (byte) -61, "SDK业务异常-本地没钥匙", "SDK业务异常-本地没钥匙"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xC4, new ResponseStatus(5, (byte) -60, "SDK业务异常-上传移动终端信息缺失", "SDK业务异常-上传移动终端信息缺失"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xC5, new ResponseStatus(5, (byte) -59, "SDK业务异常-白盒初始化失败", "SDK业务异常-白盒初始化失败"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xC6, new ResponseStatus(7, (byte) -58, "SDK业务异常-钥匙激活失败", "SDK业务异常-钥匙激活失败"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xC7, new ResponseStatus(5, (byte) -57, "SDK业务异常-未开启定位权限", "SDK业务异常-未开启定位权限"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xC8, new ResponseStatus(5, (byte) -56, "SDK业务异常-入参不合法，请检查", "SDK业务异常-入参不合法，请检查"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xC9, new ResponseStatus(5, (byte) -55, "SDK业务异常-下载分享钥匙失败", "SDK业务异常-下载分享钥匙失败"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xCA, new ResponseStatus(5, (byte) -54, "SDK业务异常-RKE指令超时", "SDK业务异常-RKE指令超时"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xCB, new ResponseStatus(5, (byte) -53, "SDK业务异常-RKE指令与请求随机数不匹配", "SDK业务异常-RKE指令与请求随机数不匹配"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xCC, new ResponseStatus(5, (byte) -52, "SDK业务异常-心跳包超时、断开", "SDK业务异常-心跳包超时、断开"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xCD, new ResponseStatus(5, (byte) -51, "SDK业务异常-ICCE RKE执行错误", "SDK业务异常-ICCE RKE执行错误"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xCE, new ResponseStatus(5, (byte) -50, "SDK业务异常-钥匙下载失败", "SDK业务异常-钥匙下载失败"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xCF, new ResponseStatus(5, (byte) -49, "SDK业务异常-超过最大重试次数", "SDK业务异常-超过最大重试次数"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xD0, new ResponseStatus(5, (byte) -48, "SDK业务异常-APDU中的TAG错误", "SDK业务异常-APDU中的TAG错误"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xD1, new ResponseStatus(5, (byte) -47, "SDK业务异常-掉电RTC同步云端验签失败", "SDK业务异常-掉电RTC同步云端验签失败"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xD2, new ResponseStatus(5, (byte) -46, "SDK业务异常-周期RTC同步", "SDK业务异常-周期RTC同步"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xD3, new ResponseStatus(5, (byte) -45, "SDK业务异常-DigitalKeySDK未初始化，请先初始化SDK！", "SDK业务异常-DigitalKeySDK未初始化，请先初始化SDK！"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xD4, new ResponseStatus(5, (byte) -44, "SDK业务异常-手动RTC云端验签失败", "SDK业务异常-手动RTC云端验签失败"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xD5, new ResponseStatus(5, (byte) -43, "SDK业务异常-白名单认证(首次使用和冻结后解冻)", "SDK业务异常-白名单认证(首次使用和冻结后解冻)"));
        arrayMap2.put(STATUS_PHONE_CODE_5_0xD6, new ResponseStatus(5, (byte) -42, "SDK业务异常-白名单认证(离线呼吸机制)", "SDK业务异常-白名单认证(离线呼吸机制)"));
        arrayMap2.put(STATUS_PHONE_CODE_7_0x01, new ResponseStatus(7, (byte) 1, "无网络", "无网络"));
        arrayMap2.put(STATUS_PHONE_CODE_7_0x02, new ResponseStatus(7, (byte) 2, "访问超时", "访问超时"));
        arrayMap2.put(STATUS_PHONE_CODE_7_0x03, new ResponseStatus(7, (byte) 3, "服务器错误响应", ""));
        arrayMap2.put(STATUS_PHONE_CODE_7_0x04, new ResponseStatus(7, (byte) 4, "SocketTimeoutException", ""));
    }

    public static StatusCenter getInstance() {
        if (mInstance == null) {
            synchronized (StatusCenter.class) {
                if (mInstance == null) {
                    mInstance = new StatusCenter();
                }
            }
        }
        return mInstance;
    }

    public Response generateResponseByCarStatusCode(String str) {
        ResponseStatus responseStatus = responseCarStatuses.get(str);
        if (responseStatus == null) {
            responseStatus = new ResponseStatus(0, (byte) 1, "未知错误类型", "未知错误类型");
        }
        int categoryCode = responseStatus.getCategoryCode();
        byte statusCode = responseStatus.getStatusCode();
        String statusData = responseStatus.getStatusData();
        String statusMessage = responseStatus.getStatusMessage();
        Response response = new Response();
        response.code = categoryCode;
        response.errorCode = statusCode;
        response.data = statusData;
        response.message = statusMessage;
        return response;
    }

    public Response generateResponseByPhoneStatusCode(String str) {
        ResponseStatus responseStatus = responsePhoneStatuses.get(str);
        if (responseStatus == null) {
            responseStatus = new ResponseStatus(0, (byte) 1, "未知错误类型", "未知错误类型");
        }
        int iIntValue = Byte.valueOf(responseStatus.getStatusCode()).intValue();
        byte bByteValue = Integer.valueOf(responseStatus.getCategoryCode()).byteValue();
        String statusData = responseStatus.getStatusData();
        String statusMessage = responseStatus.getStatusMessage();
        Response response = new Response();
        response.code = iIntValue;
        response.errorCode = bByteValue;
        response.data = statusData;
        response.message = statusMessage;
        return response;
    }

    public Response generateResponseByPhoneStatusCodeForD6(String str, String str2, String str3) {
        ResponseStatus responseStatus = responsePhoneStatuses.get(str);
        if (responseStatus == null) {
            responseStatus = new ResponseStatus(0, (byte) 1, "未知错误类型", "未知错误类型");
        }
        int iIntValue = Byte.valueOf(responseStatus.getStatusCode()).intValue();
        byte bByteValue = Integer.valueOf(responseStatus.getCategoryCode()).byteValue();
        responseStatus.getStatusData();
        String statusMessage = responseStatus.getStatusMessage();
        Response response = new Response();
        response.code = iIntValue;
        response.errorCode = bByteValue;
        response.data = str3;
        if (TextUtils.isEmpty(str2)) {
            str2 = statusMessage;
        }
        response.message = str2;
        return response;
    }

    public Response generateResponseByPhoneStatusCode(String str, String str2) {
        ResponseStatus responseStatus = responsePhoneStatuses.get(str);
        if (responseStatus == null) {
            responseStatus = new ResponseStatus(0, (byte) 1, "未知错误类型", "未知错误类型");
        }
        int iIntValue = Byte.valueOf(responseStatus.getStatusCode()).intValue();
        byte bByteValue = Integer.valueOf(responseStatus.getCategoryCode()).byteValue();
        String statusData = responseStatus.getStatusData();
        String statusMessage = responseStatus.getStatusMessage();
        Response response = new Response();
        response.code = iIntValue;
        response.errorCode = bByteValue;
        response.data = statusData;
        if (!TextUtils.isEmpty(statusMessage)) {
            str2 = statusMessage;
        }
        response.message = str2;
        return response;
    }

    public Response generateResponseByPhoneStatusCode(String str, String str2, String str3) {
        ResponseStatus responseStatus = responsePhoneStatuses.get(str);
        if (responseStatus == null) {
            responseStatus = new ResponseStatus(0, (byte) 1, "未知错误类型", "未知错误类型");
        }
        int iIntValue = Byte.valueOf(responseStatus.getStatusCode()).intValue();
        byte bByteValue = Integer.valueOf(responseStatus.getCategoryCode()).byteValue();
        String statusData = responseStatus.getStatusData();
        String statusMessage = responseStatus.getStatusMessage();
        Response response = new Response();
        response.code = iIntValue;
        response.errorCode = bByteValue;
        if (TextUtils.isEmpty(str2)) {
            str2 = statusData;
        }
        response.data = str2;
        if (TextUtils.isEmpty(str3)) {
            str3 = statusMessage;
        }
        response.message = str3;
        return response;
    }
}
