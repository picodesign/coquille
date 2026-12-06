import AppKit
import SwiftUI

// MARK: - Marque

/// Charte Coquille : couleurs, caractères et emblème.
enum Brand {
    /// Couleur qui suit l’apparence claire ou sombre du système.
    static func color(_ light: UInt32, _ dark: UInt32) -> Color {
        func ns(_ h: UInt32) -> NSColor {
            NSColor(srgbRed: CGFloat((h >> 16) & 0xFF) / 255, green: CGFloat((h >> 8) & 0xFF) / 255, blue: CGFloat(h & 0xFF) / 255, alpha: 1)
        }
        return Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? ns(dark) : ns(light) })
    }
    static let muted = color(0x6B645A, 0xA89F92)     // plomb
    static let blue = color(0x1F3BB3, 0x8FA3FF)      // bleu bille : la couleur de la marque
    static let action = color(0x1F3BB3, 0x3D5BE0)    // fond des boutons : le texte blanc y reste lisible
    static let red = color(0xC8321F, 0xF2604A)       // faute, erreur

    /// Rubik est dans Resources (licence OFL) ; on la déclare au processus une seule fois.
    private static let fontsReady: Bool = {
        if let url = Bundle.main.url(forResource: "Rubik", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
        return true
    }()
    private static func tag(_ s: String) -> NSNumber {
        NSNumber(value: s.utf8.reduce(UInt32(0)) { ($0 << 8) | UInt32($1) })
    }
    /// Instance d’une police variable ; retombe sur la police système si le fichier manque.
    private static func font(_ family: String, _ size: CGFloat, axes: [String: CGFloat], fallback: Font) -> Font {
        _ = fontsReady
        var variation: [NSNumber: NSNumber] = [:]
        for (k, v) in axes { variation[tag(k)] = NSNumber(value: Double(v)) }
        let attrs: [CFString: Any] = [kCTFontFamilyNameAttribute: family, kCTFontVariationAttribute: variation]
        let f = CTFontCreateWithFontDescriptor(CTFontDescriptorCreateWithAttributes(attrs as CFDictionary), size, nil)
        return (CTFontCopyFamilyName(f) as String) == family ? Font(f) : fallback
    }
    /// Rubik : titres, boutons, nom de l’app.
    static func title(_ size: CGFloat, bold: Bool = true) -> Font {
        font("Rubik", size, axes: ["wght": bold ? 700 : 500], fallback: .system(size: size, weight: bold ? .bold : .medium))
    }
    /// SF Pro, la police du système : le texte lu et corrigé.
    static func text(_ size: CGFloat) -> Font { .system(size: size) }
    /// Emblème en image modèle pour la barre des menus.
    static func menuBarImage(height: CGFloat = 15) -> NSImage {
        let size = NSSize(width: (height * Coquille.ratio).rounded(), height: height)
        let img = NSImage(size: size, flipped: true) { rect in
            NSColor.black.setFill()
            NSBezierPath(cgPath: Coquille().path(in: rect).cgPath).fill()
            return true
        }
        img.isTemplate = true
        return img
    }
}

