package dev.playintegrity.attest

import android.content.Context
import com.google.android.play.core.integrity.IntegrityManagerFactory
import com.google.android.play.core.integrity.IntegrityServiceException
import com.google.android.play.core.integrity.IntegrityTokenRequest
import com.google.android.play.core.integrity.model.IntegrityErrorCode
import io.flutter.embedding.engine.plugins.FlutterPlugin

/** PlayIntegrityAttestPlugin */
class PlayIntegrityAttestPlugin :
    FlutterPlugin,
    PlayIntegrityHostApi {
    private var applicationContext: Context? = null
    private val pending = mutableSetOf<(Result<String>) -> Unit>()

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        applicationContext = flutterPluginBinding.applicationContext
        PlayIntegrityHostApi.setUp(flutterPluginBinding.binaryMessenger, this)
    }

    override fun requestIntegrityToken(
        nonce: String,
        cloudProjectNumber: Long,
        callback: (Result<String>) -> Unit,
    ) {
        if (nonce.isBlank() || cloudProjectNumber <= 0) {
            callback(Result.failure(FlutterError("INVALID_ARGUMENT", "Nonce must not be empty and project number must be positive.", null)))
            return
        }
        val context = applicationContext
        if (context == null) {
            callback(Result.failure(FlutterError("UNKNOWN", "Plugin is not attached to an engine.", null)))
            return
        }
        // Flutter lifecycle hooks and Task listeners execute on the main thread.
        pending.add(callback)
        fun complete(result: Result<String>) {
            if (pending.remove(callback)) callback(result)
        }
        try {
            val request = IntegrityTokenRequest.builder()
                .setNonce(nonce)
                .setCloudProjectNumber(cloudProjectNumber)
                .build()
            IntegrityManagerFactory.create(context).requestIntegrityToken(request)
                .addOnSuccessListener { response -> complete(Result.success(response.token())) }
                .addOnFailureListener { error -> complete(Result.failure(toFlutterError(error))) }
                .addOnCanceledListener {
                    complete(Result.failure(FlutterError("UNKNOWN", "Integrity request was cancelled.", null)))
                }
        } catch (error: Exception) {
            complete(Result.failure(toFlutterError(error)))
        }
    }

    private fun toFlutterError(error: Exception): FlutterError {
        if (error !is IntegrityServiceException) {
            return FlutterError("UNKNOWN", "Unable to request an integrity token.", null)
        }
        val code = when (error.errorCode) {
            IntegrityErrorCode.API_NOT_AVAILABLE -> "API_NOT_AVAILABLE"
            IntegrityErrorCode.PLAY_STORE_NOT_FOUND -> "PLAY_STORE_NOT_FOUND"
            IntegrityErrorCode.NETWORK_ERROR -> "NETWORK_ERROR"
            IntegrityErrorCode.PLAY_STORE_ACCOUNT_NOT_FOUND -> "PLAY_STORE_ACCOUNT_NOT_FOUND"
            IntegrityErrorCode.APP_NOT_INSTALLED -> "APP_NOT_INSTALLED"
            IntegrityErrorCode.PLAY_SERVICES_NOT_FOUND -> "PLAY_SERVICES_NOT_FOUND"
            IntegrityErrorCode.APP_UID_MISMATCH -> "APP_UID_MISMATCH"
            IntegrityErrorCode.TOO_MANY_REQUESTS -> "TOO_MANY_REQUESTS"
            IntegrityErrorCode.CANNOT_BIND_TO_SERVICE -> "CANNOT_BIND_TO_SERVICE"
            IntegrityErrorCode.NONCE_TOO_SHORT -> "NONCE_TOO_SHORT"
            IntegrityErrorCode.NONCE_TOO_LONG -> "NONCE_TOO_LONG"
            IntegrityErrorCode.GOOGLE_SERVER_UNAVAILABLE -> "GOOGLE_SERVER_UNAVAILABLE"
            IntegrityErrorCode.NONCE_IS_NOT_BASE64 -> "NONCE_IS_NOT_BASE64"
            IntegrityErrorCode.PLAY_STORE_VERSION_OUTDATED -> "PLAY_STORE_VERSION_OUTDATED"
            IntegrityErrorCode.PLAY_SERVICES_VERSION_OUTDATED -> "PLAY_SERVICES_VERSION_OUTDATED"
            IntegrityErrorCode.CLOUD_PROJECT_NUMBER_IS_INVALID -> "CLOUD_PROJECT_NUMBER_IS_INVALID"
            IntegrityErrorCode.CLIENT_TRANSIENT_ERROR -> "CLIENT_TRANSIENT_ERROR"
            IntegrityErrorCode.INTERNAL_ERROR -> "INTERNAL_ERROR"
            else -> "UNKNOWN"
        }
        return FlutterError(code, "Play Integrity request failed: $code (${error.errorCode}).", null)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        PlayIntegrityHostApi.setUp(binding.binaryMessenger, null)
        applicationContext = null
        val callbacks = pending.toList()
        pending.clear()
        callbacks.forEach {
            it(Result.failure(FlutterError("UNKNOWN", "Flutter engine detached during the request.", null)))
        }
    }
}
