package com.uaes.key.ble;

import android.bluetooth.BluetoothGatt;
import android.bluetooth.BluetoothGattCharacteristic;
import android.bluetooth.BluetoothGattDescriptor;
import android.content.Context;
import com.fanzi.ble.NativeKeyDistanceStore;
import com.networkbench.agent.impl.instrumentation.NBSInstrumented;
import com.networkbench.agent.impl.instrumentation.NBSRunnableInspect;
import com.uaes.key.ble.base.request.BleRequestBody;
import com.uaes.key.utils.HexUtils;
import com.uaes.z_one.utils.MyLog;
import d.c;
import java.util.LinkedList;
import java.util.List;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
@NBSInstrumented
public class CommandPool implements Runnable {
    public static final String i = "CommandPool";
    public Context a;
    public BluetoothGatt b;
    public BluetoothGattCharacteristic d;
    public b h;
    public NBSRunnableInspect nbsHandler = new NBSRunnableInspect();
    public int e = 1;
    public boolean f = false;
    public boolean g = false;
    public LinkedList<b> c = new LinkedList<>();

    public enum Type {
        setNotification,
        read,
        write
    }

    public static /* synthetic */ class a {
        public static final /* synthetic */ int[] a;

        static {
            int[] iArr = new int[Type.values().length];
            a = iArr;
            try {
                iArr[Type.setNotification.ordinal()] = 1;
            } catch (NoSuchFieldError unused) {
            }
            try {
                a[Type.read.ordinal()] = 2;
            } catch (NoSuchFieldError unused2) {
            }
            try {
                a[Type.write.ordinal()] = 3;
            } catch (NoSuchFieldError unused3) {
            }
        }
    }

    public class b {
        public int a;
        public boolean b = false;
        public byte[] c;
        public Type d;
        public BluetoothGattCharacteristic e;

        public b(Type type, byte[] bArr, BluetoothGattCharacteristic bluetoothGattCharacteristic) {
            this.c = bArr;
            this.e = bluetoothGattCharacteristic;
            this.d = type;
            this.a = CommandPool.this.e;
            CommandPool.b(CommandPool.this);
            if (CommandPool.this.e >= 255) {
                CommandPool.this.e = 1;
            }
        }

        public int a() {
            return this.a;
        }

        public boolean b() {
            return this.b;
        }

        public BluetoothGattCharacteristic c() {
            return this.e;
        }

        public Type d() {
            return this.d;
        }

        public byte[] e() {
            return this.c;
        }

        public void a(boolean z) {
            this.b = z;
        }
    }

    public CommandPool(Context context, BluetoothGatt bluetoothGatt) {
        this.a = context;
        this.b = bluetoothGatt;
    }

    public static /* synthetic */ int b(CommandPool commandPool) {
        int i2 = commandPool.e;
        commandPool.e = i2 + 1;
        return i2;
    }

    @Override // java.lang.Runnable
    public void run() {
        NBSRunnableInspect nBSRunnableInspect = this.nbsHandler;
        if (nBSRunnableInspect != null) {
            nBSRunnableInspect.preRunMethod();
        }
        while (true) {
        }
    }

    public final boolean b(Type type, byte[] bArr, BluetoothGattCharacteristic bluetoothGattCharacteristic) {
        int i2 = a.a[type.ordinal()];
        if (i2 == 1) {
            return a(true, bluetoothGattCharacteristic);
        }
        if (i2 == 2) {
            return a(bluetoothGattCharacteristic);
        }
        if (i2 != 3) {
            return false;
        }
        return a(bluetoothGattCharacteristic, bArr);
    }

    public void a(Type type, byte[] bArr, BluetoothGattCharacteristic bluetoothGattCharacteristic) {
        this.c.offer(new b(type, bArr, bluetoothGattCharacteristic));
    }

    public void a(BleRequestBody bleRequestBody, BluetoothGattCharacteristic bluetoothGattCharacteristic) throws Exception {
        List listA;
        if (bleRequestBody == null || (listA = d.b.a(bleRequestBody)) == null || listA.isEmpty()) {
            return;
        }
        if (listA.size() == 1) {
            byte[] bArr = (byte[]) listA.get(0);
            a(bluetoothGattCharacteristic, bArr);
            MyLog.v(String.format("msgId|commandId:%s%s send one :  ,value = %s", Byte.valueOf(bleRequestBody.e()), Byte.valueOf(bleRequestBody.b()), HexUtils.encodeHexString(bArr)));
            return;
        }
        for (int i2 = 0; i2 < listA.size(); i2++) {
            byte[] bArr2 = (byte[]) listA.get(i2);
            MyLog.v(" send : " + i2 + " ,value = " + HexUtils.encodeHexString(bArr2));
            a(bluetoothGattCharacteristic, bArr2);
            try {
                Thread.sleep(100L);
            } catch (InterruptedException e) {
                e.printStackTrace();
            }
        }
    }

    public final boolean a(boolean z, BluetoothGattCharacteristic bluetoothGattCharacteristic) {
        BluetoothGattDescriptor descriptor;
        BluetoothGatt bluetoothGatt = this.b;
        if (bluetoothGatt == null || bluetoothGattCharacteristic == null || !bluetoothGatt.setCharacteristicNotification(bluetoothGattCharacteristic, z) || (descriptor = bluetoothGattCharacteristic.getDescriptor(c.e)) == null) {
            return false;
        }
        if (z) {
            descriptor.setValue(BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE);
        } else {
            descriptor.setValue(BluetoothGattDescriptor.DISABLE_NOTIFICATION_VALUE);
        }
        return this.b.writeDescriptor(descriptor);
    }

    public final boolean a(BluetoothGattCharacteristic bluetoothGattCharacteristic, byte[] bArr) throws Exception {
        if (bluetoothGattCharacteristic == null) {
            return false;
        }
        bluetoothGattCharacteristic.setValue(bArr);
        boolean zGuardedWrite = NativeKeyDistanceStore.guardedWrite(this.b, bluetoothGattCharacteristic);
        MyLog.d(" send ble cmd result = " + zGuardedWrite);
        return zGuardedWrite;
    }

    public final boolean a(BluetoothGattCharacteristic bluetoothGattCharacteristic) {
        return this.b.readCharacteristic(bluetoothGattCharacteristic);
    }
}
