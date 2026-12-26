package com.uaes.key.utils;

import org.apache.commons.lang3.ArrayUtils;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class CrcUtils {
    public static int CRC16_CCITT(byte[] bArr) {
        int i = 0;
        for (byte b : bArr) {
            i ^= b & 255;
            for (int i2 = 0; i2 < 8; i2++) {
                int i3 = i & 1;
                i >>= 1;
                if (i3 != 0) {
                    i ^= 33800;
                }
            }
        }
        return i ^ 0;
    }

    public static int CRC16_CCITT_FALSE(byte[] bArr) {
        int i = 65535;
        for (byte b : bArr) {
            for (int i2 = 0; i2 < 8; i2++) {
                boolean z = ((b >> (7 - i2)) & 1) == 1;
                boolean z2 = ((i >> 15) & 1) == 1;
                i <<= 1;
                if (z ^ z2) {
                    i ^= 4129;
                }
            }
        }
        return (i & 65535) ^ 0;
    }

    public static String CRC16_CCITT_FALSE_HEX(byte[] bArr) {
        int i = 65535;
        for (byte b : bArr) {
            for (int i2 = 0; i2 < 8; i2++) {
                boolean z = ((b >> (7 - i2)) & 1) == 1;
                boolean z2 = ((i >> 15) & 1) == 1;
                i <<= 1;
                if (z ^ z2) {
                    i ^= 4129;
                }
            }
        }
        StringBuilder sb = new StringBuilder(Integer.toHexString((i & 65535) ^ 0));
        while (sb.length() % 4 != 0) {
            sb.insert(0, "0");
        }
        return sb.toString();
    }

    public static int CRC16_DNP(byte[] bArr) {
        int i = 0;
        for (byte b : bArr) {
            i ^= b & 255;
            for (int i2 = 0; i2 < 8; i2++) {
                int i3 = i & 1;
                i >>= 1;
                if (i3 != 0) {
                    i ^= 42684;
                }
            }
        }
        return 65535 ^ i;
    }

    public static int CRC16_IBM(byte[] bArr) {
        int i = 0;
        for (byte b : bArr) {
            i ^= b & 255;
            for (int i2 = 0; i2 < 8; i2++) {
                int i3 = i & 1;
                i >>= 1;
                if (i3 != 0) {
                    i ^= 40961;
                }
            }
        }
        return i ^ 0;
    }

    public static int CRC16_MAXIM(byte[] bArr) {
        int i = 0;
        for (byte b : bArr) {
            i ^= b & 255;
            for (int i2 = 0; i2 < 8; i2++) {
                int i3 = i & 1;
                i >>= 1;
                if (i3 != 0) {
                    i ^= 40961;
                }
            }
        }
        return 65535 ^ i;
    }

    public static int CRC16_MODBUS(byte[] bArr) {
        int i = 65535;
        for (byte b : bArr) {
            i ^= b & 255;
            for (int i2 = 0; i2 < 8; i2++) {
                int i3 = i & 1;
                i >>= 1;
                if (i3 != 0) {
                    i ^= 40961;
                }
            }
        }
        return i ^ 0;
    }

    public static int CRC16_USB(byte[] bArr) {
        int i = 65535;
        for (byte b : bArr) {
            i ^= b & 255;
            for (int i2 = 0; i2 < 8; i2++) {
                int i3 = i & 1;
                i >>= 1;
                if (i3 != 0) {
                    i ^= 40961;
                }
            }
        }
        return i ^ 65535;
    }

    public static int CRC16_X25(byte[] bArr) {
        int i = 65535;
        for (byte b : bArr) {
            i ^= b & 255;
            for (int i2 = 0; i2 < 8; i2++) {
                int i3 = i & 1;
                i >>= 1;
                if (i3 != 0) {
                    i ^= 33800;
                }
            }
        }
        return i ^ 65535;
    }

    public static int CRC16_XMODEM(byte[] bArr) {
        int i = 0;
        for (byte b : bArr) {
            for (int i2 = 0; i2 < 8; i2++) {
                boolean z = ((b >> (7 - i2)) & 1) == 1;
                boolean z2 = ((i >> 15) & 1) == 1;
                i <<= 1;
                if (z ^ z2) {
                    i ^= 4129;
                }
            }
        }
        return (65535 & i) ^ 0;
    }

    public static void main(String[] strArr) {
        try {
            byte[] bArrHexStringToBytes = HexUtils.hexStringToBytes("08000101");
            byte[] bArrHexStringToBytes2 = HexUtils.hexStringToBytes("5a002d");
            ArrayUtils.addAll(ArrayUtils.addAll(bArrHexStringToBytes2, bArrHexStringToBytes), HexUtils.hexStringToBytes("012780ca0000229f1e1401020304050607080900010203040506070809009f37080894a8afc4113c18"));
            CRC16_CCITT_FALSE_HEX(HexUtils.hexStringToBytes("180087a0daf84ff2ce63a3688bbbd42487e7f2b586c8aeb5a655cae688becf7aa26b0d1962d5e0fe2271d80e461c6d15a519"));
        } catch (Exception e) {
            e.printStackTrace();
        }
    }
}
