import XCTest
@testable import IsisDomain

final class DrugSearchTests: XCTestCase {
    private let fdaJSON = """
    {"results":[{"set_id":"abc123","effective_time":"20260101","openfda":{\
    "brand_name":["Finastura"],"generic_name":["Finasteride"],\
    "manufacturer_name":["Acme Labs"],"route":["ORAL"],\
    "pharm_class_epc":["5-Alpha Reductase Inhibitor"]},\
    "indications_and_usage":["For hair loss.","Second line."],\
    "dosage_and_administration":["1 mg daily"],\
    "warnings_and_cautions":["Do not handle while pregnant"]}]}
    """

    private let rxNormJSON = """
    {"drugGroup":{"conceptGroup":[{"conceptProperties":[\
    {"name":"finasteride 1 MG Oral Tablet","rxcui":"12345"}]}]}}
    """

    private func data(_ text: String) -> Data { Data(text.utf8) }

    func testArabicQueryMapsToAnEnglishGenericAndTransliteration() throws {
        let plan = try XCTUnwrap(DrugSearchParsing.makePlan("  فيناستورا "))
        XCTAssertTrue(plan.containsArabic)
        XCTAssertEqual(plan.mapping?.englishGeneric, "finasteride")
        XCTAssertEqual(plan.terms.first, "finasteride")
    }

    func testEnglishQueryIsUsedAsIs() throws {
        let plan = try XCTUnwrap(DrugSearchParsing.makePlan("Finasteride"))
        XCTAssertFalse(plan.containsArabic)
        XCTAssertNil(plan.mapping)
        XCTAssertEqual(plan.terms, ["Finasteride"])
    }

    func testEmptyQueryHasNoPlan() {
        XCTAssertNil(DrugSearchParsing.makePlan("   "))
    }

    func testNormalizationAndTransliteration() {
        XCTAssertEqual(ArabicDrugDictionary.normalizeArabic("أليرفين"), "اليرفين")
        XCTAssertEqual(ArabicDrugDictionary.normalizeArabic("فيناستورا"), "فيناستورا")
        XCTAssertEqual(ArabicDrugDictionary.transliterateArabicToLatin("بانادول"), "banadol")
        XCTAssertTrue(ArabicDrugDictionary.containsArabic("بانادول"))
        XCTAssertFalse(ArabicDrugDictionary.containsArabic("Panadol"))
    }

    func testLocalCatalogMatchesNamesGenericAndArabic() {
        let byGeneric = DrugSearchParsing.matchLocalCatalog("minoxidil")
        XCTAssertTrue(byGeneric.contains { $0.id == "catalog_performa_spray" })

        let byArabic = DrugSearchParsing.matchLocalCatalog("فيناستورا")
        XCTAssertTrue(byArabic.contains { $0.id == "catalog_finastura_tab" })
    }

    func testSearchURLsTargetThePublicAPIs() throws {
        let fda = try XCTUnwrap(DrugSearchParsing.openFDAURL(term: "finasteride"))
        XCTAssertTrue(fda.absoluteString.hasPrefix("https://api.fda.gov/drug/label.json?search="))
        XCTAssertTrue(fda.absoluteString.contains("limit=6"))
        XCTAssertTrue(fda.absoluteString.contains("openfda.generic_name:finasteride"))

        let rx = try XCTUnwrap(DrugSearchParsing.rxNormURL(term: "finasteride"))
        XCTAssertEqual(rx.absoluteString, "https://rxnav.nlm.nih.gov/REST/drugs.json?name=finasteride")
    }

    func testOpenFDAParsingProducesAMonograph() throws {
        let results = DrugSearchParsing.parseOpenFDA(
            data(fdaJSON), queryTerm: "finasteride", mapping: nil, originalArabicQuery: "")
        let hit = try XCTUnwrap(results.first)

        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(hit.id, "fda_abc123")
        XCTAssertEqual(hit.titleEn, "Finastura (Finasteride)")
        XCTAssertEqual(hit.genericName, "Finasteride")
        XCTAssertEqual(hit.suggestedZone, .oral)
        XCTAssertEqual(hit.monograph.sourceAuthority, "U.S. FDA Structured Product Labeling (OpenFDA)")
        XCTAssertEqual(hit.monograph.indicationsAndUsage, "For hair loss.\n\nSecond line.")
        XCTAssertEqual(hit.monograph.route, "ORAL")
    }

