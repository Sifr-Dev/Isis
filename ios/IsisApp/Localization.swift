import Foundation
import IsisDomain

/// All user-facing copy for the app, in both supported languages.
///
/// Isis switches language *inside* the app (like the Android build) rather than
/// following the system locale, so copy lives in a typed provider instead of
/// `LocalizedStringKey` lookups. The strings are grouped by feature and mirror
/// `res/values/strings.xml` and `res/values-ar/strings.xml` one-for-one, which
/// keeps the two platforms reviewable side by side. `paritySamples` is the
/// machine-checked subset used by the localisation tests.
public struct AppStrings: Sendable {
    public let language: AppLanguage

    public init(_ language: AppLanguage) {
        self.language = language
    }

    private var ar: Bool { language == .ar }
    private func t(_ english: String, _ arabic: String) -> String { ar ? arabic : english }

    // MARK: - Identity

    public var appName: String { t("Isis", "إيزيس") }
    public var languageSwapLabel: String { t("عربي", "EN") }

    // MARK: - Navigation

    public var tabToday: String { t("Today", "اليوم") }
    public var tabTimers: String { t("Timers", "المؤقتات") }
    public var tabMedications: String { t("Drugs", "الأدوية") }
    public var tabSettings: String { t("Settings", "الإعدادات") }

    public func protocolDay(_ day: Int) -> String {
        t("Day \(day)", "اليوم \(day)")
    }

    // MARK: - Disclaimer (first run and re-openable)

    public var disclaimerTitle: String { t("Before you begin", "قبل البدء") }
    public var disclaimerIntro: String {
        t(
            "Isis is a personal regimen checklist, drug-label reader, and reminder timer. It is designed to help you follow a plan that you and your clinician have already agreed on.",
            "إيزيس قائمة شخصية للجرعات وقارئ للنشرات الدوائية ومؤقت للتذكيرات. صُمم ليساعدك على اتباع خطة اتفقت عليها أنت وطبيبك مسبقاً."
        )
    }
    public var disclaimerNotAdvice: String {
        t(
            "This app is not a medical device and does not diagnose, prescribe, or provide emergency care. Nothing in it is medical advice. Always follow your clinician and the official product label; do not start, stop, or change a dose because of this app.",
            "هذا التطبيق ليس جهازاً طبياً ولا يقوم بالتشخيص أو الوصف أو تقديم رعاية طارئة. لا شيء فيه يُعد نصيحة طبية. اتبع دائماً إرشادات طبيبك والنشرة الرسمية للمنتج، ولا تبدأ أو توقف أو تغيّر جرعة بسبب هذا التطبيق."
        )
    }
    public var disclaimerEmergency: String {
        t(
            "For a medical emergency, contact your local emergency services immediately.",
            "في حالة الطوارئ الطبية، اتصل بخدمات الطوارئ المحلية فوراً."
        )
    }
    public var disclaimerPrivacyTitle: String {
        t("Your data stays on this device", "بياناتك تبقى على هذا الجهاز")
    }
    public var disclaimerPrivacy: String {
        t(
            "Your regimen, reminder times, completion history, and timer state are stored only in this app's private storage. There is no account, analytics, advertising, or telemetry, and the data is excluded from platform backups.",
            "يُحفظ جدولك ومواعيد تذكيراتك وسجل الإنجاز وحالة المؤقت في التخزين الخاص بهذا التطبيق فقط. لا يوجد حساب أو تحليلات أو إعلانات أو قياس عن بُعد، والبيانات مستبعدة من نسخ النظام الاحتياطي."
        )
    }
    public var disclaimerNetwork: String {
        t(
            "Network access is used only when you explicitly search public U.S. FDA and NLM drug-label databases. Those search terms are sent to the public APIs; no other data leaves the device.",
            "لا يُستخدم الاتصال بالشبكة إلا عند بحثك الصريح في قواعد النشرات الدوائية العامة التابعة لإدارة الغذاء والدواء الأمريكية والمكتبة الوطنية للطب. تُرسل كلمات البحث إلى تلك الواجهات العامة، ولا تغادر أي بيانات أخرى الجهاز."
        )
    }
    public var disclaimerAccept: String { t("I understand and accept", "أفهم وأوافق") }
    public var disclaimerFooter: String {
        t("You can reopen this notice at any time from Settings.", "يمكنك إعادة فتح هذا الإشعار في أي وقت من الإعدادات.")
    }

    // MARK: - Today

