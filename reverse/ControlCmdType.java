package com.uaes.key.bean;

import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\classes38.dex */
public class ControlCmdType {
    public static final byte ALARM = 3;
    public static final String APP_BLE_DISCONNECT = "APP_BLE_DISCONNECT";
    public static final String APP_ISSUE_RTC_CLOCK = "APP_ISSUE_RTC_CLOCK";
    public static final String APP_MOVE = "APP_MOVE";
    public static final String APP_OFFLINE = "APP_OFFLINE";
    public static final String APP_ONLINE = "APP_ONLINE";
    public static final String APP_REQUEST_VEHICLE_RANDOM = "APP_REQUEST_VEHICLE_RANDOM";
    public static final String APP_SESSION_KEY_LOSS = "APP_SESSION_KEY_LOSS";
    public static final String APP_SIGNAL_REDUCE = "APP_SIGNAL_REDUCE";
    public static final String APP_STOP_MOVE = "APP_STOP_MOVE";
    public static final String BLE_STABILITY_TEST_START = "BLE_STABILITY_TEST_START";
    public static final String BLE_STABILITY_TEST_STOP = "BLE_STABILITY_TEST_STOP";
    public static final String CAR_DOOR_LOCK = "CAR_DOOR_LOCK";
    public static final String CAR_DOOR_UNLOCK = "CAR_DOOR_UNLOCK";
    public static final String CAR_ENGINE_STATUS = "CAR_ENGINE_STATUS";
    public static final String CAR_LAST_CMD_STATUS = "CAR_LAST_CMD_STATUS";
    public static final String CAR_LOCK_STATUS = "CAR_LOCK_STATUS";
    public static final String CAR_SEARCH = "CAR_SEARCH";
    public static final String CAR_TRUNK_LOCK = "CAR_TRUNK_LOCK";
    public static final String CAR_TRUNK_UNLOCK = "CAR_TRUNK_UNLOCK";
    public static final String CAR_WINDOW_STATUS = "CAR_WINDOW_STATUS";
    public static final byte ENGINE_START = 4;
    public static final byte GENERAL = 5;
    public static final byte LOCK = 1;
    public static final byte TRUNK = 2;
    public static final String VEHICLE_APDU_EXECUTION_RESULT = "VEHICLE_APDU_EXECUTION_RESULT";
    public static final String VEHICLE_CONTROL_EXECUTION_RESULT_DATA = "VEHICLE_CONTROL_EXECUTION_RESULT_DATA";
    public static final String VEHICLE_SAFETY_ALERT_TO_ACTIVATE_APP_NOTIFICATION = "VEHICLE_SAFETY_ALERT_TO_ACTIVATE_APP_NOTIFICATION";
    public static final String VEHICLE_STATUS_CHANGE = "VEHICLE_STATUS_CHANGE";
    public static final String VEHICLE_STATUS_FEEDBACK = "VEHICLE_STATUS_FEEDBACK";

    @Retention(RetentionPolicy.RUNTIME)
    public @interface TYPE {
    }
}
