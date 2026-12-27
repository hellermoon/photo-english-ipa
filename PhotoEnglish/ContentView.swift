import SwiftUI

struct ContentView: View {
    /// 当前打开的空间链接；nil 表示还没设置，显示粘贴链接页。
    @State private var spaceURL: URL? = LinkStore.savedURL
    @State private var showingLinkEditor = false

    var body: some View {
        Group {
            if let spaceURL {
                SpaceWebView(url: spaceURL) {
                    showingLinkEditor = true
                }
                // 换链接时重建 WebView，加载新地址。
                .id(spaceURL.absoluteString)
                .transition(.opacity)
            } else {
                LinkSetupView(initialText: "") { url in
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                        LinkStore.save(url)
                        spaceURL = url
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.97)))
            }
        }
        .animation(.easeInOut(duration: 0.35), value: spaceURL)
        .sheet(isPresented: $showingLinkEditor) {
            LinkSetupView(initialText: spaceURL?.absoluteString ?? "") { url in
                LinkStore.save(url)
                spaceURL = url
                showingLinkEditor = false
            }
            .presentationDetents([.large])
        }
    }
}

/// 全屏 WebView + 加载/失败状态 + 右下角更换链接小按钮。
private struct SpaceWebView: View {
    let url: URL
    let onChangeLink: () -> Void
    @StateObject private var model = WebViewModel()

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            WebView(model: model, url: url)
                // 顶部保留安全区（避开灵动岛/状态栏），底部延伸到屏幕边缘。
                .ignoresSafeArea(.container, edges: .bottom)

            if model.isLoading && !model.loadFailed {
                loadingView
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
            }

            if model.loadFailed {
                failureView
                    .transition(.opacity)
            }

            // 更换链接入口：液态玻璃小按钮，不挡页面主要内容。
            Button(action: onChangeLink) {
                Image(systemName: "link")
                    .font(.footnote.weight(.semibold))
                    .frame(width: 38, height: 38)
                    .liquidGlassCircle(interactive: true)
            }
            .buttonStyle(.plain)
            .padding(.trailing, 14)
            .padding(.bottom, 28)
            .accessibilityLabel("更换空间链接")
        }
        .animation(.easeInOut(duration: 0.3), value: model.isLoading)
        .animation(.easeInOut(duration: 0.3), value: model.loadFailed)
    }

    private var loadingView: some View {
        ZStack {
            // 半透明衬底让玻璃容器有颜色可折射，又不完全遮住网页。
            Color.black.opacity(0.08)
                .ignoresSafeArea()

            GlassGroup {
                VStack(spacing: 14) {
                    ProgressView()
                        .controlSize(.large)
                    Text("正在打开拍照识物…")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                }
                .padding(.horizontal, 32)
                .padding(.vertical, 26)
                .liquidGlass(cornerRadius: 28)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var failureView: some View {
        ZStack {
            LiquidGlassBackdrop()

            GlassGroup {
                VStack(spacing: 18) {
                    Image(systemName: "wifi.exclamationmark")
                        .font(.system(size: 40, weight: .medium))
                        .foregroundStyle(.tint)
                        .frame(width: 84, height: 84)
                        .liquidGlassCircle(tint: .blue.opacity(0.25))

                    VStack(spacing: 8) {
                        Text("页面没打开")
                            .font(.title3.weight(.bold))
                        Text(model.failureMessage ?? "网络好像不太顺，检查一下连接再试。")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    Button {
                        model.reload()
                    } label: {
                        Label("重新加载", systemImage: "arrow.clockwise")
                            .font(.body.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .liquidGlassButton(prominent: true)

                    Button("更换链接", action: onChangeLink)
                        .font(.subheadline.weight(.medium))
                        .liquidGlassButton()
                }
                .padding(28)
                .liquidGlass(cornerRadius: 32)
                .padding(.horizontal, 24)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// 首次启动粘贴链接页（更换链接时以 sheet 形式复用）。
/// 渐变光晕衬底 + 液态玻璃卡片，简洁但精致。
private struct LinkSetupView: View {
    let initialText: String
    let onOpen: (URL) -> Void

    @State private var text: String
    @State private var showInvalidHint = false
    @State private var appeared = false
    @FocusState private var fieldFocused: Bool

    init(initialText: String, onOpen: @escaping (URL) -> Void) {
        self.initialText = initialText
        self.onOpen = onOpen
        _text = State(initialValue: initialText)
    }

    private var isEmpty: Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ZStack {
            LiquidGlassBackdrop()

            ScrollView {
                GlassGroup(spacing: 20) {
                    VStack(spacing: 22) {
                        header
                        linkField
                        actions
                    }
                    .padding(28)
                    .liquidGlass(cornerRadius: 36)
                }
                .padding(.horizontal, 22)
                .padding(.top, 64)
                .padding(.bottom, 32)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 24)
                .scaleEffect(appeared ? 1 : 0.97)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.82)) {
                appeared = true
            }
            fieldFocused = initialText.isEmpty
        }
    }

    private var header: some View {
        VStack(spacing: 16) {
            // 相机图标徽章：液态玻璃圆 + 渐变图标。
            Image(systemName: "camera.viewfinder")
                .font(.system(size: 42, weight: .medium))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.blue, .teal],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 96, height: 96)
                .liquidGlassCircle(tint: .blue.opacity(0.22))

            VStack(spacing: 8) {
                Text("拍照识物")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                Text("拍下身边的东西，立刻认出它的英文")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                Text("把「拍照识物学英文」空间的分享链接粘贴到下面，打开一次后会记住，下次直接进入。链接只存在这台手机上。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 6)
            }
        }
    }

    private var linkField: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("空间链接", systemImage: "link")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)

            TextField("粘贴 https:// 开头的空间链接", text: $text, axis: .vertical)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .lineLimit(2...4)
                .font(.body)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .liquidGlass(cornerRadius: 20, interactive: true)
                .focused($fieldFocused)
                .onChange(of: text) { _ in
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showInvalidHint = false
                    }
                }

            if showInvalidHint {
                Label("这个链接看起来不对，要 https:// 开头的完整链接，再检查一下。",
                      systemImage: "exclamationmark.circle.fill")
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: showInvalidHint)
    }

    private var actions: some View {
        VStack(spacing: 14) {
            Button {
                if let url = LinkStore.validatedURL(from: text) {
                    onOpen(url)
                } else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                        showInvalidHint = true
                    }
                }
            } label: {
                Label("打开拍照识物", systemImage: "arrow.right.circle.fill")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .liquidGlassButton(prominent: true)
            .disabled(isEmpty)
            .opacity(isEmpty ? 0.55 : 1)
            .animation(.easeInOut(duration: 0.2), value: isEmpty)

            Button {
                if let pasted = UIPasteboard.general.string {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        text = pasted
                    }
                }
            } label: {
                Label("从剪贴板粘贴", systemImage: "doc.on.clipboard")
                    .font(.subheadline.weight(.medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .liquidGlassButton()
        }
    }
}
