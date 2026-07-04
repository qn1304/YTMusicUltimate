import CoreMotion
import SwiftUI

/// 기기 기울임 기반 시차(Parallax) 제공자.
/// 씬 아트가 시선을 따라 미세하게 움직여 공간의 깊이를 만든다.
/// 모션 감소 설정 시 비활성화된다.
@MainActor
@Observable
final class MotionParallaxProvider {
    /// 정규화된 기울임 (-1...1)
    private(set) var tilt: CGSize = .zero

    @ObservationIgnored private let manager = CMMotionManager()
    @ObservationIgnored private var running = false

    func start() {
        guard !running, manager.isDeviceMotionAvailable else { return }
        running = true
        manager.deviceMotionUpdateInterval = 1.0 / 30.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let attitude = motion?.attitude else { return }
            // 롤·피치를 완만하게 반영 (저역 필터)
            let targetX = max(-1, min(1, attitude.roll / 0.6))
            let targetY = max(-1, min(1, (attitude.pitch - 0.6) / 0.6))
            MainActor.assumeIsolated {
                self.tilt = CGSize(
                    width: self.tilt.width + (targetX - self.tilt.width) * 0.08,
                    height: self.tilt.height + (targetY - self.tilt.height) * 0.08
                )
            }
        }
    }

    func stop() {
        guard running else { return }
        running = false
        manager.stopDeviceMotionUpdates()
        tilt = .zero
    }
}
