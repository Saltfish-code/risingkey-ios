package com.risingkey.app.data.model;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Iterator;
import java.util.Set;
import kotlinx.serialization.KSerializer;
import kotlinx.serialization.descriptors.SerialDescriptor;
import o0.AbstractC0280Uh;
import o0.AbstractC0551dy;
import o0.AbstractC0643fo;
import o0.AbstractC0916l5;
import o0.AbstractC1288rw;
import o0.B0;
import o0.C0;
import o0.C0147Km;
import o0.C1558xF;
import o0.C1573xh;
import o0.HC;
import o0.I2;
import o0.IC;
import o0.ll0;
import org.bouncycastle.pqc.crypto.newhope.NewHope;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
@HC
public final class VehicleStatus {
    public static final int $stable = 0;
    public static final Companion Companion = new Companion(null);
    private final VehicleInfoAC ac;
    private final VehicleInfoBasic basic;
    private final VehicleInfoDoor door;
    private final VehicleInfoHVBattery hvBattery;
    private final VehicleInfoCharge imcuCharge;
    private final Integer isConnected;
    private final String isConnectedUpdateTime;
    private final Integer isOnLine;
    private final VehicleInfoLock lock;
    private final Long offLineTime;
    private final Long onLineTime;
    private final VehicleInfoPeriod period;
    private final VehicleInfoPowertrain powertrain;
    private final VehicleInfoSeat seat;
    private final VehicleInfoSimulation simulation;
    private final VehicleInfoSteeringWheel steeringWheel;
    private final Long updateTime;
    private final VehicleInfoWarning warning;
    private final VehicleInfoWindow window;

    /* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
    public static final class Companion {
        public /* synthetic */ Companion(AbstractC0916l5 abstractC0916l5) {
            this();
        }

        public final String chargeStatusLabel(Integer num) {
            if (num != null && num.intValue() == 1) {
                return "慢充中";
            }
            if (num != null && num.intValue() == 2) {
                return "充电完成";
            }
            if (num != null && num.intValue() == 3) {
                return "电池均衡中";
            }
            if (num != null && num.intValue() == 4) {
                return "充电异常";
            }
            if (num != null && num.intValue() == 5) {
                return "连接中";
            }
            if (num != null && num.intValue() == 6) {
                return "充放电枪异常";
            }
            if (num != null && num.intValue() == 7) {
                return "已连接未充电";
            }
            if (num != null && num.intValue() == 8) {
                return "充电中止";
            }
            if (num != null && num.intValue() == 9) {
                return "充电已预约";
            }
            if (num != null && num.intValue() == 10) {
                return "快充中";
            }
            if (num != null && num.intValue() == 11) {
                return "放电枪已连接";
            }
            if (num != null && num.intValue() == 12) {
                return "混合充电中";
            }
            if (num != null && num.intValue() == 13) {
                return "放电中";
            }
            if (num != null && num.intValue() == 14) {
                return "放电中止";
            }
            return (num != null && num.intValue() == 15) ? "放电结束" : "未插枪";
        }

        public final String formatTargetTemp(Double d) {
            if (d == null || d.doubleValue() < 0.0d) {
                return "--";
            }
            if (d.doubleValue() <= 17.0d) {
                return "LO";
            }
            return d.doubleValue() > 32.0d ? "HI" : AbstractC0551dy.I00o(AbstractC0643fo.I11oIl(d.doubleValue()), "℃");
        }

        public final String formatTirePressureBar(Long l) {
            return (l == null || l.longValue() <= 0 || l.longValue() == -100) ? "--" : String.format("%.2f bar", Arrays.copyOf(new Object[]{Double.valueOf(l.longValue() / 100.0d)}, 1));
        }

        public final KSerializer serializer() {
            return VehicleStatus$$serializer.INSTANCE;
        }

        public final String windowPositionLabel(Double d) {
            if (d == null) {
                return "未知";
            }
            if (d.doubleValue() <= 3.0d) {
                return "已关";
            }
            return d.doubleValue() <= 23.0d ? "通风" : "已开";
        }

