package com.fanzi.ble;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.DialogInterface;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.View;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import com.xiaomi.mipush.sdk.Constants;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class KeyDistanceActivity extends Activity {
    private static final int BLUE = -13739917;
    private static final int INK = -14533038;
    private static final int LINE = -2037524;
    private static final int MUTED = -10126456;
    private static final String NOT_CONNECTED = "钥匙未连接，请到车旁连接上钥匙再开始";
    private static final int SURFACE = -1182730;
    private TextView connection;
    private LinearLayout content;
    private KeyDistanceController controller;
    private AlertDialog dialog;
    private LinearLayout footer;
    private String renderedState;
    private boolean resumed;
    private ScrollView scroll;
    private TextView signal;
    private KeyRssiMonitor signalMonitor;
    private static final String[] LEVELS = {"近", "较近", "默认", "较远", "远"};
    private static final String[] WALK = {"车尾停留", "正常离车", "走近车辆"};
    private static final String[] NOTES = {"从车辆已解锁开始，走到车尾停留，观察会不会提前锁车。", "从车辆已解锁开始正常离车，确认自动锁车后再返回。", "保持蓝牙开启，走近主驾车门，观察是否自动解锁。"};
    private final Handler main = new Handler(Looper.getMainLooper());
    private final KeyDistanceGuide guide = new KeyDistanceGuide();
    private final Runnable poll = new Runnable() { // from class: com.fanzi.ble.KeyDistanceActivity.1
        @Override // java.lang.Runnable
        public void run() {
            if (KeyDistanceActivity.this.resumed) {
                KeyDistanceActivity.this.refresh(false);
                KeyDistanceActivity.this.main.postDelayed(this, 1000L);
            }
        }
    };
    private final KeyDistanceController.Listener changed = new KeyDistanceController.Listener() { // from class: com.fanzi.ble.KeyDistanceActivity.2
        @Override // com.fanzi.ble.KeyDistanceController.Listener
        public void changed(KeyDistanceController.State state) {
            KeyDistanceActivity.this.main.post(new Runnable() { // from class: com.fanzi.ble.KeyDistanceActivity.2.1
                @Override // java.lang.Runnable
                public void run() {
                    if (KeyDistanceActivity.this.resumed) {
                        KeyDistanceActivity.this.refresh(false);
                    }
                }
            });
        }
    };

    @Override // android.app.Activity
    protected void onCreate(Bundle bundle) {
        super.onCreate(bundle);
        requestWindowFeature(1);
        Object lastNonConfigurationInstance = getLastNonConfigurationInstance();
        boolean z = lastNonConfigurationInstance instanceof KeyDistanceController;
        this.controller = z ? (KeyDistanceController) lastNonConfigurationInstance : KeyDistanceController.create(this);
        if (bundle != null && z) {
            this.guide.restorePage(bundle.getInt("stage", 0), bundle.getInt("walk", 0));
        }
        getWindow().setStatusBarColor(-1);
        getWindow().setNavigationBarColor(-1);
        getWindow().getDecorView().setSystemUiVisibility(8208);
        buildScreen();
        this.signalMonitor = new KeyRssiMonitor(new KeyRssiMonitor.Listener() { // from class: com.fanzi.ble.KeyDistanceActivity.3
            @Override // com.fanzi.ble.KeyRssiMonitor.Listener
            public void changed(KeyRssiMonitor.State state) {
                KeyDistanceActivity.this.main.post(new Runnable() { // from class: com.fanzi.ble.KeyDistanceActivity.3.1
                    @Override // java.lang.Runnable
                    public void run() {
                        if (KeyDistanceActivity.this.resumed) {
                            KeyDistanceActivity.this.refresh(false);
                        }
                    }
                });
            }
        });
        refresh(true);
    }

    @Override // android.app.Activity
    protected void onResume() {
        super.onResume();
        this.resumed = true;
        this.controller.resume();
        this.signalMonitor.start();
        refresh(false);
        this.main.removeCallbacks(this.poll);
        this.main.postDelayed(this.poll, 1000L);
    }

    @Override // android.app.Activity
    protected void onPause() {
        this.resumed = false;
        this.main.removeCallbacks(this.poll);
        this.signalMonitor.stop();
        this.controller.pause();
        if (this.dialog != null) {
            this.dialog.dismiss();
            this.dialog = null;
        }
        super.onPause();
    }

    @Override // android.app.Activity
    public Object onRetainNonConfigurationInstance() {
        return this.controller;
    }

    @Override // android.app.Activity
    protected void onSaveInstanceState(Bundle bundle) {
        bundle.putInt("stage", this.guide.stage());
        bundle.putInt("walk", this.guide.walk());
        super.onSaveInstanceState(bundle);
    }

    @Override // android.app.Activity
    protected void onDestroy() {
        this.main.removeCallbacksAndMessages(null);
        if (!isChangingConfigurations()) {
            this.controller.close();
        }
        super.onDestroy();
    }

    private void buildScreen() {
        LinearLayout linearLayoutVertical = vertical();
        linearLayoutVertical.setBackgroundColor(-1);
        LinearLayout linearLayout = new LinearLayout(this);
        linearLayout.setGravity(16);
        linearLayout.setPadding(dp(10), dp(4), dp(10), dp(4));
        TextView textViewText = text("‹", 30, INK);
        textViewText.setGravity(17);
        textViewText.setContentDescription("返回上一步");
        textViewText.setOnClickListener(new View.OnClickListener() { // from class: com.fanzi.ble.KeyDistanceActivity.4
            @Override // android.view.View.OnClickListener
            public void onClick(View view) {
                KeyDistanceActivity.this.onBackPressed();
            }
        });
        linearLayout.addView(textViewText, new LinearLayout.LayoutParams(dp(40), dp(48)));
        TextView textViewText2 = text("钥匙距离", 17, INK);
        textViewText2.setGravity(17);
        textViewText2.setTypeface(Typeface.DEFAULT, 1);
        linearLayout.addView(textViewText2, new LinearLayout.LayoutParams(0, -2, 1.0f));
        LinearLayout linearLayoutVertical2 = vertical();
        linearLayoutVertical2.setGravity(8388613);
        this.connection = text("正在核实", 11, MUTED);
        this.signal = text("信号待接入", 10, MUTED);
        this.signal.setPadding(0, dp(3), 0, 0);
        linearLayoutVertical2.addView(this.connection);
        linearLayoutVertical2.addView(this.signal);
        linearLayoutVertical2.setContentDescription("蓝牙钥匙连接与信号");
        linearLayout.addView(linearLayoutVertical2, new LinearLayout.LayoutParams(dp(94), -2));
        linearLayoutVertical.addView(linearLayout);
        this.scroll = new ScrollView(this);
        this.scroll.setFillViewport(false);
        this.content = vertical();
        this.content.setPadding(dp(22), dp(6), dp(22), dp(12));
        this.scroll.addView(this.content, new FrameLayout.LayoutParams(-1, -2));
        linearLayoutVertical.addView(this.scroll, new LinearLayout.LayoutParams(-1, 0, 1.0f));
        this.footer = vertical();
        this.footer.setPadding(dp(22), dp(12), dp(22), dp(8));
        linearLayoutVertical.addView(this.footer);
        setContentView(linearLayoutVertical);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void refresh(boolean z) {
        KeyDistanceController.State state = this.controller.state();
        updateSignal(state);
        String str = this.resumed + Constants.COLON_SEPARATOR + this.guide.stage() + Constants.COLON_SEPARATOR + this.guide.walk() + Constants.COLON_SEPARATOR + settingKey(state.selected) + Constants.COLON_SEPARATOR + settingKey(state.saved) + Constants.COLON_SEPARATOR + state.dirty + Constants.COLON_SEPARATOR + state.pendingApply + Constants.COLON_SEPARATOR + state.sending + Constants.COLON_SEPARATOR + state.paused + Constants.COLON_SEPARATOR + state.invalidated + Constants.COLON_SEPARATOR + state.connected + Constants.COLON_SEPARATOR + state.eligible + Constants.COLON_SEPARATOR + state.applyStatus + Constants.COLON_SEPARATOR + state.reason;
        if (z || !str.equals(this.renderedState)) {
            this.renderedState = str;
            final int scrollY = z ? 0 : this.scroll.getScrollY();
            this.content.removeAllViews();
            this.footer.removeAllViews();
            if (!state.connected) {
                connectionNotice();
            } else if (!state.eligible || state.invalidated) {
                notice(reason(state.reason));
            }
            progress();
            if (this.guide.stage() == 0) {
                prepare(state);
            } else if (this.guide.stage() == 1) {
                settings(state);
            } else {
                walk(state);
            }
            if (state.sending) {
                notice("设置已在本机保存，正在尝试发送…");
            } else if (state.dirty) {
                notice(state.connected ? "当前选择尚未保存。可以保存设置，或放弃这次调整。" : "当前选择尚未保存。");
            } else if (state.connected && state.pendingApply) {
                notice("设置已在本机保存，请主动继续发送。");
            } else if (state.connected && state.applyStatus != KeyDistanceController.ApplyStatus.NONE) {
                notice(reason(state.reason));
            }
            footer(state);
            this.scroll.post(new Runnable() { // from class: com.fanzi.ble.KeyDistanceActivity.5
                @Override // java.lang.Runnable
                public void run() {
                    KeyDistanceActivity.this.scroll.scrollTo(0, scrollY);
                }
            });
        }
    }

    private void progress() {
        int i;
        LinearLayout linearLayout = new LinearLayout(this);
        String[] strArr = {"车旁准备", "距离设置", "走一遍"};
        int i2 = 0;
        while (i2 < 3) {
            TextView textViewText = text((i2 < this.guide.stage() ? "✓" : String.valueOf(i2 + 1)) + "  " + strArr[i2], 12, i2 == this.guide.stage() ? BLUE : MUTED);
            textViewText.setPadding(0, dp(12), 0, dp(18));
            if (i2 == 0) {
                i = 8388611;
            } else {
                i = i2 == 2 ? 8388613 : 17;
            }
            textViewText.setGravity(i);
            if (i2 == this.guide.stage()) {
                textViewText.setTypeface(Typeface.DEFAULT, 1);
            }
            linearLayout.addView(textViewText, new LinearLayout.LayoutParams(0, -2, 1.0f));
            i2++;
        }
        this.content.addView(linearLayout);
        divider(this.content);
    }

    private void prepare(KeyDistanceController.State state) {
        heading("从主驾车门旁开始", "建议在常用停车位，按平时方式携带手机。");
        diagram(-1);
        paragraph("先解锁车辆，开关一次主驾车门。关好车门、尾门和前舱盖，暂时不要锁车。", 13, INK);
        if (state.connected) {
            paragraph("✓ 钥匙已连接", 13, MUTED);
        }
    }

    private void settings(KeyDistanceController.State state) {
        heading("选择感应距离", "先用当前档位走一遍，不合适再调整。");
        diagram(-1);
        TextView textViewText = text((state.dirty ? "未保存" : "当前设置") + " · " + level(state.selected), 13, MUTED);
        textViewText.setGravity(17);
        textViewText.setPadding(0, dp(12), 0, dp(12));
        this.content.addView(textViewText);
        LinearLayout linearLayout = new LinearLayout(this);
        linearLayout.setPadding(dp(4), dp(4), dp(4), dp(4));
        linearLayout.setBackground(shape(SURFACE, 12));
        final int i = 1;
        while (i <= 5) {
            int i2 = i - 1;
            TextView textViewText2 = text(LEVELS[i2], 12, (state.selected == null || state.selected.level != i) ? MUTED : INK);
            textViewText2.setGravity(17);
            textViewText2.setMinHeight(dp(48));
            boolean z = state.selected != null && state.selected.level == i;
            textViewText2.setSelected(z);
            textViewText2.setBackground(shape(z ? -1 : SURFACE, 9));
            textViewText2.setContentDescription(LEVELS[i2] + "，第" + i + "档，共5档" + (z ? "，已选择" : ""));
            textViewText2.setEnabled(editable(state));
            textViewText2.setOnClickListener(new View.OnClickListener() { // from class: com.fanzi.ble.KeyDistanceActivity.6
                @Override // android.view.View.OnClickListener
                public void onClick(View view) {
                    KeyDistanceActivity.this.controller.select(i);
                    KeyDistanceActivity.this.refresh(false);
                }
            });
            linearLayout.addView(textViewText2, new LinearLayout.LayoutParams(0, -2, 1.0f));
            i++;
        }
        this.content.addView(linearLayout);
        TextView textViewText3 = text("想更靠近再解锁，选「近」；想更早解锁，选「远」。", 11, MUTED);
        textViewText3.setGravity(17);
        textViewText3.setPadding(0, dp(10), 0, dp(6));
        this.content.addView(textViewText3);
    }

    private void walk(KeyDistanceController.State state) {
        heading("按平时习惯走一遍", "先在车尾停留，再正常离车、走近。若在车尾已锁车，先解锁再测试离车。");
        diagram(this.guide.walk());
        final int i = 0;
        while (i < 3) {
            boolean z = this.guide.walk() == i;
            LinearLayout linearLayout = new LinearLayout(this);
            linearLayout.setGravity(16);
            linearLayout.setPadding(dp(9), dp(12), dp(9), dp(12));
            linearLayout.setMinimumHeight(dp(52));
            linearLayout.setBackground(shape(z ? SURFACE : -1, 10));
            int i2 = i + 1;
            linearLayout.addView(text(String.valueOf(i2), 12, BLUE), new LinearLayout.LayoutParams(dp(32), -2));
            LinearLayout linearLayoutVertical = vertical();
            linearLayoutVertical.addView(text(WALK[i], 13, z ? INK : MUTED));
            if (z) {
                TextView textViewText = text(NOTES[i], 11, INK);
                textViewText.setPadding(0, dp(6), dp(5), 0);
                textViewText.setLineSpacing(dp(3), 1.0f);
                linearLayoutVertical.addView(textViewText);
            }
            linearLayout.addView(linearLayoutVertical, new LinearLayout.LayoutParams(0, -2, 1.0f));
            linearLayout.addView(text(z ? "当前" : "查看", 10, MUTED));
            linearLayout.setContentDescription(WALK[i] + (z ? "，当前。" + NOTES[i] : "，查看说明"));
            linearLayout.setEnabled(continuable(state));
            linearLayout.setOnClickListener(new View.OnClickListener() { // from class: com.fanzi.ble.KeyDistanceActivity.7
                @Override // android.view.View.OnClickListener
                public void onClick(View view) {
                    if (KeyDistanceActivity.this.guide.showWalk(i, KeyDistanceActivity.this.continuable(KeyDistanceActivity.this.controller.state()))) {
                        KeyDistanceActivity.this.refresh(false);
                    }
                }
            });
            this.content.addView(linearLayout);
            if (!z) {
                divider(this.content);
            }
            i = i2;
        }
        TextView textViewText2 = text("不合适，回到车旁调一档", 12, BLUE);
        textViewText2.setGravity(17);
        textViewText2.setMinHeight(dp(48));
        textViewText2.setOnClickListener(new View.OnClickListener() { // from class: com.fanzi.ble.KeyDistanceActivity.8
            @Override // android.view.View.OnClickListener
            public void onClick(View view) {
                KeyDistanceActivity.this.guide.adjust();
                KeyDistanceActivity.this.refresh(true);
            }
        });
        this.content.addView(textViewText2);
    }

    private void footer(KeyDistanceController.State state) {
        KeyDistanceActions.Decision decisionPrimary = KeyDistanceActions.primary(state, this.guide.stage(), this.guide.walk(), this.resumed);
        TextView textViewText = text(decisionPrimary.label, 15, decisionPrimary.enabled ? -1 : -7364178);
        textViewText.setGravity(17);
        textViewText.setMinHeight(dp(50));
        textViewText.setTypeface(Typeface.DEFAULT, 1);
        textViewText.setBackground(shape(decisionPrimary.enabled ? BLUE : -1906194, 12));
        textViewText.setEnabled(decisionPrimary.enabled);
        textViewText.setOnClickListener(new View.OnClickListener() { // from class: com.fanzi.ble.KeyDistanceActivity.9
            @Override // android.view.View.OnClickListener
            public void onClick(View view) {
                KeyDistanceActivity.this.primaryAction();
            }
        });
        this.footer.addView(textViewText, new LinearLayout.LayoutParams(-1, -2));
        if (KeyDistanceActions.showsSecondaryActions(state)) {
            if (state.dirty) {
                TextView textViewText2 = text("放弃这次调整", 12, BLUE);
                textViewText2.setGravity(17);
                textViewText2.setMinHeight(dp(44));
                textViewText2.setEnabled(KeyDistanceActions.canDiscard(state, this.resumed));
                textViewText2.setOnClickListener(new View.OnClickListener() { // from class: com.fanzi.ble.KeyDistanceActivity.10
                    @Override // android.view.View.OnClickListener
                    public void onClick(View view) {
                        if (KeyDistanceActions.canDiscard(KeyDistanceActivity.this.controller.state(), KeyDistanceActivity.this.resumed)) {
                            KeyDistanceActivity.this.controller.discardDraft();
                        }
                        KeyDistanceActivity.this.refresh(false);
                    }
                });
                this.footer.addView(textViewText2);
            }
            TextView textViewText3 = text("恢复最初设置", 12, MUTED);
            textViewText3.setGravity(17);
            textViewText3.setMinHeight(dp(44));
            textViewText3.setEnabled(canSend(state) && state.initial != null);
            textViewText3.setOnClickListener(new View.OnClickListener() { // from class: com.fanzi.ble.KeyDistanceActivity.11
                @Override // android.view.View.OnClickListener
                public void onClick(View view) {
                    KeyDistanceActivity.this.confirmRestore();
                }
            });
            this.footer.addView(textViewText3);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void primaryAction() {
        KeyDistanceController.State state = this.controller.state();
        KeyDistanceActions.Decision decisionPrimary = KeyDistanceActions.primary(state, this.guide.stage(), this.guide.walk(), this.resumed);
        if (!decisionPrimary.enabled) {
            refresh(false);
            return;
        }
        if (decisionPrimary.action == KeyDistanceActions.Action.SAVE || decisionPrimary.action == KeyDistanceActions.Action.CONTINUE) {
            decisionPrimary.applySetting(this.controller, this.changed);
            refresh(false);
            return;
        }
        if (decisionPrimary.action == KeyDistanceActions.Action.PREPARE) {
            this.guide.prepared(true);
        } else if (decisionPrimary.action == KeyDistanceActions.Action.OBSERVE) {
            this.guide.observe(state.canObserve());
        } else if (decisionPrimary.action == KeyDistanceActions.Action.NEXT) {
            this.guide.showWalk(this.guide.walk() + 1, true);
        } else if (decisionPrimary.action == KeyDistanceActions.Action.DONE) {
            finish();
            return;
        }
        refresh(true);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void confirmRestore() {
        KeyDistanceController.State state = this.controller.state();
        if (!canSend(state) || state.initial == null) {
            return;
        }
        this.dialog = new AlertDialog.Builder(this).setTitle("恢复最初设置？").setMessage("恢复到本次开始调整前的“" + level(state.initial) + "”设置。恢复后仍需观察车辆实际反应。").setNegativeButton("取消", (DialogInterface.OnClickListener) null).setPositiveButton("恢复最初设置", new DialogInterface.OnClickListener() { // from class: com.fanzi.ble.KeyDistanceActivity.12
            @Override // android.content.DialogInterface.OnClickListener
            public void onClick(DialogInterface dialogInterface, int i) {
                if (KeyDistanceActivity.this.canSend(KeyDistanceActivity.this.controller.state())) {
                    KeyDistanceActivity.this.controller.restore(KeyDistanceActivity.this.changed);
                }
                KeyDistanceActivity.this.guide.adjust();
                KeyDistanceActivity.this.refresh(true);
            }
        }).show();
    }

    @Override // android.app.Activity
    public void onBackPressed() {
        if (this.controller.state().dirty) {
            this.dialog = new AlertDialog.Builder(this).setTitle("这次调整还没保存").setMessage("返回会放弃未保存的档位选择。").setNegativeButton("继续调整", (DialogInterface.OnClickListener) null).setPositiveButton("放弃并返回", new DialogInterface.OnClickListener() { // from class: com.fanzi.ble.KeyDistanceActivity.13
                @Override // android.content.DialogInterface.OnClickListener
                public void onClick(DialogInterface dialogInterface, int i) {
                    KeyDistanceActivity.this.finish();
                }
            }).show();
        } else if (!this.guide.previous()) {
            finish();
        } else {
            refresh(true);
        }
    }

    private void updateSignal(KeyDistanceController.State state) {
        String str;
        this.connection.setText(state.connected ? "● 已连接" : "● 已断开");
        this.connection.setTextColor(state.connected ? -13143204 : -6131401);
        KeyRssiMonitor.State state2 = this.signalMonitor == null ? null : this.signalMonitor.state();
        TextView textView = this.signal;
        if (state.connected) {
            str = "信号待接入";
            if (state2 != null && state2.connected) {
                if (state2.stale) {
                    str = "暂无有效信号";
                } else if (state2.valueDbm != null) {
                    str = (state2.referenceOnly ? "参考 " : "") + state2.valueDbm + " dBm";
                }
            }
        } else {
            str = "暂无信号";
        }
        textView.setText(str);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public boolean continuable(KeyDistanceController.State state) {
        return canSend(state) && !state.paused;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public boolean canSend(KeyDistanceController.State state) {
        return KeyDistanceActions.canEdit(state, this.resumed);
    }

    private boolean editable(KeyDistanceController.State state) {
        return KeyDistanceActions.canEdit(state, this.resumed);
    }

    private String level(KeyDistanceController.Setting setting) {
        if (setting == null || setting.level < 1 || setting.level > 5) {
            return "尚未读取";
        }
        return LEVELS[setting.level - 1] + (setting.type == 2 ? "（推荐）" : "");
    }

    private String settingKey(KeyDistanceController.Setting setting) {
        return setting == null ? "none" : setting.type + Constants.COLON_SEPARATOR + setting.level;
    }

    private String reason(String str) {
        if ("settings_version_unsupported".equals(str)) {
            return "钥匙已连接，距离设置尚未就绪，请返回车控页刷新后重试。";
        }
        if ("settings_version_unavailable".equals(str)) {
            return "钥匙已连接，距离设置能力暂未读取，请返回车控页后重试。";
        }
        if ("settings_vehicle_unavailable".equals(str)) {
            return "当前车辆资料尚未就绪，请返回车控页后重试。";
        }
        if ("settings_privilege_unavailable".equals(str)) {
            return "当前车辆的钥匙控制权限尚未确认，请返回车控页后重试。";
        }
        if ("settings_features_unavailable".equals(str)) {
            return "当前车辆的蓝牙钥匙能力尚未确认，请返回车控页后重试。";
        }
        if ("settings_calibration_unavailable".equals(str)) {
            return "当前手机的距离设置资格尚未读取，请返回车控页后重试。";
        }
        if ("settings_material_unavailable".equals(str)) {
            return "距离配置资料尚未读取，请返回车控页后重试。";
        }
        if ("identity_changed".equals(str)) {
            return "账号、车辆或钥匙已变化，请返回车控页后重新进入。";
        }
        if ("key_ineligible".equals(str)) {
            return "当前钥匙不满足距离设置条件，请返回车控页确认。";
        }
        if ("settings_unavailable".equals(str)) {
            return "暂时无法读取距离设置，请返回车控页后重新进入。";
        }
        if ("initial_material_changed".equals(str)) {
            return "最初设置的配置资料已变化，暂时无法恢复。";
        }
        if ("save_failed".equals(str)) {
            return "本机保存失败，请重新选择并保存。";
        }
        if ("material_unavailable".equals(str)) {
            return "配置资料暂不可用，本次未发送，请稍后重试。";
        }
        if ("personalization_mismatch".equals(str)) {
            return "距离资料与当前钥匙开关不一致，本次未发送，请返回车控页后重试。";
        }
        if ("personalization_unavailable".equals(str)) {
            return "暂时无法核对钥匙开关，本次未发送，请返回车控页后重试。";
        }
        if ("send_failed".equals(str) || "send_timeout".equals(str)) {
            return "设置已在本机保存，发送未完成，请回到车旁后继续发送。";
        }
        if ("send_interrupted".equals(str) || "connection_required".equals(str)) {
            return NOT_CONNECTED;
        }
        return "设置已在本机保存。车端是否接受及感应是否合适，请观察车辆实际反应。";
    }

    private void heading(String str, String str2) {
        TextView textViewText = text(str, 22, INK);
        textViewText.setTypeface(Typeface.DEFAULT, 1);
        textViewText.setPadding(0, dp(20), 0, dp(9));
        this.content.addView(textViewText);
        paragraph(str2, 13, MUTED);
    }

    private void diagram(int i) {
        KeyDistanceDiagram keyDistanceDiagram = new KeyDistanceDiagram(this, i);
        LinearLayout.LayoutParams layoutParams = new LinearLayout.LayoutParams(-1, -2);
        layoutParams.topMargin = dp(16);
        layoutParams.bottomMargin = dp(12);
        this.content.addView(keyDistanceDiagram, layoutParams);
    }

    private void paragraph(String str, int i, int i2) {
        TextView textViewText = text(str, i, i2);
        textViewText.setLineSpacing(dp(4), 1.0f);
        textViewText.setPadding(0, 0, 0, dp(10));
        this.content.addView(textViewText);
    }

    private void notice(String str) {
        paragraph(str, 12, MUTED);
    }

    private void connectionNotice() {
        TextView textViewText = text(NOT_CONNECTED, 13, -7249104);
        textViewText.setLineSpacing(dp(4), 1.0f);
        textViewText.setPadding(dp(15), dp(10), dp(15), dp(10));
        textViewText.setBackground(shape(-265497, 8));
        LinearLayout.LayoutParams layoutParams = new LinearLayout.LayoutParams(-1, -2);
        layoutParams.topMargin = dp(12);
        layoutParams.bottomMargin = dp(14);
        this.content.addView(textViewText, layoutParams);
    }

    private void divider(LinearLayout linearLayout) {
        View view = new View(this);
        view.setBackgroundColor(LINE);
        linearLayout.addView(view, new LinearLayout.LayoutParams(-1, dp(1)));
    }

    private LinearLayout vertical() {
        LinearLayout linearLayout = new LinearLayout(this);
        linearLayout.setOrientation(1);
        return linearLayout;
    }

    private TextView text(String str, int i, int i2) {
        TextView textView = new TextView(this);
        textView.setText(str);
        textView.setTextSize(i);
        textView.setTextColor(i2);
        textView.setIncludeFontPadding(false);
        return textView;
    }

    private GradientDrawable shape(int i, int i2) {
        GradientDrawable gradientDrawable = new GradientDrawable();
        gradientDrawable.setColor(i);
        gradientDrawable.setCornerRadius(dp(i2));
        return gradientDrawable;
    }

    private int dp(int i) {
        return Math.round(i * getResources().getDisplayMetrics().density);
    }
}
