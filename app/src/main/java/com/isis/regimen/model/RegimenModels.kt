package com.isis.regimen.model

import org.json.JSONArray
import org.json.JSONObject

enum class AppLanguage(val code: String, val label: String) {
    EN("en", "English"),
    AR("ar", "العربية");

    companion object {
        fun fromCode(code: String?): AppLanguage =
            entries.firstOrNull { it.code == code } ?: EN
    }
}

enum class ThemePreference(val code: String) {
    SYSTEM("system"),
    LIGHT("light"),
    DARK("dark");

    companion object {
        fun fromCode(code: String?): ThemePreference =
            entries.firstOrNull { it.code == code } ?: SYSTEM
    }
}

enum class DaySlot(
    val id: String,
    val titleEn: String,
    val titleAr: String,
    val defaultHour: Int,
    val defaultMinute: Int
) {
    MORNING("morning", "Morning", "الصباح", 8, 30),
    MIDDAY("midday", "Midday", "الظهيرة", 14, 0),
    EVENING("evening", "Evening", "المساء", 20, 30),
    NIGHT("night", "Before Bed", "قبل النوم", 22, 0);

    companion object {
        fun fromId(id: String?): DaySlot =
            fromIdOrNull(id) ?: MORNING

        fun fromIdOrNull(id: String?): DaySlot? =
            entries.firstOrNull { it.id == id }
    }
}

enum class TargetZone(val id: String, val labelEn: String, val labelAr: String) {
    SCALP("scalp", "Scalp Skin Only", "فروة الرأس فقط"),
    HAIR_STRANDS("strands", "Hair Strands Only", "خصلات الشعر فقط"),
    FACE("face", "Facial Skin Only", "بشرة الوجه فقط"),
    ORAL("oral", "Oral Tablet", "قرص عن طريق الفم"),
    TOPICAL_BODY("body", "Affected Skin Area", "الجلد المصاب"),
    OTHER("other", "As Directed", "حسب الإرشادات");

    companion object {
        fun fromId(id: String?): TargetZone =
            entries.firstOrNull { it.id == id } ?: OTHER
    }
}

data class DrugMonograph(
    val sourceAuthority: String,
    val splSetId: String = "",
    val effectiveDate: String = "",
    val brandName: String = "",
    val genericName: String = "",
    val manufacturer: String = "",
    val route: String = "",
    val pharmClass: String = "",
    val arabicOverview: String = "",
    val indicationsAndUsage: String = "",
    val dosageAndAdministration: String = "",
    val contraindications: String = "",
    val warningsAndCautions: String = "",
    val adverseReactions: String = "",
    val drugInteractions: String = "",
    val clinicalPharmacology: String = "",
    val storageAndHandling: String = ""
) {
    fun toJson(): JSONObject = JSONObject().apply {
        put("sourceAuthority", sourceAuthority)
        put("splSetId", splSetId)
        put("effectiveDate", effectiveDate)
        put("brandName", brandName)
        put("genericName", genericName)
        put("manufacturer", manufacturer)
        put("route", route)
        put("pharmClass", pharmClass)
        put("arabicOverview", arabicOverview)
        put("indicationsAndUsage", indicationsAndUsage)
        put("dosageAndAdministration", dosageAndAdministration)
        put("contraindications", contraindications)
        put("warningsAndCautions", warningsAndCautions)
        put("adverseReactions", adverseReactions)
        put("drugInteractions", drugInteractions)
        put("clinicalPharmacology", clinicalPharmacology)
        put("storageAndHandling", storageAndHandling)
    }

    companion object {
        fun fromJson(obj: JSONObject?): DrugMonograph {
            if (obj == null) {
                return DrugMonograph(sourceAuthority = "Clinical Reference")
            }
            return DrugMonograph(
                sourceAuthority = obj.optString("sourceAuthority", "Clinical Reference"),
                splSetId = obj.optString("splSetId", ""),
                effectiveDate = obj.optString("effectiveDate", ""),
                brandName = obj.optString("brandName", ""),
                genericName = obj.optString("genericName", ""),
                manufacturer = obj.optString("manufacturer", ""),
                route = obj.optString("route", ""),
                pharmClass = obj.optString("pharmClass", ""),
                arabicOverview = obj.optString("arabicOverview", ""),
                indicationsAndUsage = obj.optString("indicationsAndUsage", ""),
                dosageAndAdministration = obj.optString("dosageAndAdministration", ""),
                contraindications = obj.optString("contraindications", ""),
                warningsAndCautions = obj.optString("warningsAndCautions", ""),
                adverseReactions = obj.optString("adverseReactions", ""),
                drugInteractions = obj.optString("drugInteractions", ""),
                clinicalPharmacology = obj.optString("clinicalPharmacology", ""),
                storageAndHandling = obj.optString("storageAndHandling", "")
            )
        }
    }
}

