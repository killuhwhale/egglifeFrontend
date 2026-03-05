import Foundation
import SwiftUI
import Combine

final class VKRespond: ObservableObject {
    @Published var currentHeight: CGFloat = 0

    private var cancellableSet: Set<AnyCancellable> = []

    init(notificationCenter: NotificationCenter = .default) {
        notificationCenter.publisher(for: UIResponder.keyboardWillShowNotification)
            .compactMap { $0.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect }
            .map { $0.height }
            .sink { [weak self] height in
                withAnimation {
                    self?.currentHeight = height
                }
            }
            .store(in: &cancellableSet)

        notificationCenter.publisher(for: UIResponder.keyboardWillHideNotification)
            .sink { [weak self] _ in
                withAnimation {
                    self?.currentHeight = 0
                }
            }
            .store(in: &cancellableSet)
    }
}