    func testRxNormParsingIsCappedAndUsesTheQueryGeneric() throws {
        let results = DrugSearchParsing.parseRxNorm(data(rxNormJSON), queryTerm: "finasteride", mapping: nil)
        let hit = try XCTUnwrap(results.first)
        XCTAssertEqual(hit.id, "rxnorm_12345")
        XCTAssertEqual(hit.genericName, "finasteride")
        XCTAssertEqual(hit.suggestedZone, .oral)
        XCTAssertTrue(hit.monograph.splSetId.contains("12345"))
    }

    func testRouteInference() {
        XCTAssertEqual(DrugSearchParsing.inferTargetZone("ORAL"), .oral)
        XCTAssertEqual(DrugSearchParsing.inferTargetZone("TOPICAL (SCALP)"), .scalp)
        XCTAssertEqual(DrugSearchParsing.inferTargetZone("TOPICAL"), .body)
        XCTAssertEqual(DrugSearchParsing.inferTargetZone("OTHER"), .other)
    }

    func testOrchestrationMergesLocalCatalogAndFDAResults() async throws {
        let service = DrugSearchService { url in
            if url.host == "api.fda.gov" { return Data(self.fdaJSON.utf8) }
            return Data(self.rxNormJSON.utf8)
        }
        let result = await service.search("فيناستورا")
        let hits = try result.get()

        XCTAssertTrue(hits.contains { $0.id == "catalog_finastura_tab" })
        XCTAssertTrue(hits.contains { $0.id == "fda_abc123" })
        XCTAssertEqual(Set(hits.map(\.id)).count, hits.count)
    }

    /// The local catalog is always merged first, so a query that matches a
    /// bundled medication never reaches the RxNorm fallback. This mirrors
    /// `CanonicalDrugSearchService.searchMedications`, which only falls back
    /// when the merged list is still empty.
    func testOrchestrationKeepsTheLocalCatalogAndSkipsRxNormWhenItMatches() async throws {
        let recorder = HostRecorder()
        let service = DrugSearchService { url in
            recorder.record(url.host ?? "")
            if url.host == "api.fda.gov" { return Data(#"{"results":[]}"#.utf8) }
            return Data(self.rxNormJSON.utf8)
        }
        let hits = try await service.search("finasteride").get()
        XCTAssertEqual(hits.map(\.id), ["catalog_finastura_tab"])
        XCTAssertFalse(recorder.hosts.contains("rxnav.nlm.nih.gov"))
    }

    func testOrchestrationFallsBackToRxNormWhenNothingMatches() async throws {
        let service = DrugSearchService { url in
            if url.host == "api.fda.gov" { return Data(#"{"results":[]}"#.utf8) }
            return Data(self.rxNormJSON.utf8)
        }
        let hits = try await service.search("zzz-unknown-drug").get()
        XCTAssertEqual(hits.map(\.id), ["rxnorm_12345"])
    }

    func testOrchestrationSurfacesATransportFailure() async {
        struct Offline: Error {}
        let service = DrugSearchService { _ in throw Offline() }
        let result = await service.search("zzz-unknown-drug")
        guard case .failure(.network) = result else {
            return XCTFail("expected a network failure, got \(result)")
        }
    }

    func testEmptySearchReturnsNoResultsWithoutNetwork() async throws {
        let service = DrugSearchService { _ in
            XCTFail("network must not be used for an empty query")
            struct Unexpected: Error {}
            throw Unexpected()
        }
        let hits = try await service.search("   ").get()
        XCTAssertTrue(hits.isEmpty)
    }
}

/// Collects request hosts from a `@Sendable` fetch closure without mutating
/// captured state.
private final class HostRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [String] = []

    var hosts: [String] {
        lock.lock(); defer { lock.unlock() }
        return storage
    }

    func record(_ host: String) {
        lock.lock(); defer { lock.unlock() }
        storage.append(host)
    }
}
