package com.isis.regimen.ui

import android.app.DatePickerDialog
import android.app.TimePickerDialog
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Add
import androidx.compose.material.icons.outlined.CheckCircle
import androidx.compose.material.icons.outlined.Close
import androidx.compose.material.icons.outlined.DarkMode
import androidx.compose.material.icons.outlined.Delete
import androidx.compose.material.icons.outlined.LightMode
import androidx.compose.material.icons.outlined.Medication
import androidx.compose.material.icons.outlined.MenuBook
import androidx.compose.material.icons.outlined.Notifications
import androidx.compose.material.icons.outlined.Pause
import androidx.compose.material.icons.outlined.PlayArrow
import androidx.compose.material.icons.outlined.RadioButtonUnchecked
import androidx.compose.material.icons.outlined.Refresh
import androidx.compose.material.icons.outlined.Schedule
import androidx.compose.material.icons.outlined.Search
import androidx.compose.material.icons.outlined.Settings
import androidx.compose.material.icons.outlined.Timer
import androidx.compose.material.icons.outlined.Translate
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Slider
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.isis.regimen.R
import com.isis.regimen.data.RegimenRepository
import com.isis.regimen.model.ActiveTimerState
import com.isis.regimen.model.AppLanguage
import com.isis.regimen.model.ChecklistEntry
import com.isis.regimen.model.DaySlot
import com.isis.regimen.model.DrugMonograph
import com.isis.regimen.model.MedicationItem
import com.isis.regimen.model.TargetZone
import com.isis.regimen.model.ThemePreference
import com.isis.regimen.network.CanonicalDrugSearchService
import com.isis.regimen.network.CanonicalSearchResult
import com.isis.regimen.notifications.NotificationHelper
import com.isis.regimen.timer.AbsorptionTimerService
import com.isis.regimen.ui.theme.IsisPalette
import com.isis.regimen.ui.theme.IsisTheme
import kotlinx.coroutines.launch
import java.time.LocalDate
import java.util.UUID
import kotlin.math.roundToInt

private enum class MainTab {
    TODAY, TIMERS, MEDICATIONS, SETTINGS
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun IsisApp(repository: RegimenRepository) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()

    var language by remember { mutableStateOf(repository.getLanguage()) }
    var themePref by remember { mutableStateOf(repository.getThemePreference()) }
    var selectedTab by remember { mutableStateOf(MainTab.TODAY) }
    var refreshTick by remember { mutableIntStateOf(0) }
    var disclaimerAccepted by remember { mutableStateOf(repository.hasAcceptedDisclaimer()) }

    var journalTarget by remember { mutableStateOf<JournalViewerPayload?>(null) }
    var addMedicationDraft by remember { mutableStateOf<AddMedicationDraft?>(null) }

    LaunchedEffect(Unit) {
        AbsorptionTimerService.syncFromStorage(context)
    }

    val activeTimer by AbsorptionTimerService.timerFlow.collectAsState()
    val layoutDirection = if (language == AppLanguage.AR) LayoutDirection.Rtl else LayoutDirection.Ltr

    IsisTheme(preference = themePref) {
        CompositionLocalProvider(LocalLayoutDirection provides layoutDirection) {
            if (!disclaimerAccepted) {
                DisclaimerScreen(
                    language = language,
                    onToggleLanguage = {
                        val next = if (language == AppLanguage.EN) AppLanguage.AR else AppLanguage.EN
                        language = next
                        repository.setLanguage(next)
                    },
                    onAccept = {
                        repository.setDisclaimerAccepted(true)
                        disclaimerAccepted = true
                    }
                )
                return@CompositionLocalProvider
            }

            Scaffold(
                containerColor = MaterialTheme.colorScheme.background,
                topBar = {
                    IsisTopBar(
                        language = language,
                        themePref = themePref,
                        protocolDay = repository.getCurrentProtocolDay(),
                        onToggleLanguage = {
                            val next = if (language == AppLanguage.EN) AppLanguage.AR else AppLanguage.EN
                            language = next
                            repository.setLanguage(next)
                        },
                        onCycleTheme = {
                            val next = when (themePref) {
                                ThemePreference.SYSTEM -> ThemePreference.LIGHT
                                ThemePreference.LIGHT -> ThemePreference.DARK
                                ThemePreference.DARK -> ThemePreference.SYSTEM
                            }
                            themePref = next
                            repository.setThemePreference(next)
                        }
                    )
                },
                bottomBar = {
                    IsisBottomNav(
                        language = language,
                        selectedTab = selectedTab,
                        onSelectTab = { selectedTab = it }
                    )
                }
            ) { innerPadding ->
                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(innerPadding)
                ) {
                    if (activeTimer != null) {
                        ActiveTimerBanner(
                            timer = activeTimer!!,
                            language = language,
                            onPauseResume = {
                                AbsorptionTimerService.sendCommand(
                                    context,
                                    AbsorptionTimerService.ACTION_PAUSE_RESUME
                                )
                            },
                            onAddMinute = {
                                AbsorptionTimerService.sendCommand(
                                    context,
                                    AbsorptionTimerService.ACTION_ADD_MINUTE
                                )
                            },
                            onStop = {
                                AbsorptionTimerService.sendCommand(
                                    context,
                                    AbsorptionTimerService.ACTION_STOP
                                )
                            }
                        )
                    }

                    Box(modifier = Modifier.weight(1f)) {
                        when (selectedTab) {
                            MainTab.TODAY -> TodayChecklistScreen(
                                repository = repository,
                                language = language,
                                refreshTick = refreshTick,
                                onToggleEntry = { key ->
                                    repository.toggleEntryCompletion(key)
                                    refreshTick++
                                },
                                onResetToday = {
                                    repository.clearTodayChecklist()
                                    refreshTick++
                                },
                                onStartTimer = { id, labelEn, labelAr, mins ->
                                    AbsorptionTimerService.startTimer(
                                        context = context,
                                        id = id,
                                        labelEn = labelEn,
                                        labelAr = labelAr,
                                        durationMinutes = mins
                                    )
                                },
                                onOpenJournal = { med ->
                                    journalTarget = JournalViewerPayload(
                                        titleEn = med.nameEn,
                                        titleAr = med.nameAr,
                                        monograph = med.monograph,
                                        canAddToRegimen = false,
                                        onAddClicked = null
                                    )
                                },
                                onOpenMedications = { selectedTab = MainTab.MEDICATIONS }
                            )

                            MainTab.TIMERS -> TimersScreen(
                                language = language,
                                activeTimer = activeTimer,
                                onStartTimer = { id, labelEn, labelAr, mins ->
                                    AbsorptionTimerService.startTimer(
                                        context = context,
                                        id = id,
                                        labelEn = labelEn,
                                        labelAr = labelAr,
                                        durationMinutes = mins
                                    )
                                },
                                onPauseResume = {
                                    AbsorptionTimerService.sendCommand(
                                        context,
                                        AbsorptionTimerService.ACTION_PAUSE_RESUME
                                    )
                                },
                                onAddMinute = {
                                    AbsorptionTimerService.sendCommand(
                                        context,
                                        AbsorptionTimerService.ACTION_ADD_MINUTE
                                    )
                                },
                                onStop = {
                                    AbsorptionTimerService.sendCommand(
                                        context,
                                        AbsorptionTimerService.ACTION_STOP
                                    )
                                }
                            )

                            MainTab.MEDICATIONS -> MedicationsAndSearchScreen(
                                repository = repository,
                                language = language,
                                refreshTick = refreshTick,
                                onOpenJournalFromSearch = { hit ->
                                    journalTarget = JournalViewerPayload(
                                        titleEn = hit.titleEn,
                                        titleAr = hit.titleAr,
                                        monograph = hit.monograph,
                                        canAddToRegimen = true,
                                        onAddClicked = {
                                            journalTarget = null
                                            addMedicationDraft = AddMedicationDraft.fromSearchResult(hit)
                                        }
                                    )
                                },
                                onQuickAddFromSearch = { hit ->
                                    addMedicationDraft = AddMedicationDraft.fromSearchResult(hit)
                                },
                                onOpenManualAdd = {
                                    addMedicationDraft = AddMedicationDraft.empty()
                                },
                                onOpenExistingJournal = { med ->
                                    journalTarget = JournalViewerPayload(
                                        titleEn = med.nameEn,
                                        titleAr = med.nameAr,
                                        monograph = med.monograph,
                                        canAddToRegimen = false,
                                        onAddClicked = null
                                    )
                                },
                                onRemoveMedication = { medId ->
                                    repository.removeMedication(medId)
                                    refreshTick++
                                }
                            )

                            MainTab.SETTINGS -> SettingsScreen(
                                repository = repository,
                                language = language,
                                themePref = themePref,
                                refreshTick = refreshTick,
                                onLanguageChange = {
                                    language = it
                                    repository.setLanguage(it)
                                },
                                onThemeChange = {
                                    themePref = it
                                    repository.setThemePreference(it)
                                },
                                onSettingsMutated = {
                                    NotificationHelper.scheduleAllEnabledReminders(context, repository)
                                    refreshTick++
                                },
                                onTestNotification = {
                                    NotificationHelper.showTestNotification(context)
                                },
                                onShowDisclaimer = { disclaimerAccepted = false }
                            )
                        }
                    }
                }
            }

            if (journalTarget != null) {
                CanonicalJournalSheet(
                    payload = journalTarget!!,
                    appLanguage = language,
                    onDismiss = { journalTarget = null }
                )
            }

            if (addMedicationDraft != null) {
                AddMedicationSheet(
                    draft = addMedicationDraft!!,
                    language = language,
                    onDismiss = { addMedicationDraft = null },
                    onConfirmSave = { newItem ->
                        scope.launch {
                            repository.addOrUpdateMedication(newItem)
                            NotificationHelper.scheduleAllEnabledReminders(context, repository)
                            addMedicationDraft = null
                            refreshTick++
                            selectedTab = MainTab.TODAY
                        }
                    }
                )
            }
        }
    }
}

