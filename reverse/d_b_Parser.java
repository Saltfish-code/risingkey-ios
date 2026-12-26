package d;

import android.text.TextUtils;
import com.uaes.key.ble.base.carlog.CarLogBean;
import com.uaes.key.ble.base.carlog.TlvMessageCarLog;
import com.uaes.key.ble.base.request.BleRequestBody;
import com.uaes.key.constant.Constants;
import com.uaes.key.utils.AESUtils;
import com.uaes.key.utils.ByteUtil;
import com.uaes.key.utils.ConvertUtil;
import com.uaes.key.utils.CrcUtils;
import com.uaes.key.utils.HexUtils;
import com.uaes.z_one.utils.MyLog;
import e.d;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import org.apache.commons.lang3.ArrayUtils;

/* JADX INFO: compiled from: Parser.java */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes31.dex */
public class b {
    public static boolean a;
    public static byte[] b;
    public static byte c;

    /* JADX INFO: renamed from: d, reason: collision with root package name */
    public static byte f250d;

    public static int a(byte b2, int i2) {
        return (b2 >> i2) & 1;
    }

    public static String a() {
        return "000100";
    }

    public static byte[] a(byte b2) throws Exception {
        return b2 == 0 ? HexUtils.hexStringToBytes("000100") : HexUtils.hexStringToBytes("000101");
    }

    public static List<d> b(String str) {
        ArrayList arrayList = new ArrayList();
        while (str.length() > 3) {
            try {
                String strSubstring = str.substring(4, 6);
                String strSubstring2 = str.substring(0, (Integer.parseInt(strSubstring, 16) * 2) + 6);
                String strSubstring3 = strSubstring2.substring(0, 4);
                arrayList.add(new d((byte) Integer.parseInt(strSubstring, 16), strSubstring2.substring(6), strSubstring3));
                str = str.substring(strSubstring2.length() + 2);
            } catch (Exception e2) {
                MyLog.e(e2.getMessage());
            }
        }
        return arrayList;
    }

    public static List<e.c> c(String str) {
        ArrayList arrayList = new ArrayList();
        while (str.length() > 3) {
            try {
                String strSubstring = str.substring(0, 2);
                String strSubstring2 = str.substring(2, (Integer.parseInt(strSubstring, 16) * 2) + 2);
                arrayList.add(new e.c((byte) Integer.parseInt(strSubstring, 16), strSubstring2.substring(2), (byte) Integer.parseInt(strSubstring2.substring(0, 2), 16)));
                str = str.substring(strSubstring2.length() + 2);
            } catch (Exception e2) {
                MyLog.e("parseBleMessageForLTV:" + e2.getMessage());
            }
        }
        return arrayList;
    }

    public static List<e.c> d(String str) {
        ArrayList arrayList = new ArrayList();
        while (str.length() > 4) {
            try {
                String strSubstring = str.substring(2, 4);
                String strSubstring2 = str.substring(0, (Integer.parseInt(strSubstring, 16) * 2) + 4);
                byte b2 = (byte) Integer.parseInt(strSubstring2.substring(0, 2), 16);
                arrayList.add(new e.c((byte) Integer.parseInt(strSubstring, 16), strSubstring2.substring(4), b2));
                str = str.substring(strSubstring2.length());
            } catch (Exception e2) {
                MyLog.e(e2.getMessage());
            }
        }
        return arrayList;
    }

