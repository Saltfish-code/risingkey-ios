package com.risingkey.app.data.model;

import java.util.List;
import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0643fo;
import o0.AbstractC0916l5;
import o0.C1087oF;
import o0.C1558xF;
import o0.D8;
import o0.EnumC0438bl;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.InterfaceC0322Xk;
import o0.O8;
import o0.P0;
import o0.Xv;
import o0.lOll01;
import o0.oo1lO;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class SecurityVerifyReq {
    private final boolean checked;
    private final int loginPath;
    private final String phone;
    private final List<String> policyCodeList;
    private final String smsCode;
    private final String tenantUid;
    private final String vin;
    public static final Companion Companion = new Companion(null);
    public static final int $stable = 8;
    private static final InterfaceC0322Xk[] $childSerializers = {null, null, null, AbstractC0643fo.I0ol0(EnumC0438bl.I00I010l, new oo1lO(22)), null, null, null};

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return SecurityVerifyReq$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public /* synthetic */ SecurityVerifyReq(int i, String str, String str2, int i2, List list, boolean z, String str3, String str4, IC ic) {
        if (3 != (i & 3)) {
            Xv.I0oIo(i, 3, SecurityVerifyReq$$serializer.INSTANCE.getDescriptor());
            throw null;
        }
        this.phone = str;
        this.smsCode = str2;
        if ((i & 4) == 0) {
            this.loginPath = 2;
        } else {
            this.loginPath = i2;
        }
        if ((i & 8) == 0) {
            this.policyCodeList = D8.I00I010l;
        } else {
            this.policyCodeList = list;
        }
        if ((i & 16) == 0) {
            this.checked = false;
        } else {
            this.checked = z;
        }
        if ((i & 32) == 0) {
            this.tenantUid = null;
        } else {
            this.tenantUid = str3;
        }
        if ((i & 64) == 0) {
            this.vin = null;
        } else {
            this.vin = str4;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static final /* synthetic */ KSerializer _childSerializers$_anonymous_() {
        return new lOll01(C1558xF.I00, 0);
    }

    /* JADX WARN: Multi-variable type inference failed */
    public static /* synthetic */ SecurityVerifyReq copy$default(SecurityVerifyReq securityVerifyReq, String str, String str2, int i, List list, boolean z, String str3, String str4, int i2, Object obj) {
        if ((i2 & 1) != 0) {
            str = securityVerifyReq.phone;
        }
        if ((i2 & 2) != 0) {
            str2 = securityVerifyReq.smsCode;
        }
        if ((i2 & 4) != 0) {
            i = securityVerifyReq.loginPath;
        }
        if ((i2 & 8) != 0) {
            list = securityVerifyReq.policyCodeList;
        }
        if ((i2 & 16) != 0) {
            z = securityVerifyReq.checked;
        }
        if ((i2 & 32) != 0) {
            str3 = securityVerifyReq.tenantUid;
        }
        if ((i2 & 64) != 0) {
            str4 = securityVerifyReq.vin;
        }
        String str5 = str3;
        String str6 = str4;
        boolean z2 = z;
        int i3 = i;
        return securityVerifyReq.copy(str, str2, i3, list, z2, str5, str6);
    }

    public static final /* synthetic */ void write$Self$app_release(SecurityVerifyReq securityVerifyReq, I2 i2, SerialDescriptor serialDescriptor) {
        InterfaceC0322Xk[] interfaceC0322XkArr = $childSerializers;
        C1087oF c1087oF = (C1087oF) i2;
        c1087oF.I0ol0(serialDescriptor, 0, securityVerifyReq.phone);
        c1087oF.I0ol0(serialDescriptor, 1, securityVerifyReq.smsCode);
        if (c1087oF.I0OooI11(serialDescriptor) || securityVerifyReq.loginPath != 2) {
            c1087oF.I0oIIIl0(2, securityVerifyReq.loginPath, serialDescriptor);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(securityVerifyReq.policyCodeList, D8.I00I010l)) {
            c1087oF.I0oOo00(serialDescriptor, 3, (KSerializer) interfaceC0322XkArr[3].getValue(), securityVerifyReq.policyCodeList);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || securityVerifyReq.checked) {
            c1087oF.I0l1OIo0(serialDescriptor, 4, securityVerifyReq.checked);
        }
        if (c1087oF.I0OooI11(serialDescriptor) || securityVerifyReq.tenantUid != null) {
            c1087oF.I0l0o(serialDescriptor, 5, C1558xF.I00, securityVerifyReq.tenantUid);
        }
        if (!c1087oF.I0OooI11(serialDescriptor) && securityVerifyReq.vin == null) {
            return;
        }
        c1087oF.I0l0o(serialDescriptor, 6, C1558xF.I00, securityVerifyReq.vin);
    }

    public final String component1() {
        return this.phone;
    }

    public final String component2() {
        return this.smsCode;
    }

    public final int component3() {
        return this.loginPath;
    }

    public final List<String> component4() {
        return this.policyCodeList;
    }

    public final boolean component5() {
        return this.checked;
    }

    public final String component6() {
        return this.tenantUid;
    }

    public final String component7() {
        return this.vin;
    }

    public final SecurityVerifyReq copy(String str, String str2, int i, List<String> list, boolean z, String str3, String str4) {
        AbstractC0280Uh.I0O(str, "phone");
        AbstractC0280Uh.I0O(str2, "smsCode");
        AbstractC0280Uh.I0O(list, "policyCodeList");
        return new SecurityVerifyReq(str, str2, i, list, z, str3, str4);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof SecurityVerifyReq)) {
            return false;
        }
        SecurityVerifyReq securityVerifyReq = (SecurityVerifyReq) obj;
        return AbstractC0280Uh.I00oOIl(this.phone, securityVerifyReq.phone) && AbstractC0280Uh.I00oOIl(this.smsCode, securityVerifyReq.smsCode) && this.loginPath == securityVerifyReq.loginPath && AbstractC0280Uh.I00oOIl(this.policyCodeList, securityVerifyReq.policyCodeList) && this.checked == securityVerifyReq.checked && AbstractC0280Uh.I00oOIl(this.tenantUid, securityVerifyReq.tenantUid) && AbstractC0280Uh.I00oOIl(this.vin, securityVerifyReq.vin);
    }

    public final boolean getChecked() {
        return this.checked;
    }

    public final int getLoginPath() {
        return this.loginPath;
    }

    public final String getPhone() {
        return this.phone;
    }

    public final List<String> getPolicyCodeList() {
        return this.policyCodeList;
    }

    public final String getSmsCode() {
        return this.smsCode;
    }

    public final String getTenantUid() {
        return this.tenantUid;
    }

    public final String getVin() {
        return this.vin;
    }

    public int hashCode() {
        int iI00l0lo = AbstractC0551dy.I00l0lo((this.policyCodeList.hashCode() + O8.I000(this.loginPath, AbstractC0551dy.I00I010l(this.phone.hashCode() * 31, 31, this.smsCode), 31)) * 31, 31, this.checked);
        String str = this.tenantUid;
        int iHashCode = (iI00l0lo + (str == null ? 0 : str.hashCode())) * 31;
        String str2 = this.vin;
        return iHashCode + (str2 != null ? str2.hashCode() : 0);
    }

    public String toString() {
        String str = this.phone;
        String str2 = this.smsCode;
        int i = this.loginPath;
        List<String> list = this.policyCodeList;
        boolean z = this.checked;
        String str3 = this.tenantUid;
        String str4 = this.vin;
        StringBuilder sbI0O = AbstractC0551dy.I0O("SecurityVerifyReq(phone=", str, ", smsCode=", str2, ", loginPath=");
        sbI0O.append(i);
        sbI0O.append(", policyCodeList=");
        sbI0O.append(list);
        sbI0O.append(", checked=");
        sbI0O.append(z);
        sbI0O.append(", tenantUid=");
        sbI0O.append(str3);
        sbI0O.append(", vin=");
        return P0.I0OOo01(sbI0O, str4, ")");
    }

    public SecurityVerifyReq(String str, String str2, int i, List<String> list, boolean z, String str3, String str4) {
        AbstractC0280Uh.I0O(str, "phone");
        AbstractC0280Uh.I0O(str2, "smsCode");
        AbstractC0280Uh.I0O(list, "policyCodeList");
        this.phone = str;
        this.smsCode = str2;
        this.loginPath = i;
        this.policyCodeList = list;
        this.checked = z;
        this.tenantUid = str3;
        this.vin = str4;
    }

    public /* synthetic */ SecurityVerifyReq(String str, String str2, int i, List list, boolean z, String str3, String str4, int i2, AbstractC0916l5 abstractC0916l5) {
        this(str, str2, (i2 & 4) != 0 ? 2 : i, (i2 & 8) != 0 ? D8.I00I010l : list, (i2 & 16) != 0 ? false : z, (i2 & 32) != 0 ? null : str3, (i2 & 64) != 0 ? null : str4);
    }
}
