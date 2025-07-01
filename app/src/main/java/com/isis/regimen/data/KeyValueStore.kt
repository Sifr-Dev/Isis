package com.isis.regimen.data

import android.content.Context
import android.content.SharedPreferences
import androidx.core.content.edit

/**
 * Minimal persistence seam. Production uses SharedPreferences; JVM tests use an
 * in-memory implementation so repository behaviour can be verified without an
 * emulator.
 */
interface KeyValueStore {
    fun contains(key: String): Boolean
    fun getString(key: String, defaultValue: String?): String?
    fun putString(key: String, value: String)
    fun getStringSet(key: String, defaultValue: Set<String>): Set<String>
    fun putStringSet(key: String, value: Set<String>)
    fun getBoolean(key: String, defaultValue: Boolean): Boolean
    fun putBoolean(key: String, value: Boolean)
    fun getInt(key: String, defaultValue: Int): Int
    fun putInt(key: String, value: Int)
    fun remove(key: String)
}

class SharedPreferencesStore(private val prefs: SharedPreferences) : KeyValueStore {
    override fun contains(key: String): Boolean = prefs.contains(key)

    override fun getString(key: String, defaultValue: String?): String? =
        prefs.getString(key, defaultValue)

    override fun putString(key: String, value: String) {
        prefs.edit { putString(key, value) }
    }

    override fun getStringSet(key: String, defaultValue: Set<String>): Set<String> =
        prefs.getStringSet(key, defaultValue)?.toSet() ?: defaultValue

    override fun putStringSet(key: String, value: Set<String>) {
        prefs.edit { putStringSet(key, value) }
    }

    override fun getBoolean(key: String, defaultValue: Boolean): Boolean =
        prefs.getBoolean(key, defaultValue)

    override fun putBoolean(key: String, value: Boolean) {
        prefs.edit { putBoolean(key, value) }
    }

    override fun getInt(key: String, defaultValue: Int): Int = prefs.getInt(key, defaultValue)

    override fun putInt(key: String, value: Int) {
        prefs.edit { putInt(key, value) }
    }

    override fun remove(key: String) {
        prefs.edit { remove(key) }
    }
}

internal fun regimenStore(context: Context): KeyValueStore =
    SharedPreferencesStore(
        context.applicationContext.getSharedPreferences(
            RegimenRepository.PREFERENCES_NAME,
            Context.MODE_PRIVATE
        )
    )
