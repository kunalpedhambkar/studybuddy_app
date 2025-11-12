//  This file initializes the StudyBuddy app, configures Firebase, and launches the main ContentView.
//

import SwiftUI
import FirebaseCore

// AppDelegate manages app-level events and Firebase setup
class AppDelegate: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication,
                   didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
    // Configure Firebase services at app launch
    FirebaseApp.configure()
    return true
  }
}

// Main app struct conforming to SwiftUI App protocol
struct StudyBuddy: App {
  // Connect UIKit AppDelegate lifecycle with SwiftUI App protocol
  @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate

  var body: some Scene {
    // Defines the app's main scene and entry view
    WindowGroup {
      NavigationView {
        ContentView()
      }
    }
  }
}
