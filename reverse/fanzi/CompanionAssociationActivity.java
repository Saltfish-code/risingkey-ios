package com.fanzi.ble;

import android.app.Activity;
import android.companion.AssociationInfo;
import android.companion.AssociationRequest;
import android.companion.CompanionDeviceManager;
import android.content.Context;
import android.content.Intent;
import android.content.IntentSender;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;
import java.lang.ref.WeakReference;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class CompanionAssociationActivity extends Activity {
    private static final int CHOOSE = 1;
    private static WeakReference<CompanionAssociationActivity> active = new WeakReference<>(null);
    private static IntentSender waitingSender;
    private static String waitingToken;
    private String authenticatedAddress;
    private boolean chooserLaunched;
    private String failureMessage;
    private String identityHash;
    private boolean started;
    private String token;
    private String vin;

    @Override // android.app.Activity
    protected void onCreate(Bundle bundle) {
        super.onCreate(bundle);
        this.token = getIntent().getStringExtra("request_token");
        this.identityHash = getIntent().getStringExtra("identity_hash");
        this.vin = getIntent().getStringExtra("vehicle_vin");
        this.failureMessage = bundle == null ? null : bundle.getString("failure_message");
        if (this.failureMessage != null) {
            active = new WeakReference<>(this);
            showFailure(this.failureMessage);
            return;
        }
        if (!CompanionKeyAssociation.current(this, this.token, this.identityHash)) {
            finish();
            return;
        }
        active = new WeakReference<>(this);
        this.started = bundle != null && bundle.getBoolean("started", false);
        this.chooserLaunched = bundle != null && bundle.getBoolean("chooser_launched", false);
        this.authenticatedAddress = bundle != null ? bundle.getString("authenticated_address") : null;
        TextView textView = new TextView(this);
        textView.setText("正在打开无感钥匙授权…");
        textView.setPadding(32, 64, 32, 32);
        setContentView(textView);
        if (!this.started) {
            begin();
        }
        if (!this.started || this.chooserLaunched || !this.token.equals(waitingToken) || waitingSender == null) {
            if (!this.started || this.chooserLaunched || bundle == null || this.token.equals(waitingToken)) {
                return;
            }
            failed("授权中断，请从车控页重试。");
            return;
        }
        launch(waitingSender);
    }

    private void begin() {
        if (this.started || !CompanionKeyAssociation.current(this, this.token, this.identityHash)) {
            finish();
            return;
        }
        this.authenticatedAddress = ForegroundReconnect.companionAddress(ForegroundReconnect.companionIdentity());
        AssociationRequest associationRequest = CompanionKeyAssociation.associationRequest(this.vin, this.authenticatedAddress);
        if (associationRequest == null) {
            failed("此设备暂不支持无感钥匙后台授权。");
            return;
        }
        if (!CompanionKeyAssociation.bindAddress(this, this.token, this.identityHash, this.authenticatedAddress)) {
            finish();
            return;
        }
        this.started = true;
        final Context applicationContext = getApplicationContext();
        final String str = this.token;
        final String str2 = this.identityHash;
        final String str3 = this.authenticatedAddress;
        waitingToken = this.token;
        waitingSender = null;
        try {
            CompanionKeyAssociation.manager(this).associate(associationRequest, new CompanionDeviceManager.Callback() { // from class: com.fanzi.ble.CompanionAssociationActivity.1
                @Override // android.companion.CompanionDeviceManager.Callback
                public void onAssociationPending(IntentSender intentSender) {
                    if (CompanionKeyAssociation.current(applicationContext, str, str2)) {
                        String unused = CompanionAssociationActivity.waitingToken = str;
                        IntentSender unused2 = CompanionAssociationActivity.waitingSender = intentSender;
                        CompanionAssociationActivity companionAssociationActivity = (CompanionAssociationActivity) CompanionAssociationActivity.active.get();
                        if (companionAssociationActivity != null && str.equals(companionAssociationActivity.token)) {
                            companionAssociationActivity.launch(intentSender);
                        }
                    }
                }

                @Override // android.companion.CompanionDeviceManager.Callback
                public void onAssociationCreated(AssociationInfo associationInfo) {
                    boolean zCreated = CompanionKeyAssociation.created(applicationContext, str, str2, str3, associationInfo);
                    if (!zCreated) {
                        CompanionKeyAssociation.cancel(applicationContext, str);
                    }
                    CompanionAssociationActivity.complete(str, zCreated, zCreated ? "无感钥匙授权成功。" : "钥匙条件已改变，未完成授权。");
                }

                @Override // android.companion.CompanionDeviceManager.Callback
                public void onFailure(CharSequence charSequence) {
                    CompanionKeyAssociation.cancel(applicationContext, str);
                    CompanionKeyAssociation.trace("companion_request_failed");
                    CompanionAssociationActivity.complete(str, false, "未完成无感钥匙授权，请在车辆附近重试。");
                }
            }, new Handler(Looper.getMainLooper()));
        } catch (RuntimeException e) {
            CompanionKeyAssociation.trace("companion_request_failed type=" + e.getClass().getSimpleName());
            failed("暂时无法打开系统授权，可稍后重试。");
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void launch(IntentSender intentSender) {
        if (this.chooserLaunched || isFinishing() || !CompanionKeyAssociation.current(this, this.token, this.identityHash)) {
            return;
        }
        this.chooserLaunched = true;
        try {
            startIntentSenderForResult(intentSender, 1, null, 0, 0, 0);
        } catch (IntentSender.SendIntentException | RuntimeException e) {
            failed("暂时无法打开系统授权，可稍后重试。");
        }
    }

    @Override // android.app.Activity
    protected void onActivityResult(int i, int i2, Intent intent) {
        super.onActivityResult(i, i2, intent);
        boolean z = true;
        if (i != 1) {
            return;
        }
        if (i2 == -1 && intent != null) {
            if (CompanionKeyAssociation.created(this, this.token, this.identityHash, this.authenticatedAddress, (AssociationInfo) intent.getParcelableExtra("android.companion.extra.ASSOCIATION"))) {
                Toast.makeText(this, "无感钥匙授权成功。", 0).show();
                finish();
                return;
            }
        }
        CompanionKeyAssociation.cancel(this, this.token);
        StringBuilder sbAppend = new StringBuilder().append("companion_request_finished result_ok=");
        if (i2 != -1) {
            z = false;
        }
        CompanionKeyAssociation.trace(sbAppend.append(z).toString());
        showFailure("未完成无感钥匙授权，可在车辆附近重试。");
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static void complete(String str, boolean z, String str2) {
        if (str.equals(waitingToken)) {
            waitingToken = null;
            waitingSender = null;
        }
        CompanionAssociationActivity companionAssociationActivity = active.get();
        if (companionAssociationActivity != null && str.equals(companionAssociationActivity.token) && !companionAssociationActivity.isFinishing()) {
            if (!z) {
                companionAssociationActivity.showFailure(str2);
            } else {
                Toast.makeText(companionAssociationActivity, str2, 1).show();
                companionAssociationActivity.finish();
            }
        }
    }

    private void failed(String str) {
        CompanionKeyAssociation.cancel(this, this.token);
        complete(this.token, false, str);
    }

    private void showFailure(String str) {
        this.failureMessage = str;
        LinearLayout linearLayout = new LinearLayout(this);
        linearLayout.setOrientation(1);
        linearLayout.setPadding(32, 64, 32, 32);
        TextView textView = new TextView(this);
        textView.setText(str);
        linearLayout.addView(textView);
        Button button = new Button(this);
        button.setText("重试");
        button.setOnClickListener(new View.OnClickListener() { // from class: com.fanzi.ble.CompanionAssociationActivity.2
            @Override // android.view.View.OnClickListener
            public void onClick(View view) {
                String strCompanionIdentity = ForegroundReconnect.companionIdentity();
                if (strCompanionIdentity != null && CompanionAssociationActivity.this.identityHash.equals(CompanionKeyAssociation.hash(strCompanionIdentity)) && AutoConnectionPreference.isEnabled(CompanionAssociationActivity.this)) {
                    CompanionKeyAssociation.retry(CompanionAssociationActivity.this, strCompanionIdentity, CompanionAssociationActivity.this.vin);
                    CompanionAssociationActivity.this.finish();
                } else {
                    Toast.makeText(CompanionAssociationActivity.this, "钥匙条件已改变，请返回车控页。", 1).show();
                }
            }
        });
        linearLayout.addView(button);
        Button button2 = new Button(this);
        button2.setText("返回");
        button2.setOnClickListener(new View.OnClickListener() { // from class: com.fanzi.ble.CompanionAssociationActivity.3
            @Override // android.view.View.OnClickListener
            public void onClick(View view) {
                CompanionAssociationActivity.this.finish();
            }
        });
        linearLayout.addView(button2);
        setContentView(linearLayout);
    }

    static boolean activeToken(String str) {
        CompanionAssociationActivity companionAssociationActivity = active.get();
        return (companionAssociationActivity == null || companionAssociationActivity.isFinishing() || !str.equals(companionAssociationActivity.token)) ? false : true;
    }

    @Override // android.app.Activity
    protected void onSaveInstanceState(Bundle bundle) {
        bundle.putBoolean("started", this.started);
        bundle.putBoolean("chooser_launched", this.chooserLaunched);
        bundle.putString("authenticated_address", this.authenticatedAddress);
        bundle.putString("failure_message", this.failureMessage);
        super.onSaveInstanceState(bundle);
    }

    @Override // android.app.Activity
    protected void onDestroy() {
        if (isFinishing()) {
            CompanionKeyAssociation.cancel(this, this.token);
            if (this.token != null && this.token.equals(waitingToken)) {
                waitingToken = null;
                waitingSender = null;
            }
        }
        if (active.get() == this) {
            active = new WeakReference<>(null);
        }
        super.onDestroy();
    }
}
