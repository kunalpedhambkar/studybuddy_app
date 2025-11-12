// This is the app's main entry view, initializing authentication state and launching the splash screen.

import SwiftUI
struct ContentView: View {
    // AuthViewModel is created as a @StateObject to persist across view updates
    @StateObject private var auth = AuthViewModel()
    var body: some View {
        // SplashView() serves as the initial screen shown when the app starts
        SplashView()
    }
}