data class MedicationItem(
    val id: String,
    val nameEn: String,
    val nameAr: String,
    val genericName: String,
    val doseLabelEn: String,
    val doseLabelAr: String,
    val targetZone: TargetZone,
    val slots: List<DaySlot>,
    val instructionsEn: String,
    val instructionsAr: String,
    val safetyNoteEn: String = "",
    val safetyNoteAr: String = "",
    val maxDays: Int? = null,
    val waitTimerMinutes: Int? = null,
    val waitTimerLabelEn: String = "",
    val waitTimerLabelAr: String = "",
    val monograph: DrugMonograph,
    val isUserAdded: Boolean = false
) {
    fun displayName(lang: AppLanguage): String =
        if (lang == AppLanguage.AR && nameAr.isNotBlank()) nameAr else nameEn

    fun displayDose(lang: AppLanguage): String =
        if (lang == AppLanguage.AR && doseLabelAr.isNotBlank()) doseLabelAr else doseLabelEn

    fun displayInstructions(lang: AppLanguage): String =
        if (lang == AppLanguage.AR && instructionsAr.isNotBlank()) instructionsAr else instructionsEn

    fun displaySafetyNote(lang: AppLanguage): String =
        if (lang == AppLanguage.AR && safetyNoteAr.isNotBlank()) safetyNoteAr else safetyNoteEn

    /**
     * Two entries describe the same regimen item when they share a target zone
     * and a normalised English name. Used to avoid duplicate checklist rows when
     * a searched drug is added twice.
     */
    fun sameRegimenEntryAs(other: MedicationItem): Boolean =
        targetZone == other.targetZone && normalizeName(nameEn) == normalizeName(other.nameEn)

    private fun normalizeName(value: String): String =
        value.trim().lowercase().replace(Regex("\\s+"), " ")

    fun toJson(): JSONObject = JSONObject().apply {
        put("id", id)
        put("nameEn", nameEn)
        put("nameAr", nameAr)
        put("genericName", genericName)
        put("doseLabelEn", doseLabelEn)
        put("doseLabelAr", doseLabelAr)
        put("targetZone", targetZone.id)
        put("slots", JSONArray().apply { slots.forEach { put(it.id) } })
        put("instructionsEn", instructionsEn)
        put("instructionsAr", instructionsAr)
        put("safetyNoteEn", safetyNoteEn)
        put("safetyNoteAr", safetyNoteAr)
        if (maxDays != null) put("maxDays", maxDays)
        if (waitTimerMinutes != null) put("waitTimerMinutes", waitTimerMinutes)
        put("waitTimerLabelEn", waitTimerLabelEn)
        put("waitTimerLabelAr", waitTimerLabelAr)
        put("monograph", monograph.toJson())
        put("isUserAdded", isUserAdded)
    }

    companion object {
        fun fromJson(obj: JSONObject): MedicationItem {
            val slotArray = obj.optJSONArray("slots")
            val parsedSlots = mutableListOf<DaySlot>()
            if (slotArray != null) {
                for (i in 0 until slotArray.length()) {
                    parsedSlots.add(DaySlot.fromId(slotArray.optString(i)))
                }
            }
            if (parsedSlots.isEmpty()) parsedSlots.add(DaySlot.MORNING)

            return MedicationItem(
                id = obj.optString("id"),
                nameEn = obj.optString("nameEn"),
                nameAr = obj.optString("nameAr"),
                genericName = obj.optString("genericName"),
                doseLabelEn = obj.optString("doseLabelEn"),
                doseLabelAr = obj.optString("doseLabelAr"),
                targetZone = TargetZone.fromId(obj.optString("targetZone")),
                slots = parsedSlots,
                instructionsEn = obj.optString("instructionsEn"),
                instructionsAr = obj.optString("instructionsAr"),
                safetyNoteEn = obj.optString("safetyNoteEn"),
                safetyNoteAr = obj.optString("safetyNoteAr"),
                maxDays = if (obj.has("maxDays") && !obj.isNull("maxDays")) obj.optInt("maxDays") else null,
                waitTimerMinutes = if (obj.has("waitTimerMinutes") && !obj.isNull("waitTimerMinutes")) obj.optInt("waitTimerMinutes") else null,
                waitTimerLabelEn = obj.optString("waitTimerLabelEn"),
                waitTimerLabelAr = obj.optString("waitTimerLabelAr"),
                monograph = DrugMonograph.fromJson(obj.optJSONObject("monograph")),
                isUserAdded = obj.optBoolean("isUserAdded", false)
            )
        }
    }
}

