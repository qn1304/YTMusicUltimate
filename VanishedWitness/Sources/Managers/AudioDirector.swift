import AVFoundation

/// 절차적 사운드스케이프 엔진.
///
/// 외부 오디오 파일 없이 AVAudioEngine 소스 노드에서 전 사운드를 런타임 합성한다.
/// (완전한 원본 저작 — 라이선스 청결, 번들 용량 0, 씬 파라미터 연속 변조 가능)
///
/// 구성 요소:
/// - 드론: 디튠된 배음 스택 + 느린 LFO — 씬별 앰비언트의 기초
/// - 험: 120Hz 배음 버즈 — Scene 3 형광등
/// - 노이즈: 원폴 저역통과 백색 소음 — 공기감, CRT 노이즈, 패널 슬라이드
/// - 심장박동: 저음 사인 캐리어에 쿵-쿵 이중 엔벨로프 — Scene 5
/// - 원샷: 잠금 해제 핑, 오답 텀, 페이지 넘김 휘익
@MainActor
final class AudioDirector {
    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private let state = SynthState()
    private var started = false

    /// 설정과 연동되는 음량
    func setVolumes(ambience: Double, effects: Double) {
        state.update {
            $0.ambienceGain = Float(ambience)
            $0.effectsGain = Float(effects)
        }
    }

    func start() {
        guard !started else { return }
        started = true

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, options: [.mixWithOthers])
        try? session.setActive(true)

        let sampleRate = engine.outputNode.outputFormat(forBus: 0).sampleRate
        let kernel = SynthKernel(sampleRate: sampleRate > 0 ? sampleRate : 48_000, state: state)
        let format = AVAudioFormat(standardFormatWithSampleRate: kernel.sampleRate, channels: 2)

        let node = AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
            kernel.render(frameCount: Int(frameCount), audioBufferList: audioBufferList)
            return noErr
        }
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        sourceNode = node

        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification, object: session, queue: .main
        ) { [weak self] notification in
            let ended = (notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt)
                == AVAudioSession.InterruptionType.ended.rawValue
            if ended {
                Task { @MainActor [weak self] in try? self?.engine.start() }
            }
        }

        try? engine.start()
        state.update { $0.masterTarget = 1.0 }
    }

    // MARK: - 앰비언트 프리셋

    /// 씬 진입 시 해당 공간의 사운드스케이프로 크로스페이드
    func applyAmbience(_ preset: AmbiencePreset) {
        state.update { p in
            p.masterTarget = preset == .silence ? 0.0 : 1.0
            p.smoothingSeconds = 2.5
            switch preset {
            case .memorial:
                // 잔잔한 조문 음악 톤 — 따뜻한 장3도 스택
                p.droneFreq = 110; p.droneLevel = 0.22; p.droneWarmth = 0.9
                p.humLevel = 0; p.noiseLevel = 0.015; p.noiseCutoff = 900
                p.heartbeatLevel = 0
            case .livingRoom:
                // 노을녘의 낮고 아련한 웅웅거림
                p.droneFreq = 82.4; p.droneLevel = 0.20; p.droneWarmth = 0.7
                p.humLevel = 0; p.noiseLevel = 0.028; p.noiseCutoff = 600
                p.heartbeatLevel = 0
            case .archive:
                // 차가운 형광등 험과 종이 냄새 나는 정적
                p.droneFreq = 98; p.droneLevel = 0.07; p.droneWarmth = 0.25
                p.humLevel = 0.10; p.noiseLevel = 0.04; p.noiseCutoff = 2400
                p.heartbeatLevel = 0
            case .bedroom:
                // 아주 조용한 실내 — 스탠드 불빛 아래의 정적
                p.droneFreq = 73.4; p.droneLevel = 0.13; p.droneWarmth = 0.8
                p.humLevel = 0; p.noiseLevel = 0.012; p.noiseCutoff = 500
                p.heartbeatLevel = 0
            case .judgement:
                // 낮은 진동음 — 심장박동은 heartbeatStart 이벤트로 켜진다
                p.droneFreq = 49; p.droneLevel = 0.17; p.droneWarmth = 0.4
                p.humLevel = 0; p.noiseLevel = 0.02; p.noiseCutoff = 300
            case .silence:
                p.droneLevel = 0; p.humLevel = 0; p.noiseLevel = 0; p.heartbeatLevel = 0
            }
        }
    }

    // MARK: - 이벤트

    func handle(_ event: SoundEvent, currentAmbience: AmbiencePreset) {
        switch event {
        case .ambienceStart, .ambienceShift:
            applyAmbience(currentAmbience)
        case .panelSlide:
            state.update { $0.burstSeconds = 1.4; $0.burstLevel = 0.18; $0.burstCutoff = 700 }
        case .fluorescentHum:
            state.update { $0.humLevel = max($0.humLevel, 0.12) }
        case .crtNoise:
            state.update { $0.burstSeconds = 1.8; $0.burstLevel = 0.3; $0.burstCutoff = 5200 }
        case .closetLight:
            state.update { $0.pingSeconds = 0.5; $0.pingFreq = 520; $0.pingLevel = 0.10 }
        case .heartbeatStart:
            state.update { $0.heartbeatLevel = 0.4; $0.heartbeatBPM = 52 }
        case .allStop:
            hardSilence(fade: 0.6)
        }
    }

    /// 음악이 '뚝' 끊기는 연출 — Scene 1 이름 발견, 판결 확정
    func hardSilence(fade: Double = 0.03) {
        state.update {
            $0.smoothingSeconds = fade
            $0.masterTarget = 0
        }
    }

    /// 저울 위 증거 수에 따른 심장박동 점증 (0...1)
    func setHeartbeatIntensity(_ value: Double) {
        state.update {
            $0.heartbeatLevel = Float(0.35 + value * 0.5)
            $0.heartbeatBPM = Float(52 + value * 16)
        }
    }

    // MARK: - UI 효과음

    enum UISound {
        case unlock     // 잠금 해제 — 낮은 이중 핑
        case wrong      // 오답 — 둔탁한 저음
        case pageTurn   // 페이지 넘김 — 짧은 노이즈 휘익
        case tap        // 미세한 탭
    }

    func play(_ sound: UISound) {
        state.update { p in
            switch sound {
            case .unlock:
                p.pingSeconds = 0.9; p.pingFreq = 660; p.pingLevel = 0.16
            case .wrong:
                p.pingSeconds = 0.35; p.pingFreq = 130; p.pingLevel = 0.2
            case .pageTurn:
                p.burstSeconds = 0.22; p.burstLevel = 0.12; p.burstCutoff = 3000
            case .tap:
                p.pingSeconds = 0.08; p.pingFreq = 880; p.pingLevel = 0.05
            }
        }
    }
}

