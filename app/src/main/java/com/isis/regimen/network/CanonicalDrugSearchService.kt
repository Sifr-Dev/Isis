package com.isis.regimen.network

import com.isis.regimen.model.DefaultRegimenCatalog
import com.isis.regimen.model.DrugMonograph
import com.isis.regimen.model.TargetZone
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder

data class CanonicalSearchResult(
    val id: String,
    val titleEn: String,
    val titleAr: String,
    val genericName: String,
    val brandNames: String,
    val manufacturer: String,
    val route: String,
    val pharmClass: String,
    val suggestedZone: TargetZone,
    val monograph: DrugMonograph
)

object CanonicalDrugSearchService {

    private data class ArabicMapping(
        val arabicName: String,
        val englishGeneric: String,
        val regionalBrands: String,
        val arabicSummary: String
    )

    private val ARABIC_DICTIONARY = listOf(
        ArabicMapping(
            arabicName = "فيناستورا / فيناسترايد / بروبيشيا / بروسكار",
            englishGeneric = "finasteride",
            regionalBrands = "Finastura, Proscar, Propecia",
            arabicSummary = "مثبط لإنزيم ألفا-٥ المختزل يقلل هرمون DHT لإيقاف تساقط الشعر الوراثي وعلاج تضخم البروستاتا."
        ),
        ArabicMapping(
            arabicName = "بيرفورما / مينوكسيديل / روجين / هير باك",
            englishGeneric = "minoxidil",
            regionalBrands = "Performa, Rogaine, Hair Back",
            arabicSummary = "موسع موضعي للأوعية الدموية في فروة الرأس يحفز بصيلات الشعر على الدخول في مرحلة النمو النشط."
        ),
        ArabicMapping(
            arabicName = "فيوسي زون / فيوسيكورت / بيتاميثازون",
            englishGeneric = "betamethasone",
            regionalBrands = "Fusi-Zon, Fucicort, Betnovate",
            arabicSummary = "كورتيكوستيرويد موضعي قوي لتهدئة الالتهاب التحسسي والحكة الجلدية؛ يُستخدم لفترات قصيرة محددة."
        ),
        ArabicMapping(
            arabicName = "أليرفين / كلورفينيرامين",
            englishGeneric = "chlorpheniramine",
            regionalBrands = "Allerfen, Chlor-Trimeton",
            arabicSummary = "مضاد للهستامين من الجيل الأول لعلاج الحكة المفاجئة والطفح التحسسي والشرى."
        ),
        ArabicMapping(
            arabicName = "بانادول / باراسيتامول / سيتامول / أبيمول",
            englishGeneric = "acetaminophen",
            regionalBrands = "Panadol, Abimol, Cetal, Tylenol",
            arabicSummary = "مسكن للألم وخافض للحرارة يعمل مركزياً دون تهييج المعدة عند الالتزام بالجرعة اليومية القصوى."
        ),
        ArabicMapping(
            arabicName = "أوجمنتين / كلافوكس / أموكسيسيلين",
            englishGeneric = "amoxicillin clavulanate",
            regionalBrands = "Augmentin, Klavox, Hibiotic",
            arabicSummary = "مضاد حيوي واسع المجال من مجموعة البنسلينات لعلاج الالتهابات البكتيرية."
        ),
        ArabicMapping(
            arabicName = "فولتارين / كتافلام / ديكلوفيناك",
            englishGeneric = "diclofenac",
            regionalBrands = "Voltaren, Cataflam, Declophen",
            arabicSummary = "مضاد التهاب غير ستيرويدي (NSAID) لتخفيف الألم والالتهاب الحاد والمزمن."
        ),
        ArabicMapping(
            arabicName = "بروفين / إيبوبروفين",
            englishGeneric = "ibuprofen",
            regionalBrands = "Brufen, Advil, Motrin",
            arabicSummary = "مضاد التهاب غير ستيرويدي مسكن للألم وخافض للحرارة ومضاد للالتهاب."
        ),
        ArabicMapping(
            arabicName = "تلفاست / فاستيل / فيكسوفينادين",
            englishGeneric = "fexofenadine",
            regionalBrands = "Telfast, Fastel, Allegra",
            arabicSummary = "مضاد للهستامين من الجيل الثاني لا يسبب النعاس لعلاج الحساسية الجلدية والتنفسية."
        ),
        ArabicMapping(
            arabicName = "فينستيل / ثنائي ميثيندين",
            englishGeneric = "dimetindene",
            regionalBrands = "Fenistil",
            arabicSummary = "مضاد للهستامين يُستخدم لتخفيف الحكة الجلدية والشرى ولدغات الحشرات."
        ),
        ArabicMapping(
            arabicName = "زيرتك / سيتيريزين",
            englishGeneric = "cetirizine",
            regionalBrands = "Zyrtec, Cetrak",
            arabicSummary = "مضاد للهستامين طويل المفعول لعلاج الحكة التحسسية والتهاب الأنف التحسسي."
        ),
        ArabicMapping(
            arabicName = "كلاريتين / لوراتادين",
            englishGeneric = "loratadine",
            regionalBrands = "Claritin, Mosedin",
            arabicSummary = "مضاد للهستامين غير مسبب للنعاس لعلاج أعراض الحساسية والطفح الجلدي."
        ),
        ArabicMapping(
            arabicName = "كونكور / بيسوبرولول",
            englishGeneric = "bisoprolol",
            regionalBrands = "Concor, Zebeta",
            arabicSummary = "حاصر انتقائي لمستقبلات بيتا-١ لتنظيم ضربات القلب وعلاج ارتفاع ضغط الدم."
        ),
        ArabicMapping(
            arabicName = "نيكسيوم / إيزوميبرازول",
            englishGeneric = "esomeprazole",
            regionalBrands = "Nexium, Esomelodan",
            arabicSummary = "مثبط لمضخة البروتون يقلل إفراز حمض المعدة لعلاج الارتجاع المريئي وقرحة المعدة."
        ),
        ArabicMapping(
            arabicName = "أوميبرازول / نابيزول",
            englishGeneric = "omeprazole",
            regionalBrands = "Prilosec, Losec, Napizole",
            arabicSummary = "مثبط لمضخة البروتون لتقليل حموضة المعدة وحماية الغشاء المخاطي."
        ),
        ArabicMapping(
            arabicName = "جلوكوفاج / سيدوفاج / ميتفورمين",
            englishGeneric = "metformin",
            regionalBrands = "Glucophage, Cidophage",
            arabicSummary = "دواء أساسي لتنظيم مستوى السكر في الدم وتحسين حساسية الإنسولين."
        ),
        ArabicMapping(
            arabicName = "ليبيتور / أتور / أتورفاستاتين",
            englishGeneric = "atorvastatin",
            regionalBrands = "Lipitor, Ator",
            arabicSummary = "دواء من مجموعة الستاتينات لخفض الكوليسترول الضار والدهون الثلاثية."
        ),
        ArabicMapping(
            arabicName = "زيثروماكس / أزيثروميسين",
            englishGeneric = "azithromycin",
            regionalBrands = "Zithromax, Zisrocin",
            arabicSummary = "مضاد حيوي من مجموعة الماكروليدات لعلاج التهابات الجهاز التنفسي والجلد."
        ),
        ArabicMapping(
            arabicName = "سيبروفلوكساسين / سيبروباي",
            englishGeneric = "ciprofloxacin",
            regionalBrands = "Cipro, Ciprobay",
            arabicSummary = "مضاد حيوي من مجموعة الفلوروكينولونات لعلاج الالتهابات البكتيرية المحددة."
        ),
        ArabicMapping(
            arabicName = "ايزوتريتينوين / نت لوك / روأكيوتان",
            englishGeneric = "isotretinoin",
            regionalBrands = "Roaccutane, Netlook, Accutane",
            arabicSummary = "مشتق فيتامين أ لعلاج حب الشباب الكيسي الشديد تحت إشراف طبي صارم."
        ),
        ArabicMapping(
            arabicName = "كيتوكونازول / نيزورال",
            englishGeneric = "ketoconazole",
            regionalBrands = "Nizoral, Nizapex",
            arabicSummary = "مضاد للفطريات يُستخدم موضعياً لعلاج قشرة الرأس والتهاب الجلد الدهني."
        ),
        ArabicMapping(
            arabicName = "أدابالين / ديفرين",
            englishGeneric = "adapalene",
            regionalBrands = "Differin",
            arabicSummary = "ريتينويد موضعي لتنظيم تجدد خلايا البشرة وعلاج حب الشباب."
        ),
        ArabicMapping(
            arabicName = "فيتامين د / كوليكالسيفيرول",
            englishGeneric = "cholecalciferol",
            regionalBrands = "Vidrop, Ossofortin, Vitamin D3",
            arabicSummary = "فيتامين د٣ لدعم صحة العظام والمناعة ووظائف بصيلات الشعر."
        ),
        ArabicMapping(
            arabicName = "أسبرين / أسبوسيد",
            englishGeneric = "aspirin",
            regionalBrands = "Aspirin, Aspocid",
            arabicSummary = "مضاد لتجمع الصفائح الدموية ومسكن ومضاد للالتهاب."
        )
    )

