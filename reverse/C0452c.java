package o0;

import java.io.UnsupportedEncodingException;
import java.net.URLDecoder;
import java.net.URLEncoder;
import java.nio.charset.Charset;
import java.security.InvalidAlgorithmParameterException;
import java.security.InvalidKeyException;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.util.Base64;
import javax.crypto.BadPaddingException;
import javax.crypto.Cipher;
import javax.crypto.IllegalBlockSizeException;
import javax.crypto.NoSuchPaddingException;
import javax.crypto.spec.IvParameterSpec;
import javax.crypto.spec.SecretKeySpec;

/* JADX INFO: renamed from: o0.c, reason: case insensitive filesystem */
/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class C0452c {
    public static final SecureRandom I00 = new SecureRandom();

    public static String I00(String str, String str2) throws BadPaddingException, NoSuchPaddingException, IllegalBlockSizeException, NoSuchAlgorithmException, InvalidKeyException, UnsupportedEncodingException, InvalidAlgorithmParameterException {
        AbstractC0280Uh.I0O(str2, "secretKey");
        if (AbstractC1608yF.I10l1(str, '%')) {
            str = URLDecoder.decode(str, I.I00.name());
        }
        Base64.Decoder decoder = Base64.getDecoder();
        AbstractC0280Uh.I01ollo(str);
        byte[] bArrDecode = decoder.decode(AbstractC1608yF.I1ol1(str).toString());
        if (bArrDecode.length <= 16) {
            throw new IllegalArgumentException("Invalid ciphertext length");
        }
        byte[] bArrI1O1I = ll0.I1O1I(bArrDecode, 0, 16);
        byte[] bArrI1O1I2 = ll0.I1O1I(bArrDecode, 16, bArrDecode.length);
        Charset charset = I.I00;
        byte[] bytes = str2.getBytes(charset);
        AbstractC0280Uh.I0I1OIIo(bytes, "getBytes(...)");
        SecretKeySpec secretKeySpec = new SecretKeySpec(bytes, "AES");
        Cipher cipher = Cipher.getInstance("AES/CBC/PKCS5Padding");
        cipher.init(2, secretKeySpec, new IvParameterSpec(bArrI1O1I));
        byte[] bArrDoFinal = cipher.doFinal(bArrI1O1I2);
        AbstractC0280Uh.I0I1OIIo(bArrDoFinal, "doFinal(...)");
        return new String(bArrDoFinal, charset);
    }

    public static String I000(String str, String str2) {
        byte[] bArr = new byte[16];
        I00.nextBytes(bArr);
        AbstractC0280Uh.I0O(str, "plainPhone");
        AbstractC0280Uh.I0O(str2, "secretKey");
        if (bArr.length != 16) {
            throw new IllegalArgumentException("IV must be 16 bytes");
        }
        Charset charset = I.I00;
        byte[] bytes = str2.getBytes(charset);
        AbstractC0280Uh.I0I1OIIo(bytes, "getBytes(...)");
        SecretKeySpec secretKeySpec = new SecretKeySpec(bytes, "AES");
        Cipher cipher = Cipher.getInstance("AES/CBC/PKCS5Padding");
        cipher.init(1, secretKeySpec, new IvParameterSpec(bArr));
        byte[] bytes2 = str.getBytes(charset);
        AbstractC0280Uh.I0I1OIIo(bytes2, "getBytes(...)");
        byte[] bArrDoFinal = cipher.doFinal(bytes2);
        byte[] bArr2 = new byte[bArr.length + bArrDoFinal.length];
        System.arraycopy(bArr, 0, bArr2, 0, bArr.length);
        System.arraycopy(bArrDoFinal, 0, bArr2, bArr.length, bArrDoFinal.length);
        String strEncodeToString = Base64.getEncoder().encodeToString(bArr2);
        AbstractC0280Uh.I0I1OIIo(strEncodeToString, "encodeToString(...)");
        String strEncode = URLEncoder.encode(strEncodeToString, charset.name());
        AbstractC0280Uh.I0I1OIIo(strEncode, "encode(...)");
        return strEncode;
    }
}
