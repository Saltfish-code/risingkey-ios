package com.fanzi.ble;

import com.saic.zone.zonemakerhttp.BuildConfig;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.RandomAccessFile;
import java.nio.ByteBuffer;
import java.nio.charset.CharacterCodingException;
import java.nio.charset.CodingErrorAction;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
final class BleDiagnosticLog {
    static final long MAX_BYTES = 262144;
    private final File directory;
    private final long limit;
    private boolean migrated;
    private boolean validated;

    BleDiagnosticLog(File file) {
        this(file, MAX_BYTES);
    }

    BleDiagnosticLog(File file, long j) {
        if (file == null || j < 1 || j > MAX_BYTES) {
            throw new IllegalArgumentException("log_configuration");
        }
        this.directory = file;
        this.limit = j;
    }

    static void removeLegacyFiles(File file) throws IOException {
        if (file == null) {
            return;
        }
        for (int i = 0; i < 4; i++) {
            File file2 = new File(file, "fanzi-ble-diagnostic-" + i + ".log");
            if (file2.isFile() && !file2.delete()) {
                throw new IOException("log_legacy_cleanup");
            }
        }
    }

    private void prepare() throws IOException {
        if (!this.directory.isDirectory() && !this.directory.mkdirs()) {
            throw new IOException("log_directory");
        }
        if (!this.migrated) {
            removeLegacyFiles(this.directory);
            this.migrated = true;
        }
    }

    void append(String str) throws IOException {
        byte[] bytes = str.getBytes(StandardCharsets.UTF_8);
        if (bytes.length > this.limit) {
            return;
        }
        prepare();
        if (!this.validated) {
            readAll();
        }
        File file = file();
        FileOutputStream fileOutputStream = new FileOutputStream(file, file.length() <= this.limit - ((long) bytes.length));
        try {
            fileOutputStream.write(bytes);
            fileOutputStream.close();
        } catch (Throwable th) {
            try {
                fileOutputStream.close();
            } catch (Throwable th2) {
                th.addSuppressed(th2);
            }
            throw th;
        }
    }

    String readAll() throws IOException {
        boolean z;
        int i;
        String strDecode;
        boolean z2;
        if (!this.directory.exists()) {
            return "";
        }
        prepare();
        File file = file();
        if (!file.exists()) {
            this.validated = true;
            return "";
        }
        RandomAccessFile randomAccessFile = new RandomAccessFile(file, BuildConfig.FLAVOR_platform);
        try {
            long length = randomAccessFile.length();
            long jMax = Math.max(0L, length - this.limit);
            if (jMax > 0) {
                randomAccessFile.seek(jMax - 1);
                z = randomAccessFile.read() != 10;
            } else {
                z = false;
            }
            randomAccessFile.seek(jMax);
            int i2 = (int) (length - jMax);
            byte[] bArr = new byte[i2];
            randomAccessFile.readFully(bArr);
            randomAccessFile.close();
            if (z) {
                i = 0;
                while (i < i2) {
                    int i3 = i + 1;
                    if (bArr[i] == 10) {
                        i = i3;
                        break;
                    }
                    i = i3;
                }
            } else {
                i = 0;
            }
            while (i2 > i && bArr[i2 - 1] != 10) {
                i2--;
            }
            byte[] bArrCopyOfRange = Arrays.copyOfRange(bArr, i, i2);
            try {
                strDecode = decode(bArrCopyOfRange, 0, bArrCopyOfRange.length);
                z2 = false;
            } catch (CharacterCodingException e) {
                ByteArrayOutputStream byteArrayOutputStream = new ByteArrayOutputStream(bArrCopyOfRange.length);
                int i4 = 0;
                for (int i5 = 0; i5 < bArrCopyOfRange.length; i5++) {
                    if (bArrCopyOfRange[i5] == 10) {
                        int i6 = i5 + 1;
                        int i7 = i6 - i4;
                        try {
                            decode(bArrCopyOfRange, i4, i7);
                            byteArrayOutputStream.write(bArrCopyOfRange, i4, i7);
                        } catch (CharacterCodingException e2) {
                        }
                        i4 = i6;
                    }
                }
                bArrCopyOfRange = byteArrayOutputStream.toByteArray();
                strDecode = decode(bArrCopyOfRange, 0, bArrCopyOfRange.length);
                z2 = true;
            }
            if (jMax > 0 || i > 0 || i2 < i2 || z2) {
                FileOutputStream fileOutputStream = new FileOutputStream(file, false);
                try {
                    fileOutputStream.write(bArrCopyOfRange);
                    fileOutputStream.close();
                } catch (Throwable th) {
                    try {
                        fileOutputStream.close();
                    } catch (Throwable th2) {
                        th.addSuppressed(th2);
                    }
                    throw th;
                }
            }
            this.validated = true;
            return strDecode;
        } catch (Throwable th3) {
            try {
                randomAccessFile.close();
            } catch (Throwable th4) {
                th3.addSuppressed(th4);
            }
            throw th3;
        }
    }

    private static String decode(byte[] bArr, int i, int i2) throws CharacterCodingException {
        return StandardCharsets.UTF_8.newDecoder().onMalformedInput(CodingErrorAction.REPORT).onUnmappableCharacter(CodingErrorAction.REPORT).decode(ByteBuffer.wrap(bArr, i, i2)).toString();
    }

    private File file() {
        return new File(this.directory, "fanzi-key-events.log");
    }
}