    public static TlvMessageCarLog e(String str) {
        TlvMessageCarLog tlvMessageCarLog = new TlvMessageCarLog();
        ArrayList arrayList = new ArrayList();
        try {
            str.substring(0, 2);
            String strSubstring = str.substring(2, 6);
            String strSubstring2 = str.substring(6);
            if (Integer.parseInt(strSubstring, 16) != 3) {
                tlvMessageCarLog.a = strSubstring2.substring(0, 2);
                tlvMessageCarLog.b = strSubstring2.substring(2, 6);
                String strSubstring3 = strSubstring2.substring(6);
                while (strSubstring3.length() >= 70) {
                    String strSubstring4 = strSubstring3.substring(0, 70);
                    CarLogBean carLogBean = new CarLogBean();
                    carLogBean.a = strSubstring4.substring(0, 2);
                    carLogBean.b = strSubstring4.substring(2, 34);
                    carLogBean.c = strSubstring4.substring(34, 62);
                    carLogBean.d = strSubstring4.substring(62, 64);
                    carLogBean.e = strSubstring4.substring(64, 66);
                    carLogBean.f = strSubstring4.substring(66, 68);
                    carLogBean.g = strSubstring4.substring(68, 70);
                    arrayList.add(carLogBean);
                    strSubstring3 = strSubstring3.substring(strSubstring4.length());
                }
                tlvMessageCarLog.c = arrayList;
            } else {
                MyLog.d("暂无日志");
            }
        } catch (Exception e2) {
            MyLog.e(e2.getMessage());
        }
        return tlvMessageCarLog;
    }

    public static List<d> a(String str) {
        ArrayList arrayList = new ArrayList();
        while (str.length() > 6) {
            try {
                String strSubstring = str.substring(4, 6);
                String strSubstring2 = str.substring(0, (Integer.parseInt(strSubstring, 16) * 2) + 6);
                String strSubstring3 = strSubstring2.substring(0, 4);
                arrayList.add(new d((byte) Integer.parseInt(strSubstring, 16), strSubstring2.substring(6), strSubstring3));
                str = str.substring(strSubstring2.length());
            } catch (Exception e2) {
                MyLog.e(e2.getMessage());
            }
        }
        return arrayList;
    }

    public static byte[] a(BleRequestBody bleRequestBody, byte b2, byte b3, byte b4, byte[] bArr, boolean z) throws Exception {
        byte[] bArrInt2byte = ByteUtil.int2byte(bArr.length + 2);
        byte b5 = z ? (byte) 8 : (byte) 0;
        if (bleRequestBody.g()) {
            b5 = (byte) (b5 | 4);
        }
        if (bleRequestBody.j()) {
            b5 = (byte) (b5 | 16);
        }
        return ConvertUtil.concatByteArrayAll(new byte[]{b4, bArrInt2byte[1], bArrInt2byte[0], b5, 0}, new byte[][]{bArr, a(bArrInt2byte, b5, (byte) 0, bArr)});
    }

    public static byte[] a(BleRequestBody bleRequestBody, byte b2, byte[] bArr, int i2, int i3, boolean z) throws Exception {
        byte[] bArrInt2byte = ByteUtil.int2byte(i2 + 2);
        byte b3 = z ? (byte) 8 : (byte) 0;
        if (bleRequestBody.g()) {
            b3 = (byte) (b3 | 4);
        }
        if (bleRequestBody.j()) {
            b3 = (byte) (b3 | 16);
        }
        byte b4 = (byte) (b3 | 1);
        byte[] bArrSubarray = ArrayUtils.subarray(bArr, i3 * i2, i2);
        return ConvertUtil.concatByteArrayAll(new byte[]{b2, bArrInt2byte[1], bArrInt2byte[0], b4, 0}, new byte[][]{bArrSubarray, a(bArrInt2byte, b4, (byte) 0, bArrSubarray)});
    }

    public static byte[] a(byte[] bArr, byte b2, byte b3, byte[] bArr2) throws Exception {
        return HexUtils.hexStringToBytes(CrcUtils.CRC16_CCITT_FALSE_HEX(ConvertUtil.concatByteArrayAll(Constants.LABEL_5A, new byte[][]{new byte[]{bArr[1], bArr[0], b2, b3}, bArr2})));
    }