    suspend fun searchMedications(rawQuery: String): Result<List<CanonicalSearchResult>> =
        withContext(Dispatchers.IO) {
            val cleaned = rawQuery.trim()
            if (cleaned.isEmpty()) {
                return@withContext Result.success(emptyList())
            }

            try {
                val containsArabic = cleaned.any { it in '\u0600'..'\u06FF' }
                val matchedMapping = findArabicMapping(cleaned)

                val searchTerms = LinkedHashSet<String>()
                if (matchedMapping != null) {
                    searchTerms.add(matchedMapping.englishGeneric)
                }
                if (containsArabic) {
                    val transliterated = transliterateArabicToLatin(cleaned)
                    if (transliterated.length >= 3) {
                        searchTerms.add(transliterated)
                    }
                } else {
                    searchTerms.add(cleaned)
                }

                val collected = mutableListOf<CanonicalSearchResult>()

                val localMatches = matchLocalCatalog(cleaned)
                collected.addAll(localMatches)

                for (term in searchTerms) {
                    val fdaHits = queryOpenFdaLabels(
                        queryTerm = term,
                        arabicHint = matchedMapping,
                        originalArabicQuery = if (containsArabic) cleaned else ""
                    )
                    for (hit in fdaHits) {
                        if (collected.none { it.genericName.equals(hit.genericName, ignoreCase = true) && it.titleEn.equals(hit.titleEn, ignoreCase = true) }) {
                            collected.add(hit)
                        }
                    }
                    if (collected.size >= 8) break
                }

                if (collected.isEmpty()) {
                    for (term in searchTerms) {
                        val rxHits = queryNlmRxNorm(term, matchedMapping)
                        collected.addAll(rxHits)
                        if (collected.isNotEmpty()) break
                    }
                }

                Result.success(collected)
            } catch (e: Exception) {
                Result.failure(e)
            }
        }