// MARK: - 합성 파라미터

struct SynthParams: Sendable {
    var masterTarget: Float = 0
    var ambienceGain: Float = 0.8
    var effectsGain: Float = 0.9
    /// 파라미터 크로스페이드 시간
    var smoothingSeconds: Float = 2.0

    var droneFreq: Float = 110
    var droneLevel: Float = 0
    /// 0(차갑게: 홀수 배음 강조) ... 1(따뜻하게: 낮은 배음 중심)
    var droneWarmth: Float = 0.5

    var humLevel: Float = 0
    var noiseLevel: Float = 0
    var noiseCutoff: Float = 800

    var heartbeatLevel: Float = 0
    var heartbeatBPM: Float = 52

    // 원샷 트리거 (킥오프 후 커널이 소모)
    var burstSeconds: Float = 0
    var burstLevel: Float = 0
    var burstCutoff: Float = 2000
    var pingSeconds: Float = 0
    var pingFreq: Float = 660
    var pingLevel: Float = 0
}

/// 오디오 렌더 스레드와 메인 액터가 공유하는 잠금 보호 파라미터 저장소
final class SynthState: @unchecked Sendable {
    private let lock = NSLock()
    private var params = SynthParams()

    func update(_ transform: (inout SynthParams) -> Void) {
        lock.lock()
        transform(&params)
        lock.unlock()
    }

    /// 렌더 스레드에서 호출 — 원샷 트리거는 읽으면서 소모한다
    func consumeSnapshot() -> SynthParams {
        lock.lock()
        let snapshot = params
        params.burstSeconds = 0
        params.pingSeconds = 0
        lock.unlock()
        return snapshot
    }
}

/// 오디오 렌더 커널. 렌더 스레드에서만 상태를 변경한다.
final class SynthKernel: @unchecked Sendable {
    let sampleRate: Double
    private let state: SynthState

    // 위상 누산기
    private var dronePhases: [Float] = [0, 0, 0, 0]
    private var lfoPhase: Float = 0
    private var humPhase: Float = 0
    private var heartbeatPhase: Float = 0
    private var pingPhase: Float = 0

    // 스무딩된 현재값
    private var current = SynthParams()
    private var master: Float = 0

    // 원샷 잔여 시간
    private var burstRemaining: Float = 0
    private var burstTotal: Float = 1
    private var burstLevel: Float = 0
    private var burstCutoff: Float = 2000
    private var pingRemaining: Float = 0
    private var pingTotal: Float = 1
    private var pingLevel: Float = 0
    private var pingFreq: Float = 660

    // 필터 상태
    private var noiseLP: Float = 0
    private var burstLP: Float = 0
    private var rng = SystemRandomNumberGenerator()

    init(sampleRate: Double, state: SynthState) {
        self.sampleRate = sampleRate
        self.state = state
    }

    func render(frameCount: Int, audioBufferList: UnsafeMutablePointer<AudioBufferList>) {
        let target = state.consumeSnapshot()
        let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)

        // 원샷 트리거 킥오프
        if target.burstSeconds > 0 {
            burstRemaining = target.burstSeconds
            burstTotal = target.burstSeconds
            burstLevel = target.burstLevel
            burstCutoff = target.burstCutoff
        }
        if target.pingSeconds > 0 {
            pingRemaining = target.pingSeconds
            pingTotal = target.pingSeconds
            pingLevel = target.pingLevel
            pingFreq = target.pingFreq
            pingPhase = 0
        }

