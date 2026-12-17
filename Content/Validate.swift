import Foundation
import ImageIO

@main
struct Validate {
    struct Failure: Error, CustomStringConvertible {
        let description: String

        init(_ description: String) {
            self.description = description
        }
    }

    static func main() {
        guard CommandLine.arguments.count == 3 else {
            fputs("Usage: validate-catalog CATALOG_JSON PREVIOUS_CATALOG_JSON\n", stderr)
            exit(64)
        }

        do {
            let manifest = URL(fileURLWithPath: CommandLine.arguments[1])
            let previous = URL(fileURLWithPath: CommandLine.arguments[2])
            let previousCatalog = try parse(previous)
            let catalog = try parse(manifest, previous: previousCatalog)
            let images = manifest.deletingLastPathComponent().appendingPathComponent("assets")

            for (key, asset) in catalog.assets.sorted(by: { $0.key < $1.key }) {
                do {
                    try autoreleasepool {
                        let data = try Data(contentsOf: images.appendingPathComponent(asset.filename))
                        try ContentCatalog.verify(data, asset: asset)
                        let options = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
                        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
                              CGImageSourceCreateImageAtIndex(source, 0, options) != nil,
                              CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete else {
                            throw Failure("ImageIO could not decode the complete image")
                        }
                    }
                } catch {
                    throw Failure("Asset \(key) (\(asset.filename)): \(error)")
                }
            }

            print("Validated \(catalog.revision): \(catalog.themes.count) themes, \(catalog.badges.count) badges, \(catalog.assets.count) assets")
            let freeThemes = catalog.themes.filter { !$0.isProOnly }.map(\.id)
            let featureAccess = CatalogFeature.allCases.map { feature in
                "\(feature.rawValue)=\(ContentCatalog.requiresPro(feature, in: catalog) ? "pro" : "free")"
            }
            print("Free themes: \(freeThemes.joined(separator: ", "))")
            print("Feature access: \(featureAccess.joined(separator: ", "))")
            let review = ContentCatalog.effectiveReviewPrompt(in: catalog)
            print("Review prompt: enabled=\(review.enabled), minSessions=\(review.minCompletedSessions), minDaysSinceInstall=\(review.minDaysSinceInstall), cooldownDays=\(review.cooldownDays), oncePerVersion=\(review.oncePerAppVersion)")
            if let promo = catalog.promoOffer {
                let range = promo.maxUses.map { "\(promo.minUses)...\($0)" } ?? "\(promo.minUses)+"
                let moments = promo.triggerMoments.map(\.rawValue).joined(separator: ",")
                print("Promo offer: enabled=\(promo.enabled), campaign=\(promo.campaignID), offering=\(promo.offeringID), metric=\(promo.useMetric.rawValue), uses=\(range), probability=\(promo.probability), cooldownHours=\(promo.cooldownHours), maxDisplays=\(promo.maxDisplays), moments=\(moments)")
            } else {
                print("Promo offer: disabled (omitted)")
            }
        } catch {
            fputs("Catalog validation failed: \(error)\n", stderr)
            exit(1)
        }
    }

    private static func parse(_ url: URL, previous: ContentCatalog? = nil) throws -> ContentCatalog {
        do {
            return try ContentCatalog.parse(Data(contentsOf: url), previous: previous)
        } catch {
            throw Failure("\(url.lastPathComponent): \(error)")
        }
    }
}
