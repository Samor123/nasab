package com.example.nasab

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyPermanentlyInvalidatedException
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.security.GeneralSecurityException
import java.security.KeyStore
import java.security.SecureRandom
import java.security.UnrecoverableKeyException
import javax.crypto.AEADBadTagException
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class MainActivity : FlutterActivity() {
    private val keyStoreLock = Any()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "nasab/device_key_store",
        ).setMethodCallHandler { call: MethodCall, result: MethodChannel.Result ->
            if (call.method == "getOrCreateDatabaseKey") {
                handleGetOrCreateDatabaseKey(call.argument<String>("namespace"), result)
            } else {
                result.notImplemented()
            }
        }
    }

    private fun handleGetOrCreateDatabaseKey(
        namespace: String?,
        result: MethodChannel.Result,
    ) {
        if (namespace != "production" && namespace != "development") {
            result.error(INVALID_NAMESPACE, "Invalid namespace", null)
            return
        }
        synchronized(keyStoreLock) {
            try {
                val keyStore = KeyStore.getInstance("AndroidKeyStore")
                keyStore.load(null)
                val alias = "nasab_db_key_$namespace"
                val preferences = getSharedPreferences(
                    KEY_STORE_PREFERENCES,
                    Context.MODE_PRIVATE,
                )
                val preferenceKey = WRAPPED_KEY_PREFIX + namespace
                val storedEnvelope = preferences.getString(preferenceKey, null)
                if (storedEnvelope != null) {
                    result.success(unwrapKey(storedEnvelope, keyStore, alias))
                    return
                }
                if (keyStore.containsAlias(alias)) {
                    result.error(
                        WRAPPED_KEY_CORRUPT,
                        "Wrapped key envelope is missing",
                        null,
                    )
                    return
                }
                result.success(
                    createWrappedKey(keyStore, alias, preferences, preferenceKey),
                )
            } catch (failure: KeyStoreFailure) {
                result.error(failure.code, failure.message, null)
            } catch (_: GeneralSecurityException) {
                result.error(KEYSTORE_UNAVAILABLE, "Key store unavailable", null)
            } catch (_: Exception) {
                result.error(KEYSTORE_UNAVAILABLE, "Key store unavailable", null)
            }
        }
    }

    private fun createWrappedKey(
        keyStore: KeyStore,
        alias: String,
        preferences: android.content.SharedPreferences,
        preferenceKey: String,
    ): String {
        val keyGenerator = KeyGenerator.getInstance(
            KeyProperties.KEY_ALGORITHM_AES,
            "AndroidKeyStore",
        )
        keyGenerator.init(
            KeyGenParameterSpec.Builder(
                alias,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
            )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .setRandomizedEncryptionRequired(true)
                .build(),
        )
        val wrappingKey = keyGenerator.generateKey()
        try {
            val rawKey = generateRandomKeyHex()
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.ENCRYPT_MODE, wrappingKey)
            val ciphertext = cipher.doFinal(rawKey.toByteArray(Charsets.UTF_8))
            val envelope = "v1:" +
                Base64.encodeToString(cipher.iv, Base64.NO_WRAP) +
                ":" +
                Base64.encodeToString(ciphertext, Base64.NO_WRAP)
            val committed = preferences.edit()
                .putString(preferenceKey, envelope)
                .commit()
            if (!committed) {
                deleteEntryQuietly(keyStore, alias)
                throw KeyStoreFailure(
                    PREF_WRITE_FAILED,
                    "Could not persist wrapped key",
                )
            }
            return rawKey
        } catch (failure: KeyStoreFailure) {
            deleteEntryQuietly(keyStore, alias)
            throw failure
        } catch (error: Exception) {
            deleteEntryQuietly(keyStore, alias)
            throw error
        }
    }

    private fun unwrapKey(envelope: String, keyStore: KeyStore, alias: String): String {
        val parts = envelope.split(":")
        if (parts.size != 3 || parts[0] != "v1") {
            throw KeyStoreFailure(WRAPPED_KEY_CORRUPT, "Invalid wrapped key envelope")
        }
        val iv: ByteArray
        val ciphertext: ByteArray
        try {
            iv = Base64.decode(parts[1], Base64.NO_WRAP)
            ciphertext = Base64.decode(parts[2], Base64.NO_WRAP)
        } catch (_: IllegalArgumentException) {
            throw KeyStoreFailure(WRAPPED_KEY_CORRUPT, "Invalid wrapped key encoding")
        }
        if (iv.isEmpty() || ciphertext.isEmpty()) {
            throw KeyStoreFailure(WRAPPED_KEY_CORRUPT, "Empty wrapped key envelope")
        }
        val secretKey: SecretKey = try {
            val key = keyStore.getKey(alias, null)
            if (key is SecretKey) {
                key
            } else {
                throw KeyStoreFailure(WRAPPED_KEY_CORRUPT, "Wrapping key is missing")
            }
        } catch (failure: KeyStoreFailure) {
            throw failure
        } catch (_: KeyPermanentlyInvalidatedException) {
            throw KeyStoreFailure(WRAPPED_KEY_CORRUPT, "Wrapping key was invalidated")
        } catch (_: UnrecoverableKeyException) {
            throw KeyStoreFailure(WRAPPED_KEY_CORRUPT, "Wrapping key is unrecoverable")
        } catch (_: GeneralSecurityException) {
            throw KeyStoreFailure(KEYSTORE_UNAVAILABLE, "Key store unavailable")
        }
        val plaintext: ByteArray
        try {
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.DECRYPT_MODE, secretKey, GCMParameterSpec(128, iv))
            plaintext = cipher.doFinal(ciphertext)
        } catch (_: AEADBadTagException) {
            throw KeyStoreFailure(WRAPPED_KEY_CORRUPT, "Wrapped key authentication failed")
        } catch (_: KeyPermanentlyInvalidatedException) {
            throw KeyStoreFailure(WRAPPED_KEY_CORRUPT, "Wrapping key was invalidated")
        } catch (_: GeneralSecurityException) {
            throw KeyStoreFailure(WRAPPED_KEY_CORRUPT, "Wrapped key could not be decrypted")
        }
        val key = String(plaintext, Charsets.UTF_8)
        if (!isLowercaseHexKey(key)) {
            throw KeyStoreFailure(WRAPPED_KEY_CORRUPT, "Wrapped key is invalid")
        }
        return key
    }

    private fun generateRandomKeyHex(): String {
        val bytes = ByteArray(32)
        SecureRandom().nextBytes(bytes)
        val alphabet = "0123456789abcdef"
        val chars = CharArray(64)
        for (index in bytes.indices) {
            val value = bytes[index].toInt() and 0xFF
            chars[index * 2] = alphabet[value ushr 4]
            chars[index * 2 + 1] = alphabet[value and 0x0F]
        }
        return String(chars)
    }

    private fun isLowercaseHexKey(value: String): Boolean {
        if (value.length != 64) {
            return false
        }
        return value.all { character ->
            character in '0'..'9' || character in 'a'..'f'
        }
    }

    private fun deleteEntryQuietly(keyStore: KeyStore, alias: String) {
        try {
            if (keyStore.containsAlias(alias)) {
                keyStore.deleteEntry(alias)
            }
        } catch (_: Exception) {
            // Best effort cleanup of a newly created key after a failed write.
        }
    }

    private class KeyStoreFailure(
        val code: String,
        message: String,
    ) : Exception(message)

    private companion object {
        private const val KEY_STORE_PREFERENCES = "nasab_device_key_store"
        private const val WRAPPED_KEY_PREFIX = "wrapped_key_"
        private const val KEYSTORE_UNAVAILABLE = "KEYSTORE_UNAVAILABLE"
        private const val KEY_INVALID = "KEY_INVALID"
        private const val WRAPPED_KEY_CORRUPT = "WRAPPED_KEY_CORRUPT"
        private const val PREF_WRITE_FAILED = "PREF_WRITE_FAILED"
        private const val INVALID_NAMESPACE = "INVALID_NAMESPACE"
    }
}