    public var todayProgressTitle: String { t("Daily Regimen Progress", "تقدم الجرعات اليومية") }
    public var emptyTodayTitle: String { t("No doses scheduled", "لا توجد جرعات مجدولة") }
    public var emptyTodayBody: String {
        t(
            "Add a medication to build today's checklist and schedule its reminders.",
            "أضف دواءً لبناء قائمة اليوم وجدولة تذكيراتها."
        )
    }
    public var emptyTodayAction: String { t("Add medication", "إضافة دواء") }
    public var resetToday: String { t("Reset Today", "إعادة ضبط اليوم") }

    public func courseLimitReached(_ days: Int) -> String {
        t(
            "Course limit reached (\(days) days) — Discontinue application.",
            "انتهت مدة الكورس المحددة (\(days) يوم) — أوقف الاستخدام."
        )
    }

    public func waitTimerButton(_ minutes: Int) -> String {
        t("Start \(minutes)m Wait Timer", "بدء مؤقت الانتظار (\(minutes) د)")
    }

    public func dayOfCourse(_ day: Int, _ max: Int) -> String {
        t("Day \(day) / \(max)", "يوم \(day) / \(max)")
    }

    public func waitWindowLabel(_ minutes: Int) -> String {
        t("Wait Window (\(minutes) min)", "فترة انتظار (\(minutes) دقيقة)")
    }

    public var quickWaitTimersAccessibility: String { t("Quick wait timers", "مؤقتات انتظار سريعة") }

    // MARK: - Timer state

    public var timerCompleteBanner: String { t("Complete — Safe for next step", "اكتمل — آمن للخطوة التالية") }
    public var timerRunningBanner: String { t("Absorption wait active", "قيد العد التنازلي...") }
    public var timerPausedBanner: String { t("Paused", "متوقف مؤقتاً") }
    public var timerCompleteNotificationTitlePrefix: String { t("Timer Complete", "اكتمل المؤقت") }
    public var timerCompleteNotificationBody: String {
        t(
            "Absorption wait window finished. You can proceed to the next step.",
            "انتهت فترة الانتظار والامتصاص. يمكنك الانتقال للخطوة التالية."
        )
    }
    public var timerNoActive: String { t("No active countdown", "لا يوجد عد تنازلي نشط") }

    // MARK: - Timers screen

    public var timersTitle: String { t("Absorption & Drying Timers", "مؤقتات الامتصاص والجفاف") }
    public var timersSubtitle: String {
        t(
            "Keeps counting while the app is in the background and alerts you when the wait window ends.",
            "يستمر العد في الخلفية مع تنبيه عند انتهاء فترة الانتظار."
        )
    }
    public var noActiveCountdown: String { t("No Active Countdown", "لا يوجد مؤقت نشط") }
    public var pause: String { t("Pause", "إيقاف مؤقت") }
    public var resume: String { t("Resume", "استئناف") }
    public var stop: String { t("Stop", "إنهاء") }
    public var close: String { t("Close", "إغلاق") }
    public var start: String { t("Start", "بدء") }
    public var addOneMinute: String { t("+1m", "+١د") }
    public var customCountdown: String { t("Custom Countdown", "مؤقت مخصص") }

    public func minutesLabel(_ minutes: Int) -> String {
        t("\(minutes) minutes", "\(minutes) دقيقة")
    }

    public func customMinutes(_ minutes: Int) -> String {
        t("\(minutes) min", "\(minutes) دقيقة")
    }

    public func startCustomTimer(_ minutes: Int) -> String {
        t("Start \(minutes)-Minute Timer", "بدء المؤقت (\(minutes) د)")
    }

    public func customWaitLabel(_ minutes: Int) -> String {
        t("Custom Wait (\(minutes) min)", "انتظار مخصص (\(minutes) دقيقة)")
    }

    // MARK: - Medications and search

    public var searchTitle: String { t("Canonical Drug & Journal Search (FDA / NLM)", "البحث في النشرات الدوائية الرسمية (FDA / NLM)") }
    public var searchSubtitle: String {
        t(
            "Search in English or Arabic to inspect full regulatory monographs and add to your regimen.",
            "ابحث بالعربية أو الإنجليزية لقراءة النشرة الدوائية الكاملة وإضافتها لجدولك."
        )
    }
    public var searchPlaceholder: String {
        t("e.g. Finasteride, فيناستورا, Minoxidil...", "مثال: فيناستورا، مينوكسيديل، بانادول...")
    }
    public var searchAction: String { t("Search", "بحث") }
    public var clearSearch: String { t("Clear search", "مسح البحث") }
    public var searching: String { t("Querying U.S. FDA / NLM databases...", "جاري جلب البيانات الدوائية...") }

