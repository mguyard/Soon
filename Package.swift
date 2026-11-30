// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Soon",
    platforms: [
        // Apple Intelligence (Foundation Models), Liquid Glass et EventKit récents : macOS 27 minimum.
        .macOS("27.0")
    ],
    targets: [
        // Aucune dépendance externe : EventKit, AppKit, SwiftUI, FoundationModels et Carbon suffisent.
        .executableTarget(
            name: "Soon",
            path: "Sources/Soon"
        ),
        // Tests de la logique pure (Swift Testing) : `swift test`. Ils ne lancent pas l'app
        // et ne touchent pas à Calendrier.
        .testTarget(
            name: "SoonTests",
            dependencies: ["Soon"],
            path: "Tests/SoonTests",
            // Invitations d'exemple (fictives) : une par fichier, résultat attendu dans InvitationCorpusTests.
            resources: [.copy("Fixtures")]
        )
    ]
)
