import UIKit
import SwiftUI
import CloudKit

@main @MainActor final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: "Main", sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

@MainActor final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: ContentView(model: .shared))
        window.makeKeyAndVisible()
        self.window = window
        if let metadata = connectionOptions.cloudKitShareMetadata {
            Task { await BoardModel.shared.accept(metadata) }
        }
    }
    func windowScene(_ windowScene: UIWindowScene, userDidAcceptCloudKitShareWith cloudKitShareMetadata: CKShare.Metadata) {
        Task { await BoardModel.shared.accept(cloudKitShareMetadata) }
    }
    func sceneDidBecomeActive(_ scene: UIScene) {
        Task { await BoardModel.shared.refresh() }
    }
}
