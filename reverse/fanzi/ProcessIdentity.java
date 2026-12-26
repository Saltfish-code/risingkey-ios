package com.fanzi.ble;

import android.app.ActivityManager;
import android.app.Application;
import android.content.Context;
import android.content.pm.ApplicationInfo;
import android.os.Build;
import android.os.Process;
import java.util.List;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class ProcessIdentity {
    private ProcessIdentity() {
    }

    public static boolean isMain(Context context) {
        if (context == null) {
            return false;
        }
        try {
            ApplicationInfo applicationInfo = context.getApplicationInfo();
            List<ActivityManager.RunningAppProcessInfo> runningAppProcesses = null;
            String packageName = applicationInfo == null ? null : applicationInfo.processName;
            if (packageName == null || packageName.length() == 0) {
                packageName = context.getPackageName();
            }
            String processName = Build.VERSION.SDK_INT >= 28 ? Application.getProcessName() : null;
            if (processName == null || processName.length() == 0) {
                ActivityManager activityManager = (ActivityManager) context.getSystemService("activity");
                if (activityManager != null) {
                    runningAppProcesses = activityManager.getRunningAppProcesses();
                }
                if (runningAppProcesses != null) {
                    for (ActivityManager.RunningAppProcessInfo runningAppProcessInfo : runningAppProcesses) {
                        if (runningAppProcessInfo.pid == Process.myPid()) {
                            processName = runningAppProcessInfo.processName;
                            break;
                        }
                    }
                }
            }
            return packageName != null && packageName.equals(processName);
        } catch (LinkageError | RuntimeException e) {
            return false;
        }
    }
}