    public func searchFailed(_ detail: String) -> String {
        t(
            "Could not reach canonical drug server (\(detail)). Check internet or add manually.",
            "تعذر الاتصال بقاعدة البيانات الدوائية. تحقق من الإنترنت أو أضف الدواء يدوياً."
        )
    }

    public func noSearchResults(_ query: String) -> String {
        t("No FDA/NLM label found for \"\(query)\".", "لا توجد نتائج مطابقة في FDA.")
    }

    public var addManually: String { t("Add Manually", "إضافة يدوية") }
    public func activeRegimenCount(_ count: Int) -> String {
        t("My Active Regimen (\(count))", "أدويتي النشطة (\(count))")
    }
    public var customDrug: String { t("Custom Drug", "إضافة مخصصة") }
    public var readFullJournal: String { t("Read Full Journal", "قراءة النشرة الكاملة") }
    public var addToRegimen: String { t("Add to Regimen", "إضافة لجدولي") }
    public var fullJournal: String { t("Full Journal", "النشرة الكاملة") }
    public var addThisMedication: String { t("Add This Medication to My Regimen", "إضافة هذا الدواء إلى جدولي اليومي") }

    // MARK: - Journal

    public var journalArabicOverviewHeading: String { t("Arabic Clinical Summary (ملخص عربي)", "الملخص الدوائي والسريري") }
    public var journalIndications: String { t("Indications & Usage", "دواعي الاستعمال (Indications & Usage)") }
    public var journalDosage: String { t("Dosage & Administration", "الجرعة وطريقة الاستخدام (Dosage & Administration)") }
    public var journalContraindications: String { t("Contraindications", "موانع الاستعمال (Contraindications)") }
    public var journalWarnings: String { t("Warnings & Precautions", "التحذيرات والاحتياطات (Warnings & Precautions)") }
    public var journalAdverse: String { t("Adverse Reactions", "الآثار الجانبية (Adverse Reactions)") }
    public var journalInteractions: String { t("Drug Interactions", "التفاعلات الدوائية (Drug Interactions)") }
    public var journalPharmacology: String { t("Clinical Pharmacology", "آلية العمل وعلم الأدوية (Clinical Pharmacology)") }
    public var journalStorage: String { t("Storage & Handling", "التخزين والتداول (Storage & Handling)") }
    public var journalFilterPlaceholder: String {
        t("Search inside monograph (e.g. pregnancy, dose, liver)...", "بحث داخل النشرة الدوائية...")
    }
    public var journalNoMatches: String { t("No monograph sections match your search.", "لا توجد فقرات مطابقة.") }
    public var journalLanguageToggle: String { t("عربي / EN", "EN / عربي") }

    // MARK: - Add medication sheet

    public var addSheetTitle: String { t("Add Medication to Regimen", "إضافة دواء إلى الجدول اليومي") }
    public var nameEnLabel: String { t("Medication Name (English)", "اسم الدواء (إنجليزي)") }
    public var nameArLabel: String { t("Medication Name (Arabic - optional)", "اسم الدواء (عربي - اختياري)") }
    public var doseLabel: String { t("Dose (e.g. 1 tablet, ¼ pill, 2 sprays)", "الجرعة (مثال: قرص واحد / ربع قرص)") }
    public var targetZoneLabel: String { t("Target Zone", "منطقة الاستخدام") }
    public var slotsLabel: String { t("Daily Reminder Slots", "مواعيد التذكير اليومية") }
    public var courseDaysLabel: String { t("Course Days (opt)", "مدة الكورس (أيام)") }
    public var waitTimerFieldLabel: String { t("Wait Timer (min)", "مؤقت انتظار (دقيقة)") }
    public var instructionsLabel: String { t("Application / Intake Instructions", "ملاحظات الاستخدام") }
    public var saveToRegimen: String { t("Save to Regimen", "حفظ وإضافة للجدول") }
    public var defaultDose: String { t("1 tablet daily", "قرص واحد يومياً") }
    public var asPrescribed: String { t("As prescribed", "حسب الوصفة") }
    public var customMedicationFallback: String { t("Custom Medication", "دواء مخصص") }

    public func defaultInstructions(_ dose: String) -> String {
        t("Take or apply as prescribed (\(dose)).", "يُستخدم حسب إرشادات الطبيب (\(dose)).")
    }

    public func absorptionWaitLabelEn(_ name: String) -> String { "\(name) Absorption Wait" }
    public func absorptionWaitLabelAr(_ name: String) -> String { "انتظار امتصاص \(name)" }

    // MARK: - Settings

