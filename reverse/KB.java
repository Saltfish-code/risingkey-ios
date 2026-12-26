package o0;

import android.content.Context;
import android.content.SharedPreferences;
import android.security.keystore.KeyGenParameterSpec;
import com.risingkey.app.data.model.VehicleSelection;
import com.risingkey.app.data.model.VehicleStatus;
import java.security.GeneralSecurityException;
import java.security.KeyStore;
import java.security.ProviderException;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.Iterator;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import javax.crypto.KeyGenerator;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public final class KB {
    public final C0169Mi I00;
    public final P8 I000;

    public KB(Context context, C0169Mi c0169Mi) {
        lIlo1I lilo1iI0OolO;
        lIlo1I lilo1iI0OolO2;
        this.I00 = c0169Mi;
        context.getApplicationContext();
        KeyGenParameterSpec keyGenParameterSpecBuild = new KeyGenParameterSpec.Builder("_androidx_security_master_key_", 3).setBlockModes("GCM").setEncryptionPaddings("NoPadding").setKeySize(256).build();
        if (keyGenParameterSpecBuild == null) {
            throw new NullPointerException("KeyGenParameterSpec was null after build() check");
        }
        Object obj = Zn.I00;
        if (keyGenParameterSpecBuild.getKeySize() != 256) {
            throw new IllegalArgumentException("invalid key size, want 256 bits got " + keyGenParameterSpecBuild.getKeySize() + " bits");
        }
        if (!Arrays.equals(keyGenParameterSpecBuild.getBlockModes(), new String[]{"GCM"})) {
            throw new IllegalArgumentException("invalid block mode, want GCM got " + Arrays.toString(keyGenParameterSpecBuild.getBlockModes()));
        }
        if (keyGenParameterSpecBuild.getPurposes() != 3) {
            throw new IllegalArgumentException("invalid purposes mode, want PURPOSE_ENCRYPT | PURPOSE_DECRYPT got " + keyGenParameterSpecBuild.getPurposes());
        }
        if (!Arrays.equals(keyGenParameterSpecBuild.getEncryptionPaddings(), new String[]{"NoPadding"})) {
            throw new IllegalArgumentException("invalid padding mode, want NoPadding got " + Arrays.toString(keyGenParameterSpecBuild.getEncryptionPaddings()));
        }
        if (keyGenParameterSpecBuild.isUserAuthenticationRequired() && keyGenParameterSpecBuild.getUserAuthenticationValidityDurationSeconds() < 1) {
            throw new IllegalArgumentException("per-operation authentication is not supported (UserAuthenticationValidityDurationSeconds must be >0)");
        }
        synchronized (Zn.I00) {
            String keystoreAlias = keyGenParameterSpecBuild.getKeystoreAlias();
            KeyStore keyStore = KeyStore.getInstance("AndroidKeyStore");
            keyStore.load(null);
            if (!keyStore.containsAlias(keystoreAlias)) {
                try {
                    KeyGenerator keyGenerator = KeyGenerator.getInstance("AES", "AndroidKeyStore");
                    keyGenerator.init(keyGenParameterSpecBuild);
                    keyGenerator.generateKey();
                } catch (ProviderException e) {
                    throw new GeneralSecurityException(e.getMessage(), e);
                }
            }
        }
        String keystoreAlias2 = keyGenParameterSpecBuild.getKeystoreAlias();
        int i = AbstractC0662g6.I00;
        Ty.I00oOIl(C0764i6.I000);
        if (!AI.I00()) {
            Ty.I00l0lo(new Il0(IolI0o.class, new IOo0llI0[]{new IOo0llI0(InterfaceC0611f6.class, 6)}, 6), true);
        }
        IO1lO.I00();
        Context applicationContext = context.getApplicationContext();
        OlII0 olII0 = new OlII0();
        olII0.I00o = AbstractC0643fo.I0l("AES256_SIV");
        if (applicationContext == null) {
            throw new IllegalArgumentException("need an Android context");
        }
        olII0.I00 = applicationContext;
        olII0.I000 = "__androidx_security_crypto_encrypted_prefs_key_keyset__";
        olII0.I001oI = "rising_key_secure_prefs";
        String strI0111I = AbstractC0551dy.I0111I("android-keystore://", keystoreAlias2);
        if (!strI0111I.startsWith("android-keystore://")) {
            throw new IllegalArgumentException("key URI must start with android-keystore://");
        }
        olII0.I00I010l = strI0111I;
        OlII10 olII10I001oI = olII0.I001oI();
        synchronized (olII10I001oI) {
            lilo1iI0OolO = ((OlII10) olII10I001oI.I00l0lo).I0OolO();
        }
        OlII0 olII1 = new OlII0();
        olII1.I00o = AbstractC0643fo.I0l("AES256_GCM");
        olII1.I00 = applicationContext;
        olII1.I000 = "__androidx_security_crypto_encrypted_prefs_value_keyset__";
        olII1.I001oI = "rising_key_secure_prefs";
        String strI0111I2 = AbstractC0551dy.I0111I("android-keystore://", keystoreAlias2);
        if (!strI0111I2.startsWith("android-keystore://")) {
            throw new IllegalArgumentException("key URI must start with android-keystore://");
        }
        olII1.I00I010l = strI0111I2;
        OlII10 olII10I001oI2 = olII1.I001oI();
        synchronized (olII10I001oI2) {
            lilo1iI0OolO2 = ((OlII10) olII10I001oI2.I00l0lo).I0OolO();
        }
        this.I000 = new P8(applicationContext.getSharedPreferences("rising_key_secure_prefs", 0), (IO1Ooo1o) lilo1iI0OolO2.I10(IO1Ooo1o.class), (InterfaceC0611f6) lilo1iI0OolO.I10(InterfaceC0611f6.class));
    }

    public final void I00() {
        int i;
        P8 p8 = this.I000;
        N8 n8 = (N8) p8.edit();
        n8.remove("capi_token");
        n8.remove("access_token");
        n8.remove("login_phone");
        n8.remove("encrypted_mobile");
        n8.remove("tsp_token");
        n8.remove("refresh_token");
        n8.remove("user_id");
        n8.remove("tenant_code");
        n8.remove("vehicle_selection");
        Set setKeySet = ((HashMap) p8.getAll()).keySet();
        ArrayList arrayList = new ArrayList();
        Iterator it = setKeySet.iterator();
        while (true) {
            i = 0;
            if (!it.hasNext()) {
                break;
            }
            Object next = it.next();
            String str = (String) next;
            AbstractC0280Uh.I01ollo(str);
            if (FF.I10I101(str, "cached_status_", false) || FF.I10I101(str, "cached_status_ts_", false) || FF.I10I101(str, "cached_addr_", false)) {
                arrayList.add(next);
            }
        }
        int size = arrayList.size();
        while (i < size) {
            Object obj = arrayList.get(i);
            i++;
            n8.remove((String) obj);
        }
        n8.apply();
    }

    public final Map I000() {
        Object objI00l0lo;
        String string = this.I000.getString("ble_calibration_profiles", null);
        E8 e8 = E8.I00I010l;
        if (string == null) {
            return e8;
        }
        try {
            objI00l0lo = (Map) this.I00.I000(string, new C0388am(C1573xh.I00, C1558xF.I00));
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
        Object obj = e8;
        if (!(objI00l0lo instanceof Cz)) {
            obj = objI00l0lo;
        }
        return (Map) obj;
    }

    public final Pt I001oI(String str) {
        Object objI00l0lo;
        if (!AbstractC1608yF.I1IIO1l(str)) {
            String strConcat = "cached_status_".concat(str);
            P8 p8 = this.I000;
            String string = p8.getString(strConcat, null);
            if (string != null) {
                try {
                    objI00l0lo = new Pt((VehicleStatus) this.I00.I000(string, VehicleStatus.Companion.serializer()), Long.valueOf(p8.getLong("cached_status_ts_".concat(str), 0L)));
                } catch (Throwable th) {
                    objI00l0lo = O0oolO.I00l0lo(th);
                }
                return (Pt) (objI00l0lo instanceof Cz ? null : objI00l0lo);
            }
        }
        return null;
    }

    public final String I00I010l() {
        P8 p8 = this.I000;
        String string = p8.getString("capi_token", "");
        if (string == null) {
            string = "";
        }
        if (!AbstractC1608yF.I1IIO1l(string)) {
            return string;
        }
        String string2 = p8.getString("access_token", "");
        if (string2 == null) {
            string2 = "";
        }
        String string3 = p8.getString("refresh_token", "");
        return (AbstractC1608yF.I1IIO1l(string2) || !(string3 == null || AbstractC1608yF.I1IIO1l(string3))) ? "" : string2;
    }

    public final String I00l0lo() {
        VehicleSelection vehicleSelectionI0I0OlIO = I0I0OlIO();
        String vin = vehicleSelectionI0I0OlIO != null ? vehicleSelectionI0I0OlIO.getVin() : null;
        return vin == null ? "" : vin;
    }

    public final String I00o() {
        String string = this.I000.getString("login_phone", "");
        return string == null ? "" : string;
    }

    public final String I00oOIl() {
        P8 p8 = this.I000;
        String string = p8.getString("device_id", null);
        if (string != null && !AbstractC1608yF.I1IIO1l(string)) {
            return string;
        }
        String string2 = UUID.randomUUID().toString();
        AbstractC0280Uh.I0I1OIIo(string2, "toString(...)");
        String strI10 = FF.I10(string2, "-", "");
        N8 n8 = (N8) p8.edit();
        n8.putString("device_id", strI10);
        n8.apply();
        return strI10;
    }

    public final String I0111I() {
        String string = this.I000.getString("tsp_token", "");
        return string == null ? "" : string;
    }

    public final String I01ollo(String str) {
        AbstractC0280Uh.I0O(str, "vin");
        if (!AbstractC1608yF.I1IIO1l(str)) {
            String string = this.I000.getString("vehicle_nickname_".concat(str), null);
            if (string != null && !AbstractC1608yF.I1IIO1l(string)) {
                return string;
            }
        }
        return null;
    }

    public final VehicleSelection I0I0OlIO() {
        Object objI00l0lo;
        String string = this.I000.getString("vehicle_selection", null);
        if (string == null) {
            return null;
        }
        try {
            objI00l0lo = (VehicleSelection) this.I00.I000(string, VehicleSelection.Companion.serializer());
        } catch (Throwable th) {
            objI00l0lo = O0oolO.I00l0lo(th);
        }
        return (VehicleSelection) (objI00l0lo instanceof Cz ? null : objI00l0lo);
    }

    public final boolean I0I1OIIo() {
        return this.I000.getBoolean("proximity_enabled", true);
    }

    public final void I0O(String str, String str2, String str3, String str4) {
        N8 n8 = (N8) this.I000.edit();
        n8.putString("capi_token", str);
        if (str2 != null && !AbstractC1608yF.I1IIO1l(str2)) {
            n8.putString("user_id", str2);
        }
        if (str3 != null && !AbstractC1608yF.I1IIO1l(str3)) {
            n8.putString("login_phone", AbstractC1608yF.I1ol1(str3).toString());
        }
        if (str4 != null && !AbstractC1608yF.I1IIO1l(str4)) {
            n8.putString("encrypted_mobile", str4);
        }
        n8.apply();
    }

    public final void I0O01I1o(String str, String str2, String str3, String str4) {
        AbstractC0280Uh.I0O(str, "accessToken");
        N8 n8 = (N8) this.I000.edit();
        n8.putString("tsp_token", str);
        if (str2 != null && !AbstractC1608yF.I1IIO1l(str2)) {
            n8.putString("refresh_token", str2);
        }
        if (str3 != null && !AbstractC1608yF.I1IIO1l(str3)) {
            n8.putString("user_id", str3);
        }
        if (str4 != null && !AbstractC1608yF.I1IIO1l(str4)) {
            n8.putString("tenant_code", str4);
        }
        n8.apply();
    }

    public final void I0OOo01(VehicleSelection vehicleSelection) {
        SharedPreferences.Editor editorEdit = this.I000.edit();
        N8 n8 = (N8) editorEdit;
        n8.putString("vehicle_selection", this.I00.I001oI(VehicleSelection.Companion.serializer(), vehicleSelection));
        n8.apply();
    }

    public final void I0Oo0O(int i) {
        N8 n8 = (N8) this.I000.edit();
        n8.putInt("ble_calibration_level", AbstractC1388tw.I00l0lo(i, 1, 5));
        n8.apply();
    }
}
