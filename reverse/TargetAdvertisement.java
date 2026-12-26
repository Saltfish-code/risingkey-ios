package com.fanzi.ble;

import java.nio.charset.StandardCharsets;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class TargetAdvertisement {
    private TargetAdvertisement() {
    }

    public static String suffix(String str) {
        if (str == null || (str.length() != 17 && str.length() != 12)) {
            return null;
        }
        String strSubstring = str.substring(str.length() - 12);
        for (int i = 0; i < strSubstring.length(); i++) {
            char cCharAt = strSubstring.charAt(i);
            if ((cCharAt < '0' || cCharAt > '9') && ((cCharAt < 'A' || cCharAt > 'Z') && (cCharAt < 'a' || cCharAt > 'z'))) {
                return null;
            }
        }
        return strSubstring;
    }

    public static byte[] data(String str) {
        byte[] bArr = new byte[15];
        System.arraycopy(str.getBytes(StandardCharsets.US_ASCII), 0, bArr, 3, 12);
        return bArr;
    }

    public static byte[] mask(String str) {
        byte[] bArr = new byte[15];
        for (int i = 0; i < 12; i++) {
            bArr[i + 3] = (byte) (Character.isLetter(str.charAt(i)) ? 223 : 255);
        }
        return bArr;
    }

    public static boolean matches(byte[] bArr, String str) {
        int i;
        if (bArr == null || str == null) {
            return false;
        }
        int i2 = 0;
        while (i2 < bArr.length && (i = bArr[i2] & 255) != 0 && i2 + i < bArr.length) {
            if ((bArr[i2 + 1] & 255) == 9 && i == 16 && str.equalsIgnoreCase(new String(bArr, i2 + 5, 12, StandardCharsets.US_ASCII))) {
                return true;
            }
            i2 += i + 1;
        }
        return false;
    }
}
