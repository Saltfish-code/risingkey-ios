package com.fanzi.ble;

import java.io.File;
import java.io.IOException;
import java.util.Collections;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.concurrent.ArrayBlockingQueue;
import java.util.concurrent.RejectedExecutionException;
import java.util.concurrent.ThreadFactory;
import java.util.concurrent.ThreadPoolExecutor;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicLong;

/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\assets\uaes_sdk\uaes-classes40-patched.dex */
public final class KeyEventLog {
    private static final Map<String, Map<String, String>> RULES = rules();
    private static volatile Session current;

    public interface PreviewCallback {
        void onPreview(String str);
    }

    public interface Storage {
        String buildIdentity() throws Exception;

        File directory() throws Exception;

        File legacyDirectory() throws Exception;

        /* JADX INFO: renamed from: com.fanzi.ble.KeyEventLog$Storage$-CC, reason: invalid class name */
        public final /* synthetic */ class CC {
            public static File $default$legacyDirectory(Storage _this) throws Exception {
                return null;
            }
        }
    }

    private KeyEventLog() {
    }

    public static synchronized void install(Storage storage) {
        if (current == null && storage != null) {
            try {
                current = new Session(storage, 64);
            } catch (RuntimeException e) {
            }
        }
    }

    public static void trace(String str) {
        Session session = current;
        if (session != null) {
            session.record(str);
        }
    }

    public static boolean preview(PreviewCallback previewCallback) {
        Session session = current;
        return (session == null || previewCallback == null || !session.preview(previewCallback)) ? false : true;
    }

    static final class Session {
        private boolean initialized;
        private BleDiagnosticLog log;
        private long reportedDropped;
        private long reportedIo;
        private long reportedThrottled;
        private long retryAt;
        private final Storage storage;
        private final ThreadPoolExecutor worker;
        private static final long THROTTLE_NS = TimeUnit.SECONDS.toNanos(10);
        private static final long RETRY_NS = TimeUnit.SECONDS.toNanos(30);
        private final Map<String, LastEvent> last = new HashMap();
        private final AtomicLong dropped = new AtomicLong();
        private final AtomicLong throttled = new AtomicLong();
        private final AtomicLong ioFailed = new AtomicLong();
        private final long startedAt = System.nanoTime();
        private String build = "iteration=8 sources=unknown";

        Session(Storage storage, int i) {
            this.storage = storage;
            this.worker = new ThreadPoolExecutor(1, 1, 0L, TimeUnit.MILLISECONDS, new ArrayBlockingQueue(i), new ThreadFactory() { // from class: com.fanzi.ble.KeyEventLog.Session.1
                @Override // java.util.concurrent.ThreadFactory
                public Thread newThread(Runnable runnable) {
                    Thread thread = new Thread(runnable, "fanzi-key-events");
                    thread.setDaemon(true);
                    thread.setPriority(1);
                    return thread;
                }
            }, new ThreadPoolExecutor.AbortPolicy());
            offer(new Runnable() { // from class: com.fanzi.ble.KeyEventLog.Session.2
                @Override // java.lang.Runnable
                public void run() {
                    Session.this.write("process_start");
                }
            });
        }

        void record(String str) {
            final String strSanitize = KeyEventLog.sanitize(str);
            if (strSanitize == null) {
                return;
            }
            int iIndexOf = strSanitize.indexOf(32);
            String strSubstring = iIndexOf < 0 ? strSanitize : strSanitize.substring(0, iIndexOf);
            long jNanoTime = System.nanoTime();
            synchronized (this.last) {
                LastEvent lastEvent = this.last.get(strSubstring);
                if (lastEvent != null && lastEvent.value.equals(strSanitize) && jNanoTime - lastEvent.at < THROTTLE_NS) {
                    this.throttled.incrementAndGet();
                    return;
                }
                this.last.put(strSubstring, new LastEvent(strSanitize, jNanoTime));
                if (!offer(new Runnable() { // from class: com.fanzi.ble.KeyEventLog.Session.3
                    @Override // java.lang.Runnable
                    public void run() {
                        Session.this.write(strSanitize);
                    }
                })) {
                    this.dropped.incrementAndGet();
                }
            }
        }