data class ChecklistEntry(
    val entryKey: String,
    val medication: MedicationItem,
    val slot: DaySlot,
    val isCompleted: Boolean,
    val currentDay: Int,
    val isCourseExpired: Boolean
)

data class ActiveTimerState(
    val id: String,
    val labelEn: String,
    val labelAr: String,
    val totalSeconds: Int,
    val remainingSeconds: Int,
    /** Wall-clock deadline used to keep the countdown accurate across ticks/process death. */
    val endEpochMillis: Long = 0L,
    val isRunning: Boolean,
    val isCompleted: Boolean
) {
    fun displayLabel(lang: AppLanguage): String =
        if (lang == AppLanguage.AR && labelAr.isNotBlank()) labelAr else labelEn
}

data class ReminderConfig(
    val slot: DaySlot,
    val hour: Int,
    val minute: Int,
    val enabled: Boolean
) {
    /** Reminder times are user input; always persist a valid clock time. */
    fun normalized(): ReminderConfig = copy(
        hour = hour.coerceIn(0, 23),
        minute = minute.coerceIn(0, 59)
    )
}

object DefaultRegimenCatalog {

    fun defaultMedications(): List<MedicationItem> = listOf(
        MedicationItem(
            id = "performa_spray",
            nameEn = "Performa Hair Spray (5% Minoxidil)",
            nameAr = "بخاخ بيرفورما للشعر (مينوكسيديل ٥٪)",
            genericName = "Minoxidil 5%",
            doseLabelEn = "1x Morning • Dry Scalp",
            doseLabelAr = "مرة صباحاً • فروة جافة",
            targetZone = TargetZone.SCALP,
            slots = listOf(DaySlot.MORNING),
            instructionsEn = "Spray directly onto dry or towel-dried scalp skin. Wait 30–60 minutes before applying Gapzy lotion.",
            instructionsAr = "يُرش مباشرة على فروة رأس جافة أو مجففة بالمنشفة. انتظر ٣٠ إلى ٦٠ دقيقة قبل وضع لوشن جابزي.",
            safetyNoteEn = "Wash hands immediately after spraying. Do not let solution drip onto forehead or face.",
            safetyNoteAr = "اغسل يديك فوراً بعد الرش. تجنب سيلان المحلول على الجبهة أو الوجه.",
            maxDays = 180,
            waitTimerMinutes = 45,
            waitTimerLabelEn = "Performa → Gapzy Dry Window",
            waitTimerLabelAr = "انتظار جفاف بيرفورما قبل جابزي",
            monograph = DrugMonograph(
                sourceAuthority = "U.S. FDA SPL / Clinical Dermatology Reference",
                brandName = "Performa 5% / Rogaine",
                genericName = "Minoxidil Topical Solution 5%",
                route = "TOPICAL (SCALP)",
                pharmClass = "Potassium Channel Opener / Peripheral Vasodilator",
                arabicOverview = "محلول موضعي بتركيز ٥٪ من مادة المينوكسيديل لتحفيز بصيلات الشعر وزيادة تدفق الدم الموضعي في فروة الرأس وعلاج تساقط الشعر الوراثي.",
                indicationsAndUsage = "Topical treatment of androgenetic alopecia (pattern hair loss) on the scalp. Stimulates resting (telogen) hair follicles to enter the active growth (anagen) phase.",
                dosageAndAdministration = "Apply once daily in the morning directly to a dry scalp in thinning areas. Allow 30–60 minutes to dry completely before layering other scalp topicals (such as Gapzy lotion) so absorption is not diluted.",
                contraindications = "Hypersensitivity to minoxidil, propylene glycol, or ethanol vehicle components. Do not apply to inflamed, infected, irritated, or sunburned scalp skin.",
                warningsAndCautions = "Temporary shedding phase is common during weeks 3–6 as weak miniaturized hairs are shed to make room for thicker shafts. Do not discontinue. Wash hands thoroughly after application to prevent unwanted facial hair growth.",
                adverseReactions = "Local scalp dryness, transient tightness, propylene glycol residue flaking, or mild itching. Rare systemic effects if over-applied: lightheadedness, tachycardia, or peripheral edema.",
                drugInteractions = "Avoid simultaneous wet layering with other topical agents; wait 30–60 minutes after application. Concomitant topical corticosteroids or retinoids may enhance systemic absorption.",
                clinicalPharmacology = "Minoxidil is converted in the scalp by sulfotransferase enzymes into minoxidil sulfate, which opens ATP-sensitive potassium channels in vascular smooth muscle and dermal papilla cells, prolonging anagen duration.",
                storageAndHandling = "Store at controlled room temperature (20°C–25°C). Flammable alcohol base. Keep away from open flame and direct heat."
            )
        ),
        MedicationItem(
            id = "gapzy_lotion",
            nameEn = "Gapzy Hair Growth Accelerator Lotion",
            nameAr = "لوشن جابزي المحفز لنمو الشعر",
            genericName = "Botanical & Follicle Circulation Complex",
            doseLabelEn = "2x Daily • Morning & Night",
            doseLabelAr = "مرتين يومياً • صباحاً ومساءً",
            targetZone = TargetZone.SCALP,
            slots = listOf(DaySlot.MORNING, DaySlot.NIGHT),
            instructionsEn = "Morning: apply only after Performa dries (30–60m). Night: massage gently into scalp skin 30m before bed.",
            instructionsAr = "صباحاً: يُوضع فقط بعد جفاف بيرفورما (٣٠-٦٠ دقيقة). مساءً: يُدلك بلطف في فروة الرأس قبل النوم بـ ٣٠ دقيقة.",
            safetyNoteEn = "Wash hair every 1–2 days with gentle shampoo so topical residue does not block scalp absorption.",
            safetyNoteAr = "اغسل شعرك كل يوم أو يومين بشامبو لطيف لمنع تراكم البقايا على فروة الرأس.",
            maxDays = 180,
            waitTimerMinutes = 25,
            waitTimerLabelEn = "Gapzy Scalp Absorption",
            waitTimerLabelAr = "امتصاص لوشن جابزي",
            monograph = DrugMonograph(
                sourceAuthority = "Dermatological Formulation Monograph",
                brandName = "Gapzy Hair Growth Accelerator Lotion",
                genericName = "Caffeine / Rosemary / Aminexil Scalp Lotion",
                route = "TOPICAL (SCALP)",
                pharmClass = "Follicular Microcirculation & Root-Anchoring Complex",
                arabicOverview = "لوشن داعم لبصيلات الشعر يحتوي على محفزات الدورة الدموية ومستخلصات مقوية للجذور، يُستخدم مرتين يومياً بالتكامل مع المينوكسيديل والفيناسترايد.",
                indicationsAndUsage = "Adjunctive topical care for rapid hair thinning and follicular weakness, designed to support scalp microcirculation and reduce perifollicular fibrosis alongside core anti-androgen therapy.",
                dosageAndAdministration = "Apply twice daily (morning and night) directly onto the scalp skin and massage with fingertips for 60 seconds. In the morning, wait 30–60 minutes after Performa spray before applying Gapzy.",
                contraindications = "Known hypersensitivity to any botanical extract or excipient in the formulation. Avoid contact with eyes and broken skin.",
                warningsAndCautions = "For external scalp use only. Wash hands after massaging before touching facial skin.",
                adverseReactions = "Mild transient scalp warmth or tingling due to microcirculation boosters; rare contact sensitivity.",
                drugInteractions = "Space at least 30–60 minutes after alcohol-based minoxidil sprays so neither formulation is diluted.",
                clinicalPharmacology = "Combines vasodilatory botanicals and follicular energizers to improve perifollicular nutrient delivery and counter collagen stiffening around the hair bulb.",
                storageAndHandling = "Keep tightly capped at room temperature away from direct sunlight."
            )
        ),
        MedicationItem(
            id = "fusizon_cream",
            nameEn = "Fusi-Zon Cream (Fusidic Acid + Betamethasone)",
            nameAr = "كريم فيوسي-زون (حمض الفيوسيديك + بيتاميثازون)",
            genericName = "Betamethasone Valerate 0.1% + Fusidic Acid 2%",
            doseLabelEn = "2x Daily • Facial Rash • MAX 7 DAYS",
            doseLabelAr = "مرتين يومياً • الوجه • بحد أقصى ٧ أيام",
            targetZone = TargetZone.FACE,
            slots = listOf(DaySlot.MORNING, DaySlot.EVENING),
            instructionsEn = "Wash hands after hair products first. Apply a very thin layer strictly to facial rash spots for 7 days ONLY.",
            instructionsAr = "اغسل يديك جيداً من مستحضرات الشعر أولاً. ضع طبقة رقيقة جداً على مناطق الطفح بالوجه لمدة ٧ أيام فقط.",
            safetyNoteEn = "HARD STOP AFTER DAY 7: Potent facial corticosteroid. Prolonged use causes skin thinning and rebound dermatitis.",
            safetyNoteAr = "إيقاف إجباري بعد اليوم السابع: كورتيزون موضعي قوي للوجه، والاستمرار عليه يسبب ترقق الجلد.",
            maxDays = 7,
            monograph = DrugMonograph(
                sourceAuthority = "U.S. FDA / EMA Combination Topical Reference",
                brandName = "Fusi-Zon / Fucicort",
                genericName = "Betamethasone Valerate + Fusidic Acid",
                route = "TOPICAL (FACIAL DERMATITIS)",
                pharmClass = "Potent Corticosteroid + Topical Antibacterial",
                arabicOverview = "كريم موضعي يجمع بين البيتاميثازون (مضاد قوي للالتهاب والحكة التحسسية) وحمض الفيوسيديك (مضاد بكتيري لمنع التهاب الجلد الناتج عن الحك). يُستخدم على الوجه لمدة أسبوع واحد فقط.",
                indicationsAndUsage = "Short-term treatment of acute inflammatory eczematous or allergic dermatoses where secondary bacterial infection is present or suspected.",
                dosageAndAdministration = "Apply a thin film twice daily (morning and evening) to affected facial rash areas for strictly 7 days. Do not exceed 7 days on thin facial skin.",
                contraindications = "Untreated viral, fungal, or tubercular skin lesions; rosacea; perioral dermatitis; acne vulgaris; hypersensitivity to fusidic acid or betamethasone.",
                warningsAndCautions = "HARD 7-DAY FACIAL LIMIT: Betamethasone valerate is a potent fluorinated corticosteroid. Continuous facial application beyond 7 days risks dermal atrophy, telangiectasia, steroid-induced acne, and rebound erythema. Keep away from eyes.",
                adverseReactions = "Transient burning, local irritation, dryness; with prolonged use: skin thinning, striae, or adrenal suppression.",
                drugInteractions = "Wash hands completely after applying hair-loss topicals so minoxidil or botanical oils are not carried onto inflamed facial skin.",
                clinicalPharmacology = "Betamethasone suppresses pro-inflammatory cytokines and capillary permeability to rapidly resolve allergic erythema and pruritus, while fusidic acid inhibits bacterial protein synthesis against Staphylococcus species.",
                storageAndHandling = "Store below 25°C. Keep tube tightly closed."
            )
        ),
        MedicationItem(
            id = "finastura_tab",
            nameEn = "Finastura 5 mg (¼ Tablet = 1.25 mg)",
            nameAr = "فيناستورا ٥ مجم (ربع قرص = ١٫٢٥ مجم)",
            genericName = "Finasteride 5 mg (split into quarters)",
            doseLabelEn = "¼ Tablet Once Daily • 6 Months",
            doseLabelAr = "ربع قرص مرة يومياً • ٦ أشهر",
            targetZone = TargetZone.ORAL,
            slots = listOf(DaySlot.MIDDAY),
            instructionsEn = "Take ¼ of a 5 mg tablet (1.25 mg) once daily with or without food. Store cut pieces in a dry closed pill box.",
            instructionsAr = "تناول ربع قرص (١٫٢٥ مجم) مرة واحدة يومياً مع الطعام أو بدونه. احفظ الأرباع المقطوعة في علبة جافة ومغلقة.",
            safetyNoteEn = "Pregnant women or women who may become pregnant must NEVER touch broken/crushed tablets.",
            safetyNoteAr = "يُمنع تماماً لمس الأقراص المكسورة من قِبل النساء الحوامل أو اللاتي قد يحملن.",
            maxDays = 180,
            monograph = DrugMonograph(
                sourceAuthority = "U.S. FDA SPL (DailyMed / OpenFDA)",
                brandName = "Finastura / Proscar / Propecia",
                genericName = "Finasteride",
                route = "ORAL",
                pharmClass = "5-Alpha Reductase Type II Inhibitor",
                arabicOverview = "مثبط لإنزيم ألفا-٥ المختزل يقلل هرمون الديهدروتستوستيرون (DHT) في فروة الرأس بنسبة تقارب ٦٥-٧٠٪ لإيقاف انكماش البصيلات وعلاج الصلع الوراثي. الجرعة الموصوفة هي ربع قرص (١٫٢٥ مجم) يومياً لمدة ٦ أشهر.",
                indicationsAndUsage = "5 mg tablets are registered for Benign Prostatic Hyperplasia (BPH); dermatologists routinely prescribe ¼ tablet (1.25 mg) once daily off-label for androgenetic alopecia because 1 mg and 1.25 mg achieve virtually identical scalp DHT suppression.",
                dosageAndAdministration = "Split one 5 mg tablet into four equal quarters using a pill cutter and take one quarter (1.25 mg) orally once daily at a consistent time for 6 months until clinical reassessment.",
                contraindications = "Pregnancy and women of childbearing potential (risk of hypospadias in a male fetus). Pediatric patients. Hypersensitivity to finasteride.",
                warningsAndCautions = "TERATOGENIC HANDLING HAZARD: Split tablets expose the un-coated core; women who are or may become pregnant must never handle crushed or broken tablets. Monitor for mood changes, low libido, or breast tenderness; symptoms typically reverse within 2–4 weeks upon discontinuation.",
                adverseReactions = "Uncommon (<2–4%): decreased libido, erectile dysfunction, reduced ejaculate volume, mood alterations, or rare breast tenderness/gynecomastia.",
                drugInteractions = "No clinically significant cytochrome P450 drug-drug interactions identified.",
                clinicalPharmacology = "Competitive and specific inhibitor of human Type II 5-alpha reductase, blocking peripheral conversion of testosterone to dihydrotestosterone (DHT) and reversing follicular miniaturization.",
                storageAndHandling = "Store cut tablet quarters in an airtight, moisture-free container at 15°C–30°C."
            )
        ),
        MedicationItem(
            id = "allerfen_tab",
            nameEn = "Allerfen (Chlorpheniramine Maleate)",
            nameAr = "أليرفين (كلورفينيرامين ماليات)",
            genericName = "Chlorpheniramine Maleate",
            doseLabelEn = "1 Tablet Night • Short Course (<1 Mo)",
            doseLabelAr = "قرص واحد ليلاً • كورس قصير (أقل من شهر)",
            targetZone = TargetZone.ORAL,
            slots = listOf(DaySlot.NIGHT),
            instructionsEn = "Take 1 tablet at night to relieve allergic itching and rash. Expect mild drowsiness.",
            instructionsAr = "تناول قرصاً واحداً ليلاً لتهدئة الحكة التحسسية والطفح الجلدي. قد يسبب النعاس.",
            safetyNoteEn = "Short-term allergy course (< 1 month). Avoid driving if drowsy.",
            safetyNoteAr = "كورس قصير للحساسية (أقل من شهر). تجنب القيادة عند الشعور بالنعاس.",
            maxDays = 21,
            monograph = DrugMonograph(
                sourceAuthority = "U.S. FDA SPL / WHO Essential Medicines Reference",
                brandName = "Allerfen / Chlor-Trimeton",
                genericName = "Chlorpheniramine Maleate",
                route = "ORAL",
                pharmClass = "First-Generation H1-Receptor Antagonist (Antihistamine)",
                arabicOverview = "مضاد للهستامين من الجيل الأول يوقف الحكة المفاجئة والطفح التحسسي. يُفضل تناوله مساءً لأنه يسبب النعاس، ويُستخدم لفترة قصيرة أقل من شهر.",
                indicationsAndUsage = "Symptomatic relief of acute urticaria, allergic skin rashes, pruritus (itching), and allergic rhinitis.",
                dosageAndAdministration = "Take 1 tablet orally in the evening or before bedtime for the short prescribed duration (< 1 month) to control nocturnal itching.",
                contraindications = "Hypersensitivity to chlorpheniramine; narrow-angle glaucoma; symptomatic prostatic hypertrophy or urinary retention; concomitant MAO inhibitor therapy.",
                warningsAndCautions = "May cause marked drowsiness and anticholinergic effects (dry mouth). Exercise caution when driving or operating machinery.",
                adverseReactions = "Sedation, drowsiness, dry mouth, mild dizziness, or thickened bronchial secretions.",
                drugInteractions = "Additive central nervous system depression with alcohol, sedatives, or tranquilizers.",
                clinicalPharmacology = "Competitively antagonizes histamine at peripheral and central H1 receptors, preventing histamine-induced vasodilation, capillary permeability, and sensory nerve itch signaling.",
                storageAndHandling = "Store at room temperature protected from moisture and light."
            )
        ),
        MedicationItem(
            id = "marvel_cream",
            nameEn = "Marvel Restorative Hair Cream",
            nameAr = "كريم مارفل المرمم للشعر",
            genericName = "Moisturizing Hair Shaft Conditioner",
            doseLabelEn = "1x Night • Hair Strands Only",
            doseLabelAr = "مرة ليلاً • خصلات الشعر فقط",
            targetZone = TargetZone.HAIR_STRANDS,
            slots = listOf(DaySlot.NIGHT),
            instructionsEn = "Apply a small amount to hair strands only (avoid scalp skin) to counter dryness from Performa. Wait 25m before pillow.",
            instructionsAr = "ضع كمية صغيرة على خصلات الشعر فقط (تجنب فروة الرأس) لترطيب الجفاف الناتج عن البخاخ. انتظر ٢٥ دقيقة قبل الوسادة.",
            safetyNoteEn = "Keep off scalp skin and allow to dry before resting head on pillow so residue does not transfer to face.",
            safetyNoteAr = "أبعده عن فروة الرأس واتركه يجف قبل النوم حتى لا ينتقل للوسادة ثم لبشرة الوجه.",
            maxDays = 180,
            waitTimerMinutes = 25,
            waitTimerLabelEn = "Marvel → Pillow-Safe Window",
            waitTimerLabelAr = "جفاف كريم مارفل قبل الوسادة",
            monograph = DrugMonograph(
                sourceAuthority = "Dermatological Hair Care Reference",
                brandName = "Marvel Restorative Hair Cream",
                genericName = "Emollient & Keratin Hair Fiber Cream",
                route = "TOPICAL (HAIR SHAFTS ONLY)",
                pharmClass = "Hair Fiber Emollient & Moisture Barrier",
                arabicOverview = "كريم مرطب ومغذٍ لألياف الشعر يُوضع ليلاً على خصلات الشعر فقط (وليس فروة الرأس) لتعويض الجفاف الناتج عن الكحول في بخاخ المينوكسيديل.",
                indicationsAndUsage = "Nightly conditioning and moisture restoration for hair shafts exposed to alcohol-based topical minoxidil solutions.",
                dosageAndAdministration = "Apply once nightly after evening scalp lotions have absorbed. Smooth sparingly through mid-lengths and hair ends, avoiding the scalp skin. Wait 20–30 minutes before pillow contact.",
                contraindications = "Known sensitivity to cosmetic emollients or fragrances.",
                warningsAndCautions = "Apply strictly to hair strands rather than scalp skin so follicles remain unobstructed. Allow to dry before sleeping to prevent transfer onto pillowcases and facial skin.",
                adverseReactions = "Rare cosmetic contact irritation if transferred onto sensitive facial skin.",
                drugInteractions = "None systemic; keep off scalp skin so morning topical absorption is unaffected.",
                clinicalPharmacology = "Coats the hair cuticle with lightweight lipids and humectants to reduce friction, brittleness, and solvent-induced dryness.",
                storageAndHandling = "Keep jar closed at room temperature."
            )
        )
    )
}