    public static List<byte[]> a(BleRequestBody bleRequestBody) {
        int i2;
        if (bleRequestBody == null) {
            return null;
        }
        ArrayList arrayList = new ArrayList();
        try {
            byte[] bArrHexStringToBytes = HexUtils.hexStringToBytes(bleRequestBody.f().a());
            boolean zH = bleRequestBody.h();
            byte[] bArrC = bleRequestBody.c();
            byte[] bArrD = bleRequestBody.d();
            byte bE = bleRequestBody.e();
            byte b2 = bleRequestBody.b();
            byte[] bArrAddAll = ArrayUtils.addAll(new byte[]{bE, b2}, bArrHexStringToBytes);
            if (zH) {
                MyLog.d(String.format("msgId|commandId:%s%s fullCmdBody  %s", Byte.valueOf(bE), Byte.valueOf(b2), k.a.a(bArrAddAll)));
                if (bArrC != null && bArrD != null) {
                    MyLog.d(String.format("msgId|commandId:%s%s fullCmdBody--iv_vrnd_prnd-->%s", Byte.valueOf(bE), Byte.valueOf(b2), k.a.a(bArrC)));
                    MyLog.d(String.format("msgId|commandId:%s%s fullCmdBody--k2-->%s", Byte.valueOf(bE), Byte.valueOf(b2), k.a.a(bArrD)));
                }
                byte[] bArrAes128_cbc_encrypt = AESUtils.aes128_cbc_encrypt(bArrAddAll, bArrC, bArrD);
                int length = bArrAes128_cbc_encrypt.length;
                int i3 = (int) (Constants.MTU_SIZE * Constants.MTU_SIZE_RATIO);
                if (length > i3) {
                    int i4 = (length / i3) + 1;
                    int i5 = 0;
                    while (i5 < i4) {
                        if (i5 == 0) {
                            arrayList.add(a(bleRequestBody, (byte) 90, bArrAes128_cbc_encrypt, i3, i5, zH));
                            i2 = i5;
                        } else if (i5 == i4 - 1) {
                            i2 = i5;
                            arrayList.add(a(bleRequestBody, bE, b2, (byte) 90, bArrAes128_cbc_encrypt, i3, i5, zH));
                        } else {
                            i2 = i5;
                            arrayList.add(a(bleRequestBody, bArrAes128_cbc_encrypt, (byte) 90, i3, i2, zH));
                        }
                        i5 = i2 + 1;
                    }
                } else {
                    arrayList.add(a(bleRequestBody, bE, b2, (byte) 90, bArrAes128_cbc_encrypt, zH));
                }
            } else {
                int length2 = bArrAddAll.length;
                int i6 = (int) (Constants.MTU_SIZE * Constants.MTU_SIZE_RATIO);
                if (length2 > i6) {
                    int i7 = (length2 / i6) + 1;
                    for (int i8 = 0; i8 < i7; i8++) {
                        if (i8 == 0) {
                            arrayList.add(a(bleRequestBody, (byte) 90, bArrAddAll, i6, i8, zH));
                        } else if (i8 == i7 - 1) {
                            arrayList.add(a(bleRequestBody, bE, b2, (byte) 90, bArrAddAll, i6, i8, zH));
                        } else {
                            arrayList.add(a(bleRequestBody, bArrAddAll, (byte) 90, i6, i8, zH));
                        }
                    }
                } else {
                    arrayList.add(a(bleRequestBody, bE, b2, (byte) 90, bArrAddAll, zH));
                }
            }
        } catch (Exception e2) {
            MyLog.e("zipBleCommand:error->:" + e2.getMessage());
        }
        return arrayList;
    }

    public static byte[] a(BleRequestBody bleRequestBody, byte[] bArr, byte b2, int i2, int i3, boolean z) throws Exception {
        byte[] bArrInt2byte = ByteUtil.int2byte(i2 + 2);
        byte b3 = z ? (byte) 8 : (byte) 0;
        if (bleRequestBody.g()) {
            b3 = (byte) (b3 | 4);
        }
        if (bleRequestBody.j()) {
            b3 = (byte) (b3 | 16);
        }
        byte b4 = (byte) (b3 | 2);
        byte b5 = (byte) i3;
        int i4 = i3 * i2;
        byte[] bArrSubarray = ArrayUtils.subarray(bArr, i4, i2 + i4);
        return ConvertUtil.concatByteArrayAll(new byte[]{b2, bArrInt2byte[1], bArrInt2byte[0], b4, b5}, new byte[][]{bArrSubarray, a(bArrInt2byte, b4, b5, bArrSubarray)});
    }

