package o0;

import com.risingkey.app.core.network.TspApiService;
import com.risingkey.app.data.model.TspApiException;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class QD {
    public final TspApiService I00;
    public final llI0 I000;
    public final KB I001oI;
    public final C0169Mi I00I010l;

    public QD(TspApiService tspApiService, llI0 lli0, KB kb, C0169Mi c0169Mi) {
        this.I00 = tspApiService;
        this.I000 = lli0;
        this.I001oI = kb;
        this.I00I010l = c0169Mi;
    }

    /* JADX WARN: Code duplicated, block: B:7:0x0013  */
    /* JADX WARN: Code restructure failed: missing block: B:24:0x0060, code lost:
    
        if (r9 == r1) goto L25;
     */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final java.lang.Object I00(long r6, java.lang.String r8, o0.S3 r9) {
        /*
            r5 = this;
            boolean r0 = r9 instanceof o0.KD
            if (r0 == 0) goto L13
            r0 = r9
            o0.KD r0 = (o0.KD) r0
            int r1 = r0.I0O
            r2 = -2147483648(0xffffffff80000000, float:-0.0)
            r3 = r1 & r2
            if (r3 == 0) goto L13
            int r1 = r1 - r2
            r0.I0O = r1
            goto L18
        L13:
            o0.KD r0 = new o0.KD
            r0.<init>(r5, r9)
        L18:
            java.lang.Object r9 = r0.I0I0OlIO
            o0.H4 r1 = o0.H4.I00I010l
            int r2 = r0.I0O
            r3 = 2
            r4 = 1
            if (r2 == 0) goto L3c
            if (r2 == r4) goto L32
            if (r2 != r3) goto L2a
            o0.O0oolO.I0OolO(r9)     // Catch: java.lang.Throwable -> L6b
            goto L63
        L2a:
            java.lang.IllegalStateException r5 = new java.lang.IllegalStateException
            java.lang.String r6 = "call to 'resume' before 'invoke' with coroutine"
            r5.<init>(r6)
            throw r5
        L32:
            long r6 = r0.I00oOIl
            o0.QD r5 = r0.I01ollo
            java.lang.String r8 = r0.I0111I
            o0.O0oolO.I0OolO(r9)     // Catch: java.lang.Throwable -> L6b
            goto L4e
        L3c:
            o0.O0oolO.I0OolO(r9)
            r0.I0111I = r8     // Catch: java.lang.Throwable -> L6b
            r0.I01ollo = r5     // Catch: java.lang.Throwable -> L6b
            r0.I00oOIl = r6     // Catch: java.lang.Throwable -> L6b
            r0.I0O = r4     // Catch: java.lang.Throwable -> L6b
            java.lang.Object r9 = r5.I000(r0)     // Catch: java.lang.Throwable -> L6b
            if (r9 != r1) goto L4e
            goto L62
        L4e:
            com.risingkey.app.core.network.TspApiService r5 = r5.I00     // Catch: java.lang.Throwable -> L6b
            com.risingkey.app.data.model.SceneActionRequest r9 = new com.risingkey.app.data.model.SceneActionRequest     // Catch: java.lang.Throwable -> L6b
            r9.<init>(r6, r8)     // Catch: java.lang.Throwable -> L6b
            r6 = 0
            r0.I0111I = r6     // Catch: java.lang.Throwable -> L6b
            r0.I01ollo = r6     // Catch: java.lang.Throwable -> L6b
            r0.I0O = r3     // Catch: java.lang.Throwable -> L6b
            java.lang.Object r9 = r5.closeSmartTravelScene(r9, r0)     // Catch: java.lang.Throwable -> L6b
            if (r9 != r1) goto L63
        L62:
            return r1
        L63:
            com.risingkey.app.data.model.BaseResponse r9 = (com.risingkey.app.data.model.BaseResponse) r9     // Catch: java.lang.Throwable -> L6b
            o0.OIll.I1OoO(r9)     // Catch: java.lang.Throwable -> L6b
            o0.oK r5 = o0.C1097oK.I00     // Catch: java.lang.Throwable -> L6b
            return r5
        L6b:
            r5 = move-exception
            o0.Cz r5 = o0.O0oolO.I00l0lo(r5)
            return r5
        */
        throw new UnsupportedOperationException("Method not decompiled: o0.QD.I00(long, java.lang.String, o0.S3):java.lang.Object");
    }

    /* JADX WARN: Code duplicated, block: B:7:0x0013  */
    public final Object I000(S3 s3) throws TspApiException {
        LD ld;
        if (s3 instanceof LD) {
            ld = (LD) s3;
            int i = ld.I01ollo;
            if ((i & Integer.MIN_VALUE) != 0) {
                ld.I01ollo = i - Integer.MIN_VALUE;
            } else {
                ld = new LD(this, s3);
            }
        } else {
            ld = new LD(this, s3);
        }
        Object obj = ld.I00oOIl;
        H4 h4 = H4.I00I010l;
        int i2 = ld.I01ollo;
        KB kb = this.I001oI;
        if (i2 == 0) {
            O0oolO.I0OolO(obj);
            if (AbstractC1608yF.I1IIO1l(kb.I0111I()) && !AbstractC1608yF.I1IIO1l(kb.I00I010l())) {
                ld.I01ollo = 1;
                if (this.I000.I10IOl(ld) == h4) {
                    return h4;
                }
            }
        } else {
            if (i2 != 1) {
                throw new IllegalStateException("call to 'resume' before 'invoke' with coroutine");
            }
            O0oolO.I0OolO(obj);
            ((Dz) obj).getClass();
        }
        if (AbstractC1608yF.I1IIO1l(kb.I0111I())) {
            throw new TspApiException(-1, "未获取到车控云端会话，请重新登录后再试");
        }
        return C1097oK.I00;
    }

    /* JADX WARN: Code duplicated, block: B:7:0x0013  */
    /* JADX WARN: Code restructure failed: missing block: B:24:0x0060, code lost:
    
        if (r9 == r1) goto L25;
     */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final java.lang.Object I001oI(long r6, java.lang.String r8, o0.S3 r9) {
        /*
            r5 = this;
            boolean r0 = r9 instanceof o0.MD
            if (r0 == 0) goto L13
            r0 = r9
            o0.MD r0 = (o0.MD) r0
            int r1 = r0.I0O
            r2 = -2147483648(0xffffffff80000000, float:-0.0)
            r3 = r1 & r2
            if (r3 == 0) goto L13
            int r1 = r1 - r2
            r0.I0O = r1
            goto L18
        L13:
            o0.MD r0 = new o0.MD
            r0.<init>(r5, r9)
        L18:
            java.lang.Object r9 = r0.I0I0OlIO
            o0.H4 r1 = o0.H4.I00I010l
            int r2 = r0.I0O
            r3 = 2
            r4 = 1
            if (r2 == 0) goto L3c
            if (r2 == r4) goto L32
            if (r2 != r3) goto L2a
            o0.O0oolO.I0OolO(r9)     // Catch: java.lang.Throwable -> L6b
            goto L63
        L2a:
            java.lang.IllegalStateException r5 = new java.lang.IllegalStateException
            java.lang.String r6 = "call to 'resume' before 'invoke' with coroutine"
            r5.<init>(r6)
            throw r5
        L32:
            long r6 = r0.I00oOIl
            o0.QD r5 = r0.I01ollo
            java.lang.String r8 = r0.I0111I
            o0.O0oolO.I0OolO(r9)     // Catch: java.lang.Throwable -> L6b
            goto L4e
        L3c:
            o0.O0oolO.I0OolO(r9)
            r0.I0111I = r8     // Catch: java.lang.Throwable -> L6b
            r0.I01ollo = r5     // Catch: java.lang.Throwable -> L6b
            r0.I00oOIl = r6     // Catch: java.lang.Throwable -> L6b
            r0.I0O = r4     // Catch: java.lang.Throwable -> L6b
            java.lang.Object r9 = r5.I000(r0)     // Catch: java.lang.Throwable -> L6b
            if (r9 != r1) goto L4e
            goto L62
        L4e:
            com.risingkey.app.core.network.TspApiService r5 = r5.I00     // Catch: java.lang.Throwable -> L6b
            com.risingkey.app.data.model.SceneActionRequest r9 = new com.risingkey.app.data.model.SceneActionRequest     // Catch: java.lang.Throwable -> L6b
            r9.<init>(r6, r8)     // Catch: java.lang.Throwable -> L6b
            r6 = 0
            r0.I0111I = r6     // Catch: java.lang.Throwable -> L6b
            r0.I01ollo = r6     // Catch: java.lang.Throwable -> L6b
            r0.I0O = r3     // Catch: java.lang.Throwable -> L6b
            java.lang.Object r9 = r5.executeSmartTravelScene(r9, r0)     // Catch: java.lang.Throwable -> L6b
            if (r9 != r1) goto L63
        L62:
            return r1
        L63:
            com.risingkey.app.data.model.BaseResponse r9 = (com.risingkey.app.data.model.BaseResponse) r9     // Catch: java.lang.Throwable -> L6b
            o0.OIll.I1OoO(r9)     // Catch: java.lang.Throwable -> L6b
            o0.oK r5 = o0.C1097oK.I00     // Catch: java.lang.Throwable -> L6b
            return r5
        L6b:
            r5 = move-exception
            o0.Cz r5 = o0.O0oolO.I00l0lo(r5)
            return r5
        */
        throw new UnsupportedOperationException("Method not decompiled: o0.QD.I001oI(long, java.lang.String, o0.S3):java.lang.Object");
    }

    /* JADX WARN: Code duplicated, block: B:7:0x0013  */
    /* JADX WARN: Code restructure failed: missing block: B:24:0x0055, code lost:
    
        if (r8 == r1) goto L25;
     */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final java.lang.Object I00I010l(long r6, o0.S3 r8) {
        /*
            r5 = this;
            boolean r0 = r8 instanceof o0.ND
            if (r0 == 0) goto L13
            r0 = r8
            o0.ND r0 = (o0.ND) r0
            int r1 = r0.I0I1OIIo
            r2 = -2147483648(0xffffffff80000000, float:-0.0)
            r3 = r1 & r2
            if (r3 == 0) goto L13
            int r1 = r1 - r2
            r0.I0I1OIIo = r1
            goto L18
        L13:
            o0.ND r0 = new o0.ND
            r0.<init>(r5, r8)
        L18:
            java.lang.Object r8 = r0.I01ollo
            o0.H4 r1 = o0.H4.I00I010l
            int r2 = r0.I0I1OIIo
            r3 = 2
            r4 = 1
            if (r2 == 0) goto L3a
            if (r2 == r4) goto L32
            if (r2 != r3) goto L2a
            o0.O0oolO.I0OolO(r8)     // Catch: java.lang.Throwable -> L61
            goto L58
        L2a:
            java.lang.IllegalStateException r5 = new java.lang.IllegalStateException
            java.lang.String r6 = "call to 'resume' before 'invoke' with coroutine"
            r5.<init>(r6)
            throw r5
        L32:
            long r6 = r0.I00oOIl
            o0.QD r5 = r0.I0111I
            o0.O0oolO.I0OolO(r8)     // Catch: java.lang.Throwable -> L61
            goto L4a
        L3a:
            o0.O0oolO.I0OolO(r8)
            r0.I0111I = r5     // Catch: java.lang.Throwable -> L61
            r0.I00oOIl = r6     // Catch: java.lang.Throwable -> L61
            r0.I0I1OIIo = r4     // Catch: java.lang.Throwable -> L61
            java.lang.Object r8 = r5.I000(r0)     // Catch: java.lang.Throwable -> L61
            if (r8 != r1) goto L4a
            goto L57
        L4a:
            com.risingkey.app.core.network.TspApiService r5 = r5.I00     // Catch: java.lang.Throwable -> L61
            r8 = 0
            r0.I0111I = r8     // Catch: java.lang.Throwable -> L61
            r0.I0I1OIIo = r3     // Catch: java.lang.Throwable -> L61
            java.lang.Object r8 = r5.getSmartTravelSceneDetail(r6, r0)     // Catch: java.lang.Throwable -> L61
            if (r8 != r1) goto L58
        L57:
            return r1
        L58:
            com.risingkey.app.data.model.BaseResponse r8 = (com.risingkey.app.data.model.BaseResponse) r8     // Catch: java.lang.Throwable -> L61
            java.lang.Object r5 = o0.OIll.I1OoO(r8)     // Catch: java.lang.Throwable -> L61
            com.risingkey.app.data.model.SceneNew r5 = (com.risingkey.app.data.model.SceneNew) r5     // Catch: java.lang.Throwable -> L61
            return r5
        L61:
            r5 = move-exception
            o0.Cz r5 = o0.O0oolO.I00l0lo(r5)
            return r5
        */
        throw new UnsupportedOperationException("Method not decompiled: o0.QD.I00I010l(long, o0.S3):java.lang.Object");
    }

    /* JADX WARN: Code duplicated, block: B:32:0x0074 A[Catch: all -> 0x00c5, TryCatch #0 {all -> 0x00c5, blocks: (B:13:0x002a, B:43:0x00c2, B:18:0x003b, B:30:0x0068, B:32:0x0074, B:40:0x00b0, B:33:0x0089, B:36:0x008f, B:38:0x009a, B:21:0x0045, B:27:0x0059, B:24:0x004c), top: B:48:0x0022 }] */
    /* JADX WARN: Code duplicated, block: B:33:0x0089 A[Catch: all -> 0x00c5, TRY_LEAVE, TryCatch #0 {all -> 0x00c5, blocks: (B:13:0x002a, B:43:0x00c2, B:18:0x003b, B:30:0x0068, B:32:0x0074, B:40:0x00b0, B:33:0x0089, B:36:0x008f, B:38:0x009a, B:21:0x0045, B:27:0x0059, B:24:0x004c), top: B:48:0x0022 }] */
    /* JADX WARN: Code duplicated, block: B:39:0x00af  */
    /* JADX WARN: Code duplicated, block: B:7:0x0013  */
    /* JADX WARN: Code restructure failed: missing block: B:41:0x00bf, code lost:
    
        if (r9 == r1) goto L42;
     */
    /* JADX WARN: Multi-variable type inference failed */
    /* JADX WARN: Type inference fix 'apply assigned field type' failed
    java.lang.UnsupportedOperationException: ArgType.getObject(), call class: class jadx.core.dex.instructions.args.ArgType$UnknownArg
    	at jadx.core.dex.instructions.args.ArgType.getObject(ArgType.java:596)
    	at jadx.core.dex.attributes.nodes.ClassTypeVarsAttr.getTypeVarsMapFor(ClassTypeVarsAttr.java:35)
    	at jadx.core.dex.nodes.utils.TypeUtils.replaceClassGenerics(TypeUtils.java:177)
    	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.insertExplicitUseCast(FixTypesVisitor.java:397)
    	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.tryFieldTypeWithNewCasts(FixTypesVisitor.java:359)
    	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.applyFieldType(FixTypesVisitor.java:309)
    	at jadx.core.dex.visitors.typeinference.FixTypesVisitor.visit(FixTypesVisitor.java:94)
     */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final java.lang.Object I00l0lo(java.lang.String r8, o0.S3 r9) {
        /*
            Method dump skipped, instruction units count: 203
            To view this dump add '--comments-level debug' option
        */
        throw new UnsupportedOperationException("Method not decompiled: o0.QD.I00l0lo(java.lang.String, o0.S3):java.lang.Object");
    }

    /* JADX WARN: Code duplicated, block: B:7:0x0013  */
    /* JADX WARN: Code restructure failed: missing block: B:24:0x0057, code lost:
    
        if (r7 == r1) goto L25;
     */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public final java.lang.Object I00o(com.risingkey.app.data.model.SceneNew r6, o0.S3 r7) {
        /*
            r5 = this;
            boolean r0 = r7 instanceof o0.PD
            if (r0 == 0) goto L13
            r0 = r7
            o0.PD r0 = (o0.PD) r0
            int r1 = r0.I0I1OIIo
            r2 = -2147483648(0xffffffff80000000, float:-0.0)
            r3 = r1 & r2
            if (r3 == 0) goto L13
            int r1 = r1 - r2
            r0.I0I1OIIo = r1
            goto L18
        L13:
            o0.PD r0 = new o0.PD
            r0.<init>(r5, r7)
        L18:
            java.lang.Object r7 = r0.I01ollo
            o0.H4 r1 = o0.H4.I00I010l
            int r2 = r0.I0I1OIIo
            r3 = 2
            r4 = 1
            if (r2 == 0) goto L3a
            if (r2 == r4) goto L32
            if (r2 != r3) goto L2a
            o0.O0oolO.I0OolO(r7)     // Catch: java.lang.Throwable -> L62
            goto L5a
        L2a:
            java.lang.IllegalStateException r5 = new java.lang.IllegalStateException
            java.lang.String r6 = "call to 'resume' before 'invoke' with coroutine"
            r5.<init>(r6)
            throw r5
        L32:
            o0.QD r5 = r0.I0111I
            com.risingkey.app.data.model.SceneNew r6 = r0.I00oOIl
            o0.O0oolO.I0OolO(r7)     // Catch: java.lang.Throwable -> L62
            goto L4a
        L3a:
            o0.O0oolO.I0OolO(r7)
            r0.I00oOIl = r6     // Catch: java.lang.Throwable -> L62
            r0.I0111I = r5     // Catch: java.lang.Throwable -> L62
            r0.I0I1OIIo = r4     // Catch: java.lang.Throwable -> L62
            java.lang.Object r7 = r5.I000(r0)     // Catch: java.lang.Throwable -> L62
            if (r7 != r1) goto L4a
            goto L59
        L4a:
            com.risingkey.app.core.network.TspApiService r5 = r5.I00     // Catch: java.lang.Throwable -> L62
            r7 = 0
            r0.I00oOIl = r7     // Catch: java.lang.Throwable -> L62
            r0.I0111I = r7     // Catch: java.lang.Throwable -> L62
            r0.I0I1OIIo = r3     // Catch: java.lang.Throwable -> L62
            java.lang.Object r7 = r5.updateSmartTravelScene(r6, r0)     // Catch: java.lang.Throwable -> L62
            if (r7 != r1) goto L5a
        L59:
            return r1
        L5a:
            com.risingkey.app.data.model.BaseResponse r7 = (com.risingkey.app.data.model.BaseResponse) r7     // Catch: java.lang.Throwable -> L62
            o0.OIll.I1OoO(r7)     // Catch: java.lang.Throwable -> L62
            o0.oK r5 = o0.C1097oK.I00     // Catch: java.lang.Throwable -> L62
            return r5
        L62:
            r5 = move-exception
            o0.Cz r5 = o0.O0oolO.I00l0lo(r5)
            return r5
        */
        throw new UnsupportedOperationException("Method not decompiled: o0.QD.I00o(com.risingkey.app.data.model.SceneNew, o0.S3):java.lang.Object");
    }
}
