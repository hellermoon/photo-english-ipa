import SwiftUI

/// Apple 液态玻璃（Liquid Glass）样式层。
///
/// iOS 26+ 使用系统真 Liquid Glass API（`.glassEffect()`、
/// `GlassEffectContainer`、`.buttonStyle(.glass)` / `.glassProminent`）；
/// iOS 16–25 自动回退到 `.ultraThinMaterial` + 细描边 + 柔和阴影，
/// 视觉上接近玻璃质感。所有 iOS 26 API 都在 availability 检查内，
/// 但编译仍需要 Xcode 26 SDK（见 .github/workflows/build-ipa.yml）。

/// 把一组玻璃元素放进同一个 GlassEffectContainer，
/// 让相邻玻璃形状能融合/变形（iOS 26）；低版本直接原样显示。
struct GlassGroup<Content: View>: View {
    var spacing: CGFloat = 16
    @ViewBuilder var content: () -> Content

    var body: some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) {
                content()
            }
        } else {
            content()
        }
    }
}

extension View {
    /// 圆角矩形液态玻璃背景（卡片、输入框、加载容器等）。
    @ViewBuilder
    func liquidGlass(
        cornerRadius: CGFloat = 20,
        tint: Color? = nil,
        interactive: Bool = false
    ) -> some View {
        if #available(iOS 26.0, *) {
            if let tint {
                glassEffect(
                    .regular.tint(tint).interactive(interactive),
                    in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                )
            } else {
                glassEffect(
                    .regular.interactive(interactive),
                    in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                )
            }
        } else {
            background(
                .ultraThinMaterial,
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.35), lineWidth: 0.8)
            }
            .shadow(color: Color.black.opacity(0.12), radius: 16, x: 0, y: 8)
        }
    }

    /// 圆形液态玻璃背景（图标徽章、右下角小按钮等）。
    @ViewBuilder
    func liquidGlassCircle(tint: Color? = nil, interactive: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            if let tint {
                glassEffect(.regular.tint(tint).interactive(interactive), in: Circle())
            } else {
                glassEffect(.regular.interactive(interactive), in: Circle())
            }
        } else {
            background(.ultraThinMaterial, in: Circle())
                .overlay {
                    Circle().strokeBorder(Color.white.opacity(0.35), lineWidth: 0.8)
                }
                .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 4)
        }
    }

    /// 液态玻璃按钮样式：prominent 为主操作（带强调色玻璃），
    /// 普通为次要操作；低版本回退 bordered / borderedProminent。
    @ViewBuilder
    func liquidGlassButton(prominent: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            if prominent {
                buttonStyle(.glassProminent)
            } else {
                buttonStyle(.glass)
            }
        } else if prominent {
            buttonStyle(.borderedProminent)
        } else {
            buttonStyle(.bordered)
        }
    }
}

/// 液态玻璃的衬底：柔和渐变 + 彩色光晕，
/// 玻璃折射/高光在彩色背景上才看得出来。深色模式自动压暗。
struct LiquidGlassBackdrop: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            LinearGradient(
                colors: colorScheme == .dark
                    ? [
                        Color(red: 0.05, green: 0.10, blue: 0.28),
                        Color(red: 0.04, green: 0.22, blue: 0.24),
                        Color(red: 0.24, green: 0.08, blue: 0.28),
                    ]
                    : [
                        Color(red: 0.62, green: 0.85, blue: 1.00),
                        Color(red: 0.55, green: 0.95, blue: 0.88),
                        Color(red: 0.98, green: 0.80, blue: 0.92),
                    ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // 彩色光晕：大面积模糊色块，给玻璃提供可折射的颜色。
            Circle()
                .fill(Color.blue.opacity(0.55))
                .frame(width: 320, height: 320)
                .blur(radius: 70)
                .offset(x: -130, y: -240)
            Circle()
                .fill(Color.teal.opacity(0.50))
                .frame(width: 300, height: 300)
                .blur(radius: 70)
                .offset(x: 150, y: -60)
            Circle()
                .fill(Color.pink.opacity(0.45))
                .frame(width: 340, height: 340)
                .blur(radius: 80)
                .offset(x: -90, y: 260)
            Circle()
                .fill(Color.orange.opacity(0.35))
                .frame(width: 240, height: 240)
                .blur(radius: 70)
                .offset(x: 160, y: 320)
        }
        .ignoresSafeArea()
    }
}
