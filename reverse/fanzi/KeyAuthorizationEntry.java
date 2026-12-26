package com.fanzi.ble;

import android.R;
import android.app.Activity;
import android.app.Dialog;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.content.Context;
import android.content.DialogInterface;
import android.content.Intent;
import android.content.res.ColorStateList;
import android.graphics.Color;
import android.graphics.Rect;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.graphics.drawable.StateListDrawable;
import android.net.Uri;
import android.os.Build;
import android.os.SystemClock;
import android.text.TextUtils;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewGroup;
import android.view.ViewTreeObserver;
import android.view.Window;
import android.view.WindowManager;
import android.widget.CompoundButton;
import android.widget.LinearLayout;
import android.widget.RelativeLayout;
import android.widget.ScrollView;
import android.widget.Switch;
import android.widget.TextView;
import android.widget.Toast;
import com.uc.webview.export.internal.interfaces.IWaStat;
import java.lang.ref.WeakReference;
import java.util.Map;
import java.util.WeakHashMap;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class KeyAuthorizationEntry {
    private static final String ENTRY_TAG = "fanzi_key_authorization_entry";
    private static final String VEHICLE_ACTIVITY = "com.zone.tsp.carsdk.carcontrol.ui.activity.VehicleNewHomeActivity";
    private static final Map<Activity, Session> sessions = new WeakHashMap();
    private static final int DARK = Color.rgb(15, 41, 77);
    private static final int MUTED = Color.rgb(136, 151, 175);
    private static final int GREEN = Color.rgb(83, 129, 110);

    private KeyAuthorizationEntry() {
    }

    public static void onResume(Activity activity) {
        if (!vehicleActivity(activity) || activity.isFinishing() || activity.isDestroyed()) {
            return;
        }
        Session session = sessions.get(activity);
        if (session == null) {
            session = new Session(activity);
            sessions.put(activity, session);
        }
        session.resume();
    }

    public static void onPause(Activity activity) {
        Session session = sessions.get(activity);
        if (session != null) {
            session.pause();
        }
    }

    public static void onDestroy(Activity activity) {
        Session sessionRemove = sessions.remove(activity);
        if (sessionRemove != null) {
            sessionRemove.pause();
            sessionRemove.vin = null;
            sessionRemove.associationIdentity = null;
        }
    }

    public static void refresh(Activity activity, String str, String str2, String str3, String str4, String str5) {
        Session session = sessions.get(activity);
        if (session == null) {
            return;
        }
        if (session.associationIdentity == null || !session.associationIdentity.equals(str)) {
            session.confirmedAssociationIdentity = null;
        }
        if (session.associationIdentity != null && !session.associationIdentity.equals(str)) {
            session.closeHealth();
        }
        session.associationIdentity = str;
        session.vin = str3;
        if (TextUtils.isEmpty(str4)) {
            str4 = "正在核实钥匙状态";
        }
        session.connectionText = str4;
        if (session.resumed) {
            session.bind();
        }
        session.updatePanel();
    }

    private static boolean vehicleActivity(Activity activity) {
        return activity != null && VEHICLE_ACTIVITY.equals(activity.getClass().getName());
    }

    private static final class Session implements ViewTreeObserver.OnGlobalLayoutListener, View.OnClickListener {
        final WeakReference<Activity> activity;
        String associationIdentity;
        boolean binding;
        int blueId;
        String confirmedAssociationIdentity;
        BatteryHealthDialog healthViewer;
        KeyLogViewer logViewer;
        boolean resumed;
        int trafficId;
        boolean updatingControls;
        String vin;
        WeakReference<View> root = new WeakReference<>(null);
        WeakReference<Dialog> panel = new WeakReference<>(null);
        WeakReference<TextView> authorizationValue = new WeakReference<>(null);
        WeakReference<TextView> connectionValue = new WeakReference<>(null);
        WeakReference<Switch> backgroundToggle = new WeakReference<>(null);
        WeakReference<Switch> residentToggle = new WeakReference<>(null);
        final TitleTripleTap healthTaps = new TitleTripleTap();
        String connectionText = "正在核实钥匙状态";

        Session(Activity activity) {
            this.activity = new WeakReference<>(activity);
        }

        void resume() {
            Activity activity = this.activity.get();
            if (activity == null || activity.isFinishing() || activity.isDestroyed()) {
                return;
            }
            detachObserver();
            this.resumed = true;
            this.blueId = activity.getResources().getIdentifier("ll_blue", IWaStat.KEY_ID, activity.getPackageName());
            this.trafficId = activity.getResources().getIdentifier("ll_traffic", IWaStat.KEY_ID, activity.getPackageName());
            View decorView = activity.getWindow().getDecorView();
            this.root = new WeakReference<>(decorView);
            decorView.getViewTreeObserver().addOnGlobalLayoutListener(this);
            KeyConnectionService.refreshNotification();
            bind();
        }

        void pause() {
            this.resumed = false;
            detachObserver();
            closePanel();
            closeLog();
        }

        void detachObserver() {
            View view = this.root.get();
            if (view != null && view.getViewTreeObserver().isAlive()) {
                view.getViewTreeObserver().removeOnGlobalLayoutListener(this);
            }
            this.root.clear();
        }

        @Override // android.view.ViewTreeObserver.OnGlobalLayoutListener
        public void onGlobalLayout() {
            bind();
        }

        void bind() {
            View view = this.root.get();
            if (!this.resumed || this.binding || view == null || this.blueId == 0 || this.trafficId == 0) {
                return;
            }
            this.binding = true;
            try {
                visit(view);
            } finally {
                this.binding = false;
            }
        }

        void visit(View view) {
            RelativeLayout relativeLayout;
            View viewFindViewById;
            if (view.getId() == this.blueId && (view.getParent() instanceof RelativeLayout) && (viewFindViewById = (relativeLayout = (RelativeLayout) view.getParent()).findViewById(this.trafficId)) != null && viewFindViewById.getParent() == relativeLayout) {
                bindRow(relativeLayout, view, viewFindViewById);
            }
            if (view instanceof ViewGroup) {
                ViewGroup viewGroup = (ViewGroup) view;
                for (int i = 0; i < viewGroup.getChildCount(); i++) {
                    visit(viewGroup.getChildAt(i));
                }
            }
        }

        void bindRow(RelativeLayout relativeLayout, View view, View view2) {
            TextView textViewText;
            int i = 0;
            while (true) {
                if (i >= relativeLayout.getChildCount()) {
                    textViewText = null;
                    break;
                }
                View childAt = relativeLayout.getChildAt(i);
                if (KeyAuthorizationEntry.ENTRY_TAG.equals(childAt.getTag()) && (childAt instanceof TextView)) {
                    textViewText = (TextView) childAt;
                    break;
                }
                i++;
            }
            Context context = relativeLayout.getContext();
            if (textViewText == null) {
                textViewText = KeyAuthorizationEntry.text(context, "", 12, KeyAuthorizationEntry.DARK);
                textViewText.setTag(KeyAuthorizationEntry.ENTRY_TAG);
                textViewText.setSingleLine(true);
                textViewText.setEllipsize(TextUtils.TruncateAt.END);
                textViewText.setGravity(17);
                textViewText.setPadding(KeyAuthorizationEntry.dp(context, 9), 0, KeyAuthorizationEntry.dp(context, 9), 0);
                textViewText.setBackground(KeyAuthorizationEntry.shape(context, 426146460, 14, 0));
                textViewText.setMaxWidth(KeyAuthorizationEntry.dp(context, 190));
                RelativeLayout.LayoutParams layoutParams = new RelativeLayout.LayoutParams(-2, KeyAuthorizationEntry.dp(context, 28));
                layoutParams.addRule(17, this.blueId);
                layoutParams.addRule(15);
                layoutParams.setMarginStart(KeyAuthorizationEntry.dp(context, 8));
                layoutParams.setMarginEnd(KeyAuthorizationEntry.dp(context, 8));
                relativeLayout.addView(textViewText, layoutParams);
            }
            int left = (view2.getLeft() - view.getRight()) - KeyAuthorizationEntry.dp(context, 16);
            if (left > 0 && textViewText.getMaxWidth() != left) {
                textViewText.setMaxWidth(left);
            }
            if (!"🔑 加强无感钥匙 ›".contentEquals(textViewText.getText())) {
                textViewText.setText("🔑 加强无感钥匙 ›");
            }
            textViewText.setContentDescription("🔑 加强无感钥匙 ›");
            textViewText.setOnClickListener(this);
        }

        @Override // android.view.View.OnClickListener
        public void onClick(View view) {
            Activity activity = this.activity.get();
            if (!this.resumed || activity == null || activity.isFinishing() || activity.isDestroyed()) {
                return;
            }
            bind();
            showPanel(activity);
        }

        void showPanel(Activity activity) {
            closePanel();
            closeLog();
            final TextView[] textViewArr = {textViewText};
            Dialog dialog = new Dialog(activity) { // from class: com.fanzi.ble.KeyAuthorizationEntry.Session.1
                @Override // android.app.Dialog, android.view.Window.Callback
                public boolean dispatchTouchEvent(MotionEvent motionEvent) {
                    if (motionEvent.getActionMasked() == 0) {
                        Rect rect = new Rect();
                        TextView textView = textViewArr[0];
                        if (textView != null) {
                            int[] iArr = new int[2];
                            textView.getLocationOnScreen(iArr);
                            rect.set(iArr[0], iArr[1], iArr[0] + textView.getWidth(), iArr[1] + textView.getHeight());
                        }
                        if (textView == null || !rect.contains((int) motionEvent.getRawX(), (int) motionEvent.getRawY())) {
                            Session.this.healthTaps.reset();
                        }
                    }
                    return super.dispatchTouchEvent(motionEvent);
                }
            };
            dialog.requestWindowFeature(1);
            LinearLayout linearLayout = new LinearLayout(activity);
            linearLayout.setOrientation(1);
            linearLayout.setPadding(KeyAuthorizationEntry.dp(activity, 24), KeyAuthorizationEntry.dp(activity, 12), KeyAuthorizationEntry.dp(activity, 24), KeyAuthorizationEntry.dp(activity, 30));
            GradientDrawable gradientDrawableShape = KeyAuthorizationEntry.shape(activity, -1, 0, 0);
            float fDp = KeyAuthorizationEntry.dp(activity, 24);
            gradientDrawableShape.setCornerRadii(new float[]{fDp, fDp, fDp, fDp, 0.0f, 0.0f, 0.0f, 0.0f});
            linearLayout.setBackground(gradientDrawableShape);
            LinearLayout linearLayout2 = new LinearLayout(activity);
            linearLayout2.setGravity(16);
            TextView textViewText = KeyAuthorizationEntry.text(activity, "无感钥匙", 21, KeyAuthorizationEntry.DARK);
            textViewText.setTypeface(Typeface.DEFAULT, 1);
            textViewText.setSoundEffectsEnabled(false);
            textViewText.setOnClickListener(new View.OnClickListener() { // from class: com.fanzi.ble.KeyAuthorizationEntry.Session.2
                @Override // android.view.View.OnClickListener
                public void onClick(View view) {
                    Activity activity2 = Session.this.activity.get();
                    Dialog dialog2 = Session.this.panel.get();
                    if (Session.this.usable(activity2) && dialog2 != null && dialog2.isShowing() && Session.this.healthTaps.tap(SystemClock.uptimeMillis())) {
                        Session.this.closeHealth();
                        Session.this.healthViewer = BatteryHealthDialog.open(activity2, new BatteryHealthDialog.Visibility() { // from class: com.fanzi.ble.KeyAuthorizationEntry.Session.2.1
                            @Override // com.fanzi.ble.BatteryHealthDialog.Visibility
                            public boolean resumed() {
                                return Session.this.usable(Session.this.activity.get());
                            }
                        });
                    }
                }
            });
            linearLayout2.addView(textViewText, new LinearLayout.LayoutParams(0, -2, 1.0f));
            TextView textViewText2 = KeyAuthorizationEntry.text(activity, "×", 23, KeyAuthorizationEntry.MUTED);
            textViewText2.setGravity(17);
            textViewText2.setContentDescription("关闭面板");
            textViewText2.setBackground(KeyAuthorizationEntry.shape(activity, Color.rgb(243, 245, 247), 18, 0));
            textViewText2.setOnClickListener(new View.OnClickListener() { // from class: com.fanzi.ble.KeyAuthorizationEntry.Session.3
                @Override // android.view.View.OnClickListener
                public void onClick(View view) {
                    Session.this.closePanel();
                }
            });
            linearLayout2.addView(textViewText2, new LinearLayout.LayoutParams(KeyAuthorizationEntry.dp(activity, 36), KeyAuthorizationEntry.dp(activity, 36)));
            linearLayout.addView(linearLayout2);
            TextView textViewStateRow = KeyAuthorizationEntry.stateRow(linearLayout, activity, "后台常驻授权");
            this.authorizationValue = new WeakReference<>(textViewStateRow);
            this.confirmedAssociationIdentity = CompanionKeyAssociation.isAssociated(activity, this.associationIdentity) ? this.associationIdentity : null;
            View view = (View) textViewStateRow.getParent();
            view.setFocusable(true);
            view.setContentDescription("后台常驻授权，去授权");
            textViewStateRow.setImportantForAccessibility(2);
            ((ViewGroup) view).getChildAt(0).setImportantForAccessibility(2);
            view.setOnClickListener(new View.OnClickListener() { // from class: com.fanzi.ble.KeyAuthorizationEntry.Session.4
                @Override // android.view.View.OnClickListener
                public void onClick(View view2) {
                    Session.this.requestBackgroundAuthorization();
                }
            });
            this.connectionValue = new WeakReference<>(KeyAuthorizationEntry.stateRow(linearLayout, activity, "钥匙状态"));
            TextView textViewText3 = KeyAuthorizationEntry.text(activity, "需手动打开【自启动】权限", 12, KeyAuthorizationEntry.MUTED);
            textViewText3.setPadding(0, KeyAuthorizationEntry.dp(activity, 6), 0, KeyAuthorizationEntry.dp(activity, 6));
            textViewText3.setOnClickListener(new View.OnClickListener() { // from class: com.fanzi.ble.KeyAuthorizationEntry.Session.5
                @Override // android.view.View.OnClickListener
                public void onClick(View view2) {
                    Session.this.openAppSettings();
                }
            });
            Switch switchSwitchRow = KeyAuthorizationEntry.switchRow(linearLayout, activity, "无感解锁", textViewText3);
            this.backgroundToggle = new WeakReference<>(switchSwitchRow);
            switchSwitchRow.setOnCheckedChangeListener(new CompoundButton.OnCheckedChangeListener() { // from class: com.fanzi.ble.KeyAuthorizationEntry.Session.6
                @Override // android.widget.CompoundButton.OnCheckedChangeListener
                public void onCheckedChanged(CompoundButton compoundButton, boolean z) {
                    if (!Session.this.updatingControls) {
                        Session.this.setBackgroundEnabled(z);
                    }
                }
            });
            Switch switchSwitchRow2 = KeyAuthorizationEntry.switchRow(linearLayout, activity, "通知栏常驻");
            this.residentToggle = new WeakReference<>(switchSwitchRow2);
            switchSwitchRow2.setOnCheckedChangeListener(new CompoundButton.OnCheckedChangeListener() { // from class: com.fanzi.ble.KeyAuthorizationEntry.Session.7
                @Override // android.widget.CompoundButton.OnCheckedChangeListener
                public void onCheckedChanged(CompoundButton compoundButton, boolean z) {
                    if (!Session.this.updatingControls) {
                        Session.this.setResidentNotification(z);
                    }
                }
            });
            LinearLayout linearLayout3 = new LinearLayout(activity);
            linearLayout3.setGravity(16);
            linearLayout3.setPadding(KeyAuthorizationEntry.dp(activity, 16), KeyAuthorizationEntry.dp(activity, 16), KeyAuthorizationEntry.dp(activity, 16), KeyAuthorizationEntry.dp(activity, 16));
            StateListDrawable stateListDrawable = new StateListDrawable();
            stateListDrawable.addState(new int[]{R.attr.state_pressed}, KeyAuthorizationEntry.shape(activity, Color.rgb(222, 231, 242), 12, 0));
            stateListDrawable.addState(new int[]{R.attr.state_focused}, KeyAuthorizationEntry.shape(activity, Color.rgb(222, 231, 242), 12, 0));
            stateListDrawable.addState(new int[0], KeyAuthorizationEntry.shape(activity, Color.rgb(240, 244, 249), 12, 0));
            linearLayout3.setBackground(stateListDrawable);
            linearLayout3.setFocusable(true);
            linearLayout3.setContentDescription("钥匙距离标定，调整走近和离车的感应距离");
            LinearLayout linearLayout4 = new LinearLayout(activity);
            linearLayout4.setOrientation(1);
            TextView textViewText4 = KeyAuthorizationEntry.text(activity, "钥匙距离标定", 15, KeyAuthorizationEntry.DARK);
            textViewText4.setTypeface(Typeface.DEFAULT, 1);
            textViewText4.setImportantForAccessibility(2);
            linearLayout4.addView(textViewText4);
            TextView textViewText5 = KeyAuthorizationEntry.text(activity, "调整走近和离车的感应距离", 12, KeyAuthorizationEntry.MUTED);
            textViewText5.setPadding(0, KeyAuthorizationEntry.dp(activity, 6), 0, 0);
            textViewText5.setImportantForAccessibility(2);
            linearLayout4.addView(textViewText5);
            linearLayout3.addView(linearLayout4, new LinearLayout.LayoutParams(0, -2, 1.0f));
            TextView textViewText6 = KeyAuthorizationEntry.text(activity, "›", 26, KeyAuthorizationEntry.DARK);
            textViewText6.setGravity(17);
            textViewText6.setImportantForAccessibility(2);
            linearLayout3.addView(textViewText6, new LinearLayout.LayoutParams(KeyAuthorizationEntry.dp(activity, 28), -2));
            linearLayout3.setOnClickListener(new View.OnClickListener() { // from class: com.fanzi.ble.KeyAuthorizationEntry.Session.8
                @Override // android.view.View.OnClickListener
                public void onClick(View view2) {
                    Activity activity2 = Session.this.activity.get();
                    if (!Session.this.resumed || activity2 == null || activity2.isFinishing() || activity2.isDestroyed()) {
                        return;
                    }
                    Session.this.closePanel();
                    activity2.startActivity(new Intent(activity2, (Class<?>) KeyDistanceActivity.class));
                }
            });
            LinearLayout.LayoutParams layoutParams = new LinearLayout.LayoutParams(-1, -2);
            layoutParams.topMargin = KeyAuthorizationEntry.dp(activity, 16);
            linearLayout.addView(linearLayout3, layoutParams);
            TextView textViewText7 = KeyAuthorizationEntry.text(activity, "运行日志", 13, KeyAuthorizationEntry.MUTED);
            textViewText7.setGravity(17);
            textViewText7.setFocusable(true);
            textViewText7.setOnClickListener(new View.OnClickListener() { // from class: com.fanzi.ble.KeyAuthorizationEntry.Session.9
                @Override // android.view.View.OnClickListener
                public void onClick(View view2) {
                    Activity activity2 = Session.this.activity.get();
                    if (Session.this.usable(activity2)) {
                        Session.this.closePanel();
                        Session.this.closeLog();
                        Session.this.logViewer = KeyLogViewer.open(activity2, new KeyLogViewer.Visibility() { // from class: com.fanzi.ble.KeyAuthorizationEntry.Session.9.1
                            @Override // com.fanzi.ble.KeyLogViewer.Visibility
                            public boolean resumed() {
                                return Session.this.usable(Session.this.activity.get());
                            }
                        });
                    }
                }
            });
            LinearLayout.LayoutParams layoutParams2 = new LinearLayout.LayoutParams(-1, KeyAuthorizationEntry.dp(activity, 48));
            layoutParams2.topMargin = KeyAuthorizationEntry.dp(activity, 8);
            linearLayout.addView(textViewText7, layoutParams2);
            ScrollView scrollView = new ScrollView(activity);
            scrollView.addView(linearLayout);
            dialog.setContentView(scrollView);
            dialog.setCanceledOnTouchOutside(true);
            dialog.setOnDismissListener(new DialogInterface.OnDismissListener() { // from class: com.fanzi.ble.KeyAuthorizationEntry.Session.10
                @Override // android.content.DialogInterface.OnDismissListener
                public void onDismiss(DialogInterface dialogInterface) {
                    Session.this.clearPanel();
                }
            });
            this.panel = new WeakReference<>(dialog);
            updatePanel();
            dialog.show();
            Window window = dialog.getWindow();
            if (window != null) {
                window.setBackgroundDrawableResource(R.color.transparent);
                window.setGravity(80);
                window.setLayout(-1, -2);
                window.addFlags(2);
                WindowManager.LayoutParams attributes = window.getAttributes();
                attributes.dimAmount = 0.3f;
                window.setAttributes(attributes);
            }
        }

        void updatePanel() {
            TextView textView = this.authorizationValue.get();
            if (textView != null) {
                boolean z = this.associationIdentity != null && this.associationIdentity.equals(this.confirmedAssociationIdentity);
                textView.setText(z ? "已开通" : "去授权 ›");
                textView.setTextColor(z ? KeyAuthorizationEntry.GREEN : KeyAuthorizationEntry.DARK);
                ((View) textView.getParent()).setContentDescription("后台常驻授权，" + (z ? "已开通" : "去授权"));
            }
            TextView textView2 = this.connectionValue.get();
            if (textView2 != null) {
                textView2.setText(this.connectionText);
                textView2.setTextColor("钥匙已连接".equals(this.connectionText) ? KeyAuthorizationEntry.GREEN : KeyAuthorizationEntry.MUTED);
            }
            Activity activity = this.activity.get();
            if (activity != null) {
                boolean zIsEnabled = AutoConnectionPreference.isEnabled(activity);
                boolean zIsNotificationEnabled = AutoConnectionPreference.isNotificationEnabled(activity);
                this.updatingControls = true;
                try {
                    Switch r1 = this.backgroundToggle.get();
                    Switch r4 = this.residentToggle.get();
                    if (r1 != null) {
                        r1.setChecked(zIsEnabled);
                    }
                    if (r4 != null) {
                        r4.setChecked(zIsNotificationEnabled);
                        r4.setEnabled(zIsEnabled);
                        ((View) r4.getParent()).setEnabled(zIsEnabled);
                        ((View) r4.getParent()).setAlpha(zIsEnabled ? 1.0f : 0.45f);
                    }
                } finally {
                    this.updatingControls = false;
                }
            }
        }

        boolean usable(Activity activity) {
            return (!this.resumed || activity == null || activity.isFinishing() || activity.isDestroyed()) ? false : true;
        }

        void closeHealth() {
            this.healthTaps.reset();
            if (this.healthViewer != null) {
                this.healthViewer.close();
            }
            this.healthViewer = null;
        }

        void closeLog() {
            if (this.logViewer != null) {
                this.logViewer.close();
            }
            this.logViewer = null;
        }

        void requestBackgroundAuthorization() {
            Activity activity = this.activity.get();
            Dialog dialog = this.panel.get();
            if (!usable(activity) || dialog == null || !dialog.isShowing()) {
                return;
            }
            if (!AutoConnectionPreference.isEnabled(activity)) {
                Toast.makeText(activity, "请先开启无感解锁", 0).show();
                return;
            }
            String strCompanionIdentity = ForegroundReconnect.companionIdentity();
            if (strCompanionIdentity == null || !strCompanionIdentity.equals(this.associationIdentity) || TargetAdvertisement.suffix(this.vin) == null) {
                Toast.makeText(activity, "钥匙条件已变化，请稍后重试", 0).show();
                return;
            }
            if (!CompanionKeyAssociation.available(activity)) {
                Toast.makeText(activity, "当前系统暂不支持此授权", 0).show();
                return;
            }
            closePanel();
            ForegroundReconnect.retryAutomaticFromForeground(activity);
            if (recoverNotificationSettings(activity)) {
                return;
            }
            if (CompanionKeyAssociation.isAssociated(activity, strCompanionIdentity)) {
                Toast.makeText(activity, "后台常驻授权已开通", 0).show();
            } else {
                CompanionKeyAssociation.retry(activity, strCompanionIdentity, this.vin);
            }
        }

        void setBackgroundEnabled(boolean z) {
            Activity activity = this.activity.get();
            if (usable(activity)) {
                boolean zIsEnabled = AutoConnectionPreference.isEnabled(activity);
                if (!KeyConnectionService.changeAutomatic(activity, z)) {
                    Toast.makeText(activity, "无感解锁设置未能保存，请重试", 0).show();
                } else if (z && !zIsEnabled) {
                    ForegroundReconnect.retryAutomaticFromForeground(activity);
                    if (!recoverNotificationSettings(activity)) {
                        retryAssociation(activity);
                    }
                }
                updatePanel();
            }
        }

        void retryAssociation(Activity activity) {
            String strCompanionIdentity = ForegroundReconnect.companionIdentity();
            if (strCompanionIdentity == null || !strCompanionIdentity.equals(this.associationIdentity) || TargetAdvertisement.suffix(this.vin) == null) {
                return;
            }
            CompanionKeyAssociation.retry(activity, strCompanionIdentity, this.vin);
        }

        boolean recoverNotificationSettings(Activity activity) {
            NotificationChannel notificationChannel;
            if (!AutoConnectionPreference.isNotificationEnabled(activity)) {
                return false;
            }
            try {
                NotificationManager notificationManager = (NotificationManager) activity.getSystemService("notification");
                if (notificationManager == null) {
                    return false;
                }
                if (Build.VERSION.SDK_INT >= 24 && !notificationManager.areNotificationsEnabled()) {
                    openNotificationSettings(false);
                    return true;
                }
                if (Build.VERSION.SDK_INT >= 26 && (notificationChannel = notificationManager.getNotificationChannel("fanzi_key_guard_v4")) != null && notificationChannel.getImportance() == 0) {
                    openNotificationSettings(true);
                    return true;
                }
                return false;
            } catch (RuntimeException e) {
            }
        }

        void setResidentNotification(boolean z) {
            Activity activity = this.activity.get();
            if (usable(activity)) {
                if (z && !AutoConnectionPreference.isEnabled(activity)) {
                    updatePanel();
                    return;
                }
                if (!KeyConnectionService.changeResidentNotification(activity, z)) {
                    Toast.makeText(activity, "通知栏常驻设置未能保存，请重试", 0).show();
                } else if (z) {
                    ForegroundReconnect.retryAutomaticFromForeground(activity);
                }
                updatePanel();
            }
        }

        void openAppSettings() {
            Activity activity = this.activity.get();
            if (usable(activity)) {
                try {
                    activity.startActivity(new Intent("android.settings.APPLICATION_DETAILS_SETTINGS").setData(Uri.parse("package:" + activity.getPackageName())));
                } catch (RuntimeException e) {
                    Toast.makeText(activity, "请在系统设置中检查自启动或启动管理", 0).show();
                }
            }
        }

        void openNotificationSettings(boolean z) {
            Intent data;
            Activity activity = this.activity.get();
            if (usable(activity)) {
                try {
                    if (Build.VERSION.SDK_INT >= 26) {
                        data = new Intent(z ? "android.settings.CHANNEL_NOTIFICATION_SETTINGS" : "android.settings.APP_NOTIFICATION_SETTINGS").putExtra("android.provider.extra.APP_PACKAGE", activity.getPackageName());
                        if (z) {
                            data.putExtra("android.provider.extra.CHANNEL_ID", "fanzi_key_guard_v4");
                        }
                    } else {
                        data = new Intent("android.settings.APPLICATION_DETAILS_SETTINGS").setData(Uri.parse("package:" + activity.getPackageName()));
                    }
                    activity.startActivity(data);
                } catch (RuntimeException e) {
                    Toast.makeText(activity, "请在系统设置中打开应用通知设置", 0).show();
                }
            }
        }

        void closePanel() {
            Dialog dialog = this.panel.get();
            if (dialog != null && dialog.isShowing()) {
                dialog.dismiss();
            }
            clearPanel();
        }

        void clearPanel() {
            closeHealth();
            this.panel.clear();
            this.authorizationValue.clear();
            this.confirmedAssociationIdentity = null;
            this.connectionValue.clear();
            this.backgroundToggle.clear();
            this.residentToggle.clear();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static Switch switchRow(LinearLayout linearLayout, Context context, String str) {
        return switchRow(linearLayout, context, str, null);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static Switch switchRow(LinearLayout linearLayout, Context context, String str, TextView textView) {
        LinearLayout linearLayout2 = new LinearLayout(context);
        linearLayout2.setGravity(16);
        linearLayout2.setPadding(0, dp(context, 12), 0, dp(context, 12));
        LinearLayout linearLayout3 = new LinearLayout(context);
        linearLayout3.setOrientation(1);
        linearLayout3.addView(text(context, str, 14, DARK));
        if (textView != null) {
            linearLayout3.addView(textView);
        }
        linearLayout2.addView(linearLayout3, new LinearLayout.LayoutParams(0, -2, 1.0f));
        final Switch r13 = new Switch(context);
        r13.setContentDescription(str);
        r13.setThumbTintList(new ColorStateList(new int[][]{new int[]{R.attr.state_checked}, new int[0]}, new int[]{DARK, Color.rgb(182, 193, 207)}));
        r13.setTrackTintList(new ColorStateList(new int[][]{new int[]{R.attr.state_checked}, new int[0]}, new int[]{1432779420, 862354076}));
        linearLayout2.addView(r13, new LinearLayout.LayoutParams(-2, -2));
        linearLayout2.setOnClickListener(new View.OnClickListener() { // from class: com.fanzi.ble.KeyAuthorizationEntry.1
            @Override // android.view.View.OnClickListener
            public void onClick(View view) {
                if (r13.isEnabled()) {
                    r13.toggle();
                }
            }
        });
        linearLayout.addView(linearLayout2);
        return r13;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static TextView stateRow(LinearLayout linearLayout, Context context, String str) {
        LinearLayout linearLayout2 = new LinearLayout(context);
        linearLayout2.setGravity(16);
        linearLayout2.setPadding(0, dp(context, 16), 0, dp(context, 16));
        linearLayout2.addView(text(context, str, 14, DARK), new LinearLayout.LayoutParams(0, -2, 1.0f));
        TextView textViewText = text(context, "", 12, MUTED);
        textViewText.setGravity(8388613);
        linearLayout2.addView(textViewText, new LinearLayout.LayoutParams(-2, -2));
        linearLayout.addView(linearLayout2);
        View view = new View(context);
        view.setBackgroundColor(Color.rgb(237, 240, 242));
        linearLayout.addView(view, new LinearLayout.LayoutParams(-1, dp(context, 1)));
        return textViewText;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static TextView text(Context context, String str, int i, int i2) {
        TextView textView = new TextView(context);
        textView.setText(str);
        textView.setTextSize(i);
        textView.setTextColor(i2);
        textView.setIncludeFontPadding(false);
        return textView;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static GradientDrawable shape(Context context, int i, int i2, int i3) {
        GradientDrawable gradientDrawable = new GradientDrawable();
        gradientDrawable.setColor(i);
        gradientDrawable.setCornerRadius(dp(context, i2));
        if (i3 != 0) {
            gradientDrawable.setStroke(dp(context, 1), i3);
        }
        return gradientDrawable;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static int dp(Context context, int i) {
        return Math.round(i * context.getResources().getDisplayMetrics().density);
    }
}
