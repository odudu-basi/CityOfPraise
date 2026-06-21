import SwiftUI
import UIKit

extension UIApplication {
    func resignFirstResponder() {
        sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil, from: nil, for: nil
        )
    }
}

extension View {
    func dismissKeyboardOnTap() -> some View {
        onTapGesture {
            UIApplication.shared.resignFirstResponder()
        }
    }

    func keyboardDoneButton() -> some View {
        toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    UIApplication.shared.resignFirstResponder()
                }
                .foregroundColor(.brand)
                .fontWeight(.semibold)
            }
        }
    }
}
