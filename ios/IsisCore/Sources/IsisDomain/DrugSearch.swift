import Foundation

// MARK: - Search result

public struct DrugSearchResult: Identifiable, Equatable, Sendable {
    public var id: String
    public var titleEn: String
    public var titleAr: String
    public var genericName: String
    public var brandNames: String
    public var manufacturer: String
    public var route: String
    public var pharmClass: String
    public var suggestedZone: TargetZone
    public var monograph: DrugMonograph

    public init(
        id: String,
        titleEn: String,
        titleAr: String,
        genericName: String,
        brandNames: String,
        manufacturer: String,
        route: String,
        pharmClass: String,
        suggestedZone: TargetZone,
        monograph: DrugMonograph
    ) {
        self.id = id
        self.titleEn = titleEn
        self.titleAr = titleAr
        self.genericName = genericName
        self.brandNames = brandNames
        self.manufacturer = manufacturer
        self.route = route
        self.pharmClass = pharmClass
        self.suggestedZone = suggestedZone
        self.monograph = monograph
    }

    public func title(_ language: AppLanguage) -> String {
        language == .ar && !titleAr.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? titleAr : titleEn
    }
}

public enum DrugSearchError: Error, Equatable, Sendable, LocalizedError {
    case network(String)

    public var errorDescription: String? {
        switch self {
        case .network(let detail): return detail
        }
    }
}

// MARK: - Arabic dictionary

public struct ArabicDrugMapping: Equatable, Sendable {
    public var arabicName: String
    public var englishGeneric: String
    public var regionalBrands: String
    public var arabicSummary: String

    public init(arabicName: String, englishGeneric: String, regionalBrands: String, arabicSummary: String) {
        self.arabicName = arabicName
        self.englishGeneric = englishGeneric
        self.regionalBrands = regionalBrands
        self.arabicSummary = arabicSummary
    }
}