        private Companion() {
        }
    }

    public VehicleStatus() {
        this((Integer) null, (Integer) null, (Long) null, (Long) null, (Long) null, (String) null, (VehicleInfoBasic) null, (VehicleInfoPeriod) null, (VehicleInfoAC) null, (VehicleInfoDoor) null, (VehicleInfoLock) null, (VehicleInfoSimulation) null, (VehicleInfoHVBattery) null, (VehicleInfoWarning) null, (VehicleInfoWindow) null, (VehicleInfoSeat) null, (VehicleInfoSteeringWheel) null, (VehicleInfoPowertrain) null, (VehicleInfoCharge) null, 524287, (AbstractC0916l5) null);
    }

    public static /* synthetic */ VehicleStatus copy$default(VehicleStatus vehicleStatus, Integer num, Integer num2, Long l, Long l2, Long l3, String str, VehicleInfoBasic vehicleInfoBasic, VehicleInfoPeriod vehicleInfoPeriod, VehicleInfoAC vehicleInfoAC, VehicleInfoDoor vehicleInfoDoor, VehicleInfoLock vehicleInfoLock, VehicleInfoSimulation vehicleInfoSimulation, VehicleInfoHVBattery vehicleInfoHVBattery, VehicleInfoWarning vehicleInfoWarning, VehicleInfoWindow vehicleInfoWindow, VehicleInfoSeat vehicleInfoSeat, VehicleInfoSteeringWheel vehicleInfoSteeringWheel, VehicleInfoPowertrain vehicleInfoPowertrain, VehicleInfoCharge vehicleInfoCharge, int i, Object obj) {
        VehicleInfoCharge vehicleInfoCharge2;
        VehicleInfoPowertrain vehicleInfoPowertrain2;
        Integer num3 = (i & 1) != 0 ? vehicleStatus.isOnLine : num;
        Integer num4 = (i & 2) != 0 ? vehicleStatus.isConnected : num2;
        Long l4 = (i & 4) != 0 ? vehicleStatus.onLineTime : l;
        Long l5 = (i & 8) != 0 ? vehicleStatus.offLineTime : l2;
        Long l6 = (i & 16) != 0 ? vehicleStatus.updateTime : l3;
        String str2 = (i & 32) != 0 ? vehicleStatus.isConnectedUpdateTime : str;
        VehicleInfoBasic vehicleInfoBasic2 = (i & 64) != 0 ? vehicleStatus.basic : vehicleInfoBasic;
        VehicleInfoPeriod vehicleInfoPeriod2 = (i & 128) != 0 ? vehicleStatus.period : vehicleInfoPeriod;
        VehicleInfoAC vehicleInfoAC2 = (i & 256) != 0 ? vehicleStatus.ac : vehicleInfoAC;
        VehicleInfoDoor vehicleInfoDoor2 = (i & 512) != 0 ? vehicleStatus.door : vehicleInfoDoor;
        VehicleInfoLock vehicleInfoLock2 = (i & 1024) != 0 ? vehicleStatus.lock : vehicleInfoLock;
        VehicleInfoSimulation vehicleInfoSimulation2 = (i & NewHope.SENDB_BYTES) != 0 ? vehicleStatus.simulation : vehicleInfoSimulation;
        VehicleInfoHVBattery vehicleInfoHVBattery2 = (i & 4096) != 0 ? vehicleStatus.hvBattery : vehicleInfoHVBattery;
        VehicleInfoWarning vehicleInfoWarning2 = (i & 8192) != 0 ? vehicleStatus.warning : vehicleInfoWarning;
        Integer num5 = num3;
        VehicleInfoWindow vehicleInfoWindow2 = (i & 16384) != 0 ? vehicleStatus.window : vehicleInfoWindow;
        VehicleInfoSeat vehicleInfoSeat2 = (i & 32768) != 0 ? vehicleStatus.seat : vehicleInfoSeat;
        VehicleInfoSteeringWheel vehicleInfoSteeringWheel2 = (i & 65536) != 0 ? vehicleStatus.steeringWheel : vehicleInfoSteeringWheel;
        VehicleInfoPowertrain vehicleInfoPowertrain3 = (i & 131072) != 0 ? vehicleStatus.powertrain : vehicleInfoPowertrain;
        if ((i & 262144) != 0) {
            vehicleInfoPowertrain2 = vehicleInfoPowertrain3;
            vehicleInfoCharge2 = vehicleStatus.imcuCharge;
        } else {
            vehicleInfoCharge2 = vehicleInfoCharge;
            vehicleInfoPowertrain2 = vehicleInfoPowertrain3;
        }
        return vehicleStatus.copy(num5, num4, l4, l5, l6, str2, vehicleInfoBasic2, vehicleInfoPeriod2, vehicleInfoAC2, vehicleInfoDoor2, vehicleInfoLock2, vehicleInfoSimulation2, vehicleInfoHVBattery2, vehicleInfoWarning2, vehicleInfoWindow2, vehicleInfoSeat2, vehicleInfoSteeringWheel2, vehicleInfoPowertrain2, vehicleInfoCharge2);
    }

    public static final /* synthetic */ void write$Self$app_release(VehicleStatus vehicleStatus, I2 i2, SerialDescriptor serialDescriptor) {
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.isOnLine != null) {
            i2.I0l0o(serialDescriptor, 0, C1573xh.I00, vehicleStatus.isOnLine);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.isConnected != null) {
            i2.I0l0o(serialDescriptor, 1, C1573xh.I00, vehicleStatus.isConnected);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.onLineTime != null) {
            i2.I0l0o(serialDescriptor, 2, C0147Km.I00, vehicleStatus.onLineTime);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.offLineTime != null) {
            i2.I0l0o(serialDescriptor, 3, C0147Km.I00, vehicleStatus.offLineTime);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.updateTime != null) {
            i2.I0l0o(serialDescriptor, 4, C0147Km.I00, vehicleStatus.updateTime);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.isConnectedUpdateTime != null) {
            i2.I0l0o(serialDescriptor, 5, C1558xF.I00, vehicleStatus.isConnectedUpdateTime);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.basic != null) {
            i2.I0l0o(serialDescriptor, 6, VehicleInfoBasic$$serializer.INSTANCE, vehicleStatus.basic);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.period != null) {
            i2.I0l0o(serialDescriptor, 7, VehicleInfoPeriod$$serializer.INSTANCE, vehicleStatus.period);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.ac != null) {
            i2.I0l0o(serialDescriptor, 8, VehicleInfoAC$$serializer.INSTANCE, vehicleStatus.ac);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.door != null) {
            i2.I0l0o(serialDescriptor, 9, VehicleInfoDoor$$serializer.INSTANCE, vehicleStatus.door);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.lock != null) {
            i2.I0l0o(serialDescriptor, 10, VehicleInfoLock$$serializer.INSTANCE, vehicleStatus.lock);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.simulation != null) {
            i2.I0l0o(serialDescriptor, 11, VehicleInfoSimulation$$serializer.INSTANCE, vehicleStatus.simulation);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.hvBattery != null) {
            i2.I0l0o(serialDescriptor, 12, VehicleInfoHVBattery$$serializer.INSTANCE, vehicleStatus.hvBattery);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.warning != null) {
            i2.I0l0o(serialDescriptor, 13, VehicleInfoWarning$$serializer.INSTANCE, vehicleStatus.warning);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.window != null) {
            i2.I0l0o(serialDescriptor, 14, VehicleInfoWindow$$serializer.INSTANCE, vehicleStatus.window);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.seat != null) {
            i2.I0l0o(serialDescriptor, 15, VehicleInfoSeat$$serializer.INSTANCE, vehicleStatus.seat);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.steeringWheel != null) {
            i2.I0l0o(serialDescriptor, 16, VehicleInfoSteeringWheel$$serializer.INSTANCE, vehicleStatus.steeringWheel);
        }
        if (i2.I0OooI11(serialDescriptor) || vehicleStatus.powertrain != null) {
            i2.I0l0o(serialDescriptor, 17, VehicleInfoPowertrain$$serializer.INSTANCE, vehicleStatus.powertrain);
        }
        if (!i2.I0OooI11(serialDescriptor) && vehicleStatus.imcuCharge == null) {
            return;
        }
        i2.I0l0o(serialDescriptor, 18, VehicleInfoCharge$$serializer.INSTANCE, vehicleStatus.imcuCharge);
    }

    public final Integer component1() {
        return this.isOnLine;
    }

    public final VehicleInfoDoor component10() {
        return this.door;
    }

    public final VehicleInfoLock component11() {
        return this.lock;
    }

    public final VehicleInfoSimulation component12() {
        return this.simulation;
    }

    public final VehicleInfoHVBattery component13() {
        return this.hvBattery;
    }

    public final VehicleInfoWarning component14() {
        return this.warning;
    }

    public final VehicleInfoWindow component15() {
        return this.window;
    }

    public final VehicleInfoSeat component16() {
        return this.seat;
    }

    public final VehicleInfoSteeringWheel component17() {
        return this.steeringWheel;
    }

    public final VehicleInfoPowertrain component18() {
        return this.powertrain;
    }

    public final VehicleInfoCharge component19() {
        return this.imcuCharge;
    }

    public final Integer component2() {
        return this.isConnected;
    }

    public final Long component3() {
        return this.onLineTime;
    }

    public final Long component4() {
        return this.offLineTime;
    }

    public final Long component5() {
        return this.updateTime;
    }

    public final String component6() {
        return this.isConnectedUpdateTime;
    }

    public final VehicleInfoBasic component7() {
        return this.basic;
    }

    public final VehicleInfoPeriod component8() {
        return this.period;
    }

    public final VehicleInfoAC component9() {
        return this.ac;
    }

    public final VehicleStatus copy(Integer num, Integer num2, Long l, Long l2, Long l3, String str, VehicleInfoBasic vehicleInfoBasic, VehicleInfoPeriod vehicleInfoPeriod, VehicleInfoAC vehicleInfoAC, VehicleInfoDoor vehicleInfoDoor, VehicleInfoLock vehicleInfoLock, VehicleInfoSimulation vehicleInfoSimulation, VehicleInfoHVBattery vehicleInfoHVBattery, VehicleInfoWarning vehicleInfoWarning, VehicleInfoWindow vehicleInfoWindow, VehicleInfoSeat vehicleInfoSeat, VehicleInfoSteeringWheel vehicleInfoSteeringWheel, VehicleInfoPowertrain vehicleInfoPowertrain, VehicleInfoCharge vehicleInfoCharge) {
        return new VehicleStatus(num, num2, l, l2, l3, str, vehicleInfoBasic, vehicleInfoPeriod, vehicleInfoAC, vehicleInfoDoor, vehicleInfoLock, vehicleInfoSimulation, vehicleInfoHVBattery, vehicleInfoWarning, vehicleInfoWindow, vehicleInfoSeat, vehicleInfoSteeringWheel, vehicleInfoPowertrain, vehicleInfoCharge);
    }

    public boolean equals(Object obj) {
        if (this == obj) {
            return true;
        }
        if (!(obj instanceof VehicleStatus)) {
            return false;
        }
        VehicleStatus vehicleStatus = (VehicleStatus) obj;
        return AbstractC0280Uh.I00oOIl(this.isOnLine, vehicleStatus.isOnLine) && AbstractC0280Uh.I00oOIl(this.isConnected, vehicleStatus.isConnected) && AbstractC0280Uh.I00oOIl(this.onLineTime, vehicleStatus.onLineTime) && AbstractC0280Uh.I00oOIl(this.offLineTime, vehicleStatus.offLineTime) && AbstractC0280Uh.I00oOIl(this.updateTime, vehicleStatus.updateTime) && AbstractC0280Uh.I00oOIl(this.isConnectedUpdateTime, vehicleStatus.isConnectedUpdateTime) && AbstractC0280Uh.I00oOIl(this.basic, vehicleStatus.basic) && AbstractC0280Uh.I00oOIl(this.period, vehicleStatus.period) && AbstractC0280Uh.I00oOIl(this.ac, vehicleStatus.ac) && AbstractC0280Uh.I00oOIl(this.door, vehicleStatus.door) && AbstractC0280Uh.I00oOIl(this.lock, vehicleStatus.lock) && AbstractC0280Uh.I00oOIl(this.simulation, vehicleStatus.simulation) && AbstractC0280Uh.I00oOIl(this.hvBattery, vehicleStatus.hvBattery) && AbstractC0280Uh.I00oOIl(this.warning, vehicleStatus.warning) && AbstractC0280Uh.I00oOIl(this.window, vehicleStatus.window) && AbstractC0280Uh.I00oOIl(this.seat, vehicleStatus.seat) && AbstractC0280Uh.I00oOIl(this.steeringWheel, vehicleStatus.steeringWheel) && AbstractC0280Uh.I00oOIl(this.powertrain, vehicleStatus.powertrain) && AbstractC0280Uh.I00oOIl(this.imcuCharge, vehicleStatus.imcuCharge);
    }

    public final VehicleInfoAC getAc() {
        return this.ac;
    }

    public final boolean getAnyDoorOpen() {
        VehicleInfoDoor vehicleInfoDoor = this.door;
        Integer frontLeftDoorStatus = vehicleInfoDoor != null ? vehicleInfoDoor.getFrontLeftDoorStatus() : null;
        VehicleInfoDoor vehicleInfoDoor2 = this.door;
        Integer frontRightDoorStatus = vehicleInfoDoor2 != null ? vehicleInfoDoor2.getFrontRightDoorStatus() : null;
        VehicleInfoDoor vehicleInfoDoor3 = this.door;
        Integer rearLeftDoorOpenStatus = vehicleInfoDoor3 != null ? vehicleInfoDoor3.getRearLeftDoorOpenStatus() : null;
        VehicleInfoDoor vehicleInfoDoor4 = this.door;
        Integer rearRightDoorOpenStatus = vehicleInfoDoor4 != null ? vehicleInfoDoor4.getRearRightDoorOpenStatus() : null;
        VehicleInfoDoor vehicleInfoDoor5 = this.door;
        Integer trunkOpenStatus = vehicleInfoDoor5 != null ? vehicleInfoDoor5.getTrunkOpenStatus() : null;
        VehicleInfoDoor vehicleInfoDoor6 = this.door;
        ArrayList arrayListI1llOo = ll0.I1llOo(new Integer[]{frontLeftDoorStatus, frontRightDoorStatus, rearLeftDoorOpenStatus, rearRightDoorOpenStatus, trunkOpenStatus, vehicleInfoDoor6 != null ? vehicleInfoDoor6.getBonnetOpenStatus() : null});
        if (!arrayListI1llOo.isEmpty()) {
            int size = arrayListI1llOo.size();
            int i = 0;
            while (i < size) {
                Object obj = arrayListI1llOo.get(i);
                i++;
                if (((Number) obj).intValue() != 0) {
                    return true;
                }
            }
        }
        return false;
    }

    public final VehicleInfoBasic getBasic() {
        return this.basic;
    }

    public final Double getChargePowerKw() {
        Double bmsPackCrnt;
        Double bmsPackVol;
        VehicleInfoPeriod vehicleInfoPeriod = this.period;
        if (vehicleInfoPeriod != null && (bmsPackCrnt = vehicleInfoPeriod.getBmsPackCrnt()) != null) {
            double dDoubleValue = bmsPackCrnt.doubleValue();
            VehicleInfoPeriod vehicleInfoPeriod2 = this.period;
            if (vehicleInfoPeriod2 != null && (bmsPackVol = vehicleInfoPeriod2.getBmsPackVol()) != null) {
                return Double.valueOf(Math.abs((bmsPackVol.doubleValue() * dDoubleValue) / 1000.0d));
            }
        }
        return null;
    }

    public final String getChargeStatusText() {
        Companion companion = Companion;
        VehicleInfoHVBattery vehicleInfoHVBattery = this.hvBattery;
        return companion.chargeStatusLabel(vehicleInfoHVBattery != null ? vehicleInfoHVBattery.getBmsChargeStatus() : null);
    }

    public final Double getCloudElecConsumePer100Km() {
        VehicleInfoPeriod vehicleInfoPeriod = this.period;
        Object obj = null;
        Double elecConsumePer100Km = vehicleInfoPeriod != null ? vehicleInfoPeriod.getElecConsumePer100Km() : null;
        VehicleInfoPeriod vehicleInfoPeriod2 = this.period;
        Double elecConsumeRunning = vehicleInfoPeriod2 != null ? vehicleInfoPeriod2.getElecConsumeRunning() : null;
        VehicleInfoPeriod vehicleInfoPeriod3 = this.period;
        for (Object obj2 : C0.III(elecConsumePer100Km, elecConsumeRunning, vehicleInfoPeriod3 != null ? vehicleInfoPeriod3.getElecConsumeRunningAlt() : null)) {
            Double d = (Double) obj2;
            if (d != null && d.doubleValue() > 0.1d && d.doubleValue() < 99.0d) {
                obj = obj2;
                break;
            }
        }
        return (Double) obj;
    }

    public final VehicleInfoDoor getDoor() {
        return this.door;
    }

    public final Integer getElecRangeKm() {
        Double imcuVehElecRng;
        VehicleInfoPeriod vehicleInfoPeriod = this.period;
        if (vehicleInfoPeriod == null || (imcuVehElecRng = vehicleInfoPeriod.getImcuVehElecRng()) == null) {
            return null;
        }
        return Integer.valueOf(AbstractC0643fo.I11oIl(imcuVehElecRng.doubleValue()));
    }

    public final VehicleInfoHVBattery getHvBattery() {
        return this.hvBattery;
    }

    public final VehicleInfoCharge getImcuCharge() {
        return this.imcuCharge;
    }

    public final Double getInCarTempC() {
        Double acInCarTemperature;
        VehicleInfoPeriod vehicleInfoPeriod = this.period;
        if (vehicleInfoPeriod == null || (acInCarTemperature = vehicleInfoPeriod.getAcInCarTemperature()) == null) {
            return null;
        }
        double dDoubleValue = acInCarTemperature.doubleValue();
        if (dDoubleValue == -1.0d || dDoubleValue == 254.0d || dDoubleValue == 255.0d) {
            return null;
        }
        return acInCarTemperature;
    }

    public final Long getLatestVehicleReportTimeMs() {
        Comparable comparable;
        VehicleInfoPeriod vehicleInfoPeriod = this.period;
        Long eventTime = vehicleInfoPeriod != null ? vehicleInfoPeriod.getEventTime() : null;
        Long l = this.updateTime;
        VehicleInfoBasic vehicleInfoBasic = this.basic;
        Long eventTime2 = vehicleInfoBasic != null ? vehicleInfoBasic.getEventTime() : null;
        VehicleInfoLock vehicleInfoLock = this.lock;
        ArrayList arrayListI1llOo = ll0.I1llOo(new Long[]{eventTime, l, eventTime2, vehicleInfoLock != null ? vehicleInfoLock.getEventTime() : null});
        ArrayList arrayList = new ArrayList();
        int size = arrayListI1llOo.size();
        int i = 0;
        while (i < size) {
            Object obj = arrayListI1llOo.get(i);
            i++;
            if (((Number) obj).longValue() > 0) {
                arrayList.add(obj);
            }
        }
        Iterator it = arrayList.iterator();
        if (it.hasNext()) {
            comparable = (Comparable) it.next();
            while (it.hasNext()) {
                Comparable comparable2 = (Comparable) it.next();
                if (comparable.compareTo(comparable2) < 0) {
                    comparable = comparable2;
                }
            }
        } else {
            comparable = null;
        }
        Long l2 = (Long) comparable;
        if (l2 == null) {
            return null;
        }
        long jLongValue = l2.longValue();
        return jLongValue < 10000000000L ? Long.valueOf(jLongValue * 1000) : l2;
    }

    public final VehicleInfoLock getLock() {
        return this.lock;
    }

    public final Long getOdoKm() {
        Double vehOdo;
        VehicleInfoPeriod vehicleInfoPeriod = this.period;
        if (vehicleInfoPeriod != null && (vehOdo = vehicleInfoPeriod.getVehOdo()) != null) {
            if (vehOdo.doubleValue() < 0.0d) {
                vehOdo = null;
            }
            if (vehOdo != null) {
                return Long.valueOf(AbstractC0643fo.I11oIl(vehOdo.doubleValue()));
            }
        }
        return null;
    }

    public final Long getOffLineTime() {
        return this.offLineTime;
    }

    public final Long getOnLineTime() {
        return this.onLineTime;
    }

    public final Double getOutsideTempC() {
        Double outsideCarTemperature;
        VehicleInfoPeriod vehicleInfoPeriod = this.period;
        if (vehicleInfoPeriod == null || (outsideCarTemperature = vehicleInfoPeriod.getOutsideCarTemperature()) == null) {
            return null;
        }
        double dDoubleValue = outsideCarTemperature.doubleValue();
        if (dDoubleValue == -1.0d || dDoubleValue == 254.0d || dDoubleValue == 255.0d) {
            return null;
        }
        return outsideCarTemperature;
    }

    public final VehicleInfoPeriod getPeriod() {
        return this.period;
    }

    public final VehicleInfoPowertrain getPowertrain() {
        return this.powertrain;
    }

    public final VehicleInfoSeat getSeat() {
        return this.seat;
    }

    public final VehicleInfoSimulation getSimulation() {
        return this.simulation;
    }

    public final Integer getSocPercent() {
        Double bmsPackSoc;
        VehicleInfoPeriod vehicleInfoPeriod = this.period;
        if (vehicleInfoPeriod == null || (bmsPackSoc = vehicleInfoPeriod.getBmsPackSocDsp()) == null) {
            VehicleInfoPeriod vehicleInfoPeriod2 = this.period;
            bmsPackSoc = vehicleInfoPeriod2 != null ? vehicleInfoPeriod2.getBmsPackSoc() : null;
        }
        if (bmsPackSoc != null) {
            return Integer.valueOf(AbstractC0643fo.I11oIl(bmsPackSoc.doubleValue()));
        }
        return null;
    }

    public final VehicleInfoSteeringWheel getSteeringWheel() {
        return this.steeringWheel;
    }

    public final Long getUpdateTime() {
        return this.updateTime;
    }

    public final VehicleInfoWarning getWarning() {
        return this.warning;
    }

    public final VehicleInfoWindow getWindow() {
        return this.window;
    }

    public int hashCode() {
        Integer num = this.isOnLine;
        int iHashCode = (num == null ? 0 : num.hashCode()) * 31;
        Integer num2 = this.isConnected;
        int iHashCode2 = (iHashCode + (num2 == null ? 0 : num2.hashCode())) * 31;
        Long l = this.onLineTime;
        int iHashCode3 = (iHashCode2 + (l == null ? 0 : l.hashCode())) * 31;
        Long l2 = this.offLineTime;
        int iHashCode4 = (iHashCode3 + (l2 == null ? 0 : l2.hashCode())) * 31;
        Long l3 = this.updateTime;
        int iHashCode5 = (iHashCode4 + (l3 == null ? 0 : l3.hashCode())) * 31;
        String str = this.isConnectedUpdateTime;
        int iHashCode6 = (iHashCode5 + (str == null ? 0 : str.hashCode())) * 31;
        VehicleInfoBasic vehicleInfoBasic = this.basic;
        int iHashCode7 = (iHashCode6 + (vehicleInfoBasic == null ? 0 : vehicleInfoBasic.hashCode())) * 31;
        VehicleInfoPeriod vehicleInfoPeriod = this.period;
        int iHashCode8 = (iHashCode7 + (vehicleInfoPeriod == null ? 0 : vehicleInfoPeriod.hashCode())) * 31;
        VehicleInfoAC vehicleInfoAC = this.ac;
        int iHashCode9 = (iHashCode8 + (vehicleInfoAC == null ? 0 : vehicleInfoAC.hashCode())) * 31;
        VehicleInfoDoor vehicleInfoDoor = this.door;
        int iHashCode10 = (iHashCode9 + (vehicleInfoDoor == null ? 0 : vehicleInfoDoor.hashCode())) * 31;
        VehicleInfoLock vehicleInfoLock = this.lock;
        int iHashCode11 = (iHashCode10 + (vehicleInfoLock == null ? 0 : vehicleInfoLock.hashCode())) * 31;
        VehicleInfoSimulation vehicleInfoSimulation = this.simulation;
        int iHashCode12 = (iHashCode11 + (vehicleInfoSimulation == null ? 0 : vehicleInfoSimulation.hashCode())) * 31;
        VehicleInfoHVBattery vehicleInfoHVBattery = this.hvBattery;
        int iHashCode13 = (iHashCode12 + (vehicleInfoHVBattery == null ? 0 : vehicleInfoHVBattery.hashCode())) * 31;
        VehicleInfoWarning vehicleInfoWarning = this.warning;
        int iHashCode14 = (iHashCode13 + (vehicleInfoWarning == null ? 0 : vehicleInfoWarning.hashCode())) * 31;
        VehicleInfoWindow vehicleInfoWindow = this.window;
        int iHashCode15 = (iHashCode14 + (vehicleInfoWindow == null ? 0 : vehicleInfoWindow.hashCode())) * 31;
        VehicleInfoSeat vehicleInfoSeat = this.seat;
        int iHashCode16 = (iHashCode15 + (vehicleInfoSeat == null ? 0 : vehicleInfoSeat.hashCode())) * 31;
        VehicleInfoSteeringWheel vehicleInfoSteeringWheel = this.steeringWheel;
        int iHashCode17 = (iHashCode16 + (vehicleInfoSteeringWheel == null ? 0 : vehicleInfoSteeringWheel.hashCode())) * 31;
        VehicleInfoPowertrain vehicleInfoPowertrain = this.powertrain;
        int iHashCode18 = (iHashCode17 + (vehicleInfoPowertrain == null ? 0 : vehicleInfoPowertrain.hashCode())) * 31;
        VehicleInfoCharge vehicleInfoCharge = this.imcuCharge;
        return iHashCode18 + (vehicleInfoCharge != null ? vehicleInfoCharge.hashCode() : 0);
    }

    public final boolean isAcRunning() {
        Integer acStatus;
        VehicleInfoAC vehicleInfoAC = this.ac;
        return ((vehicleInfoAC == null || (acStatus = vehicleInfoAC.getAcStatus()) == null) ? 0 : acStatus.intValue()) != 0;
    }

    public final boolean isCharging() {
        Set setI0l0o = AbstractC1288rw.I0l0o(1, 10, 12);
        VehicleInfoHVBattery vehicleInfoHVBattery = this.hvBattery;
        return B0.IIO10(setI0l0o, vehicleInfoHVBattery != null ? vehicleInfoHVBattery.getBmsChargeStatus() : null);
    }

    public final Integer isConnected() {
        return this.isConnected;
    }

    public final String isConnectedUpdateTime() {
        return this.isConnectedUpdateTime;
    }

    public final boolean isDischarging() {
        Integer bmsChargeStatus;
        VehicleInfoHVBattery vehicleInfoHVBattery = this.hvBattery;
        return (vehicleInfoHVBattery == null || (bmsChargeStatus = vehicleInfoHVBattery.getBmsChargeStatus()) == null || bmsChargeStatus.intValue() != 13) ? false : true;
    }

    public final Boolean isLocked() {
        VehicleInfoLock vehicleInfoLock = this.lock;
        Integer vehLockingState = vehicleInfoLock != null ? vehicleInfoLock.getVehLockingState() : null;
        if ((vehLockingState != null && vehLockingState.intValue() == 2) || ((vehLockingState != null && vehLockingState.intValue() == 3) || (vehLockingState != null && vehLockingState.intValue() == 4))) {
            return Boolean.TRUE;
        }
        if ((vehLockingState != null && vehLockingState.intValue() == 0) || (vehLockingState != null && vehLockingState.intValue() == 1)) {
            return Boolean.FALSE;
        }
        return null;
    }

    public final Integer isOnLine() {
        return this.isOnLine;
    }

    public final boolean isRearDefrostOn() {
        Integer htdRrWndState;
        VehicleInfoAC vehicleInfoAC = this.ac;
        return (vehicleInfoAC == null || (htdRrWndState = vehicleInfoAC.getHtdRrWndState()) == null || htdRrWndState.intValue() != 1) ? false : true;
    }

    public final boolean isVehicleOnline() {
        Integer num;
        Integer num2 = this.isOnLine;
        if (num2 != null && num2.intValue() == 1) {
            return true;
        }
        Integer num3 = this.isOnLine;
        if (num3 != null && num3.intValue() == 0) {
            return false;
        }
        Long l = this.offLineTime;
        return (l == null || this.onLineTime == null || l.longValue() <= this.onLineTime.longValue()) && (num = this.isConnected) != null && num.intValue() == 1;
    }

    public String toString() {
        return "VehicleStatus(isOnLine=" + this.isOnLine + ", isConnected=" + this.isConnected + ", onLineTime=" + this.onLineTime + ", offLineTime=" + this.offLineTime + ", updateTime=" + this.updateTime + ", isConnectedUpdateTime=" + this.isConnectedUpdateTime + ", basic=" + this.basic + ", period=" + this.period + ", ac=" + this.ac + ", door=" + this.door + ", lock=" + this.lock + ", simulation=" + this.simulation + ", hvBattery=" + this.hvBattery + ", warning=" + this.warning + ", window=" + this.window + ", seat=" + this.seat + ", steeringWheel=" + this.steeringWheel + ", powertrain=" + this.powertrain + ", imcuCharge=" + this.imcuCharge + ")";
    }

    public /* synthetic */ VehicleStatus(int i, Integer num, Integer num2, Long l, Long l2, Long l3, String str, VehicleInfoBasic vehicleInfoBasic, VehicleInfoPeriod vehicleInfoPeriod, VehicleInfoAC vehicleInfoAC, VehicleInfoDoor vehicleInfoDoor, VehicleInfoLock vehicleInfoLock, VehicleInfoSimulation vehicleInfoSimulation, VehicleInfoHVBattery vehicleInfoHVBattery, VehicleInfoWarning vehicleInfoWarning, VehicleInfoWindow vehicleInfoWindow, VehicleInfoSeat vehicleInfoSeat, VehicleInfoSteeringWheel vehicleInfoSteeringWheel, VehicleInfoPowertrain vehicleInfoPowertrain, VehicleInfoCharge vehicleInfoCharge, IC ic) {
        if ((i & 1) == 0) {
            this.isOnLine = null;
        } else {
            this.isOnLine = num;
        }
        if ((i & 2) == 0) {
            this.isConnected = null;
        } else {
            this.isConnected = num2;
        }
        if ((i & 4) == 0) {
            this.onLineTime = null;
        } else {
            this.onLineTime = l;
        }
        if ((i & 8) == 0) {
            this.offLineTime = null;
        } else {
            this.offLineTime = l2;
        }
        if ((i & 16) == 0) {
            this.updateTime = null;
        } else {
            this.updateTime = l3;
        }
        if ((i & 32) == 0) {
            this.isConnectedUpdateTime = null;
        } else {
            this.isConnectedUpdateTime = str;
        }
        if ((i & 64) == 0) {
            this.basic = null;
        } else {
            this.basic = vehicleInfoBasic;
        }
        if ((i & 128) == 0) {
            this.period = null;
        } else {
            this.period = vehicleInfoPeriod;
        }
        if ((i & 256) == 0) {
            this.ac = null;
        } else {
            this.ac = vehicleInfoAC;
        }
        if ((i & 512) == 0) {
            this.door = null;
        } else {
            this.door = vehicleInfoDoor;
        }
        if ((i & 1024) == 0) {
            this.lock = null;
        } else {
            this.lock = vehicleInfoLock;
        }
        if ((i & NewHope.SENDB_BYTES) == 0) {
            this.simulation = null;
        } else {
            this.simulation = vehicleInfoSimulation;
        }
        if ((i & 4096) == 0) {
            this.hvBattery = null;
        } else {
            this.hvBattery = vehicleInfoHVBattery;
        }
        if ((i & 8192) == 0) {
            this.warning = null;
        } else {
            this.warning = vehicleInfoWarning;
        }
        if ((i & 16384) == 0) {
            this.window = null;
        } else {
            this.window = vehicleInfoWindow;
        }
        if ((32768 & i) == 0) {
            this.seat = null;
        } else {
            this.seat = vehicleInfoSeat;
        }
        if ((65536 & i) == 0) {
            this.steeringWheel = null;
        } else {
            this.steeringWheel = vehicleInfoSteeringWheel;
        }
        if ((131072 & i) == 0) {
            this.powertrain = null;
        } else {
            this.powertrain = vehicleInfoPowertrain;
        }
        if ((i & 262144) == 0) {
            this.imcuCharge = null;
        } else {
            this.imcuCharge = vehicleInfoCharge;
        }
    }

    public VehicleStatus(Integer num, Integer num2, Long l, Long l2, Long l3, String str, VehicleInfoBasic vehicleInfoBasic, VehicleInfoPeriod vehicleInfoPeriod, VehicleInfoAC vehicleInfoAC, VehicleInfoDoor vehicleInfoDoor, VehicleInfoLock vehicleInfoLock, VehicleInfoSimulation vehicleInfoSimulation, VehicleInfoHVBattery vehicleInfoHVBattery, VehicleInfoWarning vehicleInfoWarning, VehicleInfoWindow vehicleInfoWindow, VehicleInfoSeat vehicleInfoSeat, VehicleInfoSteeringWheel vehicleInfoSteeringWheel, VehicleInfoPowertrain vehicleInfoPowertrain, VehicleInfoCharge vehicleInfoCharge) {
        this.isOnLine = num;
        this.isConnected = num2;
        this.onLineTime = l;
        this.offLineTime = l2;
        this.updateTime = l3;
        this.isConnectedUpdateTime = str;
        this.basic = vehicleInfoBasic;
        this.period = vehicleInfoPeriod;
        this.ac = vehicleInfoAC;
        this.door = vehicleInfoDoor;
        this.lock = vehicleInfoLock;
        this.simulation = vehicleInfoSimulation;
        this.hvBattery = vehicleInfoHVBattery;
        this.warning = vehicleInfoWarning;
        this.window = vehicleInfoWindow;
        this.seat = vehicleInfoSeat;
        this.steeringWheel = vehicleInfoSteeringWheel;
        this.powertrain = vehicleInfoPowertrain;
        this.imcuCharge = vehicleInfoCharge;
    }

    public static /* synthetic */ void getAc$annotations() {
    }

    public static /* synthetic */ void getBasic$annotations() {
    }

    public static /* synthetic */ void getDoor$annotations() {
    }

    public static /* synthetic */ void getHvBattery$annotations() {
    }

    public static /* synthetic */ void getImcuCharge$annotations() {
    }

    public static /* synthetic */ void getLock$annotations() {
    }

    public static /* synthetic */ void getOffLineTime$annotations() {
    }

    public static /* synthetic */ void getOnLineTime$annotations() {
    }

    public static /* synthetic */ void getPeriod$annotations() {
    }

    public static /* synthetic */ void getPowertrain$annotations() {
    }

    public static /* synthetic */ void getSeat$annotations() {
    }

    public static /* synthetic */ void getSimulation$annotations() {
    }

    public static /* synthetic */ void getSteeringWheel$annotations() {
    }

    public static /* synthetic */ void getUpdateTime$annotations() {
    }

    public static /* synthetic */ void getWarning$annotations() {
    }

    public static /* synthetic */ void getWindow$annotations() {
    }

    public static /* synthetic */ void isConnected$annotations() {
    }

    public static /* synthetic */ void isConnectedUpdateTime$annotations() {
    }

    public static /* synthetic */ void isOnLine$annotations() {
    }

    public /* synthetic */ VehicleStatus(Integer num, Integer num2, Long l, Long l2, Long l3, String str, VehicleInfoBasic vehicleInfoBasic, VehicleInfoPeriod vehicleInfoPeriod, VehicleInfoAC vehicleInfoAC, VehicleInfoDoor vehicleInfoDoor, VehicleInfoLock vehicleInfoLock, VehicleInfoSimulation vehicleInfoSimulation, VehicleInfoHVBattery vehicleInfoHVBattery, VehicleInfoWarning vehicleInfoWarning, VehicleInfoWindow vehicleInfoWindow, VehicleInfoSeat vehicleInfoSeat, VehicleInfoSteeringWheel vehicleInfoSteeringWheel, VehicleInfoPowertrain vehicleInfoPowertrain, VehicleInfoCharge vehicleInfoCharge, int i, AbstractC0916l5 abstractC0916l5) {
        this((i & 1) != 0 ? null : num, (i & 2) != 0 ? null : num2, (i & 4) != 0 ? null : l, (i & 8) != 0 ? null : l2, (i & 16) != 0 ? null : l3, (i & 32) != 0 ? null : str, (i & 64) != 0 ? null : vehicleInfoBasic, (i & 128) != 0 ? null : vehicleInfoPeriod, (i & 256) != 0 ? null : vehicleInfoAC, (i & 512) != 0 ? null : vehicleInfoDoor, (i & 1024) != 0 ? null : vehicleInfoLock, (i & NewHope.SENDB_BYTES) != 0 ? null : vehicleInfoSimulation, (i & 4096) != 0 ? null : vehicleInfoHVBattery, (i & 8192) != 0 ? null : vehicleInfoWarning, (i & 16384) != 0 ? null : vehicleInfoWindow, (i & 32768) != 0 ? null : vehicleInfoSeat, (i & 65536) != 0 ? null : vehicleInfoSteeringWheel, (i & 131072) != 0 ? null : vehicleInfoPowertrain, (i & 262144) != 0 ? null : vehicleInfoCharge);
    }
}
