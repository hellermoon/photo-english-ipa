import SwiftUI
import WebKit

/// WKWebView 的状态与控制入口，供 SwiftUI 层观察加载状态、触发重载。
final class WebViewModel: NSObject, ObservableObject {
    @Published var isLoading = true
    @Published var loadFailed = false
    @Published var failureMessage: String?

    fileprivate weak var webView: WKWebView?
    fileprivate var homeURL: URL?

    func reload() {
        loadFailed = false
        failureMessage = nil
        isLoading = true
        if let webView, webView.url != nil {
            webView.reload()
        } else if let homeURL {
            webView?.load(URLRequest(url: homeURL))
        }
    }
}

struct WebView: UIViewRepresentable {
    @ObservedObject var model: WebViewModel
    let url: URL

    func makeCoordinator() -> Coordinator {
        Coordinator(model: model)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        // 持久化 cookie / localStorage，空间的登录与生词本数据重启后还在。
        configuration.websiteDataStore = .default()

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        // 让网页自己处理安全区内边距，避免内容被灵动岛遮挡时无从适配。
        webView.scrollView.contentInsetAdjustmentBehavior = .never

        // 下拉刷新
        let refreshControl = UIRefreshControl()
        refreshControl.addTarget(
            context.coordinator,
            action: #selector(Coordinator.handleRefresh(_:)),
            for: .valueChanged
        )
        webView.scrollView.refreshControl = refreshControl
        context.coordinator.refreshControl = refreshControl

        model.webView = webView
        model.homeURL = url
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        private let model: WebViewModel
        weak var refreshControl: UIRefreshControl?

        init(model: WebViewModel) {
            self.model = model
        }

        @objc func handleRefresh(_ sender: UIRefreshControl) {
            model.reload()
        }

        private func finishLoading(failed: Bool, message: String? = nil) {
            model.isLoading = false
            model.loadFailed = failed
            model.failureMessage = message
            refreshControl?.endRefreshing()
        }

        // MARK: - WKNavigationDelegate

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            model.isLoading = true
            model.loadFailed = false
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            finishLoading(failed: false)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handle(error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            handle(error)
        }

        private func handle(_ error: Error) {
            let nsError = error as NSError
            // 主动取消（如下拉刷新打断加载）不算失败。
            if nsError.domain == NSURLErrorDomain, nsError.code == NSURLErrorCancelled {
                refreshControl?.endRefreshing()
                return
            }
            finishLoading(failed: true, message: error.localizedDescription)
        }

        // MARK: - WKUIDelegate

        /// 网页调用相机/麦克风（getUserMedia）时直接授权；
        /// 系统层仍会按 Info.plist 的用途说明向用户弹权限确认。
        func webView(
            _ webView: WKWebView,
            requestMediaCapturePermissionFor origin: WKSecurityOrigin,
            initiatedByFrame frame: WKFrameInfo,
            type: WKMediaCaptureType,
            decisionHandler: @escaping (WKPermissionDecision) -> Void
        ) {
            decisionHandler(.grant)
        }

        /// target=_blank 链接在当前 WebView 内打开，不丢页面。
        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if navigationAction.targetFrame == nil {
                webView.load(navigationAction.request)
            }
            return nil
        }
    }
}