        boolean preview(final PreviewCallback previewCallback) {
            return offer(new Runnable() { // from class: com.fanzi.ble.KeyEventLog.Session.4
                @Override // java.lang.Runnable
                public void run() {
                    String all = null;
                    try {
                        if (Session.this.ensureLog(true)) {
                            Session.this.writeCounters();
                            all = Session.this.log.readAll();
                        }
                    } catch (Exception e) {
                        Session.this.ioFailed.incrementAndGet();
                    }
                    try {
                        previewCallback.onPreview(all);
                    } catch (RuntimeException e2) {
                    }
                }
            });
        }

        private boolean offer(Runnable runnable) {
            try {
                this.worker.execute(runnable);
                return true;
            } catch (RejectedExecutionException e) {
                return false;
            } catch (RuntimeException e2) {
                return false;
            }
        }

        /* JADX INFO: Access modifiers changed from: private */
        public boolean ensureLog(boolean z) throws Exception {
            if (this.log != null) {
                return true;
            }
            long jNanoTime = System.nanoTime();
            if (!z && this.retryAt != 0 && jNanoTime - this.retryAt < 0) {
                return false;
            }
            this.retryAt = jNanoTime + RETRY_NS;
            File fileDirectory = this.storage.directory();
            if (!this.initialized) {
                try {
                    String strBuildIdentity = this.storage.buildIdentity();
                    if (strBuildIdentity != null && strBuildIdentity.trim().matches("iteration=8(?:\\.1)? sources=[0-9a-f]{12}")) {
                        this.build = strBuildIdentity.trim();
                    }
                } catch (Exception e) {
                }
                try {
                    BleDiagnosticLog.removeLegacyFiles(this.storage.legacyDirectory());
                } catch (Exception e2) {
                    this.ioFailed.incrementAndGet();
                }
                this.initialized = true;
            }
            this.log = new BleDiagnosticLog(fileDirectory);
            return true;
        }

        /* JADX INFO: Access modifiers changed from: private */
        public void write(String str) {
            try {
                if (ensureLog(false)) {
                    writeCounters();
                    this.log.append(prefix() + str + "\n");
                }
            } catch (Exception e) {
                this.ioFailed.incrementAndGet();
                this.log = null;
                this.retryAt = System.nanoTime() + RETRY_NS;
            }
        }

        /* JADX INFO: Access modifiers changed from: private */
        public void writeCounters() throws IOException {
            long j = this.dropped.get();
            long j2 = this.throttled.get();
            long j3 = this.ioFailed.get();
            if (j != this.reportedDropped || j2 != this.reportedThrottled || j3 != this.reportedIo) {
                this.log.append(prefix() + "log_dropped queue=" + j + " throttled=" + j2 + " io=" + j3 + "\n");
                this.reportedDropped = j;
                this.reportedThrottled = j2;
                this.reportedIo = j3;
            }
        }

        private String prefix() {
            return "wall_ms=" + System.currentTimeMillis() + " elapsed_ms=" + TimeUnit.NANOSECONDS.toMillis(System.nanoTime() - this.startedAt) + " " + this.build + " ";
        }

        int queuedCount() {
            return this.worker.getQueue().size();
        }

        long droppedCount() {
            return this.dropped.get();
        }

        long throttledCount() {
            return this.throttled.get();
        }

        long ioFailureCount() {
            return this.ioFailed.get();
        }

        void close() throws InterruptedException {
            this.worker.shutdown();
            if (!this.worker.awaitTermination(5L, TimeUnit.SECONDS)) {
                throw new IllegalStateException("log_worker_pending");
            }
        }
    }

    private static final class LastEvent {
        final long at;
        final String value;

        LastEvent(String str, long j) {
            this.value = str;
            this.at = j;
        }
    }