    private fun findArabicMapping(query: String): ArabicMapping? {
        val norm = normalizeArabic(query)
        return ARABIC_DICTIONARY.firstOrNull { entry ->
            val parts = entry.arabicName.split("/").map { normalizeArabic(it) }
            parts.any { part -> part.contains(norm) || norm.contains(part) }
        }
    }

    private fun normalizeArabic(text: String): String {
        return text.trim()
            .replace("أ", "ا")
            .replace("إ", "ا")
            .replace("آ", "ا")
            .replace("ة", "ه")
            .replace("ى", "ي")
            .replace("ـ", "")
    }

    private fun transliterateArabicToLatin(input: String): String {
        val map = mapOf(
            'ا' to "a", 'أ' to "a", 'إ' to "i", 'آ' to "a",
            'ب' to "b", 'ت' to "t", 'ث' to "th", 'ج' to "g",
            'ح' to "h", 'خ' to "kh", 'د' to "d", 'ذ' to "th",
            'ر' to "r", 'ز' to "z", 'س' to "s", 'ش' to "sh",
            'ص' to "s", 'ض' to "d", 'ط' to "t", 'ظ' to "z",
            'ع' to "a", 'غ' to "gh", 'ف' to "f", 'ق' to "k",
            'ك' to "k", 'ل' to "l", 'م' to "m", 'ن' to "n",
            'ه' to "h", 'ة' to "a", 'و' to "o", 'ي' to "i",
            'ى' to "a", 'ء' to "", 'ؤ' to "o", 'ئ' to "i"
        )
        val sb = StringBuilder()
        for (ch in input) {
            when {
                ch in map -> sb.append(map[ch])
                ch.isLetterOrDigit() || ch == ' ' -> sb.append(ch)
            }
        }
        return sb.toString().trim()
    }

