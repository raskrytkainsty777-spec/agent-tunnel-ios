import UIKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {

        window = UIWindow(frame: UIScreen.main.bounds)
        window?.rootViewController = ViewController()
        window?.makeKeyAndVisible()

        // Разрешаем работу в фоне как VoIP приложение
        // Это даёт нам постоянное фоновое выполнение
        application.beginReceivingRemoteControlEvents()

        return true
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        // Запускаем фоновую задачу чтобы не убили сразу
        TunnelService.shared.startBackgroundTask()
    }

    func applicationWillEnterForeground(_ application: UIApplication) {
        TunnelService.shared.stopBackgroundTask()
    }
}