    public var settingsTitle: String { t("Settings & Reminders", "الإعدادات والتنبيهات") }
    public var languageAppearance: String { t("Language & Appearance", "اللغة والمظهر") }
    public var themeSystem: String { t("System", "النظام") }
    public var themeLight: String { t("Light", "فاتح") }
    public var themeDark: String { t("Dark", "داكن") }
    public var protocolStartDate: String { t("Protocol Start Date", "تاريخ بدء البروتوكول") }
    public var change: String { t("Change", "تغيير") }
    public var dailyReminders: String { t("Daily Reminder Alarms", "مواعيد التنبيهات اليومية") }
    public var testNotification: String { t("Test", "اختبار") }
    public var time: String { t("Time", "الوقت") }
    public var vibrateOnCompletion: String { t("Vibrate on Timer Completion", "اهتزاز عند اكتمال المؤقت") }
    public var settingsPrivacyTitle: String { t("Privacy and medical notice", "الخصوصية والإشعار الطبي") }
    public var settingsPrivacyBody: String {
        t(
            "Regimen and timer data stay on this device. Drug search contacts public FDA/NLM APIs only when you search. This app does not provide medical advice.",
            "تبقى بيانات الجدول والمؤقت على هذا الجهاز. يتصل البحث الدوائي بواجهات FDA/NLM العامة فقط عند البحث. لا يقدم هذا التطبيق نصيحة طبية."
        )
    }
    public var settingsPrivacyOpen: String { t("Read full notice", "قراءة الإشعار الكامل") }
    public var notificationsDisabledHint: String {
        t(
            "Notifications are off for Isis. Enable them in iOS Settings to receive dose reminders.",
            "التنبيهات متوقفة لتطبيق إيزيس. فعّلها من إعدادات iOS لاستلام تذكيرات الجرعات."
        )
    }
    public var openSystemSettings: String { t("Open iOS Settings", "فتح إعدادات iOS") }

    // MARK: - Notification content

    public var channelReminderAction: String { t("Mark Slot Done", "تحديد الكل كمكتمل") }
    public var testNotificationTitle: String { t("Isis • Notifications Active", "إيزيس • التنبيهات تعمل بنجاح") }
    public var testNotificationBody: String {
        t(
            "Scheduled dose reminders and absorption countdown alerts are active.",
            "ستصلك تنبيهات الجرعات ومؤقتات الامتصاص في مواعيدها المحددة."
        )
    }

    // MARK: - Accessibility labels (VoiceOver)

    public var cdToggleDose: String { t("Toggle dose completion", "تغيير حالة الجرعة") }
    public var cdOpenJournal: String { t("Read full drug journal", "قراءة النشرة الدوائية الكاملة") }
    public var cdRemoveMedication: String { t("Remove medication", "إزالة الدواء") }
    public var cdChangeLanguage: String { t("Change language", "تغيير اللغة") }
    public var cdChangeTheme: String { t("Change appearance", "تغيير المظهر") }
    public var cdClearFilter: String { t("Clear monograph filter", "مسح تصفية النشرة") }
    public var cdPauseResume: String { t("Pause or resume countdown", "إيقاف أو استئناف العد التنازلي") }
    public var cdDismissTimer: String { t("Stop countdown", "إيقاف العد التنازلي") }
    public var cdTimerProgress: String { t("Countdown progress", "تقدم العد التنازلي") }
    public var cdAddMedication: String { t("Add a medication", "إضافة دواء") }
    public var cdSaveMedication: String { t("Save medication", "حفظ الدواء") }
    public var cdStartTimer: String { t("Start countdown", "بدء العد التنازلي") }

    /// Pairs used by `LocalizationTests` to prove both languages are populated.
    public static let paritySamples: [(english: String, arabic: String)] = [
        (AppStrings(.en).disclaimerAccept, AppStrings(.ar).disclaimerAccept),
        (AppStrings(.en).emptyTodayTitle, AppStrings(.ar).emptyTodayTitle),
        (AppStrings(.en).tabToday, AppStrings(.ar).tabToday),
        (AppStrings(.en).timersTitle, AppStrings(.ar).timersTitle),
        (AppStrings(.en).searchTitle, AppStrings(.ar).searchTitle),
        (AppStrings(.en).settingsTitle, AppStrings(.ar).settingsTitle),
        (AppStrings(.en).journalWarnings, AppStrings(.ar).journalWarnings),
        (AppStrings(.en).saveToRegimen, AppStrings(.ar).saveToRegimen),
        (AppStrings(.en).cdTimerProgress, AppStrings(.ar).cdTimerProgress),
        (AppStrings(.en).timerCompleteNotificationBody, AppStrings(.ar).timerCompleteNotificationBody)
    ]
}