    private fun matchLocalCatalog(query: String): List<CanonicalSearchResult> {
        val qLower = query.lowercase()
        val qNormAr = normalizeArabic(query)
        return DefaultRegimenCatalog.defaultMedications().filter { med ->
            med.nameEn.lowercase().contains(qLower) ||
                med.genericName.lowercase().contains(qLower) ||
                normalizeArabic(med.nameAr).contains(qNormAr)
        }.map { med ->
            CanonicalSearchResult(
                id = "catalog_${med.id}",
                titleEn = med.nameEn,
                titleAr = med.nameAr,
                genericName = med.genericName,
                brandNames = med.monograph.brandName,
                manufacturer = med.monograph.manufacturer.ifBlank { "Regional Clinical Formula" },
                route = med.monograph.route,
                pharmClass = med.monograph.pharmClass,
                suggestedZone = med.targetZone,
                monograph = med.monograph
            )
        }
    }

    private fun queryOpenFdaLabels(
        queryTerm: String,
        arabicHint: ArabicMapping?,
        originalArabicQuery: String
    ): List<CanonicalSearchResult> {
        val sanitized = queryTerm
            .replace("\"", "")
            .replace(":", " ")
            .trim()
        if (sanitized.isEmpty()) return emptyList()

        val encodedTerm = URLEncoder.encode(sanitized, "UTF-8")
        val searchExpr =
            "openfda.generic_name:$encodedTerm+openfda.brand_name:$encodedTerm+openfda.substance_name:$encodedTerm"
        val urlStr = "https://api.fda.gov/drug/label.json?search=$searchExpr&limit=6"

        val jsonStr = httpGet(urlStr) ?: return emptyList()
        val root = JSONObject(jsonStr)
        val resultsArray = root.optJSONArray("results") ?: return emptyList()

        val output = mutableListOf<CanonicalSearchResult>()
        for (i in 0 until resultsArray.length()) {
            val item = resultsArray.optJSONObject(i) ?: continue
            val openfda = item.optJSONObject("openfda") ?: JSONObject()

            val brand = firstString(openfda.optJSONArray("brand_name")).ifBlank { sanitized }
            val generic = firstString(openfda.optJSONArray("generic_name")).ifBlank { sanitized }
            val manufacturer = firstString(openfda.optJSONArray("manufacturer_name")).ifBlank { "FDA Registered Labeler" }
            val route = firstString(openfda.optJSONArray("route")).ifBlank { "ORAL / TOPICAL" }
            val pharmClass = firstString(openfda.optJSONArray("pharm_class_epc"))
                .ifBlank { firstString(openfda.optJSONArray("pharm_class_moa")) }
                .ifBlank { "FDA Regulated Pharmaceutical" }

            val splSetId = item.optString("set_id", "")
            val effectiveTime = item.optString("effective_time", "")

            val indications = joinSection(item, "indications_and_usage")
            val dosage = joinSection(item, "dosage_and_administration")
            val contraindications = joinSection(item, "contraindications")
            val warnings = joinSection(item, "warnings_and_cautions")
                .ifBlank { joinSection(item, "warnings") }
                .ifBlank { joinSection(item, "boxed_warning") }
            val adverse = joinSection(item, "adverse_reactions")
            val interactions = joinSection(item, "drug_interactions")
            val pharmacology = joinSection(item, "clinical_pharmacology")
                .ifBlank { joinSection(item, "mechanism_of_action") }
            val storage = joinSection(item, "storage_and_handling")

            val arTitle = when {
                arabicHint != null -> "${arabicHint.arabicName.split("/").first().trim()} ($generic)"
                originalArabicQuery.isNotBlank() -> "$originalArabicQuery ($generic)"
                else -> generic
            }

            val arOverview = arabicHint?.arabicSummary
                ?: "نشرة دوائية رسمية مسجلة في هيئة الغذاء والدواء الأمريكية (U.S. FDA) للمادة الفعالة ($generic) — طريقة الاستخدام: $route."

            val monograph = DrugMonograph(
                sourceAuthority = "U.S. FDA Structured Product Labeling (OpenFDA)",
                splSetId = splSetId,
                effectiveDate = effectiveTime,
                brandName = brand,
                genericName = generic,
                manufacturer = manufacturer,
                route = route,
                pharmClass = pharmClass,
                arabicOverview = arOverview,
                indicationsAndUsage = indications,
                dosageAndAdministration = dosage,
                contraindications = contraindications,
                warningsAndCautions = warnings,
                adverseReactions = adverse,
                drugInteractions = interactions,
                clinicalPharmacology = pharmacology,
                storageAndHandling = storage
            )

            output.add(
                CanonicalSearchResult(
                    id = "fda_${splSetId.ifBlank { "${generic}_$i" }}",
                    titleEn = if (brand.equals(generic, ignoreCase = true)) brand else "$brand ($generic)",
                    titleAr = arTitle,
                    genericName = generic,
                    brandNames = if (arabicHint != null) "$brand, ${arabicHint.regionalBrands}" else brand,
                    manufacturer = manufacturer,
                    route = route,
                    pharmClass = pharmClass,
                    suggestedZone = inferTargetZone(route),
                    monograph = monograph
                )
            )
        }
        return output
    }