    public static byte[] a(BleRequestBody bleRequestBody, byte b2, byte b3, byte b4, byte[] bArr, int i2, int i3, boolean z) throws Exception {
        int i4 = i2 * i3;
        int length = bArr.length - i4;
        byte[] bArrInt2byte = ByteUtil.int2byte(length + 2);
        byte b5 = z ? (byte) 8 : (byte) 0;
        if (bleRequestBody.g()) {
            b5 = (byte) (b5 | 4);
        }
        if (bleRequestBody.j()) {
            b5 = (byte) (b5 | 16);
        }
        byte b6 = (byte) (b5 | 3);
        byte b7 = (byte) i3;
        byte[] bArrSubarray = ArrayUtils.subarray(bArr, i4, length + i4);
        return ConvertUtil.concatByteArrayAll(new byte[]{b4, bArrInt2byte[1], bArrInt2byte[0], b6, b7}, new byte[][]{bArrSubarray, a(bArrInt2byte, b6, b7, bArrSubarray)});
    }

    public static g.a a(byte[] bArr, byte[] bArr2, byte[] bArr3) {
        g.a aVar = new g.a();
        g.b bVar = new g.b();
        g.c cVar = new g.c();
        g.d dVar = new g.d();
        if (bArr.length > 0) {
            try {
                byte b2 = bArr[0];
                if (b2 == 90) {
                    byte[] bArr4 = {bArr[1], bArr[2]};
                    int i2 = Integer.parseInt(k.a.a(bArr4), 16);
                    if (i2 + 5 == bArr.length) {
                        byte b3 = bArr[3];
                        int iA = a(b3, 0);
                        int iA2 = a(b3, 1);
                        if (a(b3, 3) != 1) {
                            byte b4 = bArr[5];
                            byte b5 = bArr[6];
                            if (iA2 == 0 && iA == 0) {
                                a = false;
                                byte[] bArrSubarray = ArrayUtils.subarray(bArr, 7, (i2 - 4) + 7);
                                byte b6 = bArr[4];
                                byte[] bArr5 = {bArr[bArr.length - 2], bArr[bArr.length - 1]};
                                cVar.c(b2);
                                String strA = k.a.a(bArr4);
                                Locale locale = Locale.ROOT;
                                cVar.a(strA.toUpperCase(locale));
                                cVar.a(b3);
                                cVar.b(b6);
                                bVar.a(b5);
                                bVar.b(b4);
                                dVar.a(k.a.a(bArrSubarray).toUpperCase(locale));
                                bVar.a(dVar);
                                String upperCase = k.a.a(bArr5).toUpperCase(locale);
                                bVar.a(upperCase);
                                aVar.a(bVar);
                                aVar.a(cVar);
                                byte[] bArrSubarray2 = ArrayUtils.subarray(bArr, 0, bArr.length - 2);
                                MyLog.d("headerBody hex->" + k.a.a(bArrSubarray2));
                                String strCRC16_CCITT_FALSE_HEX = CrcUtils.CRC16_CCITT_FALSE_HEX(bArrSubarray2);
                                boolean zEquals = TextUtils.equals(strCRC16_CCITT_FALSE_HEX.toLowerCase(locale), upperCase.toLowerCase(locale));
                                MyLog.d(String.format("checkSumHex->%s,checkSum->%s, checkSumResult ->%s", strCRC16_CCITT_FALSE_HEX, upperCase, Boolean.valueOf(zEquals)));
                                aVar.a(zEquals);
                            } else {
                                if (iA2 == 0 && iA == 1) {
                                    a = true;
                                    c = bArr[5];
                                    f250d = bArr[6];
                                    b = new byte[0];
                                    b = ArrayUtils.addAll(ArrayUtils.subarray(bArr, 7, bArr.length - 2), new byte[0]);
                                    aVar.b(true);
                                    byte[] bArrSubarray3 = ArrayUtils.subarray(bArr, 0, bArr.length - 2);
                                    MyLog.d("headerBody hex->" + k.a.a(bArrSubarray3));
                                    String strCRC16_CCITT_FALSE_HEX2 = CrcUtils.CRC16_CCITT_FALSE_HEX(bArrSubarray3);
                                    String strA2 = k.a.a(ArrayUtils.subarray(bArr, bArr.length - 2, bArr.length));
                                    Locale locale2 = Locale.ROOT;
                                    boolean zEquals2 = TextUtils.equals(strCRC16_CCITT_FALSE_HEX2.toLowerCase(locale2), strA2.toLowerCase(locale2));
                                    MyLog.d(String.format("checkSumHex->%s,checkSum->%s, checkSumResult ->%s", strCRC16_CCITT_FALSE_HEX2, strA2, Boolean.valueOf(zEquals2)));
                                    aVar.a(zEquals2);
                                    return null;
                                }
                                if (iA2 == 1 && iA == 0) {
                                    a = true;
                                    b = ArrayUtils.addAll(b, ArrayUtils.subarray(bArr, 5, bArr.length - 2));
                                    aVar.b(true);
                                    byte[] bArrSubarray4 = ArrayUtils.subarray(bArr, 0, bArr.length - 2);
                                    MyLog.d("headerBody hex->" + k.a.a(bArrSubarray4));
                                    String strCRC16_CCITT_FALSE_HEX3 = CrcUtils.CRC16_CCITT_FALSE_HEX(bArrSubarray4);
                                    String strA3 = k.a.a(ArrayUtils.subarray(bArr, bArr.length - 2, bArr.length));
                                    Locale locale3 = Locale.ROOT;
                                    boolean zEquals3 = TextUtils.equals(strCRC16_CCITT_FALSE_HEX3.toLowerCase(locale3), strA3.toLowerCase(locale3));
                                    MyLog.d(String.format("checkSumHex->%s,checkSum->%s, checkSumResult ->%s", strCRC16_CCITT_FALSE_HEX3, strA3, Boolean.valueOf(zEquals3)));
                                    aVar.a(zEquals3);
                                    return null;
                                }
                                if (iA2 == 1 && iA == 1) {
                                    b = ArrayUtils.addAll(b, ArrayUtils.subarray(bArr, 5, bArr.length - 2));
                                    byte b7 = bArr[4];
                                    byte[] bArr6 = {bArr[bArr.length - 2], bArr[bArr.length - 1]};
                                    cVar.c(b2);
                                    byte[] bArrInt2byte = ByteUtil.int2byte(b.length + 4);
                                    bArr4[0] = bArrInt2byte[1];
                                    bArr4[1] = bArrInt2byte[0];
                                    String strA4 = k.a.a(bArr4);
                                    Locale locale4 = Locale.ROOT;
                                    cVar.a(strA4.toUpperCase(locale4));
                                    cVar.a(b3);
                                    cVar.b(b7);
                                    bVar.b(c);
                                    bVar.a(f250d);
                                    dVar.a(HexUtils.encodeHexString(b).toUpperCase(locale4));
                                    bVar.a(dVar);
                                    String upperCase2 = HexUtils.encodeHexString(bArr6).toUpperCase(locale4);
                                    bVar.a(upperCase2);
                                    aVar.a(bVar);
                                    aVar.a(cVar);
                                    aVar.b(true);
                                    byte[] bArrSubarray5 = ArrayUtils.subarray(bArr, 0, bArr.length - 2);
                                    MyLog.d("headerBody hex->" + HexUtils.encodeHexString(bArrSubarray5));
                                    String strCRC16_CCITT_FALSE_HEX4 = CrcUtils.CRC16_CCITT_FALSE_HEX(bArrSubarray5);
                                    boolean zEquals4 = TextUtils.equals(strCRC16_CCITT_FALSE_HEX4.toLowerCase(locale4), upperCase2.toLowerCase(locale4));
                                    MyLog.d(String.format("checkSumHex->%s,checkSum->%s, checkSumResult ->%s", strCRC16_CCITT_FALSE_HEX4, upperCase2, Boolean.valueOf(zEquals4)));
                                    aVar.a(zEquals4);
                                    b = new byte[0];
                                    a = false;
                                }
                            }
                        } else if (iA2 == 0 && iA == 0) {
                            byte[] bArrAes128_cbc_decrypt = AESUtils.aes128_cbc_decrypt(ArrayUtils.subarray(bArr, 5, bArr.length - 2), bArr3, bArr2);
                            byte b8 = bArrAes128_cbc_decrypt[0];
                            byte b9 = bArrAes128_cbc_decrypt[1];
                            byte[] bArrSubarray6 = ArrayUtils.subarray(bArrAes128_cbc_decrypt, 2, bArrAes128_cbc_decrypt.length);
                            byte b10 = bArr[4];
                            byte[] bArr7 = {bArr[bArr.length - 2], bArr[bArr.length - 1]};
                            cVar.c(b2);
                            String strA5 = k.a.a(bArr4);
                            Locale locale5 = Locale.ROOT;
                            cVar.a(strA5.toUpperCase(locale5));
                            cVar.a(b3);
                            cVar.b(b10);
                            bVar.a(b9);
                            bVar.b(b8);
                            dVar.a(k.a.a(bArrSubarray6).toUpperCase(locale5));
                            bVar.a(dVar);
                            String upperCase3 = k.a.a(bArr7).toUpperCase(locale5);
                            bVar.a(upperCase3);
                            aVar.a(bVar);
                            aVar.a(cVar);
                            byte[] bArrSubarray7 = ArrayUtils.subarray(bArr, 0, bArr.length - 2);
                            MyLog.d("headerBody hex->" + k.a.a(bArrSubarray7));
                            String strCRC16_CCITT_FALSE_HEX5 = CrcUtils.CRC16_CCITT_FALSE_HEX(bArrSubarray7);
                            boolean zEquals5 = TextUtils.equals(strCRC16_CCITT_FALSE_HEX5.toLowerCase(locale5), upperCase3.toLowerCase(locale5));
                            MyLog.d(String.format("checkSumHex->%s,checkSum->%s, checkSumResult ->%s", strCRC16_CCITT_FALSE_HEX5, upperCase3, Boolean.valueOf(zEquals5)));
                            aVar.a(zEquals5);
                        } else {
                            if (iA2 == 0 && iA == 1) {
                                a = true;
                                b = new byte[0];
                                byte[] bArrSubarray8 = ArrayUtils.subarray(bArr, 5, bArr.length - 2);
                                aVar.b(true);
                                byte[] bArrSubarray9 = ArrayUtils.subarray(bArr, 0, bArr.length - 2);
                                MyLog.d("headerBody hex->" + k.a.a(bArrSubarray9));
                                String strCRC16_CCITT_FALSE_HEX6 = CrcUtils.CRC16_CCITT_FALSE_HEX(bArrSubarray9);
                                String strA6 = k.a.a(ArrayUtils.subarray(bArr, bArr.length - 2, bArr.length));
                                Locale locale6 = Locale.ROOT;
                                boolean zEquals6 = TextUtils.equals(strCRC16_CCITT_FALSE_HEX6.toLowerCase(locale6), strA6.toLowerCase(locale6));
                                MyLog.d(String.format("checkSumHex->%s,checkSum->%s, checkSumResult ->%s", strCRC16_CCITT_FALSE_HEX6, strA6, Boolean.valueOf(zEquals6)));
                                aVar.a(zEquals6);
                                b = ArrayUtils.addAll(bArrSubarray8, new byte[0]);
                                return null;
                            }
                            if (iA2 == 1 && iA == 0) {
                                a = true;
                                b = ArrayUtils.addAll(b, ArrayUtils.subarray(bArr, 5, bArr.length - 2));
                                aVar.b(true);
                                byte[] bArrSubarray10 = ArrayUtils.subarray(bArr, 0, bArr.length - 2);
                                MyLog.d("headerBody hex->" + k.a.a(bArrSubarray10));
                                String strCRC16_CCITT_FALSE_HEX7 = CrcUtils.CRC16_CCITT_FALSE_HEX(bArrSubarray10);
                                String strA7 = k.a.a(ArrayUtils.subarray(bArr, bArr.length - 2, bArr.length));
                                Locale locale7 = Locale.ROOT;
                                boolean zEquals7 = TextUtils.equals(strCRC16_CCITT_FALSE_HEX7.toLowerCase(locale7), strA7.toLowerCase(locale7));
                                MyLog.d(String.format("checkSumHex->%s,checkSum->%s, checkSumResult ->%s", strCRC16_CCITT_FALSE_HEX7, strA7, Boolean.valueOf(zEquals7)));
                                aVar.a(zEquals7);
                                return null;
                            }
                            if (iA2 == 1 && iA == 1) {
                                byte[] bArrAddAll = ArrayUtils.addAll(b, ArrayUtils.subarray(bArr, 5, bArr.length - 2));
                                b = bArrAddAll;
                                byte b11 = bArr[4];
                                byte[] bArr8 = {bArr[bArr.length - 2], bArr[bArr.length - 1]};
                                byte[] bArrAes128_cbc_decrypt2 = AESUtils.aes128_cbc_decrypt(bArrAddAll, bArr3, bArr2);
                                c = bArrAes128_cbc_decrypt2[0];
                                f250d = bArrAes128_cbc_decrypt2[1];
                                byte[] bArrSubarray11 = ArrayUtils.subarray(bArrAes128_cbc_decrypt2, 2, bArrAes128_cbc_decrypt2.length);
                                cVar.c(b2);
                                byte[] bArrInt2byte2 = ByteUtil.int2byte(b.length + 4);
                                bArr4[0] = bArrInt2byte2[1];
                                bArr4[1] = bArrInt2byte2[0];
                                String strA8 = k.a.a(bArr4);
                                Locale locale8 = Locale.ROOT;
                                cVar.a(strA8.toUpperCase(locale8));
                                cVar.a(b3);
                                cVar.b(b11);
                                bVar.b(c);
                                bVar.a(f250d);
                                dVar.a(k.a.a(bArrSubarray11).toUpperCase(locale8));
                                bVar.a(dVar);
                                String upperCase4 = k.a.a(bArr8).toUpperCase(locale8);
                                bVar.a(upperCase4);
                                aVar.a(bVar);
                                aVar.a(cVar);
                                aVar.b(true);
                                byte[] bArrSubarray12 = ArrayUtils.subarray(bArr, 0, bArr.length - 2);
                                MyLog.d("headerBody hex->" + k.a.a(bArrSubarray12));
                                String strCRC16_CCITT_FALSE_HEX8 = CrcUtils.CRC16_CCITT_FALSE_HEX(bArrSubarray12);
                                boolean zEquals8 = TextUtils.equals(strCRC16_CCITT_FALSE_HEX8.toLowerCase(locale8), upperCase4.toLowerCase(locale8));
                                MyLog.d(String.format("checkSumHex->%s,checkSum->%s, checkSumResult ->%s", strCRC16_CCITT_FALSE_HEX8, upperCase4, Boolean.valueOf(zEquals8)));
                                aVar.a(zEquals8);
                                b = new byte[0];
                                a = false;
                            }
                        }
                    }
                }
            } catch (Exception e2) {
                MyLog.e(e2.getMessage());
            }
        }
        return aVar;
    }
}
