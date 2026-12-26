package com.risingkey.app.core.network;

import com.risingkey.app.data.model.AuthCodeReq;
import com.risingkey.app.data.model.BaseResponse;
import com.risingkey.app.data.model.CalibrationGenerateResponse;
import com.risingkey.app.data.model.CommandRequest;
import com.risingkey.app.data.model.CommandResultResponse;
import com.risingkey.app.data.model.CommandSubmitResponse;
import com.risingkey.app.data.model.DownloadKeyRequest;
import com.risingkey.app.data.model.LoginInfo;
import com.risingkey.app.data.model.PasswordLoginRequest;
import com.risingkey.app.data.model.QueryCalibrationBody;
import com.risingkey.app.data.model.QueryKeyRequest;
import com.risingkey.app.data.model.RefreshTokenRequest;
import com.risingkey.app.data.model.SceneActionRequest;
import com.risingkey.app.data.model.SceneNew;
import com.risingkey.app.data.model.SecurityVerifyReq;
import com.risingkey.app.data.model.TimeSyncRequest;
import com.risingkey.app.data.model.TimeSyncResponse;
import com.risingkey.app.data.model.VehicleDriverState;
import com.risingkey.app.data.model.VehicleInfo;
import com.risingkey.app.data.model.VehicleStatus;
import com.risingkey.app.data.model.VinRequest;
import com.risingkey.app.data.model.WhiteBoxInitRequest;
import java.util.List;
import kotlinx.serialization.json.I000;
import o0.Gt;
import o0.InterfaceC0068Fd;
import o0.InterfaceC0223Qc;
import o0.InterfaceC1636yu;
import o0.R3;
import o0.Yx;
import o0.o1o0Io0;

/* JADX INFO: compiled from: r8-map-id-61dbec367afdf75d7a9f5db7c96307189557e2347ce401e847fafa8e1f82415c */
/* JADX INFO: loaded from: C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\classes.dex */
public interface TspApiService {
    @Gt("cti/api/travel/scene/close")
    Object closeSmartTravelScene(@o1o0Io0 SceneActionRequest sceneActionRequest, R3<? super BaseResponse<I000>> r3);

    @Gt("car/account/configCurrentVehicle")
    Object configCurrentVehicle(@o1o0Io0 VinRequest vinRequest, R3<? super BaseResponse<I000>> r3);

    @Gt("car/btk/downloadKey")
    Object downloadDigitalKey(@o1o0Io0 DownloadKeyRequest downloadKeyRequest, R3<? super BaseResponse<I000>> r3);

    @Gt("cti/api/travel/scene/execute")
    Object executeSmartTravelScene(@o1o0Io0 SceneActionRequest sceneActionRequest, R3<? super BaseResponse<I000>> r3);

    @Gt("car/btk/generate")
    Object generateBleCalibration(@InterfaceC0068Fd("vin") String str, @o1o0Io0 QueryCalibrationBody queryCalibrationBody, R3<? super BaseResponse<CalibrationGenerateResponse>> r3);

    @InterfaceC0223Qc("biz/cvl/shadow/getCarStatus")
    Object getCarStatus(@Yx("vin") String str, R3<? super BaseResponse<VehicleDriverState>> r3);

    @Gt("car/api/app/currentVehicle")
    Object getCurrentVehicles(R3<? super BaseResponse<List<VehicleInfo>>> r3);

    @InterfaceC0223Qc("car/api/encryptKey")
    Object getEncryptKey(R3<? super BaseResponse<LoginInfo>> r3);

    @InterfaceC0223Qc("car/vehicle/getEntireCarInfo")
    Object getEntireCarInfo(@Yx("vin") String str, R3<? super BaseResponse<VehicleStatus>> r3);

    @Gt("car/api/app/getSimpleVehicleInfo")
    Object getSimpleVehicleInfo(@o1o0Io0 VinRequest vinRequest, R3<? super BaseResponse<VehicleInfo>> r3);

    @InterfaceC0223Qc("cti/api/travel/scene/detail/v2")
    Object getSmartTravelSceneDetail(@Yx("sceneId") long j, R3<? super BaseResponse<SceneNew>> r3);

    @InterfaceC0223Qc("cti/api/travel/scene/list/v2")
    Object getSmartTravelSceneList(@Yx("vin") String str, R3<? super BaseResponse<I000>> r3);

    @InterfaceC0223Qc("cvcc/controlDetail/vcResult")
    Object getVehicleCommandResult(@Yx("clientId") String str, @Yx("eventId") String str2, R3<? super BaseResponse<CommandResultResponse>> r3);

    @Gt("car/api/app/getVehicleDetail")
    Object getVehicleDetail(@o1o0Io0 VinRequest vinRequest, R3<? super BaseResponse<VehicleInfo>> r3);

    @Gt("car/btk/whiteBoxInitalize")
    Object initWhiteBox(@o1o0Io0 WhiteBoxInitRequest whiteBoxInitRequest, R3<? super BaseResponse<I000>> r3);

    @Gt("car/api/login")
    Object loginByPassword(@o1o0Io0 PasswordLoginRequest passwordLoginRequest, R3<? super BaseResponse<LoginInfo>> r3);

    @Gt("car/account/smsLogin")
    Object loginBySms(@o1o0Io0 SecurityVerifyReq securityVerifyReq, R3<? super BaseResponse<LoginInfo>> r3);

    @Gt("cvcc/controlDetail/{command_type}")
    Object postVehicleCommand(@InterfaceC1636yu("command_type") String str, @o1o0Io0 CommandRequest commandRequest, R3<? super BaseResponse<CommandSubmitResponse>> r3);

    @Gt("car/btk/queryKey")
    Object queryDigitalKey(@o1o0Io0 QueryKeyRequest queryKeyRequest, R3<? super BaseResponse<I000>> r3);

    @Gt("car/account/refreshToken")
    Object refreshToken(@o1o0Io0 RefreshTokenRequest refreshTokenRequest, R3<? super BaseResponse<LoginInfo>> r3);

    @Gt("car/account/smsCode")
    Object requestSmsCode(@o1o0Io0 AuthCodeReq authCodeReq, R3<? super BaseResponse<I000>> r3);

    @Gt("car/btk/timeSync")
    Object syncDigitalKeyRtc(@o1o0Io0 TimeSyncRequest timeSyncRequest, R3<? super BaseResponse<TimeSyncResponse>> r3);

    @Gt("cti/api/travel/scene/update/v2")
    Object updateSmartTravelScene(@o1o0Io0 SceneNew sceneNew, R3<? super BaseResponse<I000>> r3);

    @Gt("car/mno/wakeup")
    Object wakeupVehicle(@o1o0Io0 VinRequest vinRequest, R3<? super BaseResponse<I000>> r3);
}
