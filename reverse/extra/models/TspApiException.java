package com.risingkey.app.data.model;

import o0.AbstractC0280Uh;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class TspApiException extends Exception {
    public static final int $stable = 8;
    private final int code;
    private final String message;

    /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
    public TspApiException(int i, String str) {
        super(str);
        AbstractC0280Uh.I0O(str, "message");
        this.code = i;
        this.message = str;
    }

    public final int getCode() {
        return this.code;
    }

    @Override // java.lang.Throwable
    public String getMessage() {
        return this.message;
    }

    public final boolean isAuthFailure() {
        int i = this.code;
        return i == 100003 || i == 350414;
    }
}