    private static Map<String, Map<String, String>> rules() {
        HashMap map = new HashMap();
        rule(map, "state", "value:automatic_disabled|sdk_initializing|native_cleanup_pending|native_waiting|connected_sdk_authenticated|sdk_connecting|vehicle_end_hold|recovery_exhausted|waiting_vehicle|eligible_disconnected|bluetooth_off|background_unavailable|bootstrap_expired|logged_out|no_vehicle|no_account|sdk_not_ready|key_not_active|no_local_key|key_switch_off|vehicle_switching|key_privilege_denied|key_not_supported|location_permission_missing|bluetooth_permission_missing|location_off|connected|connected_other_mode_or_unknown|connection_evidence_pending|stale_connection_cleared|connection_evidence_unavailable");
        rule(map, "automatic_mode", "enabled:bool");
        rule(map, "notification_mode", "enabled:bool");
        rule(map, "live_notification_posted", "phase:1|2|3 promotion_requested:bool");
        rule(map, "live_notification_unavailable", "");
        rule(map, "live_notification_cancel_unavailable", "");
        rule(map, "app_visibility", "foreground:bool");
        rule(map, "foreground_service", "running:bool");
        rule(map, "adapter_changed", "state:int listener_invalidated:bool");
        rule(map, "screen_changed", "on:bool off:bool user_present:bool");
        rule(map, "vehicle_page", "resumed:bool");
        rule(map, "vehicle_end", "automatic_hold:bool");
        rule(map, "service_bootstrap", "pending:bool expired:bool");
        rule(map, "manual_refresh", "auto_yield:bool");
        rule(map, "manual_search_finished", "trusted_wait_rearmed:bool");
        rule(map, "manual_start_blocked", "cleanup_completed:bool");
        rule(map, "native_wait_failed", "status:int state:int");
        rule(map, "native_wait_event_unavailable", "status:int state:int");
        rule(map, "native_wait_transport_connected", "authentication_started:bool");
        rule(map, "native_wait_readiness_interrupted", "cleanup_completed:bool");
        rule(map, "native_wait_released", "authenticated_preserved:bool");
        rule(map, "native_wait_registered", "automatic:bool verified_device:bool");
        rule(map, "native_wait_owner_replaced", "request_released:bool");
        rule(map, "native_wait_failed_owner_replaced", "request_released:bool");
        rule(map, "native_wait_replaced_close_pending", "retry_ms:int");
        rule(map, "trusted_restore_rejected", "reason:not_bonded|invalid_device");
        rule(map, "trusted_restored", "authenticated:bool");
        rule(map, "original_connect", "auto_yield:bool");
        rule(map, "sdk_result", "connected:bool");
        rule(map, "sdk_result_ignored", "stale_session:bool");
        rule(map, "sdk_status_event", "state:int");
        rule(map, "sdk_scan", "filtered:bool");
        rule(map, "gatt_event", "status:int state:int");
        rule(map, "gatt_event_ignored", "stale:bool status:int state:int");
        rule(map, "auto_continuation_cancelled", "stage:wallet|init");
        rule(map, "foreground_recovery", "window_opened:bool vehicle_entry:bool");
        rule(map, "auto_connect", "attempt:int foreground:bool window_attempt:int presence_delivery:bool");
        rule(map, "companion_present", "pending_identity_check:bool");
        rule(map, "companion_request_finished", "result_ok:bool");
        rule(map, "trusted_recorded", "process_auth:bool bonded:bool persisted:bool");
        rule(map, "completed_attempt_released", "verified_transport:bool");
        rule(map, "stale_connection_cleared", "reason:sdk_auth_lost|gatt_disconnected sdk_status:int system_gatt:int");
        rule(map, "presence_started", "filtered:bool low_power:bool delivery:pending_intent report_delay_ms:int");
        rule(map, "presence_stopped", "");
        rule(map, "presence_failed", "error:int");
        rule(map, "presence_restart_once", "reason:no_fresh_target budget_consumed:bool");
        rule(map, "presence_decision", "opened:bool held:bool attempts:int window_ms:int monitoring:bool seen:bool last_seen_age_ms:int");
        rule(map, "target_observed", "window_opened:bool");
        for (String str : "installed manual_wait_restore_unavailable page_auto_reused_native_wait native_wait_busy_release_unavailable install_unavailable auto_continuation_unavailable auto_reservation_release_unavailable connect_unavailable trusted_restore_sdk_init_requested native_wait_registration_failed auth_result_evidence_unavailable auto_continuation_expired companion_service_rejected companion_prompt_unavailable service_start_rejected companion_sync_unavailable authorization_entry_unavailable authorization_entry_attach_failed presence_unavailable presence_delivery_rejected notification_post_unavailable automatic_preference_save_failed foreground_service_unavailable native_cleanup_unconfirmed sdk_result_capture_unavailable sdk_result_owner_unavailable native_wait_cancel_unavailable native_replaced_transport_close_unavailable connection_wake_unavailable companion_optional_unavailable companion_request_unavailable companion_request_failed companion_association_missing companion_observing_started companion_observing_unavailable companion_association_created companion_created_unavailable companion_observing_stopped companion_stop_unavailable companion_association_revoked companion_revoke_unavailable companion_disappeared".split(" ")) {
            rule(map, str, "");
        }
        return Collections.unmodifiableMap(map);
    }

