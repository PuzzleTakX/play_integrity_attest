package dev.playintegrity.attest

import kotlin.test.Test
import kotlin.test.assertEquals

/*
 * This demonstrates a simple unit test of the Kotlin portion of this plugin's implementation.
 *
 * Once you have built the plugin's example app, you can run these tests from the command
 * line by running `./gradlew testDebugUnitTest` in the `example/android/` directory, or
 * you can run them directly from IDEs that support JUnit such as Android Studio.
 */

internal class PlayIntegrityAttestPluginTest {
    @Test
    fun emptyNonce_returnsInvalidArgument() {
        val plugin = PlayIntegrityAttestPlugin()
        var result: Result<String>? = null
        plugin.requestIntegrityToken("", 123L) { result = it }
        assertEquals("INVALID_ARGUMENT", (result?.exceptionOrNull() as FlutterError).code)
    }

    @Test
    fun detachedPlugin_returnsUnknown() {
        val plugin = PlayIntegrityAttestPlugin()
        var result: Result<String>? = null
        plugin.requestIntegrityToken("MDEyMzQ1Njc4OWFiY2RlZg", 123L) { result = it }
        assertEquals("UNKNOWN", (result?.exceptionOrNull() as FlutterError).code)
    }
}
