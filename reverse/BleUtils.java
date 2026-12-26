package com.uaes.key.utils;

import android.bluetooth.le.ScanResult;
import com.blankj.utilcode.util.LogUtils;
import com.blankj.utilcode.util.StringUtils;
import d.b;
import e.c;
import java.util.List;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class BleUtils {
    public static int convertWalletBleStatus2DigitalKey(int i) {
        if (i != -1) {
            if (i == 1) {
                return 1;
            }
            if (i == 2) {
                return 2;
            }
            if (i != 3) {
                switch (i) {
                    case 10:
                        return 6;
                    case 11:
                        return 4;
                    case 12:
                        return 5;
                }
            }
        }
        return 0;
    }

    public static boolean filterCarByVin(ScanResult scanResult, String str) {
        List<c> listC = b.c(HexUtils.encodeHexString(scanResult.getScanRecord().getBytes()));
        if (!listC.isEmpty()) {
            for (c cVar : listC) {
                if (cVar != null && cVar.c() == 9) {
                    String strA = cVar.a();
                    if (strA.length() == 30) {
                        String str2 = new String(ByteUtil.hexStr2bytes(strA.substring(6)));
                        LogUtils.d(new Object[]{"deviceName : " + scanResult.getDevice().getName(), "address : " + scanResult.getDevice().getAddress(), "parseVin : " + str2, "vin : " + str});
                        return StringUtils.equalsIgnoreCase(str2, str);
                    }
                }
            }
        }
        return false;
    }
}