        let sr = Float(sampleRate)
        // 파라미터 스무딩 계수 (프레임 단위 지수 접근)
        let smooth = 1 - exp(-1 / (max(0.01, target.smoothingSeconds) * sr))
        let masterSmooth = 1 - exp(-1 / (max(0.01, target.smoothingSeconds) * 0.4 * sr))
        let twoPi = Float.pi * 2

        for frame in 0..<frameCount {
            // 목표값으로 부드럽게 접근
            current.droneLevel += (target.droneLevel - current.droneLevel) * smooth
            current.droneFreq += (target.droneFreq - current.droneFreq) * smooth
            current.droneWarmth += (target.droneWarmth - current.droneWarmth) * smooth
            current.humLevel += (target.humLevel - current.humLevel) * smooth
            current.noiseLevel += (target.noiseLevel - current.noiseLevel) * smooth
            current.noiseCutoff += (target.noiseCutoff - current.noiseCutoff) * smooth
            current.heartbeatLevel += (target.heartbeatLevel - current.heartbeatLevel) * smooth
            current.heartbeatBPM += (target.heartbeatBPM - current.heartbeatBPM) * smooth
            master += (target.masterTarget - master) * masterSmooth

            var sample: Float = 0

            // 드론 — 근음·디튠·5도·옥타브 배음 스택
            if current.droneLevel > 0.0005 {
                let f = current.droneFreq
                let warm = current.droneWarmth
                let freqs: [Float] = [f, f * 1.004, f * 1.5, f * 2.0]
                let levels: [Float] = [0.5, 0.35, 0.18 + 0.12 * (1 - warm), 0.10 + 0.08 * warm]
                lfoPhase += 0.09 / sr
                if lfoPhase >= 1 { lfoPhase -= 1 }
                let lfo = 0.85 + 0.15 * sin(twoPi * lfoPhase)
                var drone: Float = 0
                for i in 0..<4 {
                    dronePhases[i] += freqs[i] / sr
                    if dronePhases[i] >= 1 { dronePhases[i] -= 1 }
                    drone += sin(twoPi * dronePhases[i]) * levels[i]
                }
                sample += drone * current.droneLevel * lfo
            }

            // 형광등 험 — 120Hz 배음 버즈 + 미세한 플리커
            if current.humLevel > 0.0005 {
                humPhase += 120 / sr
                if humPhase >= 1 { humPhase -= 1 }
                let buzz = sin(twoPi * humPhase) + 0.4 * sin(twoPi * humPhase * 2)
                    + 0.2 * sin(twoPi * humPhase * 3)
                let flicker = 0.9 + 0.1 * Float.random(in: -1...1, using: &rng)
                sample += buzz * current.humLevel * 0.4 * flicker
            }

            // 공기 노이즈 — 원폴 저역통과
            if current.noiseLevel > 0.0005 {
                let white = Float.random(in: -1...1, using: &rng)
                let alpha = min(0.99, twoPi * current.noiseCutoff / sr)
                noiseLP += (white - noiseLP) * alpha
                sample += noiseLP * current.noiseLevel
            }

            // 심장박동 — 쿵(0.0)·쿵(0.22) 이중 엔벨로프의 52Hz 캐리어
            if current.heartbeatLevel > 0.0005 {
                let period = 60 / max(30, current.heartbeatBPM)
                heartbeatPhase += 1 / (period * sr)
                if heartbeatPhase >= 1 { heartbeatPhase -= 1 }
                let t = heartbeatPhase * period
                let thump1 = exp(-pow((t - 0.02) * 22, 2))
                let thump2 = exp(-pow((t - 0.24) * 26, 2)) * 0.6
                let envelope = thump1 + thump2
                sample += sin(twoPi * 52 * t) * envelope * current.heartbeatLevel
            }

            var effects: Float = 0

            // 노이즈 버스트 (CRT·패널·페이지)
            if burstRemaining > 0 {
                burstRemaining -= 1 / sr
                let progress = max(0, burstRemaining / burstTotal)
                let white = Float.random(in: -1...1, using: &rng)
                let alpha = min(0.99, twoPi * burstCutoff / sr)
                burstLP += (white - burstLP) * alpha
                effects += burstLP * burstLevel * progress * progress
            }

            // 핑 (잠금 해제·오답·탭)
            if pingRemaining > 0 {
                pingRemaining -= 1 / sr
                let progress = max(0, pingRemaining / pingTotal)
                pingPhase += pingFreq / sr
                if pingPhase >= 1 { pingPhase -= 1 }
                let tone = sin(twoPi * pingPhase) + 0.3 * sin(twoPi * pingPhase * 2)
                effects += tone * pingLevel * progress * progress
            }

            let mixed = (sample * target.ambienceGain + effects * target.effectsGain) * master
            // 소프트 클립
            let out = tanh(mixed * 1.2)

            for buffer in buffers {
                guard let data = buffer.mData else { continue }
                data.assumingMemoryBound(to: Float.self)[frame] = out
            }
        }
    }
}
