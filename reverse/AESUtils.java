package com.uaes.key.utils;

import java.security.AlgorithmParameters;
import java.security.MessageDigest;
import javax.crypto.Cipher;
import javax.crypto.Mac;
import javax.crypto.spec.IvParameterSpec;
import javax.crypto.spec.SecretKeySpec;
import org.apache.commons.lang3.ArrayUtils;
import org.apache.commons.lang3.StringUtils;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class AESUtils {
    public static final String KEY_ALGORITHM = "AES";
    public static final String algorithmStr = "AES/CBC/NoPadding";
    public static boolean initialized;

    public static byte[] HMACSHA256(byte[] bArr, byte[] bArr2) throws Exception {
        Mac mac = Mac.getInstance("HmacSHA256");
        mac.init(new SecretKeySpec(bArr2, "HmacSHA256"));
        return mac.doFinal(bArr);
    }

    public static byte[] SHA256(byte[] bArr) throws Exception {
        return MessageDigest.getInstance("SHA-256").digest(bArr);
    }

    public static byte[] aes128_cbc_decrypt(byte[] bArr, byte[] bArr2, byte[] bArr3) {
        initialize();
        try {
            Cipher cipher = Cipher.getInstance(algorithmStr);
            cipher.init(2, new SecretKeySpec(bArr3, KEY_ALGORITHM), generateIV(bArr2));
            return aes_cbc128_unpadding80_00(cipher.doFinal(bArr));
        } catch (Exception e) {
            throw new RuntimeException(e);
        }
    }

    public static byte[] aes128_cbc_encrypt(byte[] bArr, byte[] bArr2, byte[] bArr3) {
        initialize();
        try {
            Cipher cipher = Cipher.getInstance(algorithmStr);
            cipher.init(1, new SecretKeySpec(bArr3, KEY_ALGORITHM), new IvParameterSpec(bArr2));
            return cipher.doFinal(aes_cbc128_padding80_00(bArr));
        } catch (Exception e) {
            throw new RuntimeException(e);
        }
    }

    public static byte[] aes128_decrypt(byte[] bArr, byte[] bArr2) {
        initialize();
        try {
            Cipher cipher = Cipher.getInstance(algorithmStr);
            cipher.init(2, new SecretKeySpec(bArr2, KEY_ALGORITHM));
            return aes_cbc128_unpadding80_00(cipher.doFinal(bArr));
        } catch (Exception e) {
            throw new RuntimeException(e);
        }
    }

    public static byte[] aes128_encrypt(byte[] bArr, byte[] bArr2) {
        initialize();
        try {
            Cipher cipher = Cipher.getInstance(algorithmStr);
            cipher.init(1, new SecretKeySpec(bArr2, KEY_ALGORITHM));
            return cipher.doFinal(aes_cbc128_padding80_00(bArr));
        } catch (Exception e) {
            throw new RuntimeException(e);
        }
    }

    public static byte[] aes_cbc128_padding80_00(byte[] bArr) throws Exception {
        if (bArr == null || bArr.length == 0) {
            return bArr;
        }
        byte[] bArrAddAll = ArrayUtils.addAll(bArr, HexUtils.hexStringToBytes("80"));
        if (bArrAddAll.length % 16 == 0) {
            return bArrAddAll;
        }
        StringBuilder sb = new StringBuilder();
        sb.append(HexUtils.encodeHexString(bArrAddAll));
        if (sb.length() % 32 > 0) {
            sb.append(StringUtils.repeat("00", 16).substring(0, 32 - (sb.length() % 32)));
        }
        return HexUtils.hexStringToBytes(sb.toString());
    }

    public static byte[] aes_cbc128_unpadding80_00(byte[] bArr) throws Exception {
        if (bArr == null || bArr.length == 0) {
            return bArr;
        }
        StringBuilder sb = new StringBuilder();
        sb.append(HexUtils.encodeHexString(bArr));
        int iLastIndexOf = sb.lastIndexOf("80");
        return iLastIndexOf == -1 ? bArr : HexUtils.hexStringToBytes(sb.substring(0, iLastIndexOf));
    }

    public static AlgorithmParameters generateIV(byte[] bArr) throws Exception {
        AlgorithmParameters algorithmParameters = AlgorithmParameters.getInstance(KEY_ALGORITHM);
        algorithmParameters.init(new IvParameterSpec(bArr));
        return algorithmParameters;
    }

    public static void initialize() {
    }
}