/// L’emblème : coquille à cinq rayons, construite sur sa grille.
struct Coquille: Shape {
    static let ratio: CGFloat = 1.3503   // largeur / hauteur
    func path(in r: CGRect) -> Path {
        // on inscrit l’emblème dans le rectangle en gardant ses proportions
        let w = min(r.width, r.height * Coquille.ratio), h = w / Coquille.ratio
        let ox = r.midX - w / 2, oy = r.midY - h / 2
        func x(_ v: CGFloat) -> CGFloat { ox + v * w }
        func y(_ v: CGFloat) -> CGFloat { oy + v * h }
        var p = Path()
        p.move(to: CGPoint(x: x(0.64610), y: y(1.00000)))
        p.addCurve(to: CGPoint(x: x(0.67632), y: y(0.95918)), control1: CGPoint(x: x(0.66279), y: y(1.00000)), control2: CGPoint(x: x(0.67632), y: y(0.98173)))
        p.addLine(to: CGPoint(x: x(0.67632), y: y(0.89810)))
        p.addCurve(to: CGPoint(x: x(0.70151), y: y(0.83919)), control1: CGPoint(x: x(0.67632), y: y(0.87380)), control2: CGPoint(x: x(0.68593), y: y(0.85134)))
        p.addLine(to: CGPoint(x: x(0.99507), y: y(0.61033)))
        p.addCurve(to: CGPoint(x: x(1.00000), y: y(0.59707)), control1: CGPoint(x: x(0.99853), y: y(0.60763)), control2: CGPoint(x: x(1.00049), y: y(0.60242)))
        p.addCurve(to: CGPoint(x: x(0.96718), y: y(0.42572)), control1: CGPoint(x: x(0.99463), y: y(0.53827)), control2: CGPoint(x: x(0.98360), y: y(0.48066)))
        p.addCurve(to: CGPoint(x: x(0.95301), y: y(0.41925)), control1: CGPoint(x: x(0.96493), y: y(0.41817)), control2: CGPoint(x: x(0.95823), y: y(0.41517)))
        p.addLine(to: CGPoint(x: x(0.72960), y: y(0.59342)))
        p.addLine(to: CGPoint(x: x(0.71715), y: y(0.57648)))
        p.addLine(to: CGPoint(x: x(0.86639), y: y(0.22742)))
        p.addCurve(to: CGPoint(x: x(0.86503), y: y(0.21143)), control1: CGPoint(x: x(0.86860), y: y(0.22226)), control2: CGPoint(x: x(0.86807), y: y(0.21575)))
        p.addCurve(to: CGPoint(x: x(0.76188), y: y(0.09914)), control1: CGPoint(x: x(0.83446), y: y(0.16803)), control2: CGPoint(x: x(0.79978), y: y(0.13027)))
        p.addCurve(to: CGPoint(x: x(0.74815), y: y(0.10398)), control1: CGPoint(x: x(0.75712), y: y(0.09522)), control2: CGPoint(x: x(0.75093), y: y(0.09746)))
        p.addLine(to: CGPoint(x: x(0.58888), y: y(0.47648)))
        p.addLine(to: CGPoint(x: x(0.57557), y: y(0.47161)))
        p.addLine(to: CGPoint(x: x(0.57557), y: y(0.01939)))
        p.addCurve(to: CGPoint(x: x(0.56699), y: y(0.00604)), control1: CGPoint(x: x(0.57557), y: y(0.01267)), control2: CGPoint(x: x(0.57193), y: y(0.00694)))
        p.addCurve(to: CGPoint(x: x(0.50000), y: y(0.00000)), control1: CGPoint(x: x(0.54479), y: y(0.00202)), control2: CGPoint(x: x(0.52241), y: y(0.00000)))
        p.addCurve(to: CGPoint(x: x(0.43301), y: y(0.00604)), control1: CGPoint(x: x(0.47759), y: y(0.00000)), control2: CGPoint(x: x(0.45521), y: y(0.00202)))
        p.addCurve(to: CGPoint(x: x(0.42443), y: y(0.01939)), control1: CGPoint(x: x(0.42807), y: y(0.00694)), control2: CGPoint(x: x(0.42443), y: y(0.01267)))
        p.addLine(to: CGPoint(x: x(0.42443), y: y(0.47161)))
        p.addLine(to: CGPoint(x: x(0.41112), y: y(0.47648)))
        p.addLine(to: CGPoint(x: x(0.25185), y: y(0.10398)))
        p.addCurve(to: CGPoint(x: x(0.23812), y: y(0.09914)), control1: CGPoint(x: x(0.24907), y: y(0.09746)), control2: CGPoint(x: x(0.24288), y: y(0.09522)))
        p.addCurve(to: CGPoint(x: x(0.13497), y: y(0.21143)), control1: CGPoint(x: x(0.20022), y: y(0.13027)), control2: CGPoint(x: x(0.16554), y: y(0.16803)))
        p.addCurve(to: CGPoint(x: x(0.13361), y: y(0.22742)), control1: CGPoint(x: x(0.13193), y: y(0.21575)), control2: CGPoint(x: x(0.13140), y: y(0.22226)))
        p.addLine(to: CGPoint(x: x(0.28285), y: y(0.57648)))
        p.addLine(to: CGPoint(x: x(0.27040), y: y(0.59342)))
        p.addLine(to: CGPoint(x: x(0.04699), y: y(0.41925)))
        p.addCurve(to: CGPoint(x: x(0.03282), y: y(0.42572)), control1: CGPoint(x: x(0.04177), y: y(0.41517)), control2: CGPoint(x: x(0.03507), y: y(0.41817)))
        p.addCurve(to: CGPoint(x: x(0.00000), y: y(0.59707)), control1: CGPoint(x: x(0.01640), y: y(0.48066)), control2: CGPoint(x: x(0.00537), y: y(0.53827)))
        p.addCurve(to: CGPoint(x: x(0.00493), y: y(0.61033)), control1: CGPoint(x: x(-0.00049), y: y(0.60242)), control2: CGPoint(x: x(0.00147), y: y(0.60763)))
        p.addLine(to: CGPoint(x: x(0.29849), y: y(0.83919)))
        p.addCurve(to: CGPoint(x: x(0.32368), y: y(0.89810)), control1: CGPoint(x: x(0.31407), y: y(0.85134)), control2: CGPoint(x: x(0.32368), y: y(0.87380)))
        p.addLine(to: CGPoint(x: x(0.32368), y: y(0.95918)))
        p.addCurve(to: CGPoint(x: x(0.35390), y: y(1.00000)), control1: CGPoint(x: x(0.32368), y: y(0.98173)), control2: CGPoint(x: x(0.33721), y: y(1.00000)))
        p.addLine(to: CGPoint(x: x(0.64610), y: y(1.00000)))
        p.closeSubpath()
        return p
    }
}
