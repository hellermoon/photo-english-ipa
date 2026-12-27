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
            } else {
                LinkSetupView(initialText: "") { url in
                    LinkStore.save(url)
                    spaceURL = url
                }
            }
        }
        .sheet(isPresented: $showingLinkEditor) {
            LinkSetupView(initialText: spaceURL?.absoluteString ?? "") { url in
                LinkStore.save(url)
                spaceURL = url
                showingLinkEditor = false
            }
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
                VStack(spacing: 12) {
                    ProgressView()
                        .controlSize(.large)
                    Text("正在打开拍照识物…")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(24)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if model.loadFailed {
                failureView
            }

            // 更换链接入口：半透明小按钮，不挡页面主要内容。
            Button(action: onChangeLink) {
                Image(systemName: "link")
                    .font(.footnote.weight(.semibold))
                    .padding(10)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .padding(.trailing, 14)
            .padding(.bottom, 28)
            .accessibilityLabel("更换空间链接")
        }
    }

    private var failureView: some View {
        VStack(spacing: 16) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 44))
                .foregroundStyle(.secondary)
            Text("页面没打开")
                .font(.headline)
            Text(model.failureMessage ?? "网络好像不太顺，检查一下连接再试。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                model.reload()
            } label: {
                Text("重新加载")
                    .font(.body.weight(.semibold))
                    .padding(.horizontal, 28)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            Button("更换链接", action: onChangeLink)
                .font(.subheadline)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}

/// 首次启动粘贴链接页（更换链接时以 sheet 形式复用）。
private struct LinkSetupView: View {
    let initialText: String
    let onOpen: (URL) -> Void

    @State private var text: String
    @State private var showInvalidHint = false
    @FocusState private var fieldFocused: Bool

    init(initialText: String, onOpen: @escaping (URL) -> Void) {
        self.initialText = initialText
        self.onOpen = onOpen
        _text = State(initialValue: initialText)
    }

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "camera.viewfinder")
                .font(.system(size: 52))
                .foregroundStyle(.tint)
            Text("拍照识物")
                .font(.title2.weight(.bold))
            Text("把「拍照识物学英文」空间的分享链接粘贴到下面，打开一次后会记住，下次直接进入。链接只存在这台手机上。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            TextField("粘贴 https:// 开头的空间链接", text: $text, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .lineLimit(2...4)
                .focused($fieldFocused)
                .onChange(of: text) { _ in showInvalidHint = false }

            if showInvalidHint {
                Text("这个链接看起来不对，要 https:// 开头的完整链接，再检查一下。")
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }

            Button {
                if let url = LinkStore.validatedURL(from: text) {
                    onOpen(url)
                } else {
                    showInvalidHint = true
                }
            } label: {
                Text("打开")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

            Button("从剪贴板粘贴") {
                if let pasted = UIPasteboard.general.string {
                    text = pasted
                }
            }
            .font(.subheadline)

            Spacer()
            Spacer()
        }
        .padding(.horizontal, 28)
        .onAppear { fieldFocused = initialText.isEmpty }
    }
}