public enum ArabicDrugDictionary {
    public static let all: [ArabicDrugMapping] = [
        ArabicDrugMapping(arabicName: "فيناستورا / فيناسترايد / بروبيشيا / بروسكار", englishGeneric: "finasteride", regionalBrands: "Finastura, Proscar, Propecia", arabicSummary: "مثبط لإنزيم ألفا-٥ المختزل يقلل هرمون DHT لإيقاف تساقط الشعر الوراثي وعلاج تضخم البروستاتا."),
        ArabicDrugMapping(arabicName: "بيرفورما / مينوكسيديل / روجين / هير باك", englishGeneric: "minoxidil", regionalBrands: "Performa, Rogaine, Hair Back", arabicSummary: "موسع موضعي للأوعية الدموية في فروة الرأس يحفز بصيلات الشعر على الدخول في مرحلة النمو النشط."),
        ArabicDrugMapping(arabicName: "فيوسي زون / فيوسيكورت / بيتاميثازون", englishGeneric: "betamethasone", regionalBrands: "Fusi-Zon, Fucicort, Betnovate", arabicSummary: "كورتيكوستيرويد موضعي قوي لتهدئة الالتهاب التحسسي والحكة الجلدية؛ يُستخدم لفترات قصيرة محددة."),
        ArabicDrugMapping(arabicName: "أليرفين / كلورفينيرامين", englishGeneric: "chlorpheniramine", regionalBrands: "Allerfen, Chlor-Trimeton", arabicSummary: "مضاد للهستامين من الجيل الأول لعلاج الحكة المفاجئة والطفح التحسسي والشرى."),
        ArabicDrugMapping(arabicName: "بانادول / باراسيتامول / سيتامول / أبيمول", englishGeneric: "acetaminophen", regionalBrands: "Panadol, Abimol, Cetal, Tylenol", arabicSummary: "مسكن للألم وخافض للحرارة يعمل مركزياً دون تهييج المعدة عند الالتزام بالجرعة اليومية القصوى."),
        ArabicDrugMapping(arabicName: "أوجمنتين / كلافوكس / أموكسيسيلين", englishGeneric: "amoxicillin clavulanate", regionalBrands: "Augmentin, Klavox, Hibiotic", arabicSummary: "مضاد حيوي واسع المجال من مجموعة البنسلينات لعلاج الالتهابات البكتيرية."),
        ArabicDrugMapping(arabicName: "فولتارين / كتافلام / ديكلوفيناك", englishGeneric: "diclofenac", regionalBrands: "Voltaren, Cataflam, Declophen", arabicSummary: "مضاد التهاب غير ستيرويدي (NSAID) لتخفيف الألم والالتهاب الحاد والمزمن."),
        ArabicDrugMapping(arabicName: "بروفين / إيبوبروفين", englishGeneric: "ibuprofen", regionalBrands: "Brufen, Advil, Motrin", arabicSummary: "مضاد التهاب غير ستيرويدي مسكن للألم وخافض للحرارة ومضاد للالتهاب."),
        ArabicDrugMapping(arabicName: "تلفاست / فاستيل / فيكسوفينادين", englishGeneric: "fexofenadine", regionalBrands: "Telfast, Fastel, Allegra", arabicSummary: "مضاد للهستامين من الجيل الثاني لا يسبب النعاس لعلاج الحساسية الجلدية والتنفسية."),
        ArabicDrugMapping(arabicName: "فينستيل / ثنائي ميثيندين", englishGeneric: "dimetindene", regionalBrands: "Fenistil", arabicSummary: "مضاد للهستامين يُستخدم لتخفيف الحكة الجلدية والشرى ولدغات الحشرات."),
        ArabicDrugMapping(arabicName: "زيرتك / سيتيريزين", englishGeneric: "cetirizine", regionalBrands: "Zyrtec, Cetrak", arabicSummary: "مضاد للهستامين طويل المفعول لعلاج الحكة التحسسية والتهاب الأنف التحسسي."),
        ArabicDrugMapping(arabicName: "كلاريتين / لوراتادين", englishGeneric: "loratadine", regionalBrands: "Claritin, Mosedin", arabicSummary: "مضاد للهستامين غير مسبب للنعاس لعلاج أعراض الحساسية والطفح الجلدي."),
        ArabicDrugMapping(arabicName: "كونكور / بيسوبرولول", englishGeneric: "bisoprolol", regionalBrands: "Concor, Zebeta", arabicSummary: "حاصر انتقائي لمستقبلات بيتا-١ لتنظيم ضربات القلب وعلاج ارتفاع ضغط الدم."),
        ArabicDrugMapping(arabicName: "نيكسيوم / إيزوميبرازول", englishGeneric: "esomeprazole", regionalBrands: "Nexium, Esomelodan", arabicSummary: "مثبط لمضخة البروتون يقلل إفراز حمض المعدة لعلاج الارتجاع المريئي وقرحة المعدة."),
        ArabicDrugMapping(arabicName: "أوميبرازول / نابيزول", englishGeneric: "omeprazole", regionalBrands: "Prilosec, Losec, Napizole", arabicSummary: "مثبط لمضخة البروتون لتقليل حموضة المعدة وحماية الغشاء المخاطي."),
        ArabicDrugMapping(arabicName: "جلوكوفاج / سيدوفاج / ميتفورمين", englishGeneric: "metformin", regionalBrands: "Glucophage, Cidophage", arabicSummary: "دواء أساسي لتنظيم مستوى السكر في الدم وتحسين حساسية الإنسولين."),
        ArabicDrugMapping(arabicName: "ليبيتور / أتور / أتورفاستاتين", englishGeneric: "atorvastatin", regionalBrands: "Lipitor, Ator", arabicSummary: "دواء من مجموعة الستاتينات لخفض الكوليسترول الضار والدهون الثلاثية."),
        ArabicDrugMapping(arabicName: "زيثروماكس / أزيثروميسين", englishGeneric: "azithromycin", regionalBrands: "Zithromax, Zisrocin", arabicSummary: "مضاد حيوي من مجموعة الماكروليدات لعلاج التهابات الجهاز التنفسي والجلد."),
        ArabicDrugMapping(arabicName: "سيبروفلوكساسين / سيبروباي", englishGeneric: "ciprofloxacin", regionalBrands: "Cipro, Ciprobay", arabicSummary: "مضاد حيوي من مجموعة الفلوروكينولونات لعلاج الالتهابات البكتيرية المحددة."),
        ArabicDrugMapping(arabicName: "ايزوتريتينوين / نت لوك / روأكيوتان", englishGeneric: "isotretinoin", regionalBrands: "Roaccutane, Netlook, Accutane", arabicSummary: "مشتق فيتامين أ لعلاج حب الشباب الكيسي الشديد تحت إشراف طبي صارم."),
        ArabicDrugMapping(arabicName: "كيتوكونازول / نيزورال", englishGeneric: "ketoconazole", regionalBrands: "Nizoral, Nizapex", arabicSummary: "مضاد للفطريات يُستخدم موضعياً لعلاج قشرة الرأس والتهاب الجلد الدهني."),
        ArabicDrugMapping(arabicName: "أدابالين / ديفرين", englishGeneric: "adapalene", regionalBrands: "Differin", arabicSummary: "ريتينويد موضعي لتنظيم تجدد خلايا البشرة وعلاج حب الشباب."),
        ArabicDrugMapping(arabicName: "فيتامين د / كوليكالسيفيرول", englishGeneric: "cholecalciferol", regionalBrands: "Vidrop, Ossofortin, Vitamin D3", arabicSummary: "فيتامين د٣ لدعم صحة العظام والمناعة ووظائف بصيلات الشعر."),
        ArabicDrugMapping(arabicName: "أسبرين / أسبوسيد", englishGeneric: "aspirin", regionalBrands: "Aspirin, Aspocid", arabicSummary: "مضاد لتجمع الصفائح الدموية ومسكن ومضاد للالتهاب.")
    ]