    private fun queryNlmRxNorm(
        queryTerm: String,
        arabicHint: ArabicMapping?
    ): List<CanonicalSearchResult> {
        val encoded = URLEncoder.encode(queryTerm, "UTF-8")
        val urlStr = "https://rxnav.nlm.nih.gov/REST/drugs.json?name=$encoded"
        val jsonStr = httpGet(urlStr) ?: return emptyList()
        val root = JSONObject(jsonStr)
        val drugGroup = root.optJSONObject("drugGroup") ?: return emptyList()
        val conceptGroups = drugGroup.optJSONArray("conceptGroup") ?: return emptyList()

        val results = mutableListOf<CanonicalSearchResult>()
        for (i in 0 until conceptGroups.length()) {
            val group = conceptGroups.optJSONObject(i) ?: continue
            val props = group.optJSONArray("conceptProperties") ?: continue
            for (j in 0 until props.length()) {
                val prop = props.optJSONObject(j) ?: continue
                val name = prop.optString("name", "").trim()
                val rxcui = prop.optString("rxcui", "")
                if (name.isBlank()) continue

                val arSummary = arabicHint?.arabicSummary
                    ?: "مرجع دوائي معتمد من المكتبة الوطنية الأمريكية للطب (NIH / NLM RxNorm) — الرمز المرجعي RxCUI: $rxcui."

                val monograph = DrugMonograph(
                    sourceAuthority = "U.S. National Library of Medicine (NIH / RxNorm)",
                    splSetId = "RxCUI:$rxcui",
                    brandName = name,
                    genericName = queryTerm,
                    route = "CLINICAL FORMULATION",
                    pharmClass = "NLM RxNorm Standardized Concept",
                    arabicOverview = arSummary,
                    indicationsAndUsage = "Standardized clinical drug entry indexed under RxCUI $rxcui ($name). Consult full prescribing monograph or search active ingredient for extended FDA labeling."
                )

                results.add(
                    CanonicalSearchResult(
                        id = "rxnorm_$rxcui",
                        titleEn = name,
                        titleAr = arabicHint?.arabicName ?: name,
                        genericName = queryTerm,
                        brandNames = name,
                        manufacturer = "NLM RxNorm Standard",
                        route = "STANDARDIZED",
                        pharmClass = "RxCUI $rxcui",
                        suggestedZone = TargetZone.ORAL,
                        monograph = monograph
                    )
                )
                if (results.size >= 5) return results
            }
        }
        return results
    }

    private fun inferTargetZone(route: String): TargetZone {
        val r = route.uppercase()
        return when {
            "ORAL" in r -> TargetZone.ORAL
            "SCALP" in r -> TargetZone.SCALP
            "TOPICAL" in r || "CUTANEOUS" in r || "DERMAL" in r -> TargetZone.TOPICAL_BODY
            else -> TargetZone.OTHER
        }
    }

    private fun firstString(arr: JSONArray?): String {
        if (arr == null || arr.length() == 0) return ""
        return arr.optString(0, "").trim()
    }

    private fun joinSection(obj: JSONObject, key: String): String {
        val arr = obj.optJSONArray(key) ?: return ""
        val sb = StringBuilder()
        for (i in 0 until arr.length()) {
            val part = arr.optString(i, "")
                .replace(Regex("\\s+"), " ")
                .trim()
            if (part.isNotBlank()) {
                if (sb.isNotEmpty()) sb.append("\n\n")
                sb.append(part)
            }
        }
        return sb.toString()
    }

    private fun httpGet(urlString: String): String? {
        val url = URL(urlString)
        val conn = (url.openConnection() as HttpURLConnection).apply {
            requestMethod = "GET"
            connectTimeout = 9000
            readTimeout = 9000
            setRequestProperty("Accept", "application/json")
            setRequestProperty("User-Agent", "IsisHealthCompanion/1.1 (Android)")
        }
        return try {
            if (conn.responseCode in 200..299) {
                conn.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
            } else {
                null
            }
        } finally {
            conn.disconnect()
        }
    }
}
