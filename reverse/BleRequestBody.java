package com.uaes.key.ble.base.request;

import android.os.Parcel;
import android.os.Parcelable;
import f.b;
import java.util.Arrays;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class BleRequestBody implements Parcelable {
    public static final Parcelable.Creator<BleRequestBody> CREATOR = new a();
    public boolean a;
    public boolean b;
    public boolean c;
    public byte d;
    public byte e;
    public byte[] f;
    public byte[] g;
    public b h;
    public String i;
    public boolean j;

    public class a implements Parcelable.Creator<BleRequestBody> {
        @Override // android.os.Parcelable.Creator
        /* JADX INFO: renamed from: a, reason: merged with bridge method [inline-methods] */
        public BleRequestBody createFromParcel(Parcel parcel) {
            return new BleRequestBody(parcel);
        }

        @Override // android.os.Parcelable.Creator
        /* JADX INFO: renamed from: a, reason: merged with bridge method [inline-methods] */
        public BleRequestBody[] newArray(int i) {
            return new BleRequestBody[i];
        }
    }

    public BleRequestBody() {
    }

    public void a(boolean z) {
        this.c = z;
    }

    public void b(boolean z) {
        this.b = z;
    }

    public void c(boolean z) {
        this.j = z;
    }

    public void d(boolean z) {
        this.a = z;
    }

    @Override // android.os.Parcelable
    public int describeContents() {
        return 0;
    }

    public byte e() {
        return this.d;
    }

    public b f() {
        return this.h;
    }

    public boolean g() {
        return this.c;
    }

    public boolean h() {
        return this.b;
    }

    public boolean i() {
        return this.j;
    }

    public boolean j() {
        return this.a;
    }

    public String toString() {
        return "BleRequestBody{excludeRetry=" + this.j + ", isRequest=" + this.a + ", isEncrypt=" + this.b + ", isAsynchronous=" + this.c + ", messageID=" + ((int) this.d) + ", commonID=" + ((int) this.e) + ", k2=" + Arrays.toString(this.f) + ", iv_vrnd_prnd=" + Arrays.toString(this.g) + ", playLoad=" + this.h + ", checkSum='" + this.i + "'}";
    }

    @Override // android.os.Parcelable
    public void writeToParcel(Parcel parcel, int i) {
        parcel.writeByte(this.j ? (byte) 1 : (byte) 0);
        parcel.writeByte(this.a ? (byte) 1 : (byte) 0);
        parcel.writeByte(this.b ? (byte) 1 : (byte) 0);
        parcel.writeByte(this.c ? (byte) 1 : (byte) 0);
        parcel.writeByte(this.d);
        parcel.writeByte(this.e);
        parcel.writeByteArray(this.f);
        parcel.writeByteArray(this.g);
        parcel.writeString(this.i);
    }

    public BleRequestBody(Parcel parcel) {
        this.j = parcel.readByte() != 0;
        this.a = parcel.readByte() != 0;
        this.b = parcel.readByte() != 0;
        this.c = parcel.readByte() != 0;
        this.d = parcel.readByte();
        this.e = parcel.readByte();
        this.f = parcel.createByteArray();
        this.g = parcel.createByteArray();
        this.i = parcel.readString();
    }

    public void a(byte b) {
        this.e = b;
    }

    public void b(byte b) {
        this.d = b;
    }

    public byte[] c() {
        return this.g;
    }

    public byte[] d() {
        return this.f;
    }

    public void a(byte[] bArr) {
        this.g = bArr;
    }

    public byte b() {
        return this.e;
    }

    public void a(b bVar) {
        this.h = bVar;
    }

    public void b(byte[] bArr) {
        this.f = bArr;
    }

    public String a() {
        return this.i;
    }

    public void a(String str) {
        this.i = str;
    }
}
