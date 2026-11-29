package com.isis.regimen.ui.theme

import android.app.Activity
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp
import androidx.core.view.WindowCompat
import com.isis.regimen.model.ThemePreference

object IsisPalette {
    val LightBackground = Color(0xFFF7F7F5)
    val LightSurface = Color(0xFFFFFFFF)
    val LightSurfaceSubtle = Color(0xFFEFECE6)
    val LightOutline = Color(0xFFDFDDD6)
    val LightTextPrimary = Color(0xFF161615)
    val LightTextSecondary = Color(0xFF5D5C57)
    val LightPrimary = Color(0xFF1E5B41)
    val LightOnPrimary = Color(0xFFFFFFFF)
    val LightPrimaryContainer = Color(0xFFE4EFEA)
    val LightAmber = Color(0xFF8F5412)
    val LightAmberContainer = Color(0xFFF7EFE4)
    val LightDanger = Color(0xFF962B2B)
    val LightDangerContainer = Color(0xFFF9EAEA)

    val DarkBackground = Color(0xFF111110)
    val DarkSurface = Color(0xFF191918)
    val DarkSurfaceSubtle = Color(0xFF222220)
    val DarkOutline = Color(0xFF2D2D2A)
    val DarkTextPrimary = Color(0xFFECECE8)
    val DarkTextSecondary = Color(0xFF96958E)
    val DarkPrimary = Color(0xFF56A884)
    val DarkOnPrimary = Color(0xFF0B1F16)
    val DarkPrimaryContainer = Color(0xFF192E24)
    val DarkAmber = Color(0xFFD69E4E)
    val DarkAmberContainer = Color(0xFF2A2115)
    val DarkDanger = Color(0xFFD96E6E)
    val DarkDangerContainer = Color(0xFF2B1818)
}

private val LightColors = lightColorScheme(
    primary = IsisPalette.LightPrimary,
    onPrimary = IsisPalette.LightOnPrimary,
    primaryContainer = IsisPalette.LightPrimaryContainer,
    onPrimaryContainer = IsisPalette.LightPrimary,
    background = IsisPalette.LightBackground,
    onBackground = IsisPalette.LightTextPrimary,
    surface = IsisPalette.LightSurface,
    onSurface = IsisPalette.LightTextPrimary,
    surfaceVariant = IsisPalette.LightSurfaceSubtle,
    onSurfaceVariant = IsisPalette.LightTextSecondary,
    outline = IsisPalette.LightOutline,
    outlineVariant = IsisPalette.LightOutline,
    error = IsisPalette.LightDanger,
    errorContainer = IsisPalette.LightDangerContainer
)

private val DarkColors = darkColorScheme(
    primary = IsisPalette.DarkPrimary,
    onPrimary = IsisPalette.DarkOnPrimary,
    primaryContainer = IsisPalette.DarkPrimaryContainer,
    onPrimaryContainer = IsisPalette.DarkPrimary,
    background = IsisPalette.DarkBackground,
    onBackground = IsisPalette.DarkTextPrimary,
    surface = IsisPalette.DarkSurface,
    onSurface = IsisPalette.DarkTextPrimary,
    surfaceVariant = IsisPalette.DarkSurfaceSubtle,
    onSurfaceVariant = IsisPalette.DarkTextSecondary,
    outline = IsisPalette.DarkOutline,
    outlineVariant = IsisPalette.DarkOutline,
    error = IsisPalette.DarkDanger,
    errorContainer = IsisPalette.DarkDangerContainer
)

private val RestrainedTypography = Typography(
    titleLarge = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.SemiBold,
        fontSize = 20.sp,
        lineHeight = 26.sp,
        letterSpacing = (-0.2).sp
    ),
    titleMedium = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.SemiBold,
        fontSize = 15.sp,
        lineHeight = 20.sp
    ),
    bodyMedium = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Normal,
        fontSize = 13.5.sp,
        lineHeight = 19.sp
    ),
    bodySmall = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Normal,
        fontSize = 12.sp,
        lineHeight = 17.sp
    ),
    labelMedium = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Medium,
        fontSize = 11.5.sp,
        lineHeight = 15.sp
    ),
    labelSmall = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Medium,
        fontSize = 10.5.sp,
        lineHeight = 14.sp
    )
)

@Composable
fun IsisTheme(
    preference: ThemePreference,
    content: @Composable () -> Unit
) {
    val useDark = when (preference) {
        ThemePreference.DARK -> true
        ThemePreference.LIGHT -> false
        ThemePreference.SYSTEM -> isSystemInDarkTheme()
    }

    val view = LocalView.current
    if (!view.isInEditMode) {
        SideEffect {
            val window = (view.context as? Activity)?.window
            if (window != null) {
                // Keep status/navigation bar icons legible against the selected
                // in-app theme, not only against the system theme.
                WindowCompat.getInsetsController(window, view).apply {
                    isAppearanceLightStatusBars = !useDark
                    isAppearanceLightNavigationBars = !useDark
                }
            }
        }
    }

    MaterialTheme(
        colorScheme = if (useDark) DarkColors else LightColors,
        typography = RestrainedTypography,
        content = content
    )
}
