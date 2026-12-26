package com.risingkey.app.data.model;

import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0916l5;
import o0.C0147Km;
import o0.C1087oF;
import o0.C1573xh;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.O8;
import o0.P0;
import org.bouncycastle.pqc.crypto.newhope.NewHope;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class LicenseStatus {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final boolean allowed;
    private final String authorWechat;
    private final int bleOfflineMaxDays;
    private final boolean bonus3dClaimed;
    private final boolean bonus5dClaimed;
    private final boolean canClaimBonus3d;
    private final boolean canClaimBonus5d;
    private final Integer daysRemaining;
    private final Long expiresAt;
    private final boolean fuseBle;
    private final boolean fuseRemote;
    private final Long graceDeadlineAt;
    private final Long graceRemainingMs;
    private final boolean isPaid;
    private final String noticeContent;
    private final String noticeId;
    private final String noticeTitle;
    private final boolean ok;
    private final String paywallAmount;
    private final boolean paywallBlocking;
    private final String paywallContact;
    private final String paywallMessage;
    private final String paywallQrUrl;
    private final String paywallStage;
    private final String paywallTitle;
    private final long serverTime;
    private final boolean showPaywall;
    private final String status;
    private final String vin;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        private Companion() {
        }

        public final KSerializer serializer() {
            return LicenseStatus$$serializer.INSTANCE;
        }

        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }
    }

    public LicenseStatus() {
        this(false, 0L, (String) null, false, (String) null, (Long) null, (Integer) null, false, false, (String) null, (Long) null, (Long) null, false, false, false, false, false, false, false, 0, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, (String) null, 536870911, (AbstractC0916l5) null);
    }

    public static /* synthetic */ LicenseStatus copy$default(LicenseStatus licenseStatus, boolean z, long j, String str, boolean z2, String str2, Long l, Integer num, boolean z3, boolean z4, String str3, Long l2, Long l3, boolean z5, boolean z6, boolean z7, boolean z8, boolean z9, boolean z10, boolean z11, int i, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, String str12, int i2, Object obj) {
        String str13;
        String str14;
        boolean z12 = (i2 & 1) != 0 ? licenseStatus.ok : z;
        long j2 = (i2 & 2) != 0 ? licenseStatus.serverTime : j;
        String str15 = (i2 & 4) != 0 ? licenseStatus.vin : str;
        boolean z13 = (i2 & 8) != 0 ? licenseStatus.allowed : z2;
        String str16 = (i2 & 16) != 0 ? licenseStatus.status : str2;
        Long l4 = (i2 & 32) != 0 ? licenseStatus.expiresAt : l;
        Integer num2 = (i2 & 64) != 0 ? licenseStatus.daysRemaining : num;
        boolean z14 = (i2 & 128) != 0 ? licenseStatus.showPaywall : z3;
        boolean z15 = (i2 & 256) != 0 ? licenseStatus.paywallBlocking : z4;
        String str17 = (i2 & 512) != 0 ? licenseStatus.paywallStage : str3;
        Long l5 = (i2 & 1024) != 0 ? licenseStatus.graceDeadlineAt : l2;
        Long l6 = (i2 & NewHope.SENDB_BYTES) != 0 ? licenseStatus.graceRemainingMs : l3;
        boolean z16 = (i2 & 4096) != 0 ? licenseStatus.bonus5dClaimed : z5;
        boolean z17 = z12;
        boolean z18 = (i2 & 8192) != 0 ? licenseStatus.bonus3dClaimed : z6;
        boolean z19 = (i2 & 16384) != 0 ? licenseStatus.canClaimBonus5d : z7;
        boolean z20 = (i2 & 32768) != 0 ? licenseStatus.canClaimBonus3d : z8;
        boolean z21 = (i2 & 65536) != 0 ? licenseStatus.isPaid : z9;
        boolean z22 = (i2 & 131072) != 0 ? licenseStatus.fuseBle : z10;
        boolean z23 = (i2 & 262144) != 0 ? licenseStatus.fuseRemote : z11;
        int i3 = (i2 & 524288) != 0 ? licenseStatus.bleOfflineMaxDays : i;
        String str18 = (i2 & 1048576) != 0 ? licenseStatus.authorWechat : str4;
        String str19 = (i2 & 2097152) != 0 ? licenseStatus.noticeId : str5;
        String str20 = (i2 & 4194304) != 0 ? licenseStatus.noticeTitle : str6;
        String str21 = (i2 & 8388608) != 0 ? licenseStatus.noticeContent : str7;
        String str22 = (i2 & 16777216) != 0 ? licenseStatus.paywallTitle : str8;
        String str23 = (i2 & 33554432) != 0 ? licenseStatus.paywallMessage : str9;
        String str24 = (i2 & 67108864) != 0 ? licenseStatus.paywallAmount : str10;
        String str25 = (i2 & 134217728) != 0 ? licenseStatus.paywallContact : str11;
        if ((i2 & 268435456) != 0) {
            str14 = str25;
            str13 = licenseStatus.paywallQrUrl;
        } else {
            str13 = str12;
            str14 = str25;
        }
        return licenseStatus.copy(z17, j2, str15, z13, str16, l4, num2, z14, z15, str17, l5, l6, z16, z18, z19, z20, z21, z22, z23, i3, str18, str19, str20, str21, str22, str23, str24, str14, str13);
    }

    public static final /* synthetic */ void write$Self$app_release(LicenseStatus licenseStatus, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || !licenseStatus.ok) {
            ((C1087oF) i2).I0l1OIo0(serialDescriptor, 0, licenseStatus.ok);
        }
        if (i2.I0OooI11(serialDescriptor) || licenseStatus.serverTime != 0) {
            ((C1087oF) i2).I0oIo(serialDescriptor, 1, licenseStatus.serverTime);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseStatus.vin, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 2, licenseStatus.vin);
        }
        if (i2.I0OooI11(serialDescriptor) || !licenseStatus.allowed) {
            ((C1087oF) i2).I0l1OIo0(serialDescriptor, 3, licenseStatus.allowed);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseStatus.status, "active")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 4, licenseStatus.status);
        }
        if (i2.I0OooI11(serialDescriptor) || licenseStatus.expiresAt != null) {
            i2.I0l0o(serialDescriptor, 5, C0147Km.I00, licenseStatus.expiresAt);
        }
        if (i2.I0OooI11(serialDescriptor) || licenseStatus.daysRemaining != null) {
            i2.I0l0o(serialDescriptor, 6, C1573xh.I00, licenseStatus.daysRemaining);
        }
        if (i2.I0OooI11(serialDescriptor) || licenseStatus.showPaywall) {
            ((C1087oF) i2).I0l1OIo0(serialDescriptor, 7, licenseStatus.showPaywall);
        }
        if (i2.I0OooI11(serialDescriptor) || !licenseStatus.paywallBlocking) {
            ((C1087oF) i2).I0l1OIo0(serialDescriptor, 8, licenseStatus.paywallBlocking);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseStatus.paywallStage, "active")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 9, licenseStatus.paywallStage);
        }
        if (i2.I0OooI11(serialDescriptor) || licenseStatus.graceDeadlineAt != null) {
            i2.I0l0o(serialDescriptor, 10, C0147Km.I00, licenseStatus.graceDeadlineAt);
        }
        if (i2.I0OooI11(serialDescriptor) || licenseStatus.graceRemainingMs != null) {
            i2.I0l0o(serialDescriptor, 11, C0147Km.I00, licenseStatus.graceRemainingMs);
        }
        if (i2.I0OooI11(serialDescriptor) || licenseStatus.bonus5dClaimed) {
            ((C1087oF) i2).I0l1OIo0(serialDescriptor, 12, licenseStatus.bonus5dClaimed);
        }
        if (i2.I0OooI11(serialDescriptor) || licenseStatus.bonus3dClaimed) {
            ((C1087oF) i2).I0l1OIo0(serialDescriptor, 13, licenseStatus.bonus3dClaimed);
        }
        if (i2.I0OooI11(serialDescriptor) || licenseStatus.canClaimBonus5d) {
            ((C1087oF) i2).I0l1OIo0(serialDescriptor, 14, licenseStatus.canClaimBonus5d);
        }
        if (i2.I0OooI11(serialDescriptor) || licenseStatus.canClaimBonus3d) {
            ((C1087oF) i2).I0l1OIo0(serialDescriptor, 15, licenseStatus.canClaimBonus3d);
        }
        if (i2.I0OooI11(serialDescriptor) || licenseStatus.isPaid) {
            ((C1087oF) i2).I0l1OIo0(serialDescriptor, 16, licenseStatus.isPaid);
        }
        if (i2.I0OooI11(serialDescriptor) || licenseStatus.fuseBle) {
            ((C1087oF) i2).I0l1OIo0(serialDescriptor, 17, licenseStatus.fuseBle);
        }
        if (i2.I0OooI11(serialDescriptor) || licenseStatus.fuseRemote) {
            ((C1087oF) i2).I0l1OIo0(serialDescriptor, 18, licenseStatus.fuseRemote);
        }
        if (i2.I0OooI11(serialDescriptor) || licenseStatus.bleOfflineMaxDays != 7) {
            ((C1087oF) i2).I0oIIIl0(19, licenseStatus.bleOfflineMaxDays, serialDescriptor);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseStatus.authorWechat, "ftxlh557")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 20, licenseStatus.authorWechat);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseStatus.noticeId, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 21, licenseStatus.noticeId);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseStatus.noticeTitle, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 22, licenseStatus.noticeTitle);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseStatus.noticeContent, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 23, licenseStatus.noticeContent);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseStatus.paywallTitle, "使用授权提醒")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 24, licenseStatus.paywallTitle);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseStatus.paywallMessage, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 25, licenseStatus.paywallMessage);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseStatus.paywallAmount, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 26, licenseStatus.paywallAmount);
        }
        if (i2.I0OooI11(serialDescriptor) || !AbstractC0280Uh.I00oOIl(licenseStatus.paywallContact, "")) {
            ((C1087oF) i2).I0ol0(serialDescriptor, 27, licenseStatus.paywallContact);
        }
        if (!i2.I0OooI11(serialDescriptor) && AbstractC0280Uh.I00oOIl(licenseStatus.paywallQrUrl, "")) {
            return;
        }
        ((C1087oF) i2).I0ol0(serialDescriptor, 28, licenseStatus.paywallQrUrl);
    }

    public final boolean component1() {
        return this.ok;
    }

    public final String component10() {
        return this.paywallStage;
    }

    public final Long component11() {
        return this.graceDeadlineAt;
    }

    public final Long component12() {
        return this.graceRemainingMs;
    }

    public final boolean component13() {
        return this.bonus5dClaimed;
    }

    public final boolean component14() {
        return this.bonus3dClaimed;
    }

    public final boolean component15() {
        return this.canClaimBonus5d;
    }

    public final boolean component16() {
        return this.canClaimBonus3d;
    }

    public final boolean component17() {
        return this.isPaid;
    }

    public final boolean component18() {
        return this.fuseBle;
    }

    public final boolean component19() {
        return this.fuseRemote;
    }

    public final long component2() {
        return this.serverTime;
    }

    public final int component20() {
        return this.bleOfflineMaxDays;
    }

    public final String component21() {
        return this.authorWechat;
    }

    public final String component22() {
        return this.noticeId;
    }

    public final String component23() {
        return this.noticeTitle;
    }

    public final String component24() {
        return this.noticeContent;
    }

    public final String component25() {
        return this.paywallTitle;
    }

    public final String component26() {
        return this.paywallMessage;
    }

    public final String component27() {
        return this.paywallAmount;
    }

    public final String component28() {
        return this.paywallContact;
    }

    public final String component29() {
        return this.paywallQrUrl;
    }

    public final String component3() {
        return this.vin;
    }

    public final boolean component4() {
        return this.allowed;
    }

    public final String component5() {
        return this.status;
    }

    public final Long component6() {
        return this.expiresAt;
    }

    public final Integer component7() {
        return this.daysRemaining;
    }

    public final boolean component8() {
        return this.showPaywall;
    }

    public final boolean component9() {
        return this.paywallBlocking;
    }

    public final LicenseStatus copy(boolean z, long j, String str, boolean z2, String str2, Long l, Integer num, boolean z3, boolean z4, String str3, Long l2, Long l3, boolean z5, boolean z6, boolean z7, boolean z8, boolean z9, boolean z10, boolean z11, int i, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, String str12) {
        AbstractC0280Uh.I0O(str, "vin");
        AbstractC0280Uh.I0O(str2, "status");
        AbstractC0280Uh.I0O(str3, "paywallStage");
        AbstractC0280Uh.I0O(str4, "authorWechat");
        AbstractC0280Uh.I0O(str5, "noticeId");
        AbstractC0280Uh.I0O(str6, "noticeTitle");
        AbstractC0280Uh.I0O(str7, "noticeContent");
        AbstractC0280Uh.I0O(str8, "paywallTitle");
        AbstractC0280Uh.I0O(str9, "paywallMessage");
        AbstractC0280Uh.I0O(str10, "paywallAmount");
        AbstractC0280Uh.I0O(str11, "paywallContact");
        AbstractC0280Uh.I0O(str12, "paywallQrUrl");
        return new LicenseStatus(z, j, str, z2, str2, l, num, z3, z4, str3, l2, l3, z5, z6, z7, z8, z9, z10, z11, i, str4, str5, str6, str7, str8, str9, str10, str11, str12);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof LicenseStatus)) {
            return false;
        }
        LicenseStatus licenseStatus = (LicenseStatus) obj;
        return this.ok == licenseStatus.ok && this.serverTime == licenseStatus.serverTime && AbstractC0280Uh.I00oOIl(this.vin, licenseStatus.vin) && this.allowed == licenseStatus.allowed && AbstractC0280Uh.I00oOIl(this.status, licenseStatus.status) && AbstractC0280Uh.I00oOIl(this.expiresAt, licenseStatus.expiresAt) && AbstractC0280Uh.I00oOIl(this.daysRemaining, licenseStatus.daysRemaining) && this.showPaywall == licenseStatus.showPaywall && this.paywallBlocking == licenseStatus.paywallBlocking && AbstractC0280Uh.I00oOIl(this.paywallStage, licenseStatus.paywallStage) && AbstractC0280Uh.I00oOIl(this.graceDeadlineAt, licenseStatus.graceDeadlineAt) && AbstractC0280Uh.I00oOIl(this.graceRemainingMs, licenseStatus.graceRemainingMs) && this.bonus5dClaimed == licenseStatus.bonus5dClaimed && this.bonus3dClaimed == licenseStatus.bonus3dClaimed && this.canClaimBonus5d == licenseStatus.canClaimBonus5d && this.canClaimBonus3d == licenseStatus.canClaimBonus3d && this.isPaid == licenseStatus.isPaid && this.fuseBle == licenseStatus.fuseBle && this.fuseRemote == licenseStatus.fuseRemote && this.bleOfflineMaxDays == licenseStatus.bleOfflineMaxDays && AbstractC0280Uh.I00oOIl(this.authorWechat, licenseStatus.authorWechat) && AbstractC0280Uh.I00oOIl(this.noticeId, licenseStatus.noticeId) && AbstractC0280Uh.I00oOIl(this.noticeTitle, licenseStatus.noticeTitle) && AbstractC0280Uh.I00oOIl(this.noticeContent, licenseStatus.noticeContent) && AbstractC0280Uh.I00oOIl(this.paywallTitle, licenseStatus.paywallTitle) && AbstractC0280Uh.I00oOIl(this.paywallMessage, licenseStatus.paywallMessage) && AbstractC0280Uh.I00oOIl(this.paywallAmount, licenseStatus.paywallAmount) && AbstractC0280Uh.I00oOIl(this.paywallContact, licenseStatus.paywallContact) && AbstractC0280Uh.I00oOIl(this.paywallQrUrl, licenseStatus.paywallQrUrl);
    }

    public final boolean getAllowed() {
        return this.allowed;
    }

    public final String getAuthorWechat() {
        return this.authorWechat;
    }

    public final int getBleOfflineMaxDays() {
        return this.bleOfflineMaxDays;
    }

    public final boolean getBonus3dClaimed() {
        return this.bonus3dClaimed;
    }

    public final boolean getBonus5dClaimed() {
        return this.bonus5dClaimed;
    }

    public final boolean getCanClaimBonus3d() {
        return this.canClaimBonus3d;
    }

    public final boolean getCanClaimBonus5d() {
        return this.canClaimBonus5d;
    }

    public final Integer getDaysRemaining() {
        return this.daysRemaining;
    }

    public final Long getExpiresAt() {
        return this.expiresAt;
    }

    public final boolean getFuseBle() {
        return this.fuseBle;
    }

    public final boolean getFuseRemote() {
        return this.fuseRemote;
    }

    public final Long getGraceDeadlineAt() {
        return this.graceDeadlineAt;
    }

    public final Long getGraceRemainingMs() {
        return this.graceRemainingMs;
    }

    public final String getNoticeContent() {
        return this.noticeContent;
    }

    public final String getNoticeId() {
        return this.noticeId;
    }

    public final String getNoticeTitle() {
        return this.noticeTitle;
    }

    public final boolean getOk() {
        return this.ok;
    }

    public final String getPaywallAmount() {
        return this.paywallAmount;
    }

    public final boolean getPaywallBlocking() {
        return this.paywallBlocking;
    }

    public final String getPaywallContact() {
        return this.paywallContact;
    }

    public final String getPaywallMessage() {
        return this.paywallMessage;
    }

    public final String getPaywallQrUrl() {
        return this.paywallQrUrl;
    }

    public final String getPaywallStage() {
        return this.paywallStage;
    }

    public final String getPaywallTitle() {
        return this.paywallTitle;
    }

    public final long getServerTime() {
        return this.serverTime;
    }

    public final boolean getShowPaywall() {
        return this.showPaywall;
    }

    public final String getStatus() {
        return this.status;
    }

    public final String getVin() {
        return this.vin;
    }

    public int hashCode() {
        int iI00I010l = AbstractC0551dy.I00I010l(AbstractC0551dy.I00l0lo(AbstractC0551dy.I00I010l(P0.I00(this.serverTime, Boolean.hashCode(this.ok) * 31, 31), 31, this.vin), 31, this.allowed), 31, this.status);
        Long l = this.expiresAt;
        int iHashCode = (iI00I010l + (l == null ? 0 : l.hashCode())) * 31;
        Integer num = this.daysRemaining;
        int iI00I010l2 = AbstractC0551dy.I00I010l(AbstractC0551dy.I00l0lo(AbstractC0551dy.I00l0lo((iHashCode + (num == null ? 0 : num.hashCode())) * 31, 31, this.showPaywall), 31, this.paywallBlocking), 31, this.paywallStage);
        Long l2 = this.graceDeadlineAt;
        int iHashCode2 = (iI00I010l2 + (l2 == null ? 0 : l2.hashCode())) * 31;
        Long l3 = this.graceRemainingMs;
        return this.paywallQrUrl.hashCode() + AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(AbstractC0551dy.I00I010l(O8.I000(this.bleOfflineMaxDays, AbstractC0551dy.I00l0lo(AbstractC0551dy.I00l0lo(AbstractC0551dy.I00l0lo(AbstractC0551dy.I00l0lo(AbstractC0551dy.I00l0lo(AbstractC0551dy.I00l0lo(AbstractC0551dy.I00l0lo((iHashCode2 + (l3 != null ? l3.hashCode() : 0)) * 31, 31, this.bonus5dClaimed), 31, this.bonus3dClaimed), 31, this.canClaimBonus5d), 31, this.canClaimBonus3d), 31, this.isPaid), 31, this.fuseBle), 31, this.fuseRemote), 31), 31, this.authorWechat), 31, this.noticeId), 31, this.noticeTitle), 31, this.noticeContent), 31, this.paywallTitle), 31, this.paywallMessage), 31, this.paywallAmount), 31, this.paywallContact);
    }

    public final boolean isPaid() {
        return this.isPaid;
    }

    public String toString() {
        boolean z = this.ok;
        long j = this.serverTime;
        String str = this.vin;
        boolean z2 = this.allowed;
        String str2 = this.status;
        Long l = this.expiresAt;
        Integer num = this.daysRemaining;
        boolean z3 = this.showPaywall;
        boolean z4 = this.paywallBlocking;
        String str3 = this.paywallStage;
        Long l2 = this.graceDeadlineAt;
        Long l3 = this.graceRemainingMs;
        boolean z5 = this.bonus5dClaimed;
        boolean z6 = this.bonus3dClaimed;
        boolean z7 = this.canClaimBonus5d;
        boolean z8 = this.canClaimBonus3d;
        boolean z9 = this.isPaid;
        boolean z10 = this.fuseBle;
        boolean z11 = this.fuseRemote;
        int i = this.bleOfflineMaxDays;
        String str4 = this.authorWechat;
        String str5 = this.noticeId;
        String str6 = this.noticeTitle;
        String str7 = this.noticeContent;
        String str8 = this.paywallTitle;
        String str9 = this.paywallMessage;
        String str10 = this.paywallAmount;
        String str11 = this.paywallContact;
        String str12 = this.paywallQrUrl;
        StringBuilder sb = new StringBuilder("LicenseStatus(ok=");
        sb.append(z);
        sb.append(", serverTime=");
        sb.append(j);
        sb.append(", vin=");
        sb.append(str);
        sb.append(", allowed=");
        sb.append(z2);
        sb.append(", status=");
        sb.append(str2);
        sb.append(", expiresAt=");
        sb.append(l);
        sb.append(", daysRemaining=");
        sb.append(num);
        sb.append(", showPaywall=");
        sb.append(z3);
        sb.append(", paywallBlocking=");
        sb.append(z4);
        sb.append(", paywallStage=");
        sb.append(str3);
        sb.append(", graceDeadlineAt=");
        sb.append(l2);
        sb.append(", graceRemainingMs=");
        sb.append(l3);
        sb.append(", bonus5dClaimed=");
        sb.append(z5);
        sb.append(", bonus3dClaimed=");
        sb.append(z6);
        sb.append(", canClaimBonus5d=");
        sb.append(z7);
        sb.append(", canClaimBonus3d=");
        sb.append(z8);
        sb.append(", isPaid=");
        sb.append(z9);
        sb.append(", fuseBle=");
        sb.append(z10);
        sb.append(", fuseRemote=");
        sb.append(z11);
        sb.append(", bleOfflineMaxDays=");
        sb.append(i);
        O8.I0l1oI0(sb, ", authorWechat=", str4, ", noticeId=", str5);
        O8.I0l1oI0(sb, ", noticeTitle=", str6, ", noticeContent=", str7);
        O8.I0l1oI0(sb, ", paywallTitle=", str8, ", paywallMessage=", str9);
        O8.I0l1oI0(sb, ", paywallAmount=", str10, ", paywallContact=", str11);
        sb.append(", paywallQrUrl=");
        sb.append(str12);
        sb.append(")");
        return sb.toString();
    }

    public /* synthetic */ LicenseStatus(int i, boolean z, long j, String str, boolean z2, String str2, Long l, Integer num, boolean z3, boolean z4, String str3, Long l2, Long l3, boolean z5, boolean z6, boolean z7, boolean z8, boolean z9, boolean z10, boolean z11, int i2, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, String str12, IC ic) {
        if ((i & 1) == 0) {
            this.ok = true;
        } else {
            this.ok = z;
        }
        if ((i & 2) == 0) {
            this.serverTime = 0L;
        } else {
            this.serverTime = j;
        }
        if ((i & 4) == 0) {
            this.vin = "";
        } else {
            this.vin = str;
        }
        if ((i & 8) == 0) {
            this.allowed = true;
        } else {
            this.allowed = z2;
        }
        if ((i & 16) == 0) {
            this.status = "active";
        } else {
            this.status = str2;
        }
        if ((i & 32) == 0) {
            this.expiresAt = null;
        } else {
            this.expiresAt = l;
        }
        if ((i & 64) == 0) {
            this.daysRemaining = null;
        } else {
            this.daysRemaining = num;
        }
        if ((i & 128) == 0) {
            this.showPaywall = false;
        } else {
            this.showPaywall = z3;
        }
        if ((i & 256) == 0) {
            this.paywallBlocking = true;
        } else {
            this.paywallBlocking = z4;
        }
        if ((i & 512) == 0) {
            this.paywallStage = "active";
        } else {
            this.paywallStage = str3;
        }
        if ((i & 1024) == 0) {
            this.graceDeadlineAt = null;
        } else {
            this.graceDeadlineAt = l2;
        }
        if ((i & NewHope.SENDB_BYTES) == 0) {
            this.graceRemainingMs = null;
        } else {
            this.graceRemainingMs = l3;
        }
        if ((i & 4096) == 0) {
            this.bonus5dClaimed = false;
        } else {
            this.bonus5dClaimed = z5;
        }
        if ((i & 8192) == 0) {
            this.bonus3dClaimed = false;
        } else {
            this.bonus3dClaimed = z6;
        }
        if ((i & 16384) == 0) {
            this.canClaimBonus5d = false;
        } else {
            this.canClaimBonus5d = z7;
        }
        if ((32768 & i) == 0) {
            this.canClaimBonus3d = false;
        } else {
            this.canClaimBonus3d = z8;
        }
        if ((65536 & i) == 0) {
            this.isPaid = false;
        } else {
            this.isPaid = z9;
        }
        if ((131072 & i) == 0) {
            this.fuseBle = false;
        } else {
            this.fuseBle = z10;
        }
        if ((262144 & i) == 0) {
            this.fuseRemote = false;
        } else {
            this.fuseRemote = z11;
        }
        this.bleOfflineMaxDays = (524288 & i) == 0 ? 7 : i2;
        this.authorWechat = (1048576 & i) == 0 ? "ftxlh557" : str4;
        if ((2097152 & i) == 0) {
            this.noticeId = "";
        } else {
            this.noticeId = str5;
        }
        if ((4194304 & i) == 0) {
            this.noticeTitle = "";
        } else {
            this.noticeTitle = str6;
        }
        if ((8388608 & i) == 0) {
            this.noticeContent = "";
        } else {
            this.noticeContent = str7;
        }
        this.paywallTitle = (16777216 & i) == 0 ? "使用授权提醒" : str8;
        if ((33554432 & i) == 0) {
            this.paywallMessage = "";
        } else {
            this.paywallMessage = str9;
        }
        if ((67108864 & i) == 0) {
            this.paywallAmount = "";
        } else {
            this.paywallAmount = str10;
        }
        if ((134217728 & i) == 0) {
            this.paywallContact = "";
        } else {
            this.paywallContact = str11;
        }
        if ((i & 268435456) == 0) {
            this.paywallQrUrl = "";
        } else {
            this.paywallQrUrl = str12;
        }
    }

    public LicenseStatus(boolean z, long j, String str, boolean z2, String str2, Long l, Integer num, boolean z3, boolean z4, String str3, Long l2, Long l3, boolean z5, boolean z6, boolean z7, boolean z8, boolean z9, boolean z10, boolean z11, int i, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, String str12) {
        AbstractC0280Uh.I0O(str, "vin");
        AbstractC0280Uh.I0O(str2, "status");
        AbstractC0280Uh.I0O(str3, "paywallStage");
        AbstractC0280Uh.I0O(str4, "authorWechat");
        AbstractC0280Uh.I0O(str5, "noticeId");
        AbstractC0280Uh.I0O(str6, "noticeTitle");
        AbstractC0280Uh.I0O(str7, "noticeContent");
        AbstractC0280Uh.I0O(str8, "paywallTitle");
        AbstractC0280Uh.I0O(str9, "paywallMessage");
        AbstractC0280Uh.I0O(str10, "paywallAmount");
        AbstractC0280Uh.I0O(str11, "paywallContact");
        AbstractC0280Uh.I0O(str12, "paywallQrUrl");
        this.ok = z;
        this.serverTime = j;
        this.vin = str;
        this.allowed = z2;
        this.status = str2;
        this.expiresAt = l;
        this.daysRemaining = num;
        this.showPaywall = z3;
        this.paywallBlocking = z4;
        this.paywallStage = str3;
        this.graceDeadlineAt = l2;
        this.graceRemainingMs = l3;
        this.bonus5dClaimed = z5;
        this.bonus3dClaimed = z6;
        this.canClaimBonus5d = z7;
        this.canClaimBonus3d = z8;
        this.isPaid = z9;
        this.fuseBle = z10;
        this.fuseRemote = z11;
        this.bleOfflineMaxDays = i;
        this.authorWechat = str4;
        this.noticeId = str5;
        this.noticeTitle = str6;
        this.noticeContent = str7;
        this.paywallTitle = str8;
        this.paywallMessage = str9;
        this.paywallAmount = str10;
        this.paywallContact = str11;
        this.paywallQrUrl = str12;
    }

    public /* synthetic */ LicenseStatus(boolean z, long j, String str, boolean z2, String str2, Long l, Integer num, boolean z3, boolean z4, String str3, Long l2, Long l3, boolean z5, boolean z6, boolean z7, boolean z8, boolean z9, boolean z10, boolean z11, int i, String str4, String str5, String str6, String str7, String str8, String str9, String str10, String str11, String str12, int i2, AbstractC0916l5 abstractC0916l5) {
        this((i2 & 1) != 0 ? true : z, (i2 & 2) != 0 ? 0L : j, (i2 & 4) != 0 ? "" : str, (i2 & 8) != 0 ? true : z2, (i2 & 16) != 0 ? "active" : str2, (i2 & 32) != 0 ? null : l, (i2 & 64) != 0 ? null : num, (i2 & 128) != 0 ? false : z3, (i2 & 256) == 0 ? z4 : true, (i2 & 512) == 0 ? str3 : "active", (i2 & 1024) != 0 ? null : l2, (i2 & NewHope.SENDB_BYTES) != 0 ? null : l3, (i2 & 4096) != 0 ? false : z5, (i2 & 8192) != 0 ? false : z6, (i2 & 16384) != 0 ? false : z7, (i2 & 32768) != 0 ? false : z8, (i2 & 65536) != 0 ? false : z9, (i2 & 131072) != 0 ? false : z10, (i2 & 262144) != 0 ? false : z11, (i2 & 524288) != 0 ? 7 : i, (i2 & 1048576) != 0 ? "ftxlh557" : str4, (i2 & 2097152) != 0 ? "" : str5, (i2 & 4194304) != 0 ? "" : str6, (i2 & 8388608) != 0 ? "" : str7, (i2 & 16777216) != 0 ? "使用授权提醒" : str8, (i2 & 33554432) != 0 ? "" : str9, (i2 & 67108864) != 0 ? "" : str10, (i2 & 134217728) != 0 ? "" : str11, (i2 & 268435456) != 0 ? "" : str12);
    }
}