    public static func findArabicMapping(_ query: String) -> ArabicDrugMapping? {
        let norm = normalizeArabic(query)
        return all.first { entry in
            entry.arabicName.split(separator: "/").map { normalizeArabic(String($0)) }
                .contains { $0.contains(norm) || norm.contains($0) }
        }
    }

    public static func normalizeArabic(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "أ", with: "ا")
            .replacingOccurrences(of: "إ", with: "ا")
            .replacingOccurrences(of: "آ", with: "ا")
            .replacingOccurrences(of: "ة", with: "ه")
            .replacingOccurrences(of: "ى", with: "ي")
            .replacingOccurrences(of: "ـ", with: "")
    }

    public static func transliterateArabicToLatin(_ input: String) -> String {
        let map: [Character: String] = [
            "ا": "a", "أ": "a", "إ": "i", "آ": "a",
            "ب": "b", "ت": "t", "ث": "th", "ج": "g",
            "ح": "h", "خ": "kh", "د": "d", "ذ": "th",
            "ر": "r", "ز": "z", "س": "s", "ش": "sh",
            "ص": "s", "ض": "d", "ط": "t", "ظ": "z",
            "ع": "a", "غ": "gh", "ف": "f", "ق": "k",
            "ك": "k", "ل": "l", "م": "m", "ن": "n",
            "ه": "h", "ة": "a", "و": "o", "ي": "i",
            "ى": "a", "ء": "", "ؤ": "o", "ئ": "i"
        ]
        var output = ""
        for character in input {
            if let latin = map[character] {
                output += latin
            } else if character.isLetter || character.isNumber || character == " " {
                output.append(character)
            }
        }
        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public static func containsArabic(_ text: String) -> Bool {
        text.unicodeScalars.contains { (0x600...0x6FF).contains(Int($0.value)) }
    }
}

// MARK: - Query plan

public struct DrugSearchPlan: Equatable, Sendable {
    public var terms: [String]
    public var mapping: ArabicDrugMapping?
    public var containsArabic: Bool

    public init(terms: [String], mapping: ArabicDrugMapping?, containsArabic: Bool) {
        self.terms = terms
        self.mapping = mapping
        self.containsArabic = containsArabic
    }
}

// MARK: - Parsing and URL construction

public enum DrugSearchParsing {
    public static func makePlan(_ rawQuery: String) -> DrugSearchPlan? {
        let cleaned = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return nil }

