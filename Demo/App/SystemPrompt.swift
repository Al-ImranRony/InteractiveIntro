import AVFoundation
import CoreLocation
import InteractiveIntro
import Photos
import UserNotifications

/// The system prompts behind the presets' permission steps. The package never asks for anything itself,
/// so an app brings the one it needs, along with the usage description in its Info.plist.
@MainActor
enum SystemPrompt {
    static func request(_ permission: IntroPreset.Permission?) async -> Bool {
        // `-prompts off` answers for the person, so tests do not depend on the system's own dialogs.
        if UserDefaults.standard.string(forKey: "prompts") == "off" { return true }
        return switch permission {
        case .notifications:
            (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
        case .camera: await AVCaptureDevice.requestAccess(for: .video)
        case .photos: [.authorized, .limited].contains(await PHPhotoLibrary.requestAuthorization(for: .readWrite))
        case .location: await LocationPrompt().request()
        case nil: false
        }
    }
}

/// Core Location answers through a delegate, so this waits for it.
@MainActor
private final class LocationPrompt: NSObject, @preconcurrency CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var answer: CheckedContinuation<Bool, Never>?

    func request() async -> Bool {
        if manager.authorizationStatus != .notDetermined { return isGranted }
        return await withCheckedContinuation { continuation in
            answer = continuation
            manager.delegate = self
            manager.requestWhenInUseAuthorization()
        }
    }

    private var isGranted: Bool { [.authorizedWhenInUse, .authorizedAlways].contains(manager.authorizationStatus) }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard manager.authorizationStatus != .notDetermined else { return }
        answer?.resume(returning: isGranted)
        answer = nil
    }
}