    private static void rule(Map<String, Map<String, String>> map, String str, String str2) {
        LinkedHashMap linkedHashMap = new LinkedHashMap();
        if (!str2.isEmpty()) {
            for (String str3 : str2.split(" ")) {
                int iIndexOf = str3.indexOf(58);
                linkedHashMap.put(str3.substring(0, iIndexOf), str3.substring(iIndexOf + 1));
            }
        }
        map.put(str, linkedHashMap);
    }

    static String sanitize(String str) {
        Map<String, String> map;
        if (str == null || str.length() > 512 || str.indexOf(10) >= 0 || str.indexOf(13) >= 0) {
            return null;
        }
        if (str.startsWith("state=")) {
            str = "state value=" + str.substring(6);
        }
        String[] strArrSplit = str.split(" ");
        if (strArrSplit.length == 0 || (map = RULES.get(strArrSplit[0])) == null) {
            return null;
        }
        HashMap map2 = new HashMap();
        for (int i = 1; i < strArrSplit.length; i++) {
            int iIndexOf = strArrSplit[i].indexOf(61);
            if (iIndexOf > 0) {
                String strSubstring = strArrSplit[i].substring(0, iIndexOf);
                String strSubstring2 = strArrSplit[i].substring(iIndexOf + 1);
                String str2 = map.get(strSubstring);
                if (str2 != null && !map2.containsKey(strSubstring)) {
                    if ("bool".equals(str2)) {
                        if ("true".equals(strSubstring2) || "false".equals(strSubstring2)) {
                            map2.put(strSubstring, strSubstring2);
                        }
                    } else if ("int".equals(str2)) {
                        if (strSubstring2.matches("-?[0-9]{1,10}")) {
                            try {
                                map2.put(strSubstring, Integer.toString(Integer.parseInt(strSubstring2)));
                            } catch (NumberFormatException e) {
                            }
                        }
                    } else {
                        if ("state".equals(strArrSplit[0]) && "value".equals(strSubstring) && strSubstring2.startsWith("sdk_not_ready_")) {
                            strSubstring2 = "sdk_not_ready";
                        }
                        for (String str3 : str2.split("\\|")) {
                            if (str3.equals(strSubstring2)) {
                                map2.put(strSubstring, strSubstring2);
                                break;
                            }
                        }
                    }
                }
            }
        }
        if (!map.isEmpty() && map2.isEmpty()) {
            return null;
        }
        if ("presence_decision".equals(strArrSplit[0]) && !"true".equals(map2.get("opened"))) {
            return null;
        }
        if ("target_observed".equals(strArrSplit[0]) && !"true".equals(map2.get("window_opened"))) {
            return null;
        }
        StringBuilder sb = new StringBuilder(strArrSplit[0]);
        for (String str4 : map.keySet()) {
            if (map2.containsKey(str4)) {
                sb.append(' ').append(str4).append('=').append((String) map2.get(str4));
            }
        }
        return sb.toString();
    }
}
