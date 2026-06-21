import SwiftUI
import UIKit

struct WelcomeView: View {
    var onContinue: () -> Void

    @State private var showWelcome = false
    @State private var showTo = false
    @State private var typedText = ""
    @State private var showCaret = true
    @State private var showButton = false

    private let fullText = "City of Praise"
    private let typingInterval: Double = 0.09

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            VStack(spacing: 18) {
                Spacer()

                Text("Welcome")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                    .opacity(showWelcome ? 1 : 0)

                Text("to")
                    .font(.system(size: 30, weight: .regular, design: .rounded))
                    .foregroundColor(.secondary)
                    .opacity(showTo ? 1 : 0)

                HStack(spacing: 2) {
                    Text(typedText)
                        .font(.system(size: 40, weight: .bold, design: .serif))
                        .foregroundColor(.brand)
                    if typedText.count < fullText.count {
                        Rectangle()
                            .frame(width: 3, height: 36)
                            .foregroundColor(.brand)
                            .opacity(showCaret ? 1 : 0)
                    }
                }
                .frame(minHeight: 50)
                .multilineTextAlignment(.center)

                Spacer()

                Button(action: {
                    let impact = UIImpactFeedbackGenerator(style: .medium)
                    impact.impactOccurred()
                    PushNotificationManager.shared.requestPermissionAndRegister()
                    onContinue()
                }) {
                    Text("Continue")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(
                                colors: [Color.brand, Color.brandLight],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(14)
                        .shadow(color: Color.black.opacity(0.15), radius: 8, x: 0, y: 4)
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 50)
                .opacity(showButton ? 1 : 0)
            }
            .padding(.horizontal, 24)
        }
        .onAppear { runIntroSequence() }
    }

    private func runIntroSequence() {
        withAnimation(.easeIn(duration: 0.9)) { showWelcome = true }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            withAnimation(.easeIn(duration: 0.8)) { showTo = true }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.3) {
            startCaretBlink()
            typeNextCharacter(at: 0)
        }
    }

    private func startCaretBlink() {
        Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { timer in
            if typedText.count >= fullText.count {
                timer.invalidate()
                showCaret = false
                return
            }
            showCaret.toggle()
        }
    }

    private func typeNextCharacter(at index: Int) {
        guard index < fullText.count else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                withAnimation(.easeIn(duration: 0.8)) { showButton = true }
            }
            return
        }

        let charIndex = fullText.index(fullText.startIndex, offsetBy: index)
        typedText.append(fullText[charIndex])

        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()

        DispatchQueue.main.asyncAfter(deadline: .now() + typingInterval) {
            typeNextCharacter(at: index + 1)
        }
    }
}

#Preview {
    WelcomeView(onContinue: {})
}
