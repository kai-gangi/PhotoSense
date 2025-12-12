import Foundation

enum PhotoCounters {
    private static let screenshotKey = "counter_screenshots"
    private static let cameraKey = "counter_camera"

    static var screenshots: Int {
        get { UserDefaults.standard.integer(forKey: screenshotKey) }
        set { UserDefaults.standard.set(newValue, forKey: screenshotKey) }
    }

    static var camera: Int {
        get { UserDefaults.standard.integer(forKey: cameraKey) }
        set { UserDefaults.standard.set(newValue, forKey: cameraKey) }
    }

    static func incrementScreenshot() {
        screenshots += 1
    }

    static func decrementScreenshot() {
        screenshots = max(0, screenshots - 1)
    }

    static func incrementCamera() {
        camera += 1
    }

    static func decrementCamera() {
        camera = max(0, camera - 1)
    }
}
