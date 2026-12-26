package com.uaes.key.utils;

import android.content.Context;
import android.os.Build;
import android.provider.Settings;
import android.text.TextUtils;
import com.uaes.z_one.utils.MyLog;
import java.security.SecureRandom;
import java.util.Arrays;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class PhoneUtils {
    public static String getPhoneManufacturer() {
        return Build.BRAND;
    }

    public static String getPhoneModel() {
        return Build.MODEL;
    }

    public static byte[] getPhonePRnd() {
        byte[] bArr = new byte[8];
        new SecureRandom().nextBytes(bArr);
        return bArr;
    }

    public static String generateDeviceId(Context context) {
        byte[] bArr = new byte[16];
        String strEncodeHexString = null;
        try {
            String string = Settings.System.getString(context.getContentResolver(), "android_id");
            MyLog.d("androidId-" + string);
            if (TextUtils.isEmpty(string)) {
                Arrays.fill(bArr, (byte) 0);
            } else {
                byte[] bytes = string.getBytes();
                System.arraycopy(bytes, 0, bArr, 0, Math.min(bytes.length, 16));
            }
            strEncodeHexString = HexUtils.encodeHexString(AlgorithmUtil.sha256(bArr));
            return strEncodeHexString.substring(strEncodeHexString.length() - 32);
        } catch (Exception e) {
            MyLog.d("设备id数据生成异常!");
            MyLog.e(e.getMessage());
            return strEncodeHexString;
        }
    }
}
