import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: "Workout", sessionRole: session.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private let timer = RestTimer()
    private lazy var workout = WorkoutController(timer: timer)

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        window.rootViewController = workout
        window.overrideUserInterfaceStyle = .dark
        self.window = window
        window.makeKeyAndVisible()
        open(options.urlContexts)
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        timer.enqueue { [timer] in await timer.reconcile() }
    }

    func scene(_ scene: UIScene, openURLContexts contexts: Set<UIOpenURLContext>) { open(contexts) }

    private func open(_ contexts: Set<UIOpenURLContext>) {
        if contexts.contains(where: { $0.url.scheme == "deadset" && $0.url.host == "rest" }) {
            workout.openWorkout()
        }
    }
}