@Composable
private fun DisclaimerScreen(
    language: AppLanguage,
    onToggleLanguage: () -> Unit,
    onAccept: () -> Unit
) {
    Surface(
        modifier = Modifier.fillMaxSize(),
        color = MaterialTheme.colorScheme.background
    ) {
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .windowInsetsPadding(WindowInsets.safeDrawing),
            contentPadding = PaddingValues(horizontal = 20.dp, vertical = 24.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            item {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = stringResource(R.string.app_name),
                        style = MaterialTheme.typography.titleLarge
                    )
                    Surface(
                        onClick = onToggleLanguage,
                        shape = RoundedCornerShape(6.dp),
                        color = MaterialTheme.colorScheme.surfaceVariant,
                        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
                    ) {
                        Text(
                            text = if (language == AppLanguage.EN) "عربي" else "EN",
                            style = MaterialTheme.typography.labelMedium,
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp)
                        )
                    }
                }
                Spacer(modifier = Modifier.height(8.dp))
                Text(
                    text = stringResource(R.string.disclaimer_title),
                    style = MaterialTheme.typography.titleLarge
                )
                Spacer(modifier = Modifier.height(6.dp))
                Text(
                    text = stringResource(R.string.disclaimer_intro),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }

            item {
                Surface(
                    shape = RoundedCornerShape(10.dp),
                    color = MaterialTheme.colorScheme.errorContainer,
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.error)
                ) {
                    Text(
                        text = stringResource(R.string.disclaimer_not_advice),
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.error,
                        modifier = Modifier.padding(14.dp)
                    )
                }
            }

            item {
                Text(
                    text = stringResource(R.string.disclaimer_emergency),
                    style = MaterialTheme.typography.bodySmall,
                    fontWeight = FontWeight.SemiBold
                )
            }

            item {
                Surface(
                    shape = RoundedCornerShape(10.dp),
                    color = MaterialTheme.colorScheme.surface,
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
                ) {
                    Column(modifier = Modifier.padding(14.dp)) {
                        Text(
                            text = stringResource(R.string.disclaimer_privacy_title),
                            style = MaterialTheme.typography.titleMedium
                        )
                        Spacer(modifier = Modifier.height(6.dp))
                        Text(
                            text = stringResource(R.string.disclaimer_privacy),
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                        Spacer(modifier = Modifier.height(8.dp))
                        Text(
                            text = stringResource(R.string.disclaimer_network),
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                }
            }

            item {
                Button(
                    onClick = onAccept,
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(48.dp),
                    shape = RoundedCornerShape(8.dp)
                ) {
                    Text(stringResource(R.string.disclaimer_accept))
                }
                Spacer(modifier = Modifier.height(8.dp))
                Text(
                    text = stringResource(R.string.disclaimer_footer),
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }
    }
}

@Composable
private fun IsisTopBar(
    language: AppLanguage,
    themePref: ThemePreference,
    protocolDay: Int,
    onToggleLanguage: () -> Unit,
    onCycleTheme: () -> Unit
) {
    Surface(
        modifier = Modifier.statusBarsPadding(),
        color = MaterialTheme.colorScheme.surface,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Box(
                    modifier = Modifier
                        .size(9.dp)
                        .clip(RoundedCornerShape(2.dp))
                        .background(MaterialTheme.colorScheme.primary)
                )
                Spacer(modifier = Modifier.width(8.dp))
                Text(
                    text = if (language == AppLanguage.AR) "إيزيس" else "Isis",
                    style = MaterialTheme.typography.titleLarge,
                    color = MaterialTheme.colorScheme.onSurface
                )
                Spacer(modifier = Modifier.width(10.dp))
                Surface(
                    shape = RoundedCornerShape(6.dp),
                    color = MaterialTheme.colorScheme.surfaceVariant,
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
                ) {
                    Text(
                        text = if (language == AppLanguage.AR) "اليوم ${protocolDay.coerceAtLeast(1)}" else "Day ${protocolDay.coerceAtLeast(1)}",
                        style = MaterialTheme.typography.labelMedium.copy(fontFeatureSettings = "tnum"),
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.padding(horizontal = 8.dp, vertical = 3.dp)
                    )
                }
            }

            Row(verticalAlignment = Alignment.CenterVertically) {
                Surface(
                    onClick = onToggleLanguage,
                    shape = RoundedCornerShape(6.dp),
                    color = MaterialTheme.colorScheme.surfaceVariant,
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
                ) {
                    Row(
                        modifier = Modifier.padding(horizontal = 9.dp, vertical = 5.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Icon(
                            imageVector = Icons.Outlined.Translate,
                            contentDescription = stringResource(R.string.cd_change_language),
                            modifier = Modifier.size(14.dp),
                            tint = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                        Spacer(modifier = Modifier.width(5.dp))
                        Text(
                            text = if (language == AppLanguage.EN) "عربي" else "EN",
                            style = MaterialTheme.typography.labelMedium,
                            fontWeight = FontWeight.SemiBold,
                            color = MaterialTheme.colorScheme.onSurface
                        )
                    }
                }

                Spacer(modifier = Modifier.width(6.dp))

                Surface(
                    onClick = onCycleTheme,
                    shape = RoundedCornerShape(6.dp),
                    color = MaterialTheme.colorScheme.surfaceVariant,
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
                ) {
                    Icon(
                        imageVector = when (themePref) {
                            ThemePreference.DARK -> Icons.Outlined.DarkMode
                            ThemePreference.LIGHT -> Icons.Outlined.LightMode
                            ThemePreference.SYSTEM -> Icons.Outlined.LightMode
                        },
                        contentDescription = stringResource(R.string.cd_change_theme),
                        modifier = Modifier
                            .padding(6.dp)
                            .size(16.dp),
                        tint = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
        }
    }
}

@Composable
private fun IsisBottomNav(
    language: AppLanguage,
    selectedTab: MainTab,
    onSelectTab: (MainTab) -> Unit
) {
    Surface(
        color = MaterialTheme.colorScheme.surface,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
    ) {
        NavigationBar(
            containerColor = MaterialTheme.colorScheme.surface,
            tonalElevation = 0.dp
        ) {
            val items = listOf(
                Triple(MainTab.TODAY, if (language == AppLanguage.AR) "اليوم" else "Today", Icons.Outlined.CheckCircle),
                Triple(MainTab.TIMERS, if (language == AppLanguage.AR) "المؤقتات" else "Timers", Icons.Outlined.Timer),
                Triple(MainTab.MEDICATIONS, if (language == AppLanguage.AR) "الأدوية" else "Drugs", Icons.Outlined.Medication),
                Triple(MainTab.SETTINGS, if (language == AppLanguage.AR) "الإعدادات" else "Settings", Icons.Outlined.Settings)
            )
            items.forEach { (tab, label, icon) ->
                NavigationBarItem(
                    selected = selectedTab == tab,
                    onClick = { onSelectTab(tab) },
                    icon = { Icon(icon, contentDescription = null, modifier = Modifier.size(20.dp)) },
                    label = { Text(label, style = MaterialTheme.typography.labelSmall) },
                    colors = NavigationBarItemDefaults.colors(
                        selectedIconColor = MaterialTheme.colorScheme.primary,
                        selectedTextColor = MaterialTheme.colorScheme.primary,
                        indicatorColor = MaterialTheme.colorScheme.primaryContainer,
                        unselectedIconColor = MaterialTheme.colorScheme.onSurfaceVariant,
                        unselectedTextColor = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                )
            }
        }
    }
}

@Composable
private fun ActiveTimerBanner(
    timer: ActiveTimerState,
    language: AppLanguage,
    onPauseResume: () -> Unit,
    onAddMinute: () -> Unit,
    onStop: () -> Unit
) {
    val progressDescription = stringResource(R.string.cd_timer_progress)
    val progress = if (timer.totalSeconds > 0) {
        ((timer.totalSeconds - timer.remainingSeconds).toFloat() / timer.totalSeconds.toFloat()).coerceIn(0f, 1f)
    } else 1f

    Surface(
        color = if (timer.isCompleted) MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.surfaceVariant,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
    ) {
        Column(modifier = Modifier.fillMaxWidth()) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 8.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = timer.displayLabel(language),
                        style = MaterialTheme.typography.labelMedium,
                        fontWeight = FontWeight.SemiBold,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                    Text(
                        text = if (timer.isCompleted) {
                            if (language == AppLanguage.AR) "انتهى الانتظار: يمكنك المتابعة" else "Complete: Safe for next step"
                        } else if (timer.isRunning) {
                            if (language == AppLanguage.AR) "قيد العد التنازلي..." else "Absorption wait active"
                        } else {
                            if (language == AppLanguage.AR) "متوقف مؤقتاً" else "Paused"
                        },
                        style = MaterialTheme.typography.labelSmall,
                        color = if (timer.isCompleted) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }

                Text(
                    text = AbsorptionTimerService.formatSeconds(timer.remainingSeconds),
                    style = MaterialTheme.typography.titleLarge.copy(
                        fontFamily = FontFamily.Monospace,
                        fontFeatureSettings = "tnum"
                    ),
                    color = if (timer.isCompleted) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurface
                )

                Spacer(modifier = Modifier.width(8.dp))

                Row(verticalAlignment = Alignment.CenterVertically) {
                    if (!timer.isCompleted) {
                        IconButton(onClick = onPauseResume, modifier = Modifier.size(32.dp)) {
                            Icon(
                                imageVector = if (timer.isRunning) Icons.Outlined.Pause else Icons.Outlined.PlayArrow,
                                contentDescription = stringResource(R.string.cd_pause_resume),
                                modifier = Modifier.size(18.dp)
                            )
                        }
                        TextButton(
                            onClick = onAddMinute,
                            contentPadding = PaddingValues(horizontal = 6.dp, vertical = 0.dp)
                        ) {
                            Text("+1m", style = MaterialTheme.typography.labelMedium)
                        }
                    }
                    IconButton(onClick = onStop, modifier = Modifier.size(32.dp)) {
                        Icon(
                            imageVector = Icons.Outlined.Close,
                            contentDescription = stringResource(R.string.cd_dismiss_timer),
                            modifier = Modifier.size(18.dp)
                        )
                    }
                }
            }
            LinearProgressIndicator(
                progress = { progress },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(2.dp)
                    .semantics { contentDescription = progressDescription },
                color = MaterialTheme.colorScheme.primary,
                trackColor = MaterialTheme.colorScheme.outline
            )
        }
    }
}

@Composable
private fun TodayChecklistScreen(
    repository: RegimenRepository,
    language: AppLanguage,
    refreshTick: Int,
    onToggleEntry: (String) -> Unit,
    onResetToday: () -> Unit,
    onStartTimer: (String, String, String, Int) -> Unit,
    onOpenJournal: (MedicationItem) -> Unit,
    onOpenMedications: () -> Unit
) {
    val entries = remember(refreshTick) { repository.getDailyChecklist() }
    val activeEntries = entries.filter { !it.isCourseExpired }
    val completedCount = activeEntries.count { it.isCompleted }
    val totalCount = activeEntries.size
    val progress = if (totalCount > 0) completedCount.toFloat() / totalCount.toFloat() else 0f

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item {
            Surface(
                shape = RoundedCornerShape(10.dp),
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
            ) {
                Column(modifier = Modifier.padding(14.dp)) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Column {
                            Text(
                                text = if (language == AppLanguage.AR) "تقدم الجرعات اليومية" else "Daily Regimen Progress",
                                style = MaterialTheme.typography.labelMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                            Spacer(modifier = Modifier.height(2.dp))
                            Text(
                                text = "$completedCount / $totalCount",
                                style = MaterialTheme.typography.titleLarge.copy(fontFeatureSettings = "tnum")
                            )
                        }

                        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            listOf(15, 30, 45).forEach { mins ->
                                OutlinedButton(
                                    onClick = {
                                        onStartTimer(
                                            "quick_$mins",
                                            "Wait Window ($mins min)",
                                            "فترة انتظار ($mins دقيقة)",
                                            mins
                                        )
                                    },
                                    shape = RoundedCornerShape(6.dp),
                                    contentPadding = PaddingValues(horizontal = 10.dp, vertical = 4.dp),
                                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
                                ) {
                                    Text(
                                        text = "${mins}m",
                                        style = MaterialTheme.typography.labelMedium.copy(fontFeatureSettings = "tnum"),
                                        color = MaterialTheme.colorScheme.onSurface
                                    )
                                }
                            }
                        }
                    }

                    Spacer(modifier = Modifier.height(10.dp))
                    LinearProgressIndicator(
                        progress = { progress },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(5.dp)
                            .clip(RoundedCornerShape(3.dp)),
                        color = MaterialTheme.colorScheme.primary,
                        trackColor = MaterialTheme.colorScheme.surfaceVariant
                    )
                }
            }
        }

        if (entries.isEmpty()) {
            item(key = "empty_today") {
                Surface(
                    shape = RoundedCornerShape(10.dp),
                    color = MaterialTheme.colorScheme.surface,
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
                ) {
                    Column(modifier = Modifier.padding(18.dp)) {
                        Text(
                            text = stringResource(R.string.empty_today_title),
                            style = MaterialTheme.typography.titleMedium
                        )
                        Spacer(modifier = Modifier.height(4.dp))
                        Text(
                            text = stringResource(R.string.empty_today_body),
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                        Spacer(modifier = Modifier.height(12.dp))
                        Button(onClick = onOpenMedications, shape = RoundedCornerShape(6.dp)) {
                            Icon(
                                imageVector = Icons.Outlined.Add,
                                contentDescription = null,
                                modifier = Modifier.size(16.dp)
                            )
                            Spacer(modifier = Modifier.width(6.dp))
                            Text(stringResource(R.string.empty_today_action))
                        }
                    }
                }
            }
        }

        for (slot in DaySlot.entries) {
            val slotEntries = entries.filter { it.slot == slot }
            if (slotEntries.isEmpty()) continue

            item(key = "header_${slot.id}") {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(top = 4.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = if (language == AppLanguage.AR) slot.titleAr else slot.titleEn.uppercase(),
                        style = MaterialTheme.typography.labelMedium,
                        fontWeight = FontWeight.SemiBold,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    val rem = repository.getReminderConfig(slot)
                    if (rem.enabled) {
                        Text(
                            text = "%02d:%02d".format(rem.hour, rem.minute),
                            style = MaterialTheme.typography.labelSmall.copy(fontFeatureSettings = "tnum"),
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                }
            }

            items(slotEntries, key = { it.entryKey }) { entry ->
                ChecklistDoseCard(
                    entry = entry,
                    language = language,
                    onToggle = { onToggleEntry(entry.entryKey) },
                    onStartWaitTimer = {
                        val med = entry.medication
                        val mins = med.waitTimerMinutes ?: 30
                        onStartTimer(
                            med.id,
                            med.waitTimerLabelEn.ifBlank { "${med.nameEn} Wait" },
                            med.waitTimerLabelAr.ifBlank { "انتظار ${med.nameAr}" },
                            mins
                        )
                    },
                    onOpenJournal = { onOpenJournal(entry.medication) }
                )
            }
        }

        item {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = 4.dp, bottom = 16.dp),
                horizontalArrangement = Arrangement.End
            ) {
                TextButton(onClick = onResetToday) {
                    Icon(
                        imageVector = Icons.Outlined.Refresh,
                        contentDescription = null,
                        modifier = Modifier.size(14.dp),
                        tint = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Spacer(modifier = Modifier.width(4.dp))
                    Text(
                        text = if (language == AppLanguage.AR) "إعادة ضبط اليوم" else "Reset Today",
                        style = MaterialTheme.typography.labelMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
        }
    }
}

@Composable
private fun ChecklistDoseCard(
    entry: ChecklistEntry,
    language: AppLanguage,
    onToggle: () -> Unit,
    onStartWaitTimer: () -> Unit,
    onOpenJournal: () -> Unit
) {
    val med = entry.medication
    val isDark = MaterialTheme.colorScheme.background == IsisPalette.DarkBackground

    val cardBorder = when {
        entry.isCourseExpired -> if (isDark) IsisPalette.DarkDanger else IsisPalette.LightDanger
        entry.isCompleted -> MaterialTheme.colorScheme.primary.copy(alpha = 0.45f)
        else -> MaterialTheme.colorScheme.outline
    }

    val cardBg = when {
        entry.isCourseExpired -> if (isDark) IsisPalette.DarkDangerContainer else IsisPalette.LightDangerContainer
        entry.isCompleted -> MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.35f)
        else -> MaterialTheme.colorScheme.surface
    }

    Surface(
        shape = RoundedCornerShape(10.dp),
        color = cardBg,
        border = BorderStroke(1.dp, cardBorder)
    ) {
        Column(modifier = Modifier.padding(14.dp)) {
            Row(
                verticalAlignment = Alignment.Top,
                horizontalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                IconButton(
                    onClick = { if (!entry.isCourseExpired) onToggle() },
                    modifier = Modifier.size(26.dp)
                ) {
                    Icon(
                        imageVector = if (entry.isCompleted) Icons.Outlined.CheckCircle else Icons.Outlined.RadioButtonUnchecked,
                        contentDescription = stringResource(R.string.cd_toggle_dose),
                        tint = when {
                            entry.isCourseExpired -> MaterialTheme.colorScheme.error
                            entry.isCompleted -> MaterialTheme.colorScheme.primary
                            else -> MaterialTheme.colorScheme.onSurfaceVariant
                        },
                        modifier = Modifier.size(22.dp)
                    )
                }

                Column(modifier = Modifier.weight(1f)) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(
                            text = med.displayName(language),
                            style = MaterialTheme.typography.titleMedium,
                            textDecoration = if (entry.isCompleted || entry.isCourseExpired) TextDecoration.LineThrough else TextDecoration.None,
                            color = if (entry.isCompleted) MaterialTheme.colorScheme.onSurfaceVariant else MaterialTheme.colorScheme.onSurface,
                            modifier = Modifier
                                .weight(1f)
                                .clickable { if (!entry.isCourseExpired) onToggle() }
                        )

                        IconButton(
                            onClick = onOpenJournal,
                            modifier = Modifier.size(28.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Outlined.MenuBook,
                                contentDescription = stringResource(R.string.cd_open_journal),
                                modifier = Modifier.size(16.dp),
                                tint = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }

                    Spacer(modifier = Modifier.height(4.dp))

                    Row(
                        modifier = Modifier.horizontalScroll(rememberScrollState()),
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        PillTag(
                            text = if (language == AppLanguage.AR) med.targetZone.labelAr else med.targetZone.labelEn
                        )
                        PillTag(text = med.displayDose(language))
                        if (med.maxDays != null) {
                            val dayText = if (language == AppLanguage.AR) {
                                "يوم ${entry.currentDay} / ${med.maxDays}"
                            } else {
                                "Day ${entry.currentDay} / ${med.maxDays}"
                            }
                            PillTag(text = dayText)
                        }
                    }

                    Spacer(modifier = Modifier.height(8.dp))

                    if (entry.isCourseExpired) {
                        Text(
                            text = if (language == AppLanguage.AR) {
                                "انتهت مدة الكورس المحددة (${med.maxDays} يوم). أوقف الاستخدام."
                            } else {
                                "Course limit reached (${med.maxDays} days). Discontinue application."
                            },
                            style = MaterialTheme.typography.bodySmall,
                            fontWeight = FontWeight.SemiBold,
                            color = MaterialTheme.colorScheme.error
                        )
                    } else {
                        Text(
                            text = med.displayInstructions(language),
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )

                        val safety = med.displaySafetyNote(language)
                        if (safety.isNotBlank()) {
                            Spacer(modifier = Modifier.height(6.dp))
                            Text(
                                text = safety,
                                style = MaterialTheme.typography.labelSmall,
                                color = if (isDark) IsisPalette.DarkAmber else IsisPalette.LightAmber
                            )
                        }

                        if (med.waitTimerMinutes != null && med.waitTimerMinutes > 0) {
                            Spacer(modifier = Modifier.height(10.dp))
                            OutlinedButton(
                                onClick = onStartWaitTimer,
                                shape = RoundedCornerShape(6.dp),
                                contentPadding = PaddingValues(horizontal = 12.dp, vertical = 6.dp),
                                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
                            ) {
                                Icon(
                                    imageVector = Icons.Outlined.Timer,
                                    contentDescription = null,
                                    modifier = Modifier.size(15.dp),
                                    tint = MaterialTheme.colorScheme.primary
                                )
                                Spacer(modifier = Modifier.width(6.dp))
                                Text(
                                    text = if (language == AppLanguage.AR) {
                                        "بدء مؤقت الانتظار (${med.waitTimerMinutes} د)"
                                    } else {
                                        "Start ${med.waitTimerMinutes}m Wait Timer"
                                    },
                                    style = MaterialTheme.typography.labelMedium,
                                    color = MaterialTheme.colorScheme.onSurface
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun PillTag(text: String) {
    Surface(
        shape = RoundedCornerShape(5.dp),
        color = MaterialTheme.colorScheme.surfaceVariant,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
    ) {
        Text(
            text = text,
            style = MaterialTheme.typography.labelSmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.padding(horizontal = 7.dp, vertical = 2.dp)
        )
    }
}

@Composable
private fun TimersScreen(
    language: AppLanguage,
    activeTimer: ActiveTimerState?,
    onStartTimer: (String, String, String, Int) -> Unit,
    onPauseResume: () -> Unit,
    onAddMinute: () -> Unit,
    onStop: () -> Unit
) {
    var customMinutes by remember { mutableIntStateOf(30) }

    val presets = listOf(
        Triple(
            "performa_dry",
            45,
            Pair("Performa → Gapzy Dry Window", "جفاف بيرفورما قبل جابزي")
        ),
        Triple(
            "gapzy_absorb",
            25,
            Pair("Gapzy Scalp Absorption", "امتصاص لوشن جابزي")
        ),
        Triple(
            "marvel_pillow",
            25,
            Pair("Marvel → Pillow-Safe Window", "جفاف كريم مارفل قبل الوسادة")
        )
    )

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item {
            Text(
                text = if (language == AppLanguage.AR) "مؤقتات الامتصاص والجفاف" else "Absorption & Drying Timers",
                style = MaterialTheme.typography.titleLarge
            )
            Spacer(modifier = Modifier.height(2.dp))
            Text(
                text = if (language == AppLanguage.AR) {
                    "تعمل في الخلفية مع تنبيه واهتزاز عند انتهاء فترة الانتظار."
                } else {
                    "Runs in background service with lock-screen countdown and completion alert."
                },
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
        }

        item {
            Surface(
                shape = RoundedCornerShape(10.dp),
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
            ) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(20.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Text(
                        text = activeTimer?.displayLabel(language)
                            ?: if (language == AppLanguage.AR) "لا يوجد مؤقت نشط" else "No Active Countdown",
                        style = MaterialTheme.typography.labelMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Spacer(modifier = Modifier.height(8.dp))
                    Text(
                        text = AbsorptionTimerService.formatSeconds(activeTimer?.remainingSeconds ?: 0),
                        style = MaterialTheme.typography.titleLarge.copy(
                            fontSize = 42.sp,
                            lineHeight = 48.sp,
                            fontFamily = FontFamily.Monospace,
                            fontFeatureSettings = "tnum"
                        ),
                        color = if (activeTimer?.isCompleted == true) {
                            MaterialTheme.colorScheme.primary
                        } else {
                            MaterialTheme.colorScheme.onSurface
                        }
                    )

                    if (activeTimer != null) {
                        Spacer(modifier = Modifier.height(14.dp))
                        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            if (!activeTimer.isCompleted) {
                                Button(
                                    onClick = onPauseResume,
                                    shape = RoundedCornerShape(6.dp)
                                ) {
                                    Text(
                                        if (activeTimer.isRunning) {
                                            if (language == AppLanguage.AR) "إيقاف مؤقت" else "Pause"
                                        } else {
                                            if (language == AppLanguage.AR) "استئناف" else "Resume"
                                        }
                                    )
                                }
                                OutlinedButton(
                                    onClick = onAddMinute,
                                    shape = RoundedCornerShape(6.dp)
                                ) {
                                    Text("+1m")
                                }
                            }
                            OutlinedButton(
                                onClick = onStop,
                                shape = RoundedCornerShape(6.dp)
                            ) {
                                Text(if (language == AppLanguage.AR) "إنهاء" else "Stop")
                            }
                        }
                    }
                }
            }
        }

        items(presets) { (id, mins, labels) ->
            Surface(
                shape = RoundedCornerShape(10.dp),
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(14.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            text = if (language == AppLanguage.AR) labels.second else labels.first,
                            style = MaterialTheme.typography.titleMedium
                        )
                        Text(
                            text = if (language == AppLanguage.AR) "$mins دقيقة" else "$mins minutes",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                    Button(
                        onClick = { onStartTimer(id, labels.first, labels.second, mins) },
                        shape = RoundedCornerShape(6.dp),
                        contentPadding = PaddingValues(horizontal = 14.dp, vertical = 8.dp)
                    ) {
                        Text(if (language == AppLanguage.AR) "بدء" else "Start")
                    }
                }
            }
        }

        item {
            Surface(
                shape = RoundedCornerShape(10.dp),
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
            ) {
                Column(modifier = Modifier.padding(14.dp)) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(
                            text = if (language == AppLanguage.AR) "مؤقت مخصص" else "Custom Countdown",
                            style = MaterialTheme.typography.titleMedium
                        )
                        Text(
                            text = if (language == AppLanguage.AR) "$customMinutes دقيقة" else "$customMinutes min",
                            style = MaterialTheme.typography.labelMedium.copy(fontFeatureSettings = "tnum"),
                            color = MaterialTheme.colorScheme.primary
                        )
                    }
                    Slider(
                        value = customMinutes.toFloat(),
                        onValueChange = { customMinutes = it.roundToInt() },
                        valueRange = 5f..90f,
                        steps = 16
                    )
                    Button(
                        onClick = {
                            onStartTimer(
                                "custom_$customMinutes",
                                "Custom Wait ($customMinutes min)",
                                "انتظار مخصص ($customMinutes دقيقة)",
                                customMinutes
                            )
                        },
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(6.dp)
                    ) {
                        Text(
                            if (language == AppLanguage.AR) "بدء المؤقت ($customMinutes د)" else "Start $customMinutes-Minute Timer"
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun MedicationsAndSearchScreen(
    repository: RegimenRepository,
    language: AppLanguage,
    refreshTick: Int,
    onOpenJournalFromSearch: (CanonicalSearchResult) -> Unit,
    onQuickAddFromSearch: (CanonicalSearchResult) -> Unit,
    onOpenManualAdd: () -> Unit,
    onOpenExistingJournal: (MedicationItem) -> Unit,
    onRemoveMedication: (String) -> Unit
) {
    val scope = rememberCoroutineScope()
    val focusManager = LocalFocusManager.current

    var query by remember { mutableStateOf("") }
    var isSearching by remember { mutableStateOf(false) }
    var searchError by remember { mutableStateOf<String?>(null) }
    var searchResults by remember { mutableStateOf<List<CanonicalSearchResult>>(emptyList()) }
    var hasSearched by remember { mutableStateOf(false) }

    val medications = remember(refreshTick) { repository.getMedications() }

    fun runSearch(term: String) {
        val cleaned = term.trim()
        if (cleaned.isEmpty()) return
        query = cleaned
        focusManager.clearFocus()
        isSearching = true
        searchError = null
        hasSearched = true
        scope.launch {
            val res = CanonicalDrugSearchService.searchMedications(cleaned)
            isSearching = false
            res.onSuccess { list ->
                searchResults = list
            }.onFailure { err ->
                searchResults = emptyList()
                searchError = err.message ?: "Network error"
            }
        }
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item {
            Surface(
                shape = RoundedCornerShape(10.dp),
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
            ) {
                Column(modifier = Modifier.padding(14.dp)) {
                    Text(
                        text = if (language == AppLanguage.AR) {
                            "البحث في النشرات الدوائية الرسمية (FDA / NLM)"
                        } else {
                            "Canonical Drug & Journal Search (FDA / NLM)"
                        },
                        style = MaterialTheme.typography.titleMedium
                    )

                    Spacer(modifier = Modifier.height(4.dp))
                    Text(
                        text = if (language == AppLanguage.AR) {
                            "ابحث بالعربية أو الإنجليزية لقراءة النشرة الدوائية الكاملة وإضافتها لجدولك."
                        } else {
                            "Search in English or Arabic to inspect full regulatory monographs and add to your regimen."
                        },
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )

                    Spacer(modifier = Modifier.height(10.dp))

                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        OutlinedTextField(
                            value = query,
                            onValueChange = { query = it },
                            modifier = Modifier.weight(1f),
                            singleLine = true,
                            placeholder = {
                                Text(
                                    text = if (language == AppLanguage.AR) {
                                        "مثال: فيناستورا، مينوكسيديل، بانادول..."
                                    } else {
                                        "e.g. Finasteride, فيناستورا, Minoxidil..."
                                    },
                                    style = MaterialTheme.typography.bodySmall
                                )
                            },
                            trailingIcon = {
                                if (query.isNotEmpty()) {
                                    IconButton(onClick = {
                                        query = ""
                                        searchResults = emptyList()
                                        hasSearched = false
                                        searchError = null
                                    }) {
                                        Icon(Icons.Outlined.Close, contentDescription = stringResource(R.string.cd_clear_search), modifier = Modifier.size(16.dp))
                                    }
                                }
                            },
                            keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                            keyboardActions = KeyboardActions(onSearch = { runSearch(query) })
                        )

                        Button(
                            onClick = { runSearch(query) },
                            shape = RoundedCornerShape(8.dp),
                            contentPadding = PaddingValues(horizontal = 14.dp, vertical = 14.dp)
                        ) {
                            Icon(Icons.Outlined.Search, contentDescription = stringResource(R.string.cd_search), modifier = Modifier.size(18.dp))
                        }
                    }

                    Spacer(modifier = Modifier.height(8.dp))

                    val quickSuggestions = if (language == AppLanguage.AR) {
                        listOf("فيناستورا", "مينوكسيديل", "فيوسي زون", "أليرفين", "بانادول", "أوجمنتين")
                    } else {
                        listOf("Finasteride", "Minoxidil", "Betamethasone", "Chlorpheniramine", "فيناستورا", "مينوكسيديل")
                    }

                    Row(
                        modifier = Modifier.horizontalScroll(rememberScrollState()),
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        quickSuggestions.forEach { sample ->
                            Surface(
                                onClick = { runSearch(sample) },
                                shape = RoundedCornerShape(6.dp),
                                color = MaterialTheme.colorScheme.surfaceVariant,
                                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
                            ) {
                                Text(
                                    text = sample,
                                    style = MaterialTheme.typography.labelSmall,
                                    modifier = Modifier.padding(horizontal = 9.dp, vertical = 5.dp)
                                )
                            }
                        }
                    }
                }
            }
        }

        if (isSearching) {
            item {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 12.dp),
                    horizontalArrangement = Arrangement.Center,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    CircularProgressIndicator(modifier = Modifier.size(20.dp), strokeWidth = 2.dp)
                    Spacer(modifier = Modifier.width(10.dp))
                    Text(
                        text = if (language == AppLanguage.AR) "جاري جلب البيانات الدوائية..." else "Querying U.S. FDA / NLM databases...",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
        } else if (searchError != null) {
            item {
                Surface(
                    shape = RoundedCornerShape(8.dp),
                    color = MaterialTheme.colorScheme.errorContainer,
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.error)
                ) {
                    Text(
                        text = if (language == AppLanguage.AR) {
                            "تعذر الاتصال بقاعدة البيانات الدوائية. تحقق من الإنترنت أو أضف الدواء يدوياً."
                        } else {
                            "Could not reach canonical drug server ($searchError). Check internet or add manually."
                        },
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.error,
                        modifier = Modifier.padding(12.dp)
                    )
                }
            }
        } else if (hasSearched && searchResults.isEmpty()) {
            item {
                Surface(
                    shape = RoundedCornerShape(8.dp),
                    color = MaterialTheme.colorScheme.surface,
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
                ) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(12.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(
                            text = if (language == AppLanguage.AR) "لا توجد نتائج مطابقة في FDA." else "No FDA/NLM label found for \"$query\".",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.weight(1f)
                        )
                        TextButton(onClick = onOpenManualAdd) {
                            Text(if (language == AppLanguage.AR) "إضافة يدوية" else "Add Manually")
                        }
                    }
                }
            }
        }

        items(searchResults, key = { it.id }) { hit ->
            SearchResultCard(
                hit = hit,
                language = language,
                onReadJournal = { onOpenJournalFromSearch(hit) },
                onAdd = { onQuickAddFromSearch(hit) }
            )
        }

        item {
            Spacer(modifier = Modifier.height(4.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = if (language == AppLanguage.AR) {
                        "أدويتي النشطة (${medications.size})"
                    } else {
                        "My Active Regimen (${medications.size})"
                    },
                    style = MaterialTheme.typography.titleMedium
                )
                OutlinedButton(
                    onClick = onOpenManualAdd,
                    shape = RoundedCornerShape(6.dp),
                    contentPadding = PaddingValues(horizontal = 10.dp, vertical = 4.dp)
                ) {
                    Icon(Icons.Outlined.Add, contentDescription = stringResource(R.string.cd_add_medication), modifier = Modifier.size(15.dp))
                    Spacer(modifier = Modifier.width(4.dp))
                    Text(
                        text = if (language == AppLanguage.AR) "إضافة مخصصة" else "Custom Drug",
                        style = MaterialTheme.typography.labelMedium
                    )
                }
            }
        }

        items(medications, key = { it.id }) { med ->
            SavedMedicationCard(
                medication = med,
                language = language,
                onReadJournal = { onOpenExistingJournal(med) },
                onDelete = { onRemoveMedication(med.id) }
            )
        }
    }
}

@Composable
private fun SearchResultCard(
    hit: CanonicalSearchResult,
    language: AppLanguage,
    onReadJournal: () -> Unit,
    onAdd: () -> Unit
) {
    Surface(
        shape = RoundedCornerShape(10.dp),
        color = MaterialTheme.colorScheme.surface,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.45f))
    ) {
        Column(modifier = Modifier.padding(14.dp)) {
            Text(
                text = hit.monograph.sourceAuthority,
                style = MaterialTheme.typography.labelSmall,
                color = MaterialTheme.colorScheme.primary
            )
            Spacer(modifier = Modifier.height(3.dp))
            Text(
                text = if (language == AppLanguage.AR) hit.titleAr else hit.titleEn,
                style = MaterialTheme.typography.titleMedium
            )
            if (hit.pharmClass.isNotBlank()) {
                Text(
                    text = hit.pharmClass,
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
            Spacer(modifier = Modifier.height(6.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                if (hit.route.isNotBlank()) PillTag(text = hit.route)
                if (hit.manufacturer.isNotBlank()) PillTag(text = hit.manufacturer.take(28))
            }

            if (hit.monograph.arabicOverview.isNotBlank() && language == AppLanguage.AR) {
                Spacer(modifier = Modifier.height(8.dp))
                Text(
                    text = hit.monograph.arabicOverview,
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurface
                )
            }

            Spacer(modifier = Modifier.height(10.dp))

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                OutlinedButton(
                    onClick = onReadJournal,
                    modifier = Modifier.weight(1f),
                    shape = RoundedCornerShape(6.dp)
                ) {
                    Icon(Icons.Outlined.MenuBook, contentDescription = null, modifier = Modifier.size(15.dp))
                    Spacer(modifier = Modifier.width(6.dp))
                    Text(
                        text = if (language == AppLanguage.AR) "قراءة النشرة الكاملة" else "Read Full Journal",
                        style = MaterialTheme.typography.labelMedium
                    )
                }
                Button(
                    onClick = onAdd,
                    modifier = Modifier.weight(1f),
                    shape = RoundedCornerShape(6.dp)
                ) {
                    Icon(Icons.Outlined.Add, contentDescription = null, modifier = Modifier.size(15.dp))
                    Spacer(modifier = Modifier.width(6.dp))
                    Text(
                        text = if (language == AppLanguage.AR) "إضافة لجدولي" else "Add to Regimen",
                        style = MaterialTheme.typography.labelMedium
                    )
                }
            }
        }
    }
}

@Composable
private fun SavedMedicationCard(
    medication: MedicationItem,
    language: AppLanguage,
    onReadJournal: () -> Unit,
    onDelete: () -> Unit
) {
    Surface(
        shape = RoundedCornerShape(10.dp),
        color = MaterialTheme.colorScheme.surface,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
    ) {
        Column(modifier = Modifier.padding(14.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.Top
            ) {
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = medication.displayName(language),
                        style = MaterialTheme.typography.titleMedium
                    )
                    Text(
                        text = "${medication.genericName} • ${medication.displayDose(language)}",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }

                if (medication.isUserAdded) {
                    IconButton(onClick = onDelete, modifier = Modifier.size(28.dp)) {
                        Icon(
                            imageVector = Icons.Outlined.Delete,
                            contentDescription = stringResource(R.string.cd_remove_medication),
                            modifier = Modifier.size(16.dp),
                            tint = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                }
            }

            Spacer(modifier = Modifier.height(8.dp))

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    PillTag(
                        text = if (language == AppLanguage.AR) medication.targetZone.labelAr else medication.targetZone.labelEn
                    )
                    val slotSummary = medication.slots.joinToString(", ") {
                        if (language == AppLanguage.AR) it.titleAr else it.titleEn
                    }
                    PillTag(text = slotSummary)
                }

                TextButton(
                    onClick = onReadJournal,
                    contentPadding = PaddingValues(horizontal = 8.dp, vertical = 2.dp)
                ) {
                    Icon(Icons.Outlined.MenuBook, contentDescription = null, modifier = Modifier.size(14.dp))
                    Spacer(modifier = Modifier.width(4.dp))
                    Text(
                        text = if (language == AppLanguage.AR) "النشرة الكاملة" else "Full Journal",
                        style = MaterialTheme.typography.labelMedium
                    )
                }
            }
        }
    }
}

private data class JournalViewerPayload(
    val titleEn: String,
    val titleAr: String,
    val monograph: DrugMonograph,
    val canAddToRegimen: Boolean,
    val onAddClicked: (() -> Unit)?
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun CanonicalJournalSheet(
    payload: JournalViewerPayload,
    appLanguage: AppLanguage,
    onDismiss: () -> Unit
) {
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    var journalLang by remember { mutableStateOf(appLanguage) }
    var filterKeyword by remember { mutableStateOf("") }

    val mono = payload.monograph

    val sections = remember(mono, journalLang) {
        val list = mutableListOf<Pair<String, String>>()
        if (mono.arabicOverview.isNotBlank() && journalLang == AppLanguage.AR) {
            list.add("الملخص الدوائي والسريري" to mono.arabicOverview)
        }
        if (mono.indicationsAndUsage.isNotBlank()) {
            list.add(
                (if (journalLang == AppLanguage.AR) "دواعي الاستعمال (Indications & Usage)" else "Indications & Usage") to mono.indicationsAndUsage
            )
        }
        if (mono.dosageAndAdministration.isNotBlank()) {
            list.add(
                (if (journalLang == AppLanguage.AR) "الجرعة وطريقة الاستخدام (Dosage & Administration)" else "Dosage & Administration") to mono.dosageAndAdministration
            )
        }
        if (mono.contraindications.isNotBlank()) {
            list.add(
                (if (journalLang == AppLanguage.AR) "موانع الاستعمال (Contraindications)" else "Contraindications") to mono.contraindications
            )
        }
        if (mono.warningsAndCautions.isNotBlank()) {
            list.add(
                (if (journalLang == AppLanguage.AR) "التحذيرات والاحتياطات (Warnings & Precautions)" else "Warnings & Precautions") to mono.warningsAndCautions
            )
        }
        if (mono.adverseReactions.isNotBlank()) {
            list.add(
                (if (journalLang == AppLanguage.AR) "الآثار الجانبية (Adverse Reactions)" else "Adverse Reactions") to mono.adverseReactions
            )
        }
        if (mono.drugInteractions.isNotBlank()) {
            list.add(
                (if (journalLang == AppLanguage.AR) "التفاعلات الدوائية (Drug Interactions)" else "Drug Interactions") to mono.drugInteractions
            )
        }
        if (mono.clinicalPharmacology.isNotBlank()) {
            list.add(
                (if (journalLang == AppLanguage.AR) "آلية العمل وعلم الأدوية (Clinical Pharmacology)" else "Clinical Pharmacology") to mono.clinicalPharmacology
            )
        }
        if (mono.storageAndHandling.isNotBlank()) {
            list.add(
                (if (journalLang == AppLanguage.AR) "التخزين والتداول (Storage & Handling)" else "Storage & Handling") to mono.storageAndHandling
            )
        }
        if (mono.arabicOverview.isNotBlank() && journalLang == AppLanguage.EN) {
            list.add("Arabic Clinical Summary (ملخص عربي)" to mono.arabicOverview)
        }
        list
    }

    val filteredSections = if (filterKeyword.isBlank()) {
        sections
    } else {
        sections.filter { (h, b) ->
            h.contains(filterKeyword, ignoreCase = true) || b.contains(filterKeyword, ignoreCase = true)
        }
    }

    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        containerColor = MaterialTheme.colorScheme.surface
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = mono.sourceAuthority,
                        style = MaterialTheme.typography.labelSmall,
                        color = MaterialTheme.colorScheme.primary
                    )
                    Text(
                        text = if (journalLang == AppLanguage.AR && payload.titleAr.isNotBlank()) payload.titleAr else payload.titleEn,
                        style = MaterialTheme.typography.titleLarge
                    )
                }

                Surface(
                    onClick = {
                        journalLang = if (journalLang == AppLanguage.EN) AppLanguage.AR else AppLanguage.EN
                    },
                    shape = RoundedCornerShape(6.dp),
                    color = MaterialTheme.colorScheme.surfaceVariant,
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
                ) {
                    Text(
                        text = if (journalLang == AppLanguage.EN) "عربي / EN" else "EN / عربي",
                        style = MaterialTheme.typography.labelMedium,
                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp)
                    )
                }
            }

            Spacer(modifier = Modifier.height(8.dp))

            Row(
                modifier = Modifier.horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                if (mono.genericName.isNotBlank()) PillTag(text = "INN: ${mono.genericName}")
                if (mono.route.isNotBlank()) PillTag(text = mono.route)
                if (mono.splSetId.isNotBlank()) PillTag(text = "ID: ${mono.splSetId.take(14)}")
                if (mono.effectiveDate.isNotBlank()) PillTag(text = "Rev: ${mono.effectiveDate}")
            }

            Spacer(modifier = Modifier.height(10.dp))

            OutlinedTextField(
                value = filterKeyword,
                onValueChange = { filterKeyword = it },
                modifier = Modifier.fillMaxWidth(),
                singleLine = true,
                placeholder = {
                    Text(
                        text = if (journalLang == AppLanguage.AR) "بحث داخل النشرة الدوائية..." else "Search inside monograph (e.g. pregnancy, dose, liver)...",
                        style = MaterialTheme.typography.bodySmall
                    )
                },
                leadingIcon = { Icon(Icons.Outlined.Search, contentDescription = null, modifier = Modifier.size(16.dp)) },
                trailingIcon = {
                    if (filterKeyword.isNotEmpty()) {
                        IconButton(onClick = { filterKeyword = "" }) {
                            Icon(Icons.Outlined.Close, contentDescription = stringResource(R.string.cd_clear_filter), modifier = Modifier.size(16.dp))
                        }
                    }
                }
            )

            if (payload.canAddToRegimen && payload.onAddClicked != null) {
                Spacer(modifier = Modifier.height(10.dp))
                Button(
                    onClick = payload.onAddClicked,
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(8.dp)
                ) {
                    Icon(Icons.Outlined.Add, contentDescription = null, modifier = Modifier.size(16.dp))
                    Spacer(modifier = Modifier.width(6.dp))
                    Text(
                        if (journalLang == AppLanguage.AR) "إضافة هذا الدواء إلى جدولي اليومي" else "Add This Medication to My Regimen"
                    )
                }
            }

            Spacer(modifier = Modifier.height(10.dp))
            HorizontalDivider(color = MaterialTheme.colorScheme.outline)

            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .weight(1f, fill = false)
                    .verticalScroll(rememberScrollState())
                    .padding(vertical = 12.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp)
            ) {
                if (filteredSections.isEmpty()) {
                    Text(
                        text = if (journalLang == AppLanguage.AR) "لا توجد فقرات مطابقة." else "No monograph sections match your search.",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                } else {
                    filteredSections.forEach { (heading, body) ->
                        Column {
                            Text(
                                text = heading,
                                style = MaterialTheme.typography.titleMedium,
                                color = MaterialTheme.colorScheme.primary
                            )
                            Spacer(modifier = Modifier.height(4.dp))
                            Text(
                                text = body,
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurface
                            )
                        }
                        HorizontalDivider(color = MaterialTheme.colorScheme.outline.copy(alpha = 0.5f))
                    }
                }
                Spacer(modifier = Modifier.height(24.dp))
            }
        }
    }
}

private data class AddMedicationDraft(
    val nameEn: String,
    val nameAr: String,
    val genericName: String,
    val suggestedZone: TargetZone,
    val monograph: DrugMonograph
) {
    companion object {
        fun fromSearchResult(hit: CanonicalSearchResult) = AddMedicationDraft(
            nameEn = hit.titleEn,
            nameAr = hit.titleAr,
            genericName = hit.genericName,
            suggestedZone = hit.suggestedZone,
            monograph = hit.monograph
        )

        fun empty() = AddMedicationDraft(
            nameEn = "",
            nameAr = "",
            genericName = "",
            suggestedZone = TargetZone.ORAL,
            monograph = DrugMonograph(sourceAuthority = "User Custom Entry")
        )
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun AddMedicationSheet(
    draft: AddMedicationDraft,
    language: AppLanguage,
    onDismiss: () -> Unit,
    onConfirmSave: (MedicationItem) -> Unit
) {
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)

    var nameEn by remember { mutableStateOf(draft.nameEn) }
    var nameAr by remember { mutableStateOf(draft.nameAr) }
    var doseLabel by remember { mutableStateOf("1 tablet daily") }
    var selectedZone by remember { mutableStateOf(draft.suggestedZone) }
    var selectedSlots by remember { mutableStateOf(setOf(DaySlot.MORNING)) }
    var courseDaysText by remember { mutableStateOf("") }
    var waitTimerText by remember { mutableStateOf("") }
    var instructions by remember { mutableStateOf("") }

    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        containerColor = MaterialTheme.colorScheme.surface
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 16.dp, vertical = 8.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Text(
                text = if (language == AppLanguage.AR) "إضافة دواء إلى الجدول اليومي" else "Add Medication to Regimen",
                style = MaterialTheme.typography.titleLarge
            )

            OutlinedTextField(
                value = nameEn,
                onValueChange = { nameEn = it },
                modifier = Modifier.fillMaxWidth(),
                label = { Text(if (language == AppLanguage.AR) "اسم الدواء (إنجليزي)" else "Medication Name (English)") },
                singleLine = true
            )

            OutlinedTextField(
                value = nameAr,
                onValueChange = { nameAr = it },
                modifier = Modifier.fillMaxWidth(),
                label = { Text(if (language == AppLanguage.AR) "اسم الدواء (عربي - اختياري)" else "Medication Name (Arabic - optional)") },
                singleLine = true
            )

            OutlinedTextField(
                value = doseLabel,
                onValueChange = { doseLabel = it },
                modifier = Modifier.fillMaxWidth(),
                label = { Text(if (language == AppLanguage.AR) "الجرعة (مثال: قرص واحد / ربع قرص)" else "Dose (e.g. 1 tablet, ¼ pill, 2 sprays)") },
                singleLine = true
            )

            Text(
                text = if (language == AppLanguage.AR) "منطقة الاستخدام" else "Target Zone",
                style = MaterialTheme.typography.labelMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
            Row(
                modifier = Modifier.horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                TargetZone.entries.forEach { zone ->
                    val selected = selectedZone == zone
                    Surface(
                        onClick = { selectedZone = zone },
                        shape = RoundedCornerShape(6.dp),
                        color = if (selected) MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.surfaceVariant,
                        border = BorderStroke(
                            1.dp,
                            if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outline
                        )
                    ) {
                        Text(
                            text = if (language == AppLanguage.AR) zone.labelAr else zone.labelEn,
                            style = MaterialTheme.typography.labelSmall,
                            color = if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurface,
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp)
                        )
                    }
                }
            }

            Text(
                text = if (language == AppLanguage.AR) "مواعيد التذكير اليومية" else "Daily Reminder Slots",
                style = MaterialTheme.typography.labelMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
            Row(
                modifier = Modifier.horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                DaySlot.entries.forEach { slot ->
                    val active = slot in selectedSlots
                    Surface(
                        onClick = {
                            selectedSlots = if (active && selectedSlots.size > 1) {
                                selectedSlots - slot
                            } else {
                                selectedSlots + slot
                            }
                        },
                        shape = RoundedCornerShape(6.dp),
                        color = if (active) MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.surfaceVariant,
                        border = BorderStroke(
                            1.dp,
                            if (active) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outline
                        )
                    ) {
                        Text(
                            text = if (language == AppLanguage.AR) slot.titleAr else slot.titleEn,
                            style = MaterialTheme.typography.labelSmall,
                            color = if (active) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurface,
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp)
                        )
                    }
                }
            }

            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedTextField(
                    value = courseDaysText,
                    onValueChange = { courseDaysText = it.filter { ch -> ch.isDigit() } },
                    modifier = Modifier.weight(1f),
                    label = { Text(if (language == AppLanguage.AR) "مدة الكورس (أيام)" else "Course Days (opt)") },
                    singleLine = true
                )
                OutlinedTextField(
                    value = waitTimerText,
                    onValueChange = { waitTimerText = it.filter { ch -> ch.isDigit() } },
                    modifier = Modifier.weight(1f),
                    label = { Text(if (language == AppLanguage.AR) "مؤقت انتظار (دقيقة)" else "Wait Timer (min)") },
                    singleLine = true
                )
            }

            OutlinedTextField(
                value = instructions,
                onValueChange = { instructions = it },
                modifier = Modifier.fillMaxWidth(),
                label = { Text(if (language == AppLanguage.AR) "ملاحظات الاستخدام" else "Application / Intake Instructions") },
                minLines = 2
            )

            Button(
                onClick = {
                    val finalEn = nameEn.trim().ifBlank { nameAr.trim() }.ifBlank { "Custom Medication" }
                    val finalAr = nameAr.trim().ifBlank { finalEn }
                    val maxDays = courseDaysText.toIntOrNull()?.takeIf { it > 0 }
                    val waitMins = waitTimerText.toIntOrNull()?.takeIf { it > 0 }
                    val defaultInstrEn = instructions.trim().ifBlank {
                        "Take or apply as prescribed (${doseLabel.trim()})."
                    }
                    val defaultInstrAr = instructions.trim().ifBlank {
                        "يُستخدم حسب إرشادات الطبيب (${doseLabel.trim()})."
                    }

                    onConfirmSave(
                        MedicationItem(
                            id = "user_${UUID.randomUUID().toString().take(8)}",
                            nameEn = finalEn,
                            nameAr = finalAr,
                            genericName = draft.genericName.ifBlank { finalEn },
                            doseLabelEn = doseLabel.trim().ifBlank { "As prescribed" },
                            doseLabelAr = doseLabel.trim().ifBlank { "حسب الوصفة" },
                            targetZone = selectedZone,
                            slots = selectedSlots.toList().sortedBy { it.ordinal },
                            instructionsEn = defaultInstrEn,
                            instructionsAr = defaultInstrAr,
                            maxDays = maxDays,
                            waitTimerMinutes = waitMins,
                            waitTimerLabelEn = if (waitMins != null) "$finalEn Absorption Wait" else "",
                            waitTimerLabelAr = if (waitMins != null) "انتظار امتصاص $finalAr" else "",
                            monograph = draft.monograph,
                            isUserAdded = true
                        )
                    )
                },
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(8.dp)
            ) {
                Text(if (language == AppLanguage.AR) "حفظ وإضافة للجدول" else "Save to Regimen")
            }

            Spacer(modifier = Modifier.height(24.dp))
        }
    }
}

@Composable
private fun SettingsScreen(
    repository: RegimenRepository,
    language: AppLanguage,
    themePref: ThemePreference,
    refreshTick: Int,
    onLanguageChange: (AppLanguage) -> Unit,
    onThemeChange: (ThemePreference) -> Unit,
    onSettingsMutated: () -> Unit,
    onTestNotification: () -> Unit,
    onShowDisclaimer: () -> Unit
) {
    val context = LocalContext.current
    var vibrationEnabled by remember { mutableStateOf(repository.isVibrationEnabled()) }
    val startDate = remember(refreshTick) { repository.getStartDate() }
    val reminders = remember(refreshTick) { repository.getAllReminders() }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item {
            Text(
                text = if (language == AppLanguage.AR) "الإعدادات والتنبيهات" else "Settings & Reminders",
                style = MaterialTheme.typography.titleLarge
            )
        }

        item {
            Surface(
                shape = RoundedCornerShape(10.dp),
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
            ) {
                Column(
                    modifier = Modifier.padding(14.dp),
                    verticalArrangement = Arrangement.spacedBy(12.dp)
                ) {
                    Text(
                        text = if (language == AppLanguage.AR) "اللغة والمظهر" else "Language & Appearance",
                        style = MaterialTheme.typography.titleMedium
                    )

                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        AppLanguage.entries.forEach { lang ->
                            val selected = language == lang
                            Surface(
                                onClick = { onLanguageChange(lang) },
                                modifier = Modifier.weight(1f),
                                shape = RoundedCornerShape(6.dp),
                                color = if (selected) MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.surfaceVariant,
                                border = BorderStroke(
                                    1.dp,
                                    if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outline
                                )
                            ) {
                                Box(
                                    modifier = Modifier.padding(vertical = 10.dp),
                                    contentAlignment = Alignment.Center
                                ) {
                                    Text(
                                        text = lang.label,
                                        style = MaterialTheme.typography.labelMedium,
                                        fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Normal,
                                        color = if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurface
                                    )
                                }
                            }
                        }
                    }

                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        ThemePreference.entries.forEach { pref ->
                            val selected = themePref == pref
                            val label = when (pref) {
                                ThemePreference.SYSTEM -> if (language == AppLanguage.AR) "النظام" else "System"
                                ThemePreference.LIGHT -> if (language == AppLanguage.AR) "فاتح" else "Light"
                                ThemePreference.DARK -> if (language == AppLanguage.AR) "داكن" else "Dark"
                            }
                            Surface(
                                onClick = { onThemeChange(pref) },
                                modifier = Modifier.weight(1f),
                                shape = RoundedCornerShape(6.dp),
                                color = if (selected) MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.surfaceVariant,
                                border = BorderStroke(
                                    1.dp,
                                    if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outline
                                )
                            ) {
                                Box(
                                    modifier = Modifier.padding(vertical = 10.dp),
                                    contentAlignment = Alignment.Center
                                ) {
                                    Text(
                                        text = label,
                                        style = MaterialTheme.typography.labelMedium,
                                        fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Normal,
                                        color = if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurface
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }

        item {
            Surface(
                shape = RoundedCornerShape(10.dp),
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(14.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            text = if (language == AppLanguage.AR) "تاريخ بدء البروتوكول" else "Protocol Start Date",
                            style = MaterialTheme.typography.titleMedium
                        )
                        Text(
                            text = "$startDate • ${if (language == AppLanguage.AR) "اليوم ${repository.getCurrentProtocolDay()}" else "Day ${repository.getCurrentProtocolDay()}"}",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                    OutlinedButton(
                        onClick = {
                            DatePickerDialog(
                                context,
                                { _, y, m, d ->
                                    repository.setStartDate(LocalDate.of(y, m + 1, d))
                                    onSettingsMutated()
                                },
                                startDate.year,
                                startDate.monthValue - 1,
                                startDate.dayOfMonth
                            ).show()
                        },
                        shape = RoundedCornerShape(6.dp)
                    ) {
                        Text(if (language == AppLanguage.AR) "تغيير" else "Change")
                    }
                }
            }
        }

        item {
            Surface(
                shape = RoundedCornerShape(10.dp),
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
            ) {
                Column(
                    modifier = Modifier.padding(14.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(
                            text = if (language == AppLanguage.AR) "مواعيد التنبيهات اليومية" else "Daily Reminder Alarms",
                            style = MaterialTheme.typography.titleMedium
                        )
                        TextButton(onClick = onTestNotification) {
                            Icon(Icons.Outlined.Notifications, contentDescription = null, modifier = Modifier.size(15.dp))
                            Spacer(modifier = Modifier.width(4.dp))
                            Text(if (language == AppLanguage.AR) "اختبار" else "Test")
                        }
                    }

                    reminders.forEach { rem ->
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .border(1.dp, MaterialTheme.colorScheme.outline, RoundedCornerShape(8.dp))
                                .padding(horizontal = 12.dp, vertical = 8.dp),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Column {
                                Text(
                                    text = if (language == AppLanguage.AR) rem.slot.titleAr else rem.slot.titleEn,
                                    style = MaterialTheme.typography.bodyMedium,
                                    fontWeight = FontWeight.Medium
                                )
                                Text(
                                    text = "%02d:%02d".format(rem.hour, rem.minute),
                                    style = MaterialTheme.typography.labelMedium.copy(
                                        fontFamily = FontFamily.Monospace,
                                        fontFeatureSettings = "tnum"
                                    ),
                                    color = MaterialTheme.colorScheme.primary
                                )
                            }

                            Row(verticalAlignment = Alignment.CenterVertically) {
                                OutlinedButton(
                                    onClick = {
                                        TimePickerDialog(
                                            context,
                                            { _, h, m ->
                                                repository.saveReminderConfig(rem.copy(hour = h, minute = m))
                                                onSettingsMutated()
                                            },
                                            rem.hour,
                                            rem.minute,
                                            true
                                        ).show()
                                    },
                                    shape = RoundedCornerShape(6.dp),
                                    contentPadding = PaddingValues(horizontal = 10.dp, vertical = 4.dp)
                                ) {
                                    Icon(Icons.Outlined.Schedule, contentDescription = null, modifier = Modifier.size(14.dp))
                                    Spacer(modifier = Modifier.width(4.dp))
                                    Text(if (language == AppLanguage.AR) "الوقت" else "Time")
                                }
                                Spacer(modifier = Modifier.width(8.dp))
                                Switch(
                                    checked = rem.enabled,
                                    onCheckedChange = { enabled ->
                                        repository.saveReminderConfig(rem.copy(enabled = enabled))
                                        onSettingsMutated()
                                    }
                                )
                            }
                        }
                    }

                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(
                            text = if (language == AppLanguage.AR) "اهتزاز عند اكتمال المؤقت" else "Vibrate on Timer Completion",
                            style = MaterialTheme.typography.bodyMedium
                        )
                        Switch(
                            checked = vibrationEnabled,
                            onCheckedChange = {
                                vibrationEnabled = it
                                repository.setVibrationEnabled(it)
                                NotificationHelper.applyVibrationPreference(context, it)
                            }
                        )
                    }
                }
            }
        }

        item {
            Surface(
                shape = RoundedCornerShape(10.dp),
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline)
            ) {
                Column(
                    modifier = Modifier.padding(14.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Text(
                        text = stringResource(R.string.settings_privacy_title),
                        style = MaterialTheme.typography.titleMedium
                    )
                    Text(
                        text = stringResource(R.string.settings_privacy_body),
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    TextButton(
                        onClick = onShowDisclaimer,
                        contentPadding = PaddingValues(horizontal = 0.dp, vertical = 4.dp)
                    ) {
                        Text(stringResource(R.string.settings_privacy_open))
                    }
                }
            }
        }
    }
}
