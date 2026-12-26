package com.uaes.key.core;

import com.uaes.key.ble.DigitalKeyService;
import com.uaes.key.ble.base.request.BleRequestBody;
import com.uaes.key.constant.Constants;
import com.uaes.key.utils.ConvertUtil;
import com.uaes.key.utils.HexUtils;
import com.uaes.z_one.utils.MyLog;
import f.b;
import org.apache.commons.lang3.ArrayUtils;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class BleAuthManager {
    public static void sendAuthResponse(byte[] bArr, byte[] bArr2, byte[] bArr3, byte[] bArr4, DigitalKeyService.e eVar) {
        try {
            BleRequestBody bleRequestBody = new BleRequestBody();
            bleRequestBody.b((byte) 1);
            bleRequestBody.b(bArr2);
            bleRequestBody.a(ArrayUtils.addAll(bArr3, bArr4));
            bleRequestBody.b(false);
            bleRequestBody.a(false);
            bleRequestBody.a((byte) 1);
            b bVar = new b();
            byte[] bArrAddAll = ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_77, (byte) bArr.length), bArr);
            byte[] bArrHexStringToBytes = HexUtils.hexStringToBytes("000100");
            byte[] bArrAddAll2 = ArrayUtils.addAll(bArrAddAll, HexUtils.hexStringToBytes("9000"));
            String strEncodeHexString = HexUtils.encodeHexString(ConvertUtil.concatByteArrayAll(bArrHexStringToBytes, ArrayUtils.add(new byte[]{1}, (byte) bArrAddAll2.length), bArrAddAll2));
            bVar.a(strEncodeHexString);
            bleRequestBody.a(bVar);
            MyLog.d("AuthResponse is : " + strEncodeHexString);
            eVar.a(bleRequestBody);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
        }
    }

    public static void sendGetProcessDataResponse(byte[] bArr, byte[] bArr2, byte[] bArr3, byte[] bArr4, byte[] bArr5, byte[] bArr6, byte[] bArr7, DigitalKeyService.e eVar) {
        try {
            BleRequestBody bleRequestBody = new BleRequestBody();
            bleRequestBody.b((byte) 1);
            bleRequestBody.b(bArr7);
            bleRequestBody.a(ArrayUtils.addAll(bArr3, bArr6));
            bleRequestBody.b(false);
            bleRequestBody.a(false);
            bleRequestBody.a((byte) 1);
            b bVar = new b();
            byte[] bArrAddAll = ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_5A, (byte) bArr.length), bArr);
            byte[] bArrAddAll2 = ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_9F3B, (byte) bArr2.length), bArr2);
            byte[] bArrAddAll3 = ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_9F3E, (byte) bArr3.length), bArr3);
            byte[] bArrAddAll4 = ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_9F05, (byte) bArr4.length), bArr4);
            byte[] bArrAddAll5 = ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_73, (byte) bArr5.length), bArr5);
            byte[] bArrAddAll6 = ArrayUtils.addAll(ArrayUtils.add(Constants.LABEL_77, (byte) (bArrAddAll.length + bArrAddAll2.length + bArrAddAll3.length + bArrAddAll4.length + bArrAddAll5.length)), ConvertUtil.concatByteArrayAll(bArrAddAll, bArrAddAll2, bArrAddAll3, bArrAddAll4, bArrAddAll5));
            byte[] bArrHexStringToBytes = HexUtils.hexStringToBytes("000100");
            byte[] bArrAddAll7 = ArrayUtils.addAll(bArrAddAll6, HexUtils.hexStringToBytes("9000"));
            String strEncodeHexString = HexUtils.encodeHexString(ConvertUtil.concatByteArrayAll(bArrHexStringToBytes, ArrayUtils.add(new byte[]{1}, (byte) bArrAddAll7.length), bArrAddAll7));
            bVar.a(strEncodeHexString);
            bleRequestBody.a(bVar);
            MyLog.d("GetProcessDataResponse payload为:" + strEncodeHexString);
            eVar.a(bleRequestBody);
        } catch (Exception e) {
            MyLog.e(e.getMessage());
        }
    }
}
