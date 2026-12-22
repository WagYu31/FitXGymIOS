import SwiftUI

enum FitXTheme {
    // Official FITX GYM brand kit from fitxgym.id
    static let primary = Color(red: 0.671, green: 0.976, blue: 0.0)         // #ABF900 FITX electric lime
    static let primaryDeep = Color(red: 0.51, green: 0.79, blue: 0.0)       // #82C900 rich lime for rings/bars
    static let primaryTextOnLight = Color(red: 0.30, green: 0.48, blue: 0.0) // #4D7A00 WCAG-readable on white
    static let electricLime = primary
    static let brandDark = Color(red: 0.045, green: 0.050, blue: 0.062)     // #0B0D10 carbon black
    static let brandDarkElevated = Color(red: 0.11, green: 0.12, blue: 0.15) // #1C1F26 charcoal
    static let badgeGreen = Color(red: 0.16, green: 0.76, blue: 0.34)
    static let ringMove = Color(red: 1.0, green: 0.18, blue: 0.33)          // #FF2E54
    static let ringExercise = primary                                       // #ABF900
    static let ringStand = Color(red: 0.0, green: 0.82, blue: 0.95)         // #00D1F2
    static let surface = Color(red: 0.965, green: 0.969, blue: 0.976)       // #F6F7F9
    static let cardBg = Color.white
    static let ink = Color(red: 0.067, green: 0.075, blue: 0.094)           // #111318
    static let muted = Color(red: 0.47, green: 0.49, blue: 0.54)            // #787D8A
    static let fieldBg = Color(red: 0.96, green: 0.965, blue: 0.975)
    static let fieldBorder = Color(red: 0.89, green: 0.90, blue: 0.925)
}

/// Applies real iOS 26 Liquid Glass when available, falling back to translucent material on iOS 18-25.
struct LiquidGlassSurface<S: InsettableShape>: ViewModifier {
    let shape: S
    let tint: Color?

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            if let tint {
                content.glassEffect(.regular.tint(tint).interactive(), in: shape)
            } else {
                content.glassEffect(.regular.interactive(), in: shape)
            }
        } else {
            content
                .background {
                    shape
                        .fill(.ultraThinMaterial)
                        .overlay {
                            if let tint {
                                shape.fill(tint.opacity(0.28))
                            }
                        }
                        .overlay {
                            shape.strokeBorder(
                                LinearGradient(
                                    colors: [.white.opacity(0.65), .white.opacity(0.15)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                        }
                        .shadow(color: .black.opacity(0.14), radius: 18, y: 8)
                }
        }
    }
}

extension View {
    func fitXLiquidGlass<S: InsettableShape>(in shape: S, tint: Color? = nil) -> some View {
        modifier(LiquidGlassSurface(shape: shape, tint: tint))
    }
}

/// Renders a local asset image if present, or a styled dark gradient fallback.
struct FitXArtwork: View {
    let name: String
    var fallbackColors: [Color] = [FitXTheme.brandDark, FitXTheme.brandDarkElevated]

    var body: some View {
        if UIImage(named: name) != nil {
            Image(name)
                .resizable()
                .scaledToFill()
        } else {
            LinearGradient(colors: fallbackColors, startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}
