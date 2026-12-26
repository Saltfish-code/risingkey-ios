package com.fanzi.ble;

import android.companion.AssociationInfo;
import android.companion.CompanionDeviceService;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class KeyCompanionService extends CompanionDeviceService {
    @Override // android.companion.CompanionDeviceService
    public void onDeviceAppeared(AssociationInfo associationInfo) {
        if (associationInfo == null) {
            return;
        }
        ForegroundReconnect.companionAppeared(this, associationInfo.getId());
    }

    @Override // android.companion.CompanionDeviceService
    public void onDeviceDisappeared(AssociationInfo associationInfo) {
        CompanionKeyAssociation.trace("companion_disappeared");
    }
}