        let containsArabic = ArabicDrugDictionary.containsArabic(cleaned)
        let mapping = ArabicDrugDictionary.findArabicMapping(cleaned)
        var terms: [String] = []
        func addTerm(_ term: String) {
            if !terms.contains(term) { terms.append(term) }
        }

        if let mapping { addTerm(mapping.englishGeneric) }
        if containsArabic {
            let transliterated = ArabicDrugDictionary.transliterateArabicToLatin(cleaned)
            if transliterated.count >= 3 { addTerm(transliterated) }
        } else {
            addTerm(cleaned)
        }
        return DrugSearchPlan(terms: terms, mapping: mapping, containsArabic: containsArabic)
    }

    public static func openFDAURL(term: String) -> URL? {
        let sanitized = term
            .replacingOccurrences(of: "\"", with: "")
            .replacingOccurrences(of: ":", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !sanitized.isEmpty,
              let encoded = sanitized.addingPercentEncoding(withAllowedCharacters: .isisQueryComponent)
        else { return nil }

        let expression = "openfda.generic_name:\(encoded)+openfda.brand_name:\(encoded)+openfda.substance_name:\(encoded)"
        return URL(string: "https://api.fda.gov/drug/label.json?search=\(expression)&limit=6")
    }

    public static func rxNormURL(term: String) -> URL? {
        guard let encoded = term.addingPercentEncoding(withAllowedCharacters: .isisQueryComponent) else {
            return nil
        }
        return URL(string: "https://rxnav.nlm.nih.gov/REST/drugs.json?name=\(encoded)")
    }

    public static func matchLocalCatalog(_ query: String) -> [DrugSearchResult] {
        let lower = query.lowercased()
        let normalizedArabic = ArabicDrugDictionary.normalizeArabic(query)
        return DefaultRegimenCatalog.defaultMedications().filter { med in
            med.nameEn.lowercased().contains(lower)
                || med.genericName.lowercased().contains(lower)
                || ArabicDrugDictionary.normalizeArabic(med.nameAr).contains(normalizedArabic)
        }.map { med in
            DrugSearchResult(
                id: "catalog_\(med.id)",
                titleEn: med.nameEn,
                titleAr: med.nameAr,
                genericName: med.genericName,
                brandNames: med.monograph.brandName,
                manufacturer: med.monograph.manufacturer.isEmpty ? "Regional Clinical Formula" : med.monograph.manufacturer,
                route: med.monograph.route,
                pharmClass: med.monograph.pharmClass,
                suggestedZone: med.targetZone,
                monograph: med.monograph
            )
        }
    }

    public static func parseOpenFDA(
        _ data: Data,
        queryTerm: String,
        mapping: ArabicDrugMapping?,
        originalArabicQuery: String
    ) -> [DrugSearchResult] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let results = root["results"] as? [[String: Any]]
        else { return [] }

        let sanitized = queryTerm
            .replacingOccurrences(of: "\"", with: "")
            .replacingOccurrences(of: ":", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        var output: [DrugSearchResult] = []
        for (index, item) in results.enumerated() {
            let openfda = item["openfda"] as? [String: Any] ?? [:]
            let brand = firstString(openfda["brand_name"]).isEmpty ? sanitized : firstString(openfda["brand_name"])
            let generic = firstString(openfda["generic_name"]).isEmpty ? sanitized : firstString(openfda["generic_name"])
            let manufacturer = firstString(openfda["manufacturer_name"]).isEmpty
                ? "FDA Registered Labeler" : firstString(openfda["manufacturer_name"])
            let route = firstString(openfda["route"]).isEmpty ? "ORAL / TOPICAL" : firstString(openfda["route"])
            var pharmClass = firstString(openfda["pharm_class_epc"])
            if pharmClass.isEmpty { pharmClass = firstString(openfda["pharm_class_moa"]) }
            if pharmClass.isEmpty { pharmClass = "FDA Regulated Pharmaceutical" }

            let setID = item["set_id"] as? String ?? ""
            let effectiveTime = item["effective_time"] as? String ?? ""

            let indications = joinSection(item, "indications_and_usage")
            let dosage = joinSection(item, "dosage_and_administration")
            let contraindications = joinSection(item, "contraindications")
            var warnings = joinSection(item, "warnings_and_cautions")
            if warnings.isEmpty { warnings = joinSection(item, "warnings") }
            if warnings.isEmpty { warnings = joinSection(item, "boxed_warning") }
            let adverse = joinSection(item, "adverse_reactions")
            let interactions = joinSection(item, "drug_interactions")
            var pharmacology = joinSection(item, "clinical_pharmacology")
            if pharmacology.isEmpty { pharmacology = joinSection(item, "mechanism_of_action") }
            let storage = joinSection(item, "storage_and_handling")

            let arabicTitle: String
            if let mapping {
                let firstArabic = mapping.arabicName.split(separator: "/").first.map(String.init) ?? mapping.arabicName
                arabicTitle = "\(firstArabic.trimmingCharacters(in: .whitespaces)) (\(generic))"
            } else if !originalArabicQuery.isEmpty {
                arabicTitle = "\(originalArabicQuery) (\(generic))"
            } else {
                arabicTitle = generic
            }

            let arabicOverview = mapping?.arabicSummary
                ?? "نشرة دوائية رسمية مسجلة في هيئة الغذاء والدواء الأمريكية (U.S. FDA) للمادة الفعالة (\(generic)) — طريقة الاستخدام: \(route)."

            let monograph = DrugMonograph(
                sourceAuthority: "U.S. FDA Structured Product Labeling (OpenFDA)",
                splSetId: setID,
                effectiveDate: effectiveTime,
                brandName: brand,
                genericName: generic,
                manufacturer: manufacturer,
                route: route,
                pharmClass: pharmClass,
                arabicOverview: arabicOverview,
                indicationsAndUsage: indications,
                dosageAndAdministration: dosage,
                contraindications: contraindications,
                warningsAndCautions: warnings,
                adverseReactions: adverse,
                drugInteractions: interactions,
                clinicalPharmacology: pharmacology,
                storageAndHandling: storage
            )

            let titleEn = brand.caseInsensitiveCompare(generic) == .orderedSame ? brand : "\(brand) (\(generic))"
            output.append(DrugSearchResult(
                id: "fda_\(setID.isEmpty ? "\(generic)_\(index)" : setID)",
                titleEn: titleEn,
                titleAr: arabicTitle,
                genericName: generic,
                brandNames: mapping.map { "\(brand), \($0.regionalBrands)" } ?? brand,
                manufacturer: manufacturer,
                route: route,
                pharmClass: pharmClass,
                suggestedZone: inferTargetZone(route),
                monograph: monograph
            ))
        }
        return output
    }

    public static func parseRxNorm(
        _ data: Data,
        queryTerm: String,
        mapping: ArabicDrugMapping?
    ) -> [DrugSearchResult] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let drugGroup = root["drugGroup"] as? [String: Any],
              let conceptGroups = drugGroup["conceptGroup"] as? [[String: Any]]
        else { return [] }

        var results: [DrugSearchResult] = []
        for group in conceptGroups {
            guard let properties = group["conceptProperties"] as? [[String: Any]] else { continue }
            for property in properties {
                let name = (property["name"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let rxcui = property["rxcui"] as? String ?? ""
                guard !name.isEmpty else { continue }

                let arabicSummary = mapping?.arabicSummary
                    ?? "مرجع دوائي معتمد من المكتبة الوطنية الأمريكية للطب (NIH / NLM RxNorm) — الرمز المرجعي RxCUI: \(rxcui)."

                let monograph = DrugMonograph(
                    sourceAuthority: "U.S. National Library of Medicine (NIH / RxNorm)",
                    splSetId: "RxCUI:\(rxcui)",
                    brandName: name,
                    genericName: queryTerm,
                    route: "CLINICAL FORMULATION",
                    pharmClass: "NLM RxNorm Standardized Concept",
                    arabicOverview: arabicSummary,
                    indicationsAndUsage: "Standardized clinical drug entry indexed under RxCUI \(rxcui) (\(name)). Consult full prescribing monograph or search active ingredient for extended FDA labeling."
                )

                results.append(DrugSearchResult(
                    id: "rxnorm_\(rxcui)",
                    titleEn: name,
                    titleAr: mapping?.arabicName ?? name,
                    genericName: queryTerm,
                    brandNames: name,
                    manufacturer: "NLM RxNorm Standard",
                    route: "STANDARDIZED",
                    pharmClass: "RxCUI \(rxcui)",
                    suggestedZone: .oral,
                    monograph: monograph
                ))
                if results.count >= 5 { return results }
            }
        }
        return results
    }

    public static func inferTargetZone(_ route: String) -> TargetZone {
        let upper = route.uppercased()
        if upper.contains("ORAL") { return .oral }
        if upper.contains("SCALP") { return .scalp }
        if upper.contains("TOPICAL") || upper.contains("CUTANEOUS") || upper.contains("DERMAL") {
            return .body
        }
        return .other
    }

    private static func firstString(_ value: Any?) -> String {
        guard let array = value as? [Any], let first = array.first else { return "" }
        return String(describing: first).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func joinSection(_ object: [String: Any], _ key: String) -> String {
        guard let array = object[key] as? [Any] else { return "" }
        let parts = array.compactMap { $0 as? String }.map { part -> String in
            part.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        }.filter { !$0.isEmpty }
        return parts.joined(separator: "\n\n")
    }
}

// MARK: - Orchestration

/// Orchestrates local-catalog, OpenFDA and RxNorm lookups exactly like the
/// Android service. The network call is injected so the whole flow is testable
/// on Linux and in unit tests without touching the public APIs.
public struct DrugSearchService: Sendable {
    public typealias Fetch = @Sendable (URL) async throws -> Data

    private let fetch: Fetch

    public init(fetch: @escaping Fetch) {
        self.fetch = fetch
    }

    public func search(_ rawQuery: String) async -> Result<[DrugSearchResult], DrugSearchError> {
        guard let plan = DrugSearchParsing.makePlan(rawQuery) else {
            return .success([])
        }

        var collected = DrugSearchParsing.matchLocalCatalog(rawQuery.trimmingCharacters(in: .whitespacesAndNewlines))

        for term in plan.terms {
            guard let url = DrugSearchParsing.openFDAURL(term: term) else { continue }
            do {
                let data = try await fetch(url)
                let hits = DrugSearchParsing.parseOpenFDA(
                    data,
                    queryTerm: term,
                    mapping: plan.mapping,
                    originalArabicQuery: plan.containsArabic ? rawQuery.trimmingCharacters(in: .whitespacesAndNewlines) : ""
                )
                for hit in hits where !contains(collected, hit) {
                    collected.append(hit)
                }
            } catch {
                // A single failing label endpoint must not abort the whole search;
                // the RxNorm fallback and local catalog still run.
            }
            if collected.count >= 8 { break }
        }

        if collected.isEmpty {
            for term in plan.terms {
                guard let url = DrugSearchParsing.rxNormURL(term: term) else { continue }
                do {
                    let data = try await fetch(url)
                    let hits = DrugSearchParsing.parseRxNorm(data, queryTerm: term, mapping: plan.mapping)
                    collected.append(contentsOf: hits)
                } catch {
                    return .failure(.network("Could not reach the canonical drug server."))
                }
                if !collected.isEmpty { break }
            }
        }

        return .success(collected)
    }

    private func contains(_ list: [DrugSearchResult], _ hit: DrugSearchResult) -> Bool {
        list.contains {
            $0.genericName.caseInsensitiveCompare(hit.genericName) == .orderedSame
                && $0.titleEn.caseInsensitiveCompare(hit.titleEn) == .orderedSame
        }
    }
}

private extension CharacterSet {
    /// The subset Android's URLEncoder leaves intact, plus space (encoded as %20)
    /// so OpenFDA's literal `+` separators are preserved.
    static let isisQueryComponent = CharacterSet(charactersIn:
        "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~ ")
}
