package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0916l5;
import o0.C0147Km;
import o0.C1087oF;
import o0.C1558xF;
import o0.C1573xh;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.O8;
import org.bouncycastle.pqc.crypto.newhope.NewHope;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class VehicleInfo {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final Integer authStatus;
    private final String authUrl;
    private final Long authUserId;
    private final boolean currentVehicleFlag;
    private final String endTime;
    private final String grantId;
    private final String icmId;
    private final OcrInfoBean license;
    private final String licensePlate;
    private final Integer limitNum;
    private final String mesProduct;
    private final String modelId;
    private final String modelProject;
    private final boolean otaUpgrade;
    private final String ownerIdCard;
    private final String ownerPhone;
    private final String paintColor;
    private final String paintColorCode;
    private final Integer roleId;
    private final String roleName;
    private final String saleModelName;
    private final boolean shareBluetooth;
    private final Integer sharedNum;
    private final String startTime;
    private final Integer type;
    private final String vin;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return VehicleInfo$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public VehicleInfo() {
        this((String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, false, (Integer) null, (String) null, (Integer) null, (Integer) null, false, (Integer) null, (Integer) null, (String) null, (Long) null, (String) null, (String) null, (String) null, (String) null, (String) null, (OcrInfoBean) null, (String) null, (String) null, false, 67108863, (AbstractC0916l5) null);
    }

    public static /* synthetic */ VehicleInfo copy$default(VehicleInfo vehicleInfo, String str, String str2, String str3, String str4, String str5, String str6, String str7, boolean z, Integer num, String str8, Integer num2, Integer num3, boolean z2, Integer num4, Integer num5, String str9, Long l, String str10, String str11, String str12, String str13, String str14, OcrInfoBean ocrInfoBean, String str15, String str16, boolean z3, int i, Object obj) {
        boolean z4;
        String str17;
        String str18 = (i & 1) != 0 ? vehicleInfo.vin : str;
        String str19 = (i & 2) != 0 ? vehicleInfo.licensePlate : str2;
        String str20 = (i & 4) != 0 ? vehicleInfo.saleModelName : str3;
        String str21 = (i & 8) != 0 ? vehicleInfo.modelId : str4;
        String str22 = (i & 16) != 0 ? vehicleInfo.modelProject : str5;
        String str23 = (i & 32) != 0 ? vehicleInfo.paintColor : str6;
        String str24 = (i & 64) != 0 ? vehicleInfo.paintColorCode : str7;
        boolean z5 = (i & 128) != 0 ? vehicleInfo.currentVehicleFlag : z;
        Integer num6 = (i & 256) != 0 ? vehicleInfo.roleId : num;
        String str25 = (i & 512) != 0 ? vehicleInfo.roleName : str8;
        Integer num7 = (i & 1024) != 0 ? vehicleInfo.authStatus : num2;
        Integer num8 = (i & NewHope.SENDB_BYTES) != 0 ? vehicleInfo.type : num3;
        boolean z6 = (i & 4096) != 0 ? vehicleInfo.shareBluetooth : z2;
        Integer num9 = (i & 8192) != 0 ? vehicleInfo.sharedNum : num4;
        String str26 = str18;
        Integer num10 = (i & 16384) != 0 ? vehicleInfo.limitNum : num5;
        String str27 = (i & 32768) != 0 ? vehicleInfo.grantId : str9;
        Long l2 = (i & 65536) != 0 ? vehicleInfo.authUserId : l;
        String str28 = (i & 131072) != 0 ? vehicleInfo.authUrl : str10;
        String str29 = (i & 262144) != 0 ? vehicleInfo.startTime : str11;
        String str30 = (i & 524288) != 0 ? vehicleInfo.endTime : str12;
        String str31 = (i & 1048576) != 0 ? vehicleInfo.ownerPhone : str13;
        String str32 = (i & 2097152) != 0 ? vehicleInfo.ownerIdCard : str14;
        OcrInfoBean ocrInfoBean2 = (i & 4194304) != 0 ? vehicleInfo.license : ocrInfoBean;
        String str33 = (i & 8388608) != 0 ? vehicleInfo.icmId : str15;
        String str34 = (i & 16777216) != 0 ? vehicleInfo.mesProduct : str16;
        if ((i & 33554432) != 0) {
            str17 = str34;
            z4 = vehicleInfo.otaUpgrade;
        } else {
            z4 = z3;
            str17 = str34;
        }
        return vehicleInfo.copy(str26, str19, str20, str21, str22, str23, str24, z5, num6, str25, num7, num8, z6, num9, num10, str27, l2, str28, str29, str30, str31, str32, ocrInfoBean2, str33, str17, z4);
    }

    public static final /* synthetic */ void write$Self$app_release(VehicleInfo vehicleInfo, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.vin != null) {
            i2.I0l0o(serialDescriptor, 0, C1558xF.I00, vehicleInfo.vin);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.licensePlate != null) {
            i2.I0l0o(serialDescriptor, 1, C1558xF.I00, vehicleInfo.licensePlate);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.saleModelName != null) {
            i2.I0l0o(serialDescriptor, 2, C1558xF.I00, vehicleInfo.saleModelName);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.modelId != null) {
            i2.I0l0o(serialDescriptor, 3, C1558xF.I00, vehicleInfo.modelId);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.modelProject != null) {
            i2.I0l0o(serialDescriptor, 4, C1558xF.I00, vehicleInfo.modelProject);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.paintColor != null) {
            i2.I0l0o(serialDescriptor, 5, C1558xF.I00, vehicleInfo.paintColor);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.paintColorCode != null) {
            i2.I0l0o(serialDescriptor, 6, C1558xF.I00, vehicleInfo.paintColorCode);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.currentVehicleFlag) {
            ((C1087oF) i2).I0l1OIo0(serialDescriptor, 7, vehicleInfo.currentVehicleFlag);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.roleId != null) {
            i2.I0l0o(serialDescriptor, 8, C1573xh.I00, vehicleInfo.roleId);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.roleName != null) {
            i2.I0l0o(serialDescriptor, 9, C1558xF.I00, vehicleInfo.roleName);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.authStatus != null) {
            i2.I0l0o(serialDescriptor, 10, C1573xh.I00, vehicleInfo.authStatus);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.type != null) {
            i2.I0l0o(serialDescriptor, 11, C1573xh.I00, vehicleInfo.type);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.shareBluetooth) {
            ((C1087oF) i2).I0l1OIo0(serialDescriptor, 12, vehicleInfo.shareBluetooth);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.sharedNum != null) {
            i2.I0l0o(serialDescriptor, 13, C1573xh.I00, vehicleInfo.sharedNum);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.limitNum != null) {
            i2.I0l0o(serialDescriptor, 14, C1573xh.I00, vehicleInfo.limitNum);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.grantId != null) {
            i2.I0l0o(serialDescriptor, 15, C1558xF.I00, vehicleInfo.grantId);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.authUserId != null) {
            i2.I0l0o(serialDescriptor, 16, C0147Km.I00, vehicleInfo.authUserId);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.authUrl != null) {
            i2.I0l0o(serialDescriptor, 17, C1558xF.I00, vehicleInfo.authUrl);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.startTime != null) {
            i2.I0l0o(serialDescriptor, 18, C1558xF.I00, vehicleInfo.startTime);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.endTime != null) {
            i2.I0l0o(serialDescriptor, 19, C1558xF.I00, vehicleInfo.endTime);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.ownerPhone != null) {
            i2.I0l0o(serialDescriptor, 20, C1558xF.I00, vehicleInfo.ownerPhone);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.ownerIdCard != null) {
            i2.I0l0o(serialDescriptor, 21, C1558xF.I00, vehicleInfo.ownerIdCard);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.license != null) {
            i2.I0l0o(serialDescriptor, 22, OcrInfoBean$$serializer.INSTANCE, vehicleInfo.license);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(vehicleInfo.icmId, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 23, vehicleInfo.icmId);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.mesProduct != null) {
            i2.I0l0o(serialDescriptor, 24, C1558xF.I00, vehicleInfo.mesProduct);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleInfo.otaUpgrade) {
            ((C1087oF) i2).I0l1OIo0(serialDescriptor, 25, vehicleInfo.otaUpgrade);
        }
    }

    public final String component1() {
        return this.vin;
    }

    public final String component10() {
        return this.roleName;
    }

    public final Integer component11() {
        return this.authStatus;
    }

    public final Integer component12() {
        return this.type;
    }

    public final boolean component13() {
        return this.shareBluetooth;
    }

    public final Integer component14() {
        return this.sharedNum;
    }

    public final Integer component15() {
        return this.limitNum;
    }

    public final String component16() {
        return this.grantId;
    }

    public final Long component17() {
        return this.authUserId;
    }

    public final String component18() {
        return this.authUrl;
    }

    public final String component19() {
        return this.startTime;
    }

    public final String component2() {
        return this.licensePlate;
    }

    public final String component20() {
        return this.endTime;
    }

    public final String component21() {
        return this.ownerPhone;
    }

    public final String component22() {
        return this.ownerIdCard;
    }

    public final OcrInfoBean component23() {
        return this.license;
    }

    public final String component24() {
        return this.icmId;
    }

    public final String component25() {
        return this.mesProduct;
    }

    public final boolean component26() {
        return this.otaUpgrade;
    }

    public final String component3() {
        return this.saleModelName;
    }

    public final String component4() {
        return this.modelId;
    }

    public final String component5() {
        return this.modelProject;
    }

    public final String component6() {
        return this.paintColor;
    }

    public final String component7() {
        return this.paintColorCode;
    }

    public final boolean component8() {
        return this.currentVehicleFlag;
    }

    public final Integer component9() {
        return this.roleId;
    }

    public final VehicleInfo copy(String str, String str2, String str3, String str4, String str5, String str6, String str7, boolean z, Integer num, String str8, Integer num2, Integer num3, boolean z2, Integer num4, Integer num5, String str9, Long l, String str10, String str11, String str12, String str13, String str14, OcrInfoBean ocrInfoBean, String str15, String str16, boolean z3) {
        AbstractC0280Uh.I0O(str15, "icmId");
        return new VehicleInfo(str, str2, str3, str4, str5, str6, str7, z, num, str8, num2, num3, z2, num4, num5, str9, l, str10, str11, str12, str13, str14, ocrInfoBean, str15, str16, z3);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof VehicleInfo)) {
            return false;
        }
        VehicleInfo vehicleInfo = (VehicleInfo) obj;
        return AbstractC0280Uh.I00oOIl(this.vin, vehicleInfo.vin) && AbstractC0280Uh.I00oOIl(this.licensePlate, vehicleInfo.licensePlate) && AbstractC0280Uh.I00oOIl(this.saleModelName, vehicleInfo.saleModelName) && AbstractC0280Uh.I00oOIl(this.modelId, vehicleInfo.modelId) && AbstractC0280Uh.I00oOIl(this.modelProject, vehicleInfo.modelProject) && AbstractC0280Uh.I00oOIl(this.paintColor, vehicleInfo.paintColor) && AbstractC0280Uh.I00oOIl(this.paintColorCode, vehicleInfo.paintColorCode) && this.currentVehicleFlag == vehicleInfo.currentVehicleFlag && AbstractC0280Uh.I00oOIl(this.roleId, vehicleInfo.roleId) && AbstractC0280Uh.I00oOIl(this.roleName, vehicleInfo.roleName) && AbstractC0280Uh.I00oOIl(this.authStatus, vehicleInfo.authStatus) && AbstractC0280Uh.I00oOIl(this.type, vehicleInfo.type) && this.shareBluetooth == vehicleInfo.shareBluetooth && AbstractC0280Uh.I00oOIl(this.sharedNum, vehicleInfo.sharedNum) && AbstractC0280Uh.I00oOIl(this.limitNum, vehicleInfo.limitNum) && AbstractC0280Uh.I00oOIl(this.grantId, vehicleInfo.grantId) && AbstractC0280Uh.I00oOIl(this.authUserId, vehicleInfo.authUserId) && AbstractC0280Uh.I00oOIl(this.authUrl, vehicleInfo.authUrl) && AbstractC0280Uh.I00oOIl(this.startTime, vehicleInfo.startTime) && AbstractC0280Uh.I00oOIl(this.endTime, vehicleInfo.endTime) && AbstractC0280Uh.I00oOIl(this.ownerPhone, vehicleInfo.ownerPhone) && AbstractC0280Uh.I00oOIl(this.ownerIdCard, vehicleInfo.ownerIdCard) && AbstractC0280Uh.I00oOIl(this.license, vehicleInfo.license) && AbstractC0280Uh.I00oOIl(this.icmId, vehicleInfo.icmId) && AbstractC0280Uh.I00oOIl(this.mesProduct, vehicleInfo.mesProduct) && this.otaUpgrade == vehicleInfo.otaUpgrade;
    }

    public final Integer getAuthStatus() {
        return this.authStatus;
    }

    public final String getAuthUrl() {
        return this.authUrl;
    }

    public final Long getAuthUserId() {
        return this.authUserId;
    }

    public final boolean getCurrentVehicleFlag() {
        return this.currentVehicleFlag;
    }

    public final String getEndTime() {
        return this.endTime;
    }

    public final String getGrantId() {
        return this.grantId;
    }

    public final String getIcmId() {
        return this.icmId;
    }

    public final OcrInfoBean getLicense() {
        return this.license;
    }

    public final String getLicensePlate() {
        return this.licensePlate;
    }

    public final Integer getLimitNum() {
        return this.limitNum;
    }

    public final String getMesProduct() {
        return this.mesProduct;
    }

    public final String getModelId() {
        return this.modelId;
    }

    public final String getModelProject() {
        return this.modelProject;
    }

    public final boolean getOtaUpgrade() {
        return this.otaUpgrade;
    }

    public final String getOwnerIdCard() {
        return this.ownerIdCard;
    }

    public final String getOwnerPhone() {
        return this.ownerPhone;
    }

    public final String getPaintColor() {
        return this.paintColor;
    }

    public final String getPaintColorCode() {
        return this.paintColorCode;
    }

    public final Integer getRoleId() {
        return this.roleId;
    }

    public final String getRoleName() {
        return this.roleName;
    }

    public final String getSaleModelName() {
        return this.saleModelName;
    }

    public final boolean getShareBluetooth() {
        return this.shareBluetooth;
    }

    public final Integer getSharedNum() {
        return this.sharedNum;
    }

    public final String getStartTime() {
        return this.startTime;
    }

    public final Integer getType() {
        return this.type;
    }

    public final String getVin() {
        return this.vin;
    }

    public int hashCode() {
        String str = this.vin;
        int iHashCode = (str == null ? 0 : str.hashCode()) * 31;
        String str2 = this.licensePlate;
        int iHashCode2 = (iHashCode + (str2 == null ? 0 : str2.hashCode())) * 31;
        String str3 = this.saleModelName;
        int iHashCode3 = (iHashCode2 + (str3 == null ? 0 : str3.hashCode())) * 31;
        String str4 = this.modelId;
        int iHashCode4 = (iHashCode3 + (str4 == null ? 0 : str4.hashCode())) * 31;
        String str5 = this.modelProject;
        int iHashCode5 = (iHashCode4 + (str5 == null ? 0 : str5.hashCode())) * 31;
        String str6 = this.paintColor;
        int iHashCode6 = (iHashCode5 + (str6 == null ? 0 : str6.hashCode())) * 31;
        String str7 = this.paintColorCode;
        int iI00l0lo = AbstractC0551dy.I00l0lo((iHashCode6 + (str7 == null ? 0 : str7.hashCode())) * 31, 31, this.currentVehicleFlag);
        Integer num = this.roleId;
        int iHashCode7 = (iI00l0lo + (num == null ? 0 : num.hashCode())) * 31;
        String str8 = this.roleName;
        int iHashCode8 = (iHashCode7 + (str8 == null ? 0 : str8.hashCode())) * 31;
        Integer num2 = this.authStatus;
        int iHashCode9 = (iHashCode8 + (num2 == null ? 0 : num2.hashCode())) * 31;
        Integer num3 = this.type;
        int iI00l0lo2 = AbstractC0551dy.I00l0lo((iHashCode9 + (num3 == null ? 0 : num3.hashCode())) * 31, 31, this.shareBluetooth);
        Integer num4 = this.sharedNum;
        int iHashCode10 = (iI00l0lo2 + (num4 == null ? 0 : num4.hashCode())) * 31;
        Integer num5 = this.limitNum;
        int iHashCode11 = (iHashCode10 + (num5 == null ? 0 : num5.hashCode())) * 31;
        String str9 = this.grantId;
        int iHashCode12 = (iHashCode11 + (str9 == null ? 0 : str9.hashCode())) * 31;
        Long l = this.authUserId;
        int iHashCode13 = (iHashCode12 + (l == null ? 0 : l.hashCode())) * 31;
        String str10 = this.authUrl;
        int iHashCode14 = (iHashCode13 + (str10 == null ? 0 : str10.hashCode())) * 31;
        String str11 = this.startTime;
        int iHashCode15 = (iHashCode14 + (str11 == null ? 0 : str11.hashCode())) * 31;
        String str12 = this.endTime;
        int iHashCode16 = (iHashCode15 + (str12 == null ? 0 : str12.hashCode())) * 31;
        String str13 = this.ownerPhone;
        int iHashCode17 = (iHashCode16 + (str13 == null ? 0 : str13.hashCode())) * 31;
        String str14 = this.ownerIdCard;
        int iHashCode18 = (iHashCode17 + (str14 == null ? 0 : str14.hashCode())) * 31;
        OcrInfoBean ocrInfoBean = this.license;
        int iI00I010l = AbstractC0551dy.I00I010l((iHashCode18 + (ocrInfoBean == null ? 0 : ocrInfoBean.hashCode())) * 31, 31, this.icmId);
        String str15 = this.mesProduct;
        return Boolean.hashCode(this.otaUpgrade) + ((iI00I010l + (str15 != null ? str15.hashCode() : 0)) * 31);
    }

    public String toString() {
        String str = this.vin;
        String str2 = this.licensePlate;
        String str3 = this.saleModelName;
        String str4 = this.modelId;
        String str5 = this.modelProject;
        String str6 = this.paintColor;
        String str7 = this.paintColorCode;
        boolean z = this.currentVehicleFlag;
        Integer num = this.roleId;
        String str8 = this.roleName;
        Integer num2 = this.authStatus;
        Integer num3 = this.type;
        boolean z2 = this.shareBluetooth;
        Integer num4 = this.sharedNum;
        Integer num5 = this.limitNum;
        String str9 = this.grantId;
        Long l = this.authUserId;
        String str10 = this.authUrl;
        String str11 = this.startTime;
        String str12 = this.endTime;
        String str13 = this.ownerPhone;
        String str14 = this.ownerIdCard;
        OcrInfoBean ocrInfoBean = this.license;
        String str15 = this.icmId;
        String str16 = this.mesProduct;
        boolean z3 = this.otaUpgrade;
        StringBuilder sbI0O = AbstractC0551dy.I0O("VehicleInfo(vin=", str, ", licensePlate=", str2, ", saleModelName=");
        O8.I0l1oI0(sbI0O, str3, ", modelId=", str4, ", modelProject=");
        O8.I0l1oI0(sbI0O, str5, ", paintColor=", str6, ", paintColorCode=");
        sbI0O.append(str7);
        sbI0O.append(", currentVehicleFlag=");
        sbI0O.append(z);
        sbI0O.append(", roleId=");
        sbI0O.append(num);
        sbI0O.append(", roleName=");
        sbI0O.append(str8);
        sbI0O.append(", authStatus=");
        sbI0O.append(num2);
        sbI0O.append(", type=");
        sbI0O.append(num3);
        sbI0O.append(", shareBluetooth=");
        sbI0O.append(z2);
        sbI0O.append(", sharedNum=");
        sbI0O.append(num4);
        sbI0O.append(", limitNum=");
        sbI0O.append(num5);
        sbI0O.append(", grantId=");
        sbI0O.append(str9);
        sbI0O.append(", authUserId=");
        sbI0O.append(l);
        sbI0O.append(", authUrl=");
        sbI0O.append(str10);
        sbI0O.append(", startTime=");
        O8.I0l1oI0(sbI0O, str11, ", endTime=", str12, ", ownerPhone=");
        O8.I0l1oI0(sbI0O, str13, ", ownerIdCard=", str14, ", license=");
        sbI0O.append(ocrInfoBean);
        sbI0O.append(", icmId=");
        sbI0O.append(str15);
        sbI0O.append(", mesProduct=");
        sbI0O.append(str16);
        sbI0O.append(", otaUpgrade=");
        sbI0O.append(z3);
        sbI0O.append(")");
        return sbI0O.toString();
    }

    public /* synthetic */ VehicleInfo(int i, String str, String str2, String str3, String str4, String str5, String str6, String str7, boolean z, Integer num, String str8, Integer num2, Integer num3, boolean z2, Integer num4, Integer num5, String str9, Long l, String str10, String str11, String str12, String str13, String str14, OcrInfoBean ocrInfoBean, String str15, String str16, boolean z3, IC ic) {
        if ((i & 1) == 0) {
            this.vin = null;
        } else {
            this.vin = str;
        }
        if ((i & 2) == 0) {
            this.licensePlate = null;
        } else {
            this.licensePlate = str2;
        }
        if ((i & 4) == 0) {
            this.saleModelName = null;
        } else {
            this.saleModelName = str3;
        }
        if ((i & 8) == 0) {
            this.modelId = null;
        } else {
            this.modelId = str4;
        }
        if ((i & 16) == 0) {
            this.modelProject = null;
        } else {
            this.modelProject = str5;
        }
        if ((i & 32) == 0) {
            this.paintColor = null;
        } else {
            this.paintColor = str6;
        }
        if ((i & 64) == 0) {
            this.paintColorCode = null;
        } else {
            this.paintColorCode = str7;
        }
        if ((i & 128) == 0) {
            this.currentVehicleFlag = false;
        } else {
            this.currentVehicleFlag = z;
        }
        if ((i & 256) == 0) {
            this.roleId = null;
        } else {
            this.roleId = num;
        }
        if ((i & 512) == 0) {
            this.roleName = null;
        } else {
            this.roleName = str8;
        }
        if ((i & 1024) == 0) {
            this.authStatus = null;
        } else {
            this.authStatus = num2;
        }
        if ((i & NewHope.SENDB_BYTES) == 0) {
            this.type = null;
        } else {
            this.type = num3;
        }
        if ((i & 4096) == 0) {
            this.shareBluetooth = false;
        } else {
            this.shareBluetooth = z2;
        }
        if ((i & 8192) == 0) {
            this.sharedNum = null;
        } else {
            this.sharedNum = num4;
        }
        if ((i & 16384) == 0) {
            this.limitNum = null;
        } else {
            this.limitNum = num5;
        }
        if ((32768 & i) == 0) {
            this.grantId = null;
        } else {
            this.grantId = str9;
        }
        if ((65536 & i) == 0) {
            this.authUserId = null;
        } else {
            this.authUserId = l;
        }
        if ((131072 & i) == 0) {
            this.authUrl = null;
        } else {
            this.authUrl = str10;
        }
        if ((262144 & i) == 0) {
            this.startTime = null;
        } else {
            this.startTime = str11;
        }
        if ((524288 & i) == 0) {
            this.endTime = null;
        } else {
            this.endTime = str12;
        }
        if ((1048576 & i) == 0) {
            this.ownerPhone = null;
        } else {
            this.ownerPhone = str13;
        }
        if ((2097152 & i) == 0) {
            this.ownerIdCard = null;
        } else {
            this.ownerIdCard = str14;
        }
        if ((4194304 & i) == 0) {
            this.license = null;
        } else {
            this.license = ocrInfoBean;
        }
        this.icmId = (8388608 & i) == 0 ? "" : str15;
        if ((16777216 & i) == 0) {
            this.mesProduct = null;
        } else {
            this.mesProduct = str16;
        }
        if ((i & 33554432) == 0) {
            this.otaUpgrade = false;
        } else {
            this.otaUpgrade = z3;
        }
    }

    public VehicleInfo(String str, String str2, String str3, String str4, String str5, String str6, String str7, boolean z, Integer num, String str8, Integer num2, Integer num3, boolean z2, Integer num4, Integer num5, String str9, Long l, String str10, String str11, String str12, String str13, String str14, OcrInfoBean ocrInfoBean, String str15, String str16, boolean z3) {
        AbstractC0280Uh.I0O(str15, "icmId");
        this.vin = str;
        this.licensePlate = str2;
        this.saleModelName = str3;
        this.modelId = str4;
        this.modelProject = str5;
        this.paintColor = str6;
        this.paintColorCode = str7;
        this.currentVehicleFlag = z;
        this.roleId = num;
        this.roleName = str8;
        this.authStatus = num2;
        this.type = num3;
        this.shareBluetooth = z2;
        this.sharedNum = num4;
        this.limitNum = num5;
        this.grantId = str9;
        this.authUserId = l;
        this.authUrl = str10;
        this.startTime = str11;
        this.endTime = str12;
        this.ownerPhone = str13;
        this.ownerIdCard = str14;
        this.license = ocrInfoBean;
        this.icmId = str15;
        this.mesProduct = str16;
        this.otaUpgrade = z3;
    }

    public /* synthetic */ VehicleInfo(String str, String str2, String str3, String str4, String str5, String str6, String str7, boolean z, Integer num, String str8, Integer num2, Integer num3, boolean z2, Integer num4, Integer num5, String str9, Long l, String str10, String str11, String str12, String str13, String str14, OcrInfoBean ocrInfoBean, String str15, String str16, boolean z3, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : str, (i & 2) != 0 ? null : str2, (i & 4) != 0 ? null : str3, (i & 8) != 0 ? null : str4, (i & 16) != 0 ? null : str5, (i & 32) != 0 ? null : str6, (i & 64) != 0 ? null : str7, (i & 128) != 0 ? false : z, (i & 256) != 0 ? null : num, (i & 512) != 0 ? null : str8, (i & 1024) != 0 ? null : num2, (i & NewHope.SENDB_BYTES) != 0 ? null : num3, (i & 4096) != 0 ? false : z2, (i & 8192) != 0 ? null : num4, (i & 16384) != 0 ? null : num5, (i & 32768) != 0 ? null : str9, (i & 65536) != 0 ? null : l, (i & 131072) != 0 ? null : str10, (i & 262144) != 0 ? null : str11, (i & 524288) != 0 ? null : str12, (i & 1048576) != 0 ? null : str13, (i & 2097152) != 0 ? null : str14, (i & 4194304) != 0 ? null : ocrInfoBean, (i & 8388608) != 0 ? "" : str15, (i & 16777216) != 0 ? null : str16, (i & 33554432) != 0 ? false : z3);
    }
}
