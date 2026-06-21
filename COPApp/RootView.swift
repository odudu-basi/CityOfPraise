import SwiftUI

struct RootView: View {
    @State private var stage: Stage = .splash

    enum Stage {
        case splash, welcome, main
    }

    var body: some View {
        ZStack {
            switch stage {
            case .splash:
                SplashView()
                    .transition(.opacity)
            case .welcome:
                WelcomeView {
                    withAnimation(.easeInOut(duration: 0.6)) {
                        stage = .main
                    }
                }
                .transition(.opacity)
            case .main:
                MainTabView()
                    .transition(.opacity)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                withAnimation(.easeInOut(duration: 0.6)) {
                    stage = .welcome
                }
            }
        }
    }
}

#Preview {
    RootView()
}
