import AppKit

/// Icône de la barre des menus (famille « mini carte ») : la carte de l'icône de l'app réduite
/// à une ligne de titre et à la barre de progression. Dessinée en image « modèle » : macOS la
/// teinte selon la barre (claire, sombre, teintée). Sources : Packaging/Icon/MenuBar/*.svg.
/// Variantes : contour, titre et barre presque pleine (réunion à venir) ; contour et titre seul
/// (plus rien) ; carte pleine, titre et barre en creux (réunion en cours, temps restant) ;
/// contour et point d'exclamation (accès à Calendrier manquant).
@MainActor
enum MenuBarGlyph {
    static let size = NSSize(width: 18, height: 18)
    private static var cache: [StatusGlyph: NSImage] = [:]

    /// `devBadge: false` : sans le marteau de Soon Dev (légende de la présentation).
    static func image(_ glyph: StatusGlyph, devBadge: Bool = true) -> NSImage {
        if devBadge, let cached = cache[glyph] { return cached }
        // Repère retourné : mêmes coordonnées que les SVG sources (origine en haut à gauche).
        let base = NSImage(size: size, flipped: true) { _ in
            draw(glyph)
            return true
        }
        #if DEBUG
        let image = devBadge && !hidesDevBadge ? withDevBadge(base) : base
        #else
        let image = base
        #endif
        image.isTemplate = true
        image.accessibilityDescription = StatusItemController.appName
        if devBadge { cache[glyph] = image }
        return image
    }

    /// Contour de la carte.
    private static let card = NSRect(x: 1.7, y: 3.2, width: 14.6, height: 11.6)
    private static let title = NSRect(x: 4.4, y: 6.2, width: 6, height: 1.6)

    private static func draw(_ glyph: StatusGlyph) {
        NSColor.black.set()
        switch glyph {
        case .upcoming:
            outline()
            rounded(title).fill()
            rounded(NSRect(x: 4.4, y: 10.2, width: 7.6, height: 2.2)).fill()
        case .empty:
            outline()
            rounded(title).fill()
        case .live:
            // Carte pleine, titre et barre (temps restant) découpés en creux.
            let shape = NSBezierPath(roundedRect: NSRect(x: 1, y: 2.5, width: 16, height: 13), xRadius: 3.5, yRadius: 3.5)
            shape.append(rounded(NSRect(x: 4.4, y: 6.2, width: 6, height: 1.6)))
            shape.append(rounded(NSRect(x: 4.4, y: 10.2, width: 4.2, height: 2.2)))
            shape.windingRule = .evenOdd
            shape.fill()
        case .warning:
            outline()
            rounded(NSRect(x: 8.2, y: 5.8, width: 1.6, height: 4.6)).fill()
            NSBezierPath(ovalIn: NSRect(x: 9 - 0.95, y: 12.2 - 0.95, width: 1.9, height: 1.9)).fill()
        }
    }

    private static func outline() {
        let path = NSBezierPath(roundedRect: card, xRadius: 3, yRadius: 3)
        path.lineWidth = 1.4
        path.stroke()
    }

    /// Rectangle aux extrémités arrondies (rayon = moitié de la hauteur).
    private static func rounded(_ rect: NSRect) -> NSBezierPath {
        NSBezierPath(roundedRect: rect, xRadius: rect.height / 2, yRadius: rect.height / 2)
    }

    #if DEBUG
    /// « --no-dev-badge » : sans le marteau (captures pour une présentation ou la documentation).
    private static let hidesDevBadge = CommandLine.arguments.contains("--no-dev-badge")

    /// Soon Dev : un petit marteau en bas à droite, comme Recto Dev, pour la distinguer de la
    /// version installée quand les deux icônes sont côte à côte.
    private static func withDevBadge(_ base: NSImage) -> NSImage {
        let badgeSize: CGFloat = 9
        let size = NSSize(width: base.size.width + badgeSize / 2, height: base.size.height)
        return NSImage(size: size, flipped: false) { rect in
            base.draw(in: NSRect(origin: .zero, size: base.size))
            let config = NSImage.SymbolConfiguration(pointSize: badgeSize, weight: .bold)
            if let badge = NSImage(systemSymbolName: "hammer.fill", accessibilityDescription: nil)?.withSymbolConfiguration(config) {
                badge.draw(in: NSRect(origin: NSPoint(x: rect.maxX - badge.size.width, y: 0), size: badge.size))
            }
            return true
        }
    }
    #endif

    /// Pastille de couleur d'un calendrier (menu de l'agenda).
    static func dot(_ color: RGBColor, diameter: CGFloat = 9) -> NSImage {
        let image = NSImage(size: NSSize(width: diameter, height: diameter), flipped: false) { rect in
            NSColor(srgbRed: color.red, green: color.green, blue: color.blue, alpha: 1).setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 0.5, dy: 0.5)).fill()
            return true
        }
        image.isTemplate = false
        return image
    }
}
