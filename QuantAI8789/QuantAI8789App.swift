import SwiftUI
import UIKit
import WebKit

private let swarmBackground = UIColor(red: 0.043, green: 0.063, blue: 0.125, alpha: 1)
private let defaultServerURL = "http://103.85.254.82:8789"
private let serverURLDefaultsKey = "quantai.swarm.v35.serverURL"

@main
struct QuantAI8789App: App {
    var body: some Scene {
        WindowGroup {
            SwarmRootView()
                .preferredColorScheme(.dark)
                .ignoresSafeArea()
        }
    }
}

final class SwarmWebController: ObservableObject {
    @Published var serverURL: String
    @Published var draftURL: String
    @Published var isLoading = true
    @Published var errorMessage: String?
    @Published var showServerSheet = false

    weak var webView: WKWebView?

    init() {
        let stored = UserDefaults.standard.string(forKey: serverURLDefaultsKey)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let initial = (stored?.isEmpty == false) ? stored! : defaultServerURL
        serverURL = initial
        draftURL = initial
        if stored == nil || stored?.isEmpty == true {
            UserDefaults.standard.set(initial, forKey: serverURLDefaultsKey)
        }
    }

    var resolvedURL: URL? {
        URL(string: serverURL.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    func persist(_ url: String) {
        let trimmed = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        serverURL = trimmed
        draftURL = trimmed
        UserDefaults.standard.set(trimmed, forKey: serverURLDefaultsKey)
    }

    func loadHome() {
        errorMessage = nil
        isLoading = true
        guard let url = resolvedURL else {
            isLoading = false
            errorMessage = "服务器地址无效"
            return
        }
        webView?.load(URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30))
    }

    func reloadPage() {
        errorMessage = nil
        isLoading = true
        if webView?.url != nil {
            webView?.reload()
        } else {
            loadHome()
        }
    }

    func saveAndReload() {
        persist(draftURL)
        showServerSheet = false
        loadHome()
    }

    func restoreDefault() {
        persist(defaultServerURL)
        showServerSheet = false
        loadHome()
    }

    func presentServerSheet() {
        draftURL = serverURL
        showServerSheet = true
    }
}

struct SwarmRootView: View {
    @StateObject private var controller = SwarmWebController()

    var body: some View {
        ZStack {
            Color(uiColor: swarmBackground)
                .ignoresSafeArea()

            SwarmWebView(controller: controller)
                .ignoresSafeArea()

            if controller.isLoading && controller.errorMessage == nil {
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(.white)
                    .scaleEffect(1.15)
            }

            if let message = controller.errorMessage {
                errorOverlay(message)
            }
        }
        .background(Color(uiColor: swarmBackground))
        .statusBarHidden(false)
        .onLongPressGesture(minimumDuration: 1.2) {
            controller.presentServerSheet()
        }
        .sheet(isPresented: $controller.showServerSheet) {
            ServerSheetView(controller: controller)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private func errorOverlay(_ message: String) -> some View {
        VStack(spacing: 18) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 36, weight: .semibold))
                .foregroundStyle(.white.opacity(0.9))
            Text("无法连接 QuantAI 8789")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
            Text(message)
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.72))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            HStack(spacing: 12) {
                Button("重试") {
                    controller.loadHome()
                }
                .buttonStyle(SwarmButtonStyle(filled: true))

                Button("更换服务器地址") {
                    controller.presentServerSheet()
                }
                .buttonStyle(SwarmButtonStyle(filled: false))
            }
        }
        .padding(28)
        .frame(maxWidth: 420)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.black.opacity(0.55))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
        .padding(24)
    }
}

struct ServerSheetView: View {
    @ObservedObject var controller: SwarmWebController

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("服务器地址")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                TextField("http://host:8789", text: $controller.draftURL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .padding(12)
                    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                Button("刷新页面") {
                    controller.showServerSheet = false
                    controller.reloadPage()
                }
                .buttonStyle(SwarmButtonStyle(filled: false))

                Button("保存并重新加载") {
                    controller.saveAndReload()
                }
                .buttonStyle(SwarmButtonStyle(filled: true))

                Button("恢复默认 8789") {
                    controller.restoreDefault()
                }
                .buttonStyle(SwarmButtonStyle(filled: false))

                Spacer()
            }
            .padding(20)
            .background(Color(uiColor: swarmBackground).ignoresSafeArea())
            .navigationTitle("QuantAI 8789")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") {
                        controller.showServerSheet = false
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct SwarmButtonStyle: ButtonStyle {
    var filled: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .foregroundStyle(filled ? Color.black : Color.white)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(filled ? Color(red: 0.22, green: 0.84, blue: 0.55) : Color.white.opacity(0.08))
            )
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct SwarmWebView: UIViewRepresentable {
    @ObservedObject var controller: SwarmWebController

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = swarmBackground
        webView.scrollView.backgroundColor = swarmBackground
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.contentInset = .zero
        webView.scrollView.scrollIndicatorInsets = .zero
        webView.allowsBackForwardNavigationGestures = true

        let refresh = UIRefreshControl()
        refresh.tintColor = .white
        refresh.addTarget(context.coordinator, action: #selector(Coordinator.handleRefresh(_:)), for: .valueChanged)
        webView.scrollView.refreshControl = refresh
        context.coordinator.refreshControl = refresh

        let longPress = UILongPressGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleLongPress(_:))
        )
        longPress.minimumPressDuration = 1.2
        longPress.cancelsTouchesInView = false
        longPress.delegate = context.coordinator
        webView.addGestureRecognizer(longPress)

        controller.webView = webView
        context.coordinator.webView = webView
        if webView.url == nil {
            DispatchQueue.main.async {
                controller.loadHome()
            }
        }
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        controller.webView = webView
        context.coordinator.controller = controller
        context.coordinator.webView = webView
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, UIGestureRecognizerDelegate {
        var controller: SwarmWebController
        weak var webView: WKWebView?
        weak var refreshControl: UIRefreshControl?

        init(controller: SwarmWebController) {
            self.controller = controller
        }

        @objc func handleRefresh(_ sender: UIRefreshControl) {
            controller.errorMessage = nil
            if webView?.url != nil {
                webView?.reload()
            } else {
                controller.loadHome()
            }
        }

        @objc func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
            guard gesture.state == .began else { return }
            DispatchQueue.main.async {
                self.controller.presentServerSheet()
            }
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            true
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.controller.isLoading = true
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.controller.isLoading = false
                self.controller.errorMessage = nil
                self.refreshControl?.endRefreshing()
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handleFailure(error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            handleFailure(error)
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if navigationAction.targetFrame == nil || navigationAction.targetFrame?.isMainFrame == false {
                webView.load(navigationAction.request)
            }
            return nil
        }

        private func handleFailure(_ error: Error) {
            let nsError = error as NSError
            if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
                DispatchQueue.main.async {
                    self.refreshControl?.endRefreshing()
                }
                return
            }
            DispatchQueue.main.async {
                self.controller.isLoading = false
                self.controller.errorMessage = nsError.localizedDescription
                self.refreshControl?.endRefreshing()
            }
        }
    }
}
