import UIKit
import CoreHaptics
import SwiftUI

private struct CustomKeySlotSettings: Codable {
    var tap: String
    var up: String
    var down: String
    var left: String

    static let upperDefault = CustomKeySlotSettings(
        tap: "😘",
        up: "🥰",
        down: "💤",
        left: "😍"
    )

    static let lowerDefault = CustomKeySlotSettings(
        tap: "🤓",
        up: "💨",
        down: "🥺",
        left: "🥹"
    )
}

private struct CustomKeySettings: Codable {
    var upper: CustomKeySlotSettings
    var lower: CustomKeySlotSettings
    var usesHangulConsonantVowelSpacer: Bool

    static let `default` = CustomKeySettings(
        upper: .upperDefault,
        lower: .lowerDefault,
        usesHangulConsonantVowelSpacer: true
    )

    private enum CodingKeys: String, CodingKey {
        case upper
        case lower
        case usesHangulConsonantVowelSpacer
    }

    init(
        upper: CustomKeySlotSettings,
        lower: CustomKeySlotSettings,
        usesHangulConsonantVowelSpacer: Bool
    ) {
        self.upper = upper
        self.lower = lower
        self.usesHangulConsonantVowelSpacer = usesHangulConsonantVowelSpacer
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        upper = try container.decode(CustomKeySlotSettings.self, forKey: .upper)
        lower = try container.decode(CustomKeySlotSettings.self, forKey: .lower)
        usesHangulConsonantVowelSpacer = try container.decodeIfPresent(
            Bool.self,
            forKey: .usesHangulConsonantVowelSpacer
        ) ?? true
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(upper, forKey: .upper)
        try container.encode(lower, forKey: .lower)
        try container.encode(
            usesHangulConsonantVowelSpacer,
            forKey: .usesHangulConsonantVowelSpacer
        )
    }
}

private enum SharedKeyboardSettings {
    private static let appGroupIdentifier = "group.practice101.guldin1.shared"
    private static let sharedFileName = "custom-key-settings.json"
    private static let pasteboardName = UIPasteboard.Name("practice101.guldin1.customEmojiKey")
    private static let pasteboardType = "practice101.guldin1.customEmojiKey.settings"

    static func loadCustomKeySettings() -> CustomKeySettings {
        if let settings = loadFromSharedContainer() {
            return settings
        }

        if let settings = loadFromLegacyPasteboard() {
            saveToSharedContainer(settings)
            return settings
        }

        return .default
    }

    private static func loadFromSharedContainer() -> CustomKeySettings? {
        guard let url = sharedSettingsURL(),
              let data = try? Data(contentsOf: url) else {
            return nil
        }

        return try? JSONDecoder().decode(CustomKeySettings.self, from: data)
    }

    private static func saveToSharedContainer(_ settings: CustomKeySettings) {
        guard let url = sharedContainerURL(fileName: sharedFileName),
              let data = try? JSONEncoder().encode(settings) else {
            return
        }

        try? data.write(to: url, options: .atomic)
    }

    private static func sharedSettingsURL() -> URL? {
        sharedContainerURL(fileName: sharedFileName)
    }

    private static func sharedContainerURL(fileName: String) -> URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)?
            .appendingPathComponent(fileName)
    }

    private static func loadFromLegacyPasteboard() -> CustomKeySettings? {
        guard let pasteboard = UIPasteboard(name: pasteboardName, create: false),
              let data = pasteboard.data(forPasteboardType: pasteboardType) else {
            return nil
        }

        if let settings = try? JSONDecoder().decode(CustomKeySettings.self, from: data) {
            return settings
        }

        if let legacyUpperKey = try? JSONDecoder().decode(CustomKeySlotSettings.self, from: data) {
            return CustomKeySettings(
                upper: legacyUpperKey,
                lower: .lowerDefault,
                usesHangulConsonantVowelSpacer: true
            )
        }

        return nil
    }
}

fileprivate enum KeyboardMetrics {
    static let outerInset: CGFloat = 6
    static let rowSpacing: CGFloat = 5
    static let keySpacing: CGFloat = 5
    static let hangulConsonantVowelSpacerWeight: CGFloat = 0.4
    static let keyCornerRadius: CGFloat = 10
    static let keyShadowOffset = CGSize(width: 0, height: 1)
    static let keyShadowOpacity: Float = 0.12
    static let keyShadowRadius: CGFloat = 0.8
}

fileprivate enum KeyboardAppearance {
    static let background = UIColor.systemGray5
    static let characterKey = UIColor.systemBackground
    static let pressedCharacterKey = UIColor.systemGray5
    static let systemKey = UIColor.systemGray3
    static let pressedSystemKey = UIColor.systemGray2
    static let activeFunctionKey = UIColor.systemBlue.withAlphaComponent(0.9)
    static let primaryText = UIColor.label
    static let secondaryText = UIColor.secondaryLabel.withAlphaComponent(0.6)
}

private final class SensitivePanGestureRecognizer: UIPanGestureRecognizer {
    private let activationThreshold: CGFloat = 1.5
    private var initialLocation: CGPoint?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        if initialLocation == nil, let touch = touches.first, let trackedView = view {
            initialLocation = touch.location(in: trackedView)
        }
        super.touchesBegan(touches, with: event)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesMoved(touches, with: event)

        guard state == .possible,
              let touch = touches.first,
              let trackedView = view,
              let initialLocation else {
            return
        }

        let currentLocation = touch.location(in: trackedView)
        if hypot(currentLocation.x - initialLocation.x, currentLocation.y - initialLocation.y) >= activationThreshold {
            state = .began
        }
    }

    override func reset() {
        initialLocation = nil
        super.reset()
    }
}

private final class KeyboardHitTestStackView: UIStackView {
    var horizontalHitExpansion: CGFloat = 0
    var verticalHitExpansion: CGFloat = 0

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard isUserInteractionEnabled,
              !isHidden,
              alpha > 0.01,
              self.point(inside: point, with: event) else {
            return nil
        }

        if let hitView = super.hitTest(point, with: event), hitView !== self {
            if let control = interactiveControl(containing: hitView) {
                return control
            }

            if !(hitView is UIStackView) {
                return hitView
            }
        }

        if let control = nearestExpandedControl(to: point) {
            return control
        }

        return nearestControlInContainingRow(to: point)
    }

    private func nearestExpandedControl(to point: CGPoint) -> UIControl? {
        var bestMatch: (control: UIControl, distance: CGFloat)?

        for control in interactiveControls(in: self) {
            let frame = frame(of: control)
            let expandedFrame = frame.insetBy(
                dx: -horizontalHitExpansion,
                dy: -verticalHitExpansion
            )

            guard expandedFrame.contains(point) else {
                continue
            }

            let center = CGPoint(x: frame.midX, y: frame.midY)
            let distance = hypot(center.x - point.x, center.y - point.y)

            if bestMatch == nil || distance < bestMatch!.distance {
                bestMatch = (control, distance)
            }
        }

        return bestMatch?.control
    }

    private func nearestControlInContainingRow(to point: CGPoint) -> UIControl? {
        for row in arrangedSubviews {
            let rowFrame = convert(row.bounds, from: row)
            guard rowFrame.contains(point) else {
                continue
            }

            let controls = interactiveControls(in: row)
            let controlFrames = controls.map { (control: $0, frame: frame(of: $0)) }

            guard let minX = controlFrames.map(\.frame.minX).min(),
                  let maxX = controlFrames.map(\.frame.maxX).max(),
                  point.x >= minX - horizontalHitExpansion,
                  point.x <= maxX + horizontalHitExpansion else {
                return nil
            }

            return controlFrames.min {
                let lhsCenter = CGPoint(x: $0.frame.midX, y: $0.frame.midY)
                let rhsCenter = CGPoint(x: $1.frame.midX, y: $1.frame.midY)
                return hypot(lhsCenter.x - point.x, lhsCenter.y - point.y) <
                    hypot(rhsCenter.x - point.x, rhsCenter.y - point.y)
            }?.control
        }

        return nil
    }

    private func frame(of control: UIControl) -> CGRect {
        convert(control.bounds, from: control)
    }

    private func interactiveControl(containing view: UIView) -> UIControl? {
        var currentView: UIView? = view

        while let view = currentView, view !== self {
            if let control = view as? UIControl,
               control.isUserInteractionEnabled,
               !control.isHidden,
               control.alpha > 0.01 {
                return control
            }

            currentView = view.superview
        }

        return nil
    }

    private func interactiveControls(in view: UIView) -> [UIControl] {
        var controls: [UIControl] = []

        for subview in view.subviews where !subview.isHidden && subview.alpha > 0.01 {
            if let control = subview as? UIControl, control.isUserInteractionEnabled {
                controls.append(control)
                continue
            }

            controls.append(contentsOf: interactiveControls(in: subview))
        }

        return controls
    }
}

class KeyCap: UIButton, UIInputViewAudioFeedback, UITextInputTraits {
    enum KeyType: Equatable {
        case character
        case space
        case backspace
        case switchKeyPad
        case function
        case custom(() -> Void)

        static func == (lhs: KeyCap.KeyType, rhs: KeyCap.KeyType) -> Bool {
            switch (lhs, rhs) {
            case (.character, .character), (.space, .space), (.backspace, .backspace), (.switchKeyPad, .switchKeyPad):
                return true
            case (.custom(_), .custom(_)):
                // 클로저 비교는 가능하지 않으므로, 동일성을 확인할 수 있는 다른 방법이 필요
                // 예: 클로저를 감싸는 객체의 identity를 비교
                return false
            default:
                return false
            }
        }
    }

    var defaultCharacter: String
    var slideUpCharacter: String?
    var slideDownCharacter: String?
    var slideLeftCharacter: String?
    var slideRightCharacter: String?
    var slideUpRightCharacter: String?
    var slideDownLeftCharacter: String?
    var slideLeftRightCharacter: String?
    var slideRightLeftCharacter: String?
    var insertsLiteralText: Bool
    var keyType: KeyType
    private var deleteTimer: Timer?
    var currentHangul: HangulMaker?
    private var slideUpLabel: UILabel!
    private var slideDownLabel: UILabel!
    private var slideLeftLabel: UILabel!
    private var slideRightLabel: UILabel!
    var enableInputClicksWhenVisible: Bool {
        return true
    }
    weak var delegate: KeyboardViewControllerDelegate?
    
    init(defaultCharacter: String, slideUpCharacter: String? = nil, slideDownCharacter: String? = nil, slideLeftCharacter: String? = nil, slideRightCharacter: String? = nil,slideUpRightCharacter: String? = nil, slideDownLeftCharacter: String? = nil, slideLeftRightCharacter: String? = nil, slideRightLeftCharacter: String? = nil, insertsLiteralText: Bool = false, keyType: KeyType = .character) {
        self.defaultCharacter = defaultCharacter
        self.slideUpCharacter = slideUpCharacter
        self.slideDownCharacter = slideDownCharacter
        self.slideLeftCharacter = slideLeftCharacter
        self.slideRightCharacter = slideRightCharacter
        self.slideUpRightCharacter = slideUpRightCharacter
        self.slideDownLeftCharacter = slideDownLeftCharacter
        self.slideLeftRightCharacter = slideLeftRightCharacter
        self.slideRightLeftCharacter = slideRightLeftCharacter
        self.insertsLiteralText = insertsLiteralText
        self.keyType = keyType
        super.init(frame: .zero)
        self.setupButton()
    }

    required init?(coder: NSCoder) {
        self.defaultCharacter = ""
        self.slideUpCharacter = nil
        self.slideDownCharacter = nil
        self.slideLeftCharacter = nil
        self.slideRightCharacter = nil
        self.slideUpRightCharacter = nil
        self.slideDownLeftCharacter = nil
        self.slideLeftRightCharacter = nil
        self.slideRightLeftCharacter = nil
        self.insertsLiteralText = false
        self.keyType = .character
        super.init(coder: coder)
        self.setupButton()
    }

    private var initialTouchPoint: CGPoint?
    private var intermediateDirection: UISwipeGestureRecognizer.Direction?
    private var panGesture: UIPanGestureRecognizer!
    private var isDualDrag = false
    private var hasInsertedText = false
    private var lastCharacter: String?
    var inputText: String?
    private var temporaryLabel: UILabel?
    private let thresholdDistance: CGFloat = 3.0  // 슬라이드 감도
    private let cursorThreshold: CGFloat = 6
    private let repeatDeleteWordInterval: TimeInterval = 0.20
    private var pendingDualSwipe: (UISwipeGestureRecognizer.Direction, UISwipeGestureRecognizer.Direction)? // 플래그 변경
    private var repeatTimer: Timer?
    private var lastDirection: String?
    private var lastMoveAmount: Int?
    private var accumulatedTranslation: CGFloat = 0  // 누적 이동 거리

    private func defaultBackgroundColor() -> UIColor {
        switch keyType {
        case .character, .space:
            return KeyboardAppearance.characterKey
        case .backspace, .switchKeyPad, .function, .custom(_):
            return KeyboardAppearance.systemKey
        }
    }

    private func pressedBackgroundColor() -> UIColor {
        switch keyType {
        case .character, .space:
            return KeyboardAppearance.pressedCharacterKey
        case .backspace, .switchKeyPad, .function, .custom(_):
            return KeyboardAppearance.pressedSystemKey
        }
    }

    private func setupButton() {
        switch keyType {
        case .character, .custom(_):
            self.setTitle(defaultCharacter, for: .normal)
        case .space:
            self.setTitle("␣", for: .normal)
        case .backspace:
            self.setTitle("⌫", for: .normal)
        case .switchKeyPad:
            self.setTitle("⌘", for: .normal)
        case .function:
            self.setTitle("⌥", for: .normal)
        }
        self.backgroundColor = defaultBackgroundColor()
        self.translatesAutoresizingMaskIntoConstraints = false
        setupSlideLabels()
        self.addTarget(self, action: #selector(keyPressed), for: .touchUpInside)
        self.addTarget(self, action: #selector(touchDown), for: .touchDown)
        self.addTarget(self, action: #selector(touchUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])

        setupDragGesture()
        setupLongPressGesture()
    }
    @objc private func touchDown() {
        self.backgroundColor = pressedBackgroundColor()
    }

    @objc private func touchUp() {
        switch keyType {
        case .function:
            guard let keyboardVC = findKeyboardViewController() else { return }
            if keyboardVC.isFunctionMode == true {
                self.backgroundColor = KeyboardAppearance.activeFunctionKey
            } else {
                self.backgroundColor = defaultBackgroundColor()
            }
        default:
            self.backgroundColor = defaultBackgroundColor()
        }
    }
    private func setupSlideLabels() {
           slideUpLabel = createSlideLabel(with: slideUpCharacter)
           slideDownLabel = createSlideLabel(with: slideDownCharacter)
           slideLeftLabel = createSlideLabel(with: slideLeftCharacter)
           slideRightLabel = createSlideLabel(with: slideRightCharacter)

           // Add labels to the button
           addSubview(slideUpLabel)
           addSubview(slideDownLabel)
           addSubview(slideLeftLabel)
           addSubview(slideRightLabel)
       }

       private func createSlideLabel(with text: String?) -> UILabel {
           let label = UILabel()
           label.text = text
           label.textAlignment = .center
           label.font = UIFont.systemFont(ofSize: 12, weight: .medium)
           label.textColor = KeyboardAppearance.secondaryText
           label.adjustsFontSizeToFitWidth = true
           label.minimumScaleFactor = 0.5
           label.translatesAutoresizingMaskIntoConstraints = true
           return label
       }

    override func layoutSubviews() {
            super.layoutSubviews()
            slideUpLabel.frame = CGRect(x: bounds.midX - 14, y: -2, width: 28, height: 18)
            slideDownLabel.frame = CGRect(x: bounds.midX - 14, y: bounds.height - 16, width: 28, height: 18)
            slideLeftLabel.frame = CGRect(x: 4, y: bounds.midY - 9, width: 28, height: 18)
            slideRightLabel.frame = CGRect(x: bounds.width - 32, y: bounds.midY - 9, width: 28, height: 18)
        }
    
    private func setupDragGesture() {
        panGesture = SensitivePanGestureRecognizer(target: self, action: #selector(handleDrag(_:)))
        self.addGestureRecognizer(panGesture)
    }
    private func setupLongPressGesture() {
            let longPressGesture = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress(_:)))
            longPressGesture.minimumPressDuration = 0.5 // 길게 눌렀을 때를 인식하는 시간 (0.5초)
            self.addGestureRecognizer(longPressGesture)
        }

    @objc private func handleDrag(_ gesture: UIPanGestureRecognizer) {
        let touchPoint = gesture.location(in: self)
        
        switch gesture.state {
        case .began:
            initialTouchPoint = touchPoint
            intermediateDirection = nil
            isDualDrag = false
            hasInsertedText = false
            pendingDualSwipe = nil
            lastDirection = nil
            accumulatedTranslation = 0
            
        case .changed:
            guard let initialPoint = initialTouchPoint, !hasInsertedText else { return }
            let deltaX = touchPoint.x - initialPoint.x
            let deltaY = touchPoint.y - initialPoint.y
            
            let absDeltaX = abs(deltaX)
            let absDeltaY = abs(deltaY)
            let translation = gesture.translation(in: self).x
            _ = translation > 0 ? "right" : "left"
            accumulatedTranslation += translation
            
            if intermediateDirection == nil {
                // 첫 번째 방향 결정
                if absDeltaX > absDeltaY && absDeltaX > thresholdDistance {
                    intermediateDirection = (deltaX > 0 ? .right : .left)
                } else if absDeltaY > thresholdDistance {
                    intermediateDirection = (deltaY > 0 ? .down : .up)
                }
            } else if keyType == .backspace {
                handleBackspaceSwipe(gesture: gesture)
            } else if keyType == .space {
                handleSpaceSwipe(translation: translation, gesture:  gesture)
            } else {
                // 두 번째 방향 결정
                let newDirection: UISwipeGestureRecognizer.Direction
                if absDeltaX > absDeltaY && absDeltaX > thresholdDistance {
                    newDirection = (deltaX > 0 ? .right : .left)
                } else if absDeltaY > thresholdDistance {
                    newDirection = (deltaY > 0 ? .down : .up)
                } else {
                    return
                }
                
                if newDirection != intermediateDirection {
                    pendingDualSwipe = (intermediateDirection!, newDirection)
                    isDualDrag = true
                    showSlideCharacterLabel(character: getCharacterForDualSwipe(firstDirection: intermediateDirection!, secondDirection: newDirection))
                } else {
                    showSlideCharacterLabel(character: getCharacterForDirection(direction: newDirection))
                }
            }
            
        case .ended, .cancelled:
            if let dualSwipeDirections = pendingDualSwipe {
                handleDualSwipe(firstDirection: dualSwipeDirections.0, secondDirection: dualSwipeDirections.1)
            } else if let direction = intermediateDirection {
                handleSingleSwipe(direction: direction)
            }
            
            if keyType == .backspace {
                stopRepeatTimer()
            }
            
            if keyType == .space {
                resetGestureState()
            }
            if keyType == .function{
                    guard let keyboardVC = findKeyboardViewController() else { return }
                    if keyboardVC.isFunctionMode == true {
                        self.backgroundColor = .systemBlue
                    } else {
                        self.backgroundColor = .systemGray2
                    }
                    
            }
            intermediateDirection = nil
            initialTouchPoint = nil
            isDualDrag = false
            pendingDualSwipe = nil
            hideSlideCharacter()
            
            
            
        default:
            break
        }
    }

    private func handleBackspaceSwipe(gesture: UIPanGestureRecognizer) {
        if intermediateDirection == .down {
            if gesture.state == .changed {
                startRepeatTimer()
            }
        }
    }

    private func handleSpaceSwipe(translation: CGFloat, gesture: UIPanGestureRecognizer) {
        while abs(accumulatedTranslation) >= cursorThreshold {
            let cursorOffset = accumulatedTranslation > 0 ? 1 : -1
            moveCursor(direction: cursorOffset)
            accumulatedTranslation -= CGFloat(cursorOffset) * cursorThreshold
        }
        
        lastDirection = translation > 0 ? "right" : "left"
        gesture.setTranslation(.zero, in: self)
    }

    private func resetGestureState() {
        accumulatedTranslation = 0
        lastDirection = nil
        initialTouchPoint = nil
        intermediateDirection = nil
    }

    @objc private func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
        switch gesture.state {
        case .began:
            switch keyType {
            case .backspace:
                startDeleteTimer()
            case .character:
                break
            case .space:
                break
            case .custom(_):
                break
            case .switchKeyPad:
                break
            case .function:
                break
            }

        case .ended, .cancelled:
            // 손을 뗄 때 타이머 중지
            stopDeleteTimer()
        default:
            break
        }
    }
    private func startRepeatTimer() {
        guard repeatTimer == nil else { return }

        repeatTimer = Timer.scheduledTimer(timeInterval: repeatDeleteWordInterval, target: self, selector: #selector(deleteWordRepeatedly), userInfo: nil, repeats: true)
    }

    private func stopRepeatTimer() {
        repeatTimer?.invalidate()
        repeatTimer = nil
    }

    @objc private func deleteWordRepeatedly() {
        UIDevice.current.playInputClick()
        vibrateDevice()
        deleteWord()
    }

        private func startDeleteTimer() {
            deleteTimer = Timer.scheduledTimer(timeInterval: 0.07, target: self, selector: #selector(deleteCharacter), userInfo: nil, repeats: true)
        }

        private func stopDeleteTimer() {
            deleteTimer?.invalidate()
            deleteTimer = nil
        }

        @objc private func deleteCharacter() {
            UIDevice.current.playInputClick()
            vibrateDevice()
            deleteText()
        }
    private func handleSingleSwipe(direction: UISwipeGestureRecognizer.Direction) {
        UIDevice.current.playInputClick()
        vibrateDevice()
        var characterToInsert: String? = nil

        switch direction {
        case .up:
            switch keyType {
        case .backspace:
           deleteText()
        case .switchKeyPad:
            switchNumPadAction()
       default:
               characterToInsert = slideUpCharacter
           }
        case .down:
            switch keyType {
                case .backspace:
                                
                   deleteWord()

                default:
                    characterToInsert = slideDownCharacter
                   }
        case .left:
            switch keyType {
            case .character:
                characterToInsert = slideLeftCharacter
            case .space:
                break
            case .backspace:
                break
            case .switchKeyPad:
                break
            case .custom(let _):
                break
            case .function:
                break
            }
        case .right:
            switch keyType {
            case .character:
                characterToInsert = slideRightCharacter
            case .space:
                break
            case .backspace:
                break
            case .switchKeyPad:
                switchAlphabetPadAction()
            case .custom(let _):
                break
            case .function:
                break
            }
            
        default:
            break
        }

        if let character = characterToInsert, !hasInsertedText {
            insertConfiguredText(character)
            hasInsertedText = true
            lastCharacter = character
            showSlideCharacterLabel(character: character)
        }
    }

    private func handleDualSwipe(firstDirection: UISwipeGestureRecognizer.Direction, secondDirection: UISwipeGestureRecognizer.Direction) {
        UIDevice.current.playInputClick()
        vibrateDevice()
        var characterToInsert: String? = nil

        switch (firstDirection, secondDirection) {
        case (.up, .right):
            characterToInsert = slideUpRightCharacter
        case (.down, .left):
            characterToInsert = slideDownLeftCharacter
        case (.left, .right):
            characterToInsert = slideLeftRightCharacter
        case (.right, .left):
            characterToInsert = slideRightLeftCharacter
        default:
            break
        }

        if let character = characterToInsert, !hasInsertedText {
            insertConfiguredText(character)
            hasInsertedText = true
            lastCharacter = character
            showSlideCharacterLabel(character: character)
        }
    }
    private func getCharacterForDirection(direction: UISwipeGestureRecognizer.Direction) -> String? {
        switch direction {
        case .up:
            return slideUpCharacter
        case .down:
            return slideDownCharacter
        case .left:
            return slideLeftCharacter
        case .right:
            return slideRightCharacter
        default:
            return nil
        }
    }
    private func showSlideCharacter(direction: UISwipeGestureRecognizer.Direction) {
        var character: String? = nil

        switch direction {
        case .up:
            character = slideUpCharacter
        case .down:
            character = slideDownCharacter
        case .left:
            character = slideLeftCharacter
        case .right:
            character = slideRightCharacter
        default:
            character = nil
        }

        showSlideCharacterLabel(character: character)
    }

    private func showDualSlideCharacter(char: String) {
        showSlideCharacterLabel(character: char)
    }
    private func getCharacterForDualSwipe(firstDirection: UISwipeGestureRecognizer.Direction, secondDirection: UISwipeGestureRecognizer.Direction) -> String? {
            switch (firstDirection, secondDirection) {
            case (.up, .right):
                return slideUpRightCharacter
            case (.down, .left):
                return slideDownLeftCharacter
            case (.left, .right):
                return slideLeftRightCharacter
            case (.right, .left):
                return slideRightLeftCharacter
            default:
                return nil
            }
        }
    private func showSlideCharacterLabel(character: String?) {
        if let char = character {
            if temporaryLabel == nil {
                temporaryLabel = UILabel()
                temporaryLabel?.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
                temporaryLabel?.textAlignment = .center
                temporaryLabel?.textColor = KeyboardAppearance.primaryText
                temporaryLabel?.backgroundColor = KeyboardAppearance.characterKey
                temporaryLabel?.layer.cornerRadius = KeyboardMetrics.keyCornerRadius
                temporaryLabel?.layer.masksToBounds = true
                addSubview(temporaryLabel!)
            }

            temporaryLabel?.text = char
            let measuredWidth = (char as NSString).size(withAttributes: [
                .font: UIFont.systemFont(ofSize: 18, weight: .semibold)
            ]).width
            let labelWidth = min(max(40, measuredWidth + 18), 96)
            temporaryLabel?.frame = CGRect(
                x: self.bounds.midX - (labelWidth / 2),
                y: self.bounds.minY - 0,
                width: labelWidth,
                height: 36
            )
            temporaryLabel?.isHidden = false
        }
    }

    private func hideSlideCharacter() {
        temporaryLabel?.isHidden = true
    }

    @objc func keyPressed() {
        UIDevice.current.playInputClick()
        vibrateDevice()

        switch keyType {
        case .character:
            insertConfiguredText(defaultCharacter)
            delegate?.updateDecomposableState(isDecomposable: !insertsLiteralText)
        case .backspace:
            deleteText()
        case .space:
            insertSpace()
            delegate?.updateDecomposableState(isDecomposable: false)
        case .custom(let action):
            action()
        case .switchKeyPad:
            switchHangulPadAction()
        case .function:
            runFunction()
        }
        guard let keyboardVC = findKeyboardViewController() else { return }
            if keyboardVC.isFunctionMode == true {
                keyboardVC.functionButton.backgroundColor = .systemBlue
            } else {
                keyboardVC.functionButton.backgroundColor = .systemGray2
            }
        hideSlideCharacter()
    }

    private func insertConfiguredText(_ text: String) {
        if insertsLiteralText {
            insertLiteralText(text)
        } else {
            insertText(text)
        }
    }
    private func runFunction() {
           guard let keyboardVC = findKeyboardViewController() else { return }
           keyboardVC.handleFunctionKey()
       }

    private func switchNumPadAction() {
        if let keyboardVC = findKeyboardViewController() {
            keyboardVC.switchToNumberPad()
        }
    }
    private func switchAlphabetPadAction() {
        if let keyboardVC = findKeyboardViewController() {
            keyboardVC.switchToAlphabetPad()
        }
    }
    private func switchHangulPadAction() {
        if let keyboardVC = findKeyboardViewController() {
            keyboardVC.switchToHangulPad()
        }
    }



    private func moveCursor(direction offset: Int) {
        guard let keyboardVC = findKeyboardViewController() else { return }
        keyboardVC.textDocumentProxy.adjustTextPosition(byCharacterOffset: offset)
        UIDevice.current.playInputClick()
        vibrateDevice()
        
    }
    
    private func findKeyboardViewController() -> KeyboardViewController? {
        var nextResponder: UIResponder? = self
        while let responder = nextResponder {
            if let keyboardVC = responder as? KeyboardViewController {
                return keyboardVC
            }
            nextResponder = responder.next
        }
        return nil
    }

    fileprivate func insertText(_ text: String) {
            guard !text.isEmpty else { return }
            var nextResponder: UIResponder? = self
            while let responder = nextResponder {
                if let inputViewController = responder as? KeyboardViewController {
                    inputViewController.processInput(text)
                    break
                }
                nextResponder = responder.next
            }
        }
        fileprivate func insertLiteralText(_ text: String) {
            guard !text.isEmpty else { return }
            var nextResponder: UIResponder? = self
            while let responder = nextResponder {
                if let inputViewController = responder as? KeyboardViewController {
                    inputViewController.processLiteralInput(text)
                    break
                }
                nextResponder = responder.next
            }
        }
        fileprivate func deleteText() {
            var nextResponder: UIResponder? = self
            while let responder = nextResponder {
                if let inputViewController = responder as? KeyboardViewController {
                    inputViewController.deleteBackward()
                    
                    break
                }
                nextResponder = responder.next
            }
        }

    fileprivate func insertSpace() {  // Updated to not require parameters
        var nextResponder: UIResponder? = self
        while let responder = nextResponder {
            if let inputViewController = responder as? KeyboardViewController {
                inputViewController.handleSpaceInput()
                break
            }
            nextResponder = responder.next
        }
    }
        fileprivate func deleteAll() {
            var nextResponder: UIResponder? = self
            while let responder = nextResponder {
                if let inputViewController = responder as? KeyboardViewController {
                    inputViewController.deleteAllText()
                    break
                }
                nextResponder = responder.next
            }
        }

        fileprivate func deleteWord() {
            var nextResponder: UIResponder? = self
            while let responder = nextResponder {
                if let inputViewController = responder as? KeyboardViewController {
                    inputViewController.deleteWord()
                    break
                }
                nextResponder = responder.next
            }
        }

        fileprivate func deleteLine() {
            var nextResponder: UIResponder? = self
            while let responder = nextResponder {
                if let inputViewController = responder as? KeyboardViewController {
                    inputViewController.deleteLine()
                    break
                }
                nextResponder = responder.next
            }
        }
    private func vibrateDevice() {
        let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
        }
}

import UIKit
protocol KeyboardViewControllerDelegate: AnyObject {
    func updateDecomposableState(isDecomposable: Bool)
    func requestDecomposableState() -> Bool
    func requestPreviousCharacter() -> Character?
    func requestJustPreviousCharacter() -> Character?
}

struct HangulCompositionStep {
    let snapshot: HangulMaker.Snapshot
    let visibleText: String
}

struct HangulCompositionSession {
    private(set) var visibleText = ""
    private(set) var steps: [HangulCompositionStep] = []

    var currentStep: HangulCompositionStep? {
        steps.last
    }

    var isEmpty: Bool {
        steps.isEmpty
    }

    mutating func reset() {
        visibleText = ""
        steps.removeAll()
    }

    mutating func recordStep(
        result: Int,
        insertedText: String,
        snapshot: HangulMaker.Snapshot
    ) {
        guard !insertedText.isEmpty else {
            return
        }

        if (result == 1 || result == 2), !visibleText.isEmpty {
            visibleText.removeLast()
        }

        visibleText.append(insertedText)
        steps.append(
            HangulCompositionStep(
                snapshot: snapshot,
                visibleText: visibleText
            )
        )
    }

    mutating func popLastStep() -> (current: HangulCompositionStep, previous: HangulCompositionStep?)? {
        guard let current = steps.popLast() else {
            return nil
        }

        visibleText = steps.last?.visibleText ?? ""
        return (current, steps.last)
    }
}

extension KeyboardViewController: KeyboardViewControllerDelegate {
    func updateDecomposableState(isDecomposable: Bool) {
            self.isDecomposable = isDecomposable
        }
    
    func requestDecomposableState() -> Bool {
        return isDecomposable
    }

    func requestPreviousCharacter() -> Character? {
        guard let documentContext = textDocumentProxy.documentContextBeforeInput, !documentContext.isEmpty else {
            return nil
        }
        // 커서가 시작 부분에 있을 때 예외 처리
        let endIndex = documentContext.endIndex
        guard endIndex > documentContext.startIndex else {
            return " "
        }
        
        let indexBeforeCursor = documentContext.index(before: endIndex)
        
        // 문서의 첫 번째 문자인지 확인
        guard indexBeforeCursor != documentContext.startIndex else {
            return nil // 첫 번째 문자일 경우 nil 반환
        }
        
        let realTextIndex = documentContext.index(before: indexBeforeCursor)
        return documentContext[realTextIndex]
    }
    func requestJustPreviousCharacter() -> Character? {
        guard let documentContext = textDocumentProxy.documentContextBeforeInput, !documentContext.isEmpty else {
            return nil
        }
        
        // 커서가 시작 부분에 있을 때 예외 처리
        let endIndex = documentContext.endIndex
        guard endIndex > documentContext.startIndex else {
            return " "
        }
        
        let indexBeforeCursor = documentContext.index(before: endIndex)
        
//        // 문서의 첫 번째 문자인지 확인
//        guard indexBeforeCursor != documentContext.startIndex else {
//            return nil // 첫 번째 문자일 경우 nil 반환
//        }

        return documentContext[indexBeforeCursor]
    }

}
class KeyboardViewController: UIInputViewController {
    var characterButtons: [KeyCap] = []
    var keyCaps: [KeyCap] = []
    var currentHangul = HangulMaker()
    private let hapticGenerator = UIImpactFeedbackGenerator(style: .light)
    private var deleteTimer: Timer?
    var lastDocumentContext: String?
    var isDecomposable: Bool = false  // 입력 시 자소 분리 가능 상태
    weak var delegate: KeyboardViewControllerDelegate?
    var lastCursorPosition: Int?
    var isNumberPad: Bool = false
    var isAlphabetPad: Bool = false
    var functionCount = 0
    var functionButton: KeyCap! // 펑션 버튼
    var usesHangulConsonantVowelSpacer = CustomKeySettings.default.usesHangulConsonantVowelSpacer
    private var hangulCompositionSession = HangulCompositionSession()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        functionButton = KeyCap(defaultCharacter: "⌥", keyType: .function)
                setupButtonAppearance(button: functionButton)
                view.addSubview(functionButton)
                isNumberPad = false
                isAlphabetPad = false
                configureKeyCaps()
                setupKeyboardLayout()
                hapticGenerator.prepare()
                currentHangul.delegate = self
                isFunctionMode = false// 초기값 설정 후 appearance 업데이트 호출
                        }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        configureKeyCaps()
        setupKeyboardLayout()
    }

    var isFunctionMode: Bool = false {
           didSet {
               updateFunctionButtonAppearance()
           }
       }

       func updateFunctionButtonAppearance() {
           if isFunctionMode {
               functionButton.backgroundColor = KeyboardAppearance.activeFunctionKey
           } else {
               functionButton.backgroundColor = KeyboardAppearance.systemKey
           }
       }

        @objc func functionButtonPressed() {
            isFunctionMode.toggle()
        }

    @objc func switchToNumberPad() {
        isNumberPad = true
        isAlphabetPad = false
        setupKeyboardLayout()
    }
    
    @objc func switchToAlphabetPad() {
        isNumberPad = false
        isAlphabetPad = true
        setupKeyboardLayout()
    }
    @objc func switchToHangulPad() {
        isNumberPad = false
        isAlphabetPad = false
        setupKeyboardLayout()
    }
    @objc func handleFunctionKey() {
            isFunctionMode = true
            functionCount = 0
            // 사용자에게 숫자를 입력하라는 지시를 줄 수 있는 방법을 추가할 수 있습니다.
        }

    private func saveCurrentCursorPosition() {
        let currentPosition = textDocumentProxy.documentContextBeforeInput?.count ?? 0
        lastCursorPosition = currentPosition
    }

         // 커서 위치 변경 확인
    private func hasCursorPositionChanged() -> Bool {
        let currentPosition = textDocumentProxy.documentContextBeforeInput?.count ?? 0
        return currentPosition != lastCursorPosition
    }
    
    override func textWillChange(_ textInput: UITextInput?) {
        super.textWillChange(textInput)
        // 입력이 화면에 나타나기 전에 필요한 사전 처리를 수행합니다.
        // 예: 입력 버퍼 초기화, 상태 업데이트 등
    }
    override func textDidChange(_ textInput: UITextInput?) {
            super.textDidChange(textInput)
        guard let proxy = textDocumentProxy as UITextDocumentProxy? else {
            return
        }            // 텍스트 입력 창에서의 현재 텍스트 상태 확인
            let documentContext = proxy.documentContextBeforeInput ?? ""
            let afterContext = proxy.documentContextAfterInput ?? ""

            // 입력창이 비어 있는지 확인
            if documentContext.isEmpty && afterContext.isEmpty {
                // HangulMaker의 afterDelete 메소드 호출
                resetComposingState()
            }
        checkAndCallAfterDelete()
        }

    private func checkAndCallAfterDelete() {
        guard let proxy = textDocumentProxy as UITextDocumentProxy? else {
            return
        }
        let currentContext = proxy.documentContextBeforeInput ?? ""

        // 커서가 이동하거나 키보드가 해제된 경우 함수를 호출
        if lastDocumentContext != currentContext {
            resetComposingState()
            isFunctionMode = false
        }

        lastDocumentContext = currentContext
    }

    func configureKeyCaps() {
        let customKeySettings = SharedKeyboardSettings.loadCustomKeySettings()
        usesHangulConsonantVowelSpacer = customKeySettings.usesHangulConsonantVowelSpacer
        keyCaps = [
                   KeyCap(
                    defaultCharacter: "ㄱ", slideUpCharacter: "ㄲ", slideDownCharacter: "ㅋ",
                          slideLeftCharacter: "ㅋ",
                          slideRightCharacter: "ㅋ",
                         slideUpRightCharacter: "ㄲ",
                         slideDownLeftCharacter: "ㅋ",
                          slideLeftRightCharacter: "ㅋ",
                          slideRightLeftCharacter: "ㅋ"
                         ),
                   KeyCap(defaultCharacter: "ㄴ",
                          slideUpCharacter: "ㄸ",
                          slideDownCharacter: "ㄷ",
                          slideLeftCharacter: "ㅌ",
                          slideRightCharacter: "ㅌ"),
                   KeyCap(defaultCharacter: "ㅢ",
                          slideUpCharacter: "ㅚ",
                          slideDownCharacter: "ㅟ",
                          slideLeftCharacter: "ㅝ",
                          slideRightCharacter: "ㅘ",
                         slideUpRightCharacter: "ㅝ"),
                   KeyCap(defaultCharacter: "⌫", keyType: .backspace),
                   KeyCap(defaultCharacter: "ㄹ",
                          slideUpCharacter: "^",
                          slideDownCharacter: "_",
                          slideLeftCharacter: "=", slideRightCharacter: "-"),
                   KeyCap(defaultCharacter: "ㅁ",
                          slideUpCharacter: "ㅃ",
                          slideDownCharacter: "ㅂ",
                          slideLeftCharacter: "ㅍ", slideRightCharacter: "ㅍ"),
                   KeyCap(defaultCharacter: "ㅣ",
                          slideUpCharacter: "ㅗ",
                          slideDownCharacter: "ㅜ",
                          slideLeftCharacter: "ㅓ", slideRightCharacter: "ㅏ",
                         slideUpRightCharacter: "ㅘ", slideDownLeftCharacter: "ㅝ"),
                   KeyCap(defaultCharacter: "!",
                          slideUpCharacter: "?",
                          slideDownCharacter: ";",
                          slideLeftCharacter: "~"),
                   KeyCap(defaultCharacter: "ㅅ", slideUpCharacter: "ㅆ", slideDownCharacter: "2",
                          slideLeftCharacter: "1", slideRightCharacter: "3"),
                   KeyCap(defaultCharacter: "ㅇ",
                          slideUpCharacter: "-",
                          slideDownCharacter: "5",
                          slideLeftCharacter: "4", slideRightCharacter: "6"),
                   KeyCap(defaultCharacter: "ㅡ",
                          slideUpCharacter: "ㅙ",
                          slideDownCharacter: "ㅞ",
                          slideLeftCharacter: "ㅔ", slideRightCharacter: "ㅐ",
                          slideUpRightCharacter: "ㅙ",
                          slideDownLeftCharacter: "ㅞ",
                         slideLeftRightCharacter: "ㅖ",
                         slideRightLeftCharacter: "ㅒ"),
                   makeCustomKey(from: customKeySettings.upper),
                   KeyCap(defaultCharacter: "ㅈ",
                          slideUpCharacter: "ㅉ",
                          slideDownCharacter: "~",
                          slideLeftCharacter: "ㅊ", slideRightCharacter: "ㅊ"),
                   KeyCap(defaultCharacter: "ㅎ",
                          slideUpCharacter: "0",
                          slideDownCharacter: "8",
                          slideLeftCharacter: "7", slideRightCharacter: "9"),
                   KeyCap(defaultCharacter: "",
                          slideUpCharacter: "ㅛ",
                          slideDownCharacter: "ㅠ",
                          slideLeftCharacter: "ㅕ",
                          slideRightCharacter: "ㅑ",
                          slideUpRightCharacter: "ㅛ",
                          slideDownLeftCharacter: "ㅠ",
                         slideLeftRightCharacter: "ㅖ",
                         slideRightLeftCharacter: "ㅒ"),
                   makeCustomKey(from: customKeySettings.lower)
               ]


        assignButtonTitles()
    }

    private func makeCustomKey(from settings: CustomKeySlotSettings) -> KeyCap {
        return KeyCap(
            defaultCharacter: settings.tap,
            slideUpCharacter: settings.up,
            slideDownCharacter: settings.down,
            slideLeftCharacter: settings.left,
            insertsLiteralText: true
        )
    }

    private func configureRowStack(_ rowStack: UIStackView) {
        rowStack.axis = .horizontal
        rowStack.distribution = .fill
        rowStack.alignment = .fill
        rowStack.spacing = KeyboardMetrics.keySpacing
        rowStack.layoutMargins = UIEdgeInsets(
            top: 0,
            left: KeyboardMetrics.outerInset,
            bottom: 0,
            right: KeyboardMetrics.outerInset
        )
        rowStack.isLayoutMarginsRelativeArrangement = true
    }

    private func applyWidthWeights(_ views: [UIView], weights: [CGFloat]) {
        guard views.count == weights.count,
              let baseIndex = weights.firstIndex(where: { $0 > 0 }) else {
            return
        }

        let baseView = views[baseIndex]
        let baseWeight = weights[baseIndex]

        for (index, view) in views.enumerated() where index != baseIndex {
            view.widthAnchor.constraint(
                equalTo: baseView.widthAnchor,
                multiplier: weights[index] / baseWeight
            ).isActive = true
        }
    }

    private func makeRowSpacer(identifier: String? = nil) -> UIView {
        let spacer = UIView()
        spacer.translatesAutoresizingMaskIntoConstraints = false
        spacer.isUserInteractionEnabled = false
        spacer.backgroundColor = .clear
        spacer.accessibilityIdentifier = identifier
        return spacer
    }

    private func matchAlphabetLastRowHeight(
        _ rowStacks: [UIStackView],
        in stackView: UIStackView
    ) {
        guard rowStacks.count == 4 else {
            return
        }

        stackView.distribution = .fill

        rowStacks[0].heightAnchor.constraint(equalTo: rowStacks[1].heightAnchor).isActive = true
        rowStacks[1].heightAnchor.constraint(equalTo: rowStacks[2].heightAnchor).isActive = true
        rowStacks[3].heightAnchor.constraint(
            equalTo: stackView.heightAnchor,
            multiplier: 0.2,
            constant: -(KeyboardMetrics.rowSpacing * 4 / 5)
        ).isActive = true
    }

    private func resetComposingState() {
        currentHangul.afterDelete()
        hangulCompositionSession.reset()
        delegate?.updateDecomposableState(isDecomposable: false)
        isDecomposable = false
    }

    private func recordHangulCompositionStep(result: Int) {
        hangulCompositionSession.recordStep(
            result: result,
            insertedText: currentHangul.textStorage,
            snapshot: currentHangul.snapshot()
        )
        isDecomposable = true
        delegate?.updateDecomposableState(isDecomposable: true)
    }

    private func applyHangulCompositionBackspace() -> Bool {
        guard let currentStep = hangulCompositionSession.currentStep else {
            return false
        }

        guard let documentContext = textDocumentProxy.documentContextBeforeInput,
              documentContext.hasSuffix(currentStep.visibleText) else {
            resetComposingState()
            return false
        }

        let poppedStep = hangulCompositionSession.popLastStep()
        let previousStep = poppedStep?.previous

        for _ in currentStep.visibleText {
            textDocumentProxy.deleteBackward()
        }

        if let previousText = previousStep?.visibleText, !previousText.isEmpty {
            textDocumentProxy.insertText(previousText)
        }

        if let snapshot = previousStep?.snapshot {
            currentHangul.restore(snapshot)
            isDecomposable = true
            delegate?.updateDecomposableState(isDecomposable: true)
        } else {
            currentHangul.afterDelete()
            isDecomposable = false
            delegate?.updateDecomposableState(isDecomposable: false)
        }

        return true
    }

    func setupKeyboardLayout() {
        // 기존 모든 뷰를 제거합니다
        view.subviews.forEach { $0.removeFromSuperview() }
        let stackView = KeyboardHitTestStackView()
        stackView.axis = .vertical
        stackView.distribution = .fillEqually
        stackView.alignment = .fill
        stackView.spacing = KeyboardMetrics.rowSpacing
        stackView.horizontalHitExpansion = KeyboardMetrics.keySpacing / 2
        stackView.verticalHitExpansion = KeyboardMetrics.rowSpacing / 2
        stackView.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = KeyboardAppearance.background
        view.addSubview(stackView)

        let keyboardHeight: CGFloat = 240
        view.heightAnchor.constraint(equalToConstant: keyboardHeight).isActive = true

        NSLayoutConstraint.activate([
            stackView.leftAnchor.constraint(equalTo: view.leftAnchor, constant: KeyboardMetrics.outerInset),
            stackView.rightAnchor.constraint(equalTo: view.rightAnchor, constant: -KeyboardMetrics.outerInset),
            stackView.topAnchor.constraint(equalTo: view.topAnchor, constant: KeyboardMetrics.outerInset),
            stackView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -KeyboardMetrics.outerInset)
        ])

        if isNumberPad {
            setupNumberPadLayout(stackView: stackView)
        } else if isAlphabetPad {
            setupAlphabetPadLayout(stackView: stackView)
        } else {
            setupHangulLayout(stackView: stackView)
        }
    }

    func setupAlphabetPadLayout(stackView: UIStackView) {
        let firstRowKeys: [(String, String?, String?)] = [
            ("q", "Q", "1"), ("w", "W", "2"), ("e", "E", "3"), ("r", "R", "4"), ("t", "T", "5"),
            ("y", "Y", "6"), ("u", "U", "7"), ("i", "I", "8"), ("o", "O", "9"), ("p", "P", "0")
        ]
        let secondRowKeys: [(String, String?, String?)] = [
            ("a", "A", nil), ("s", "S", nil), ("d", "D", nil), ("f", "F", nil), ("g", "G", nil),
            ("h", "H", nil), ("j", "J", nil), ("k", "K", nil), ("l", "L", nil)
        ]
        let thirdRowKeys: [(String, String?, String?)] = [
            ("z", "Z", nil), ("x", "X", nil), ("c", "C", nil), ("v", "V", nil),
            ("b", "B", nil), ("n", "N", nil), ("m", "M", nil)
        ]

        let numberOfRows = 4
        var rowStacks: [UIStackView] = []
        for row in 0..<numberOfRows {
            let rowStack = UIStackView()
            configureRowStack(rowStack)
            stackView.addArrangedSubview(rowStack)
            rowStacks.append(rowStack)

            if row == 0 {
                rowStack.topAnchor.constraint(equalTo: stackView.topAnchor, constant: 5).isActive = true // 위쪽 마진 추가
            }

            if row == numberOfRows - 1 {
                addLastRowButtons(to: rowStack, stackView: stackView)
                continue
            }

            var rowViews: [UIView] = []
            var rowWeights: [CGFloat] = []

            switch row {
            case 0:
                for (defaultChar, slideUpChar, slideDownChar) in firstRowKeys {
                    let button = KeyCap(
                        defaultCharacter: defaultChar,
                        slideUpCharacter: slideUpChar,
                        slideDownCharacter: slideDownChar
                    )
                    setupButtonAppearance(button: button)
                    rowStack.addArrangedSubview(button)
                    rowViews.append(button)
                    rowWeights.append(1)
                    button.heightAnchor.constraint(equalTo: rowStack.heightAnchor, multiplier: 0.9).isActive = true
                }
            case 1:
                let leadingSpacer = makeRowSpacer(identifier: "alphabet-row2-leading")
                rowStack.addArrangedSubview(leadingSpacer)
                rowViews.append(leadingSpacer)
                rowWeights.append(0.42)

                for (defaultChar, slideUpChar, slideDownChar) in secondRowKeys {
                    let button = KeyCap(
                        defaultCharacter: defaultChar,
                        slideUpCharacter: slideUpChar,
                        slideDownCharacter: slideDownChar
                    )
                    setupButtonAppearance(button: button)
                    rowStack.addArrangedSubview(button)
                    rowViews.append(button)
                    rowWeights.append(1)
                    button.heightAnchor.constraint(equalTo: rowStack.heightAnchor, multiplier: 0.9).isActive = true
                }

                let trailingSpacer = makeRowSpacer(identifier: "alphabet-row2-trailing")
                rowStack.addArrangedSubview(trailingSpacer)
                rowViews.append(trailingSpacer)
                rowWeights.append(0.42)
            case 2:
                let leadingSpacer = makeRowSpacer(identifier: "alphabet-row3-leading")
                rowStack.addArrangedSubview(leadingSpacer)
                rowViews.append(leadingSpacer)
                rowWeights.append(1.26)

                for (defaultChar, slideUpChar, slideDownChar) in thirdRowKeys {
                    let button = KeyCap(
                        defaultCharacter: defaultChar,
                        slideUpCharacter: slideUpChar,
                        slideDownCharacter: slideDownChar
                    )
                    setupButtonAppearance(button: button)
                    rowStack.addArrangedSubview(button)
                    rowViews.append(button)
                    rowWeights.append(1)
                    button.heightAnchor.constraint(equalTo: rowStack.heightAnchor, multiplier: 0.9).isActive = true
                }

                let backspaceButton = KeyCap(defaultCharacter: "⌫", keyType: .backspace)
                setupButtonAppearance(button: backspaceButton)
                rowStack.addArrangedSubview(backspaceButton)
                rowViews.append(backspaceButton)
                rowWeights.append(1.42)
                backspaceButton.heightAnchor.constraint(equalTo: rowStack.heightAnchor, multiplier: 0.9).isActive = true
            default:
                break
            }

            applyWidthWeights(rowViews, weights: rowWeights)
        }

        matchAlphabetLastRowHeight(rowStacks, in: stackView)
    }

    func setupNumberPadLayout(stackView: UIStackView) {
        let numberKeys: [[(String, String?, String?, String?, String?)]] = [
                [("1", "!", nil, "₩", "~"), ("2", "@", nil, nil, nil), ("3", "#", nil, nil, nil), ("⌫", nil, nil, nil, nil)], // 1행 4열 백스페이스 키
                [("4", "$", nil, "\\", "|"), ("5", "%", ".", ",", "."), ("6", "^", nil, "[", "]"), ("=", "*", "%", "-", "+")], // 2행 4열 특수문자 키
                [("7", "&", nil, "<", ">"), ("8", "*", nil, "'", "\""), ("9", "?", "/", ";", ":"), ("(", nil, nil, "[", "]")], // 3행 4열 특수문자 키
                [("[", "]", ";", "{", "}"), ("0", "-", "_", "(", ")"), ("=", "+", "-", "*", nil), ("[", "]", "\\", "{", "}")], // 4행 특수문자 키
            ]

        let numberOfRows = numberKeys.count
        
        for (_, rowKeys) in numberKeys.enumerated() {
            let rowStack = UIStackView()
            configureRowStack(rowStack)
            stackView.addArrangedSubview(rowStack)

            var rowViews: [UIView] = []
            for key in rowKeys {
                let keyType: KeyCap.KeyType = key.0 == "⌫" ? .backspace : .character
                let button = KeyCap(
                    defaultCharacter: key.0,
                    slideUpCharacter: key.1,
                    slideDownCharacter: key.2,
                    slideLeftCharacter: key.3,
                    slideRightCharacter: key.4,
                    keyType: keyType
                )
                setupButtonAppearance(button: button)
                rowStack.addArrangedSubview(button)
                rowViews.append(button)

                button.heightAnchor.constraint(equalTo: rowStack.heightAnchor, multiplier: 0.92).isActive = true
            }
            applyWidthWeights(rowViews, weights: [1, 1, 1, 0.8])
        }

        let lastRowStack = UIStackView()
        configureRowStack(lastRowStack)
        stackView.addArrangedSubview(lastRowStack)

        addLastRowButtons(to: lastRowStack, stackView: stackView)
    }



    func setupHangulLayout(stackView: UIStackView) {
        let numberOfRows = 5
        let numberOfButtonsPerRow = 4
        let rowWeights = usesHangulConsonantVowelSpacer
            ? [1, 1, KeyboardMetrics.hangulConsonantVowelSpacerWeight, 1, 0.8]
            : [1, 1, 1, 0.8]

        for row in 0..<numberOfRows {
            let rowStack = UIStackView()
            configureRowStack(rowStack)
            stackView.addArrangedSubview(rowStack)

            if row == 4 {
                addLastRowButtons(to: rowStack, stackView: stackView)
            } else {
                var rowViews: [UIView] = []
                for col in 0..<numberOfButtonsPerRow {
                    if usesHangulConsonantVowelSpacer && col == 2 {
                        let spacer = makeRowSpacer(identifier: "hangul-row-\(row)-gap")
                        rowStack.addArrangedSubview(spacer)
                        rowViews.append(spacer)
                    }

                    let button = keyCaps[(row * numberOfButtonsPerRow + col) % keyCaps.count]
                    setupButtonAppearance(button: button)
                    rowStack.addArrangedSubview(button)
                    rowViews.append(button)

                    button.heightAnchor.constraint(equalTo: rowStack.heightAnchor, multiplier: 0.92).isActive = true
                }
                applyWidthWeights(rowViews, weights: rowWeights)
            }
        }
    }

    func addLastRowButtons(to rowStack: UIStackView, stackView: UIStackView) {
        // The last row is already attached by the caller.
        rowStack.distribution = .fill
        var rowViews: [UIView] = []
        var rowWeights: [CGFloat] = []
        
        for col in 0..<5 {
            if col == 0 {
                let numberPadButton = KeyCap(defaultCharacter: "#", keyType: .switchKeyPad)
                numberPadButton.setTitle("⌘", for: .normal)
                                          
                setupButtonAppearance(button: numberPadButton)
                rowStack.addArrangedSubview(numberPadButton)
                numberPadButton.backgroundColor = KeyboardAppearance.systemKey
                rowViews.append(numberPadButton)
                rowWeights.append(needsInputModeSwitchKey ? 0.95 : 1.1)
                continue
            } else if col == 1 {
                if needsInputModeSwitchKey {
                    let nextKeyboardButton = makeNextKeyboardButton()
                    rowStack.addArrangedSubview(nextKeyboardButton)
                    rowViews.append(nextKeyboardButton)
                    rowWeights.append(0.75)
                }
                continue
            } else if col == 2 {
                let spaceButton = KeyCap(defaultCharacter: " ", keyType: .space)
                spaceButton.setTitle("space", for: .normal)
                rowStack.addArrangedSubview(spaceButton)
                spaceButton.backgroundColor = KeyboardAppearance.characterKey
                spaceButton.layer.cornerRadius = KeyboardMetrics.keyCornerRadius
                spaceButton.setTitleColor(KeyboardAppearance.primaryText, for: .normal)
                spaceButton.setTitleColor(KeyboardAppearance.primaryText, for: .highlighted)
                spaceButton.titleLabel?.font = .systemFont(ofSize: 16)
                spaceButton.layer.shadowColor = UIColor.black.cgColor
                spaceButton.layer.shadowOffset = KeyboardMetrics.keyShadowOffset
                spaceButton.layer.shadowOpacity = KeyboardMetrics.keyShadowOpacity
                spaceButton.layer.shadowRadius = KeyboardMetrics.keyShadowRadius
                rowViews.append(spaceButton)
                rowWeights.append(needsInputModeSwitchKey ? 4.8 : 5.7)
                continue
            } else if col == 3 {
                    functionButton.removeTarget(self, action: #selector(handleFunctionKey), for: .touchUpInside)
                    functionButton.addTarget(self, action: #selector(handleFunctionKey), for: .touchUpInside)
                    setupButtonAppearance(button: functionButton)
                    rowStack.addArrangedSubview(functionButton)
                    updateFunctionButtonAppearance()
                    rowViews.append(functionButton)
                    rowWeights.append(0.75)
                    continue
            }else if col == 4 {
                let returnButton = KeyCap(defaultCharacter: "\n", keyType: .custom(handleReturn))
                returnButton.setTitle("return", for: .normal)
                returnButton.backgroundColor = KeyboardAppearance.systemKey
                returnButton.layer.cornerRadius = KeyboardMetrics.keyCornerRadius
                returnButton.titleLabel?.font = .systemFont(ofSize: 15)
                returnButton.setTitleColor(KeyboardAppearance.primaryText, for: .normal)
                returnButton.setTitleColor(KeyboardAppearance.primaryText, for: .highlighted)
                returnButton.layer.shadowColor = UIColor.black.cgColor
                returnButton.layer.shadowOffset = KeyboardMetrics.keyShadowOffset
                returnButton.layer.shadowOpacity = KeyboardMetrics.keyShadowOpacity
                returnButton.layer.shadowRadius = KeyboardMetrics.keyShadowRadius
                rowStack.addArrangedSubview(returnButton)
                rowViews.append(returnButton)
                rowWeights.append(2.2)
                continue
            }
            
            let button = KeyCap(defaultCharacter: "")
            setupButtonAppearance(button: button)
            rowStack.addArrangedSubview(button)
            rowViews.append(button)
            rowWeights.append(1)
        }

        applyWidthWeights(rowViews, weights: rowWeights)
    }

    private func makeNextKeyboardButton() -> UIButton {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle("🌐", for: .normal)
        button.setTitleColor(KeyboardAppearance.primaryText, for: .normal)
        button.backgroundColor = KeyboardAppearance.systemKey
        button.layer.cornerRadius = KeyboardMetrics.keyCornerRadius
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOffset = KeyboardMetrics.keyShadowOffset
        button.layer.shadowOpacity = KeyboardMetrics.keyShadowOpacity
        button.layer.shadowRadius = KeyboardMetrics.keyShadowRadius
        button.titleLabel?.font = .systemFont(ofSize: 18)
        button.accessibilityLabel = "다음 키보드"
        button.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        return button
    }

    func setupButtonAppearance(button: KeyCap) {
        switch button.keyType {
        case .backspace, .switchKeyPad, .function, .custom(_):
            button.backgroundColor = KeyboardAppearance.systemKey
        case .character, .space:
            button.backgroundColor = KeyboardAppearance.characterKey
        }
            
        button.layer.cornerRadius = KeyboardMetrics.keyCornerRadius
        button.setTitleColor(KeyboardAppearance.primaryText, for: .normal)
        button.setTitleColor(KeyboardAppearance.primaryText, for: .highlighted)
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOffset = KeyboardMetrics.keyShadowOffset
        button.layer.shadowOpacity = KeyboardMetrics.keyShadowOpacity
        button.layer.shadowRadius = KeyboardMetrics.keyShadowRadius
        button.titleLabel?.font = UIFont.systemFont(ofSize: 16)
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = 0.35
        button.titleLabel?.lineBreakMode = .byClipping
    }

    
    @objc func handleReturn() {
        resetComposingState()
        textDocumentProxy.insertText("\n")
        saveCurrentCursorPosition()
    }

    @objc func handleSpaceInput() {
        resetComposingState()
        textDocumentProxy.insertText(" ")
        saveCurrentCursorPosition()
    }

    func assignButtonTitles() {
        for (index, button) in characterButtons.enumerated() {
            if index < keyCaps.count {
                let keyCap = keyCaps[index]
                button.defaultCharacter = keyCap.defaultCharacter
                button.setTitle(keyCap.defaultCharacter, for: .normal)
                button.slideUpCharacter = keyCap.slideUpCharacter
                button.slideDownCharacter = keyCap.slideDownCharacter
                button.slideLeftCharacter = keyCap.slideLeftCharacter
                button.slideRightCharacter = keyCap.slideRightCharacter
                button.slideUpRightCharacter = keyCap.slideUpRightCharacter
                button.slideDownLeftCharacter = keyCap.slideDownLeftCharacter
                button.slideLeftRightCharacter = keyCap.slideLeftRightCharacter
                button.slideRightLeftCharacter = keyCap.slideRightLeftCharacter
                button.insertsLiteralText = keyCap.insertsLiteralText
                button.keyType = keyCap.keyType
            }
        }
    }

    func processInput(_ input: String) {
        print("Processing input: \(input)") // Log input

        if isFunctionMode {
            if let number = Int(input) {
                functionCount = functionCount * 10 + number
                print("Function count updated: \(functionCount)")
                return
            } else {
                isFunctionMode = false
                if functionCount > 0 {
                    for _ in 0..<functionCount {
                        textDocumentProxy.insertText(input)
                    }
                    functionCount = 0
                    print("Inserted \(input) \(functionCount) times")
                }
                return
            }
        }

        _ = lastCursorPosition ?? -1
        if hasCursorPositionChanged() && delegate?.requestDecomposableState() != true && isDecomposable != true {
            resetComposingState()
            print("Cursor position changed, updated decomposable state")
        }

        let trackedCharacter = input.count == 1 ? input.first : nil
        var trackedCommitResult: Int?

        for character in input {
            print("Committing character: \(character)") // Log each character
            let result = currentHangul.commit(character)
            if trackedCharacter == character {
                trackedCommitResult = result
            }
            if result == 1 || result == 2 {
                textDocumentProxy.deleteBackward()
                print("Deleted one character due to commit result \(result)")
            }
        }

        if currentHangul.textStorage != "" && !input.isEmpty && !input.contains(" ") {
            let result = currentHangul.textStorage
            textDocumentProxy.insertText(result)
            print("Inserted text from textStorage: \(result)")
        }

        if input.contains(" ") {
            textDocumentProxy.insertText(" ")
            print("Inserted space character")
        }

        if let character = trackedCharacter,
           let trackedCommitResult,
           currentHangul.isHangulJamo(character),
           !input.contains(" "),
           !currentHangul.textStorage.isEmpty {
            recordHangulCompositionStep(result: trackedCommitResult)
        } else {
            hangulCompositionSession.reset()
            if trackedCharacter?.isWhitespace != true {
                isDecomposable = false
                delegate?.updateDecomposableState(isDecomposable: false)
            }
        }

        saveCurrentCursorPosition()
    }

    func processLiteralInput(_ input: String) {
        guard !input.isEmpty else { return }

        if isFunctionMode {
            if let number = Int(input) {
                functionCount = functionCount * 10 + number
                return
            } else {
                isFunctionMode = false
                if functionCount > 0 {
                    resetComposingState()
                    for _ in 0..<functionCount {
                        textDocumentProxy.insertText(input)
                    }
                    functionCount = 0
                    saveCurrentCursorPosition()
                }
                return
            }
        }

        resetComposingState()
        textDocumentProxy.insertText(input)
        saveCurrentCursorPosition()
    }


    func deleteBackward() {
        if applyHangulCompositionBackspace() {
            saveCurrentCursorPosition()
            return
        }

        let prevState = currentHangul.state
        
        currentHangul.delete()
        
        if prevState == 0 {
            textDocumentProxy.deleteBackward()
        } else if prevState == 1 {
            if currentHangul.state == 0 {
                textDocumentProxy.deleteBackward()
            } else if currentHangul.state == 2{
                textDocumentProxy.deleteBackward()
                textDocumentProxy.deleteBackward()
                textDocumentProxy.insertText(currentHangul.textStorage)
            }
            else if currentHangul.state == 3 {
                textDocumentProxy.deleteBackward()
                textDocumentProxy.deleteBackward()
                textDocumentProxy.insertText(currentHangul.textStorage)
            }
            else {
                textDocumentProxy.insertText(currentHangul.textStorage)
            }
        } else if prevState == 2 {
            if currentHangul.state == 1 {
                textDocumentProxy.deleteBackward()
                textDocumentProxy.insertText(currentHangul.textStorage)
            } else if currentHangul.state == 3{
                textDocumentProxy.deleteBackward()
                textDocumentProxy.deleteBackward()
                textDocumentProxy.insertText(currentHangul.textStorage)
                currentHangul.state = 3
                
            } else {
                textDocumentProxy.insertText(currentHangul.textStorage)
            }
        } else if prevState == 3 {
            if currentHangul.state == 2 {
                textDocumentProxy.deleteBackward()
                textDocumentProxy.insertText(currentHangul.textStorage)
            } else if currentHangul.state == 3 {
                textDocumentProxy.deleteBackward()
                textDocumentProxy.insertText(currentHangul.textStorage)
            } else {
                textDocumentProxy.insertText(currentHangul.textStorage)
            }
        }
        saveCurrentCursorPosition()
    }
    func deleteAllText() {
        resetComposingState()
        if let documentContext = textDocumentProxy.documentContextBeforeInput {
            for _ in documentContext {
                textDocumentProxy.deleteBackward()
            }
        }
    }
    func deleteWord() {
        guard let documentContext = textDocumentProxy.documentContextBeforeInput, !documentContext.isEmpty else {
            return
        }

        // 연속된 같은 특수문자 포함하여 한글 자음, 모음, 숫자, 영문을 구분하는 정규 표현식
        let pattern = "[가-힣]+|[ㄱ-ㅎ]+|[ㅏ-ㅣ]+|\\d+|[A-Za-z]+|((\\p{Punct})\\2*)"
        let regex = try! NSRegularExpression(pattern: pattern, options: [])

        let results = regex.matches(in: documentContext, options: [], range: NSRange(documentContext.startIndex..., in: documentContext))

        if let lastResult = results.last, let range = Range(lastResult.range, in: documentContext) {
            let wordToDelete = documentContext[range]
            deleteCharacters(count: wordToDelete.count)
        } else {
            // 매칭 결과가 없을 경우 가장 마지막 문자 삭제
            deleteCharacters(count: 1)
        }

        // 공백 또는 줄바꿈 문자가 마지막에 있을 경우 추가로 삭제 처리
        if documentContext.hasSuffix(" ") || documentContext.hasSuffix("\n") {
            deleteCharacters(count: 1)
        }

    }

    private func deleteCharacters(count: Int) {
        resetComposingState()
        for _ in 0..<count {
            textDocumentProxy.deleteBackward()
        }
    }

    
        func deleteLine() {
            resetComposingState()
            if let documentContext = textDocumentProxy.documentContextBeforeInput {
                let lines = documentContext.split(separator: "\n")
                if let lastLine = lines.last {
                    for _ in lastLine {
                        textDocumentProxy.deleteBackward()
                    }
                }

            }
        }

}

import Foundation

class HangulMaker {
    struct Snapshot {
        let cho: Character
        let jun: Character
        let jon: Character
        let jonFlag: Character
        let doubleJonFlag: Character
        let junFlag: Character
        let state: Int
        let textStorage: String
    }

    private var cho: Character = "\u{0000}"
    private var jun: Character = "\u{0000}"
    private var jon: Character = "\u{0000}"
    private var jonFlag: Character = "\u{0000}"
    private var doubleJonFlag: Character = "\u{0000}"
    var junFlag: Character = "\u{0000}"
    var textDocumentProxy: UITextInput?
    private let chos: [Int] = [0x3131, 0x3132, 0x3134, 0x3137, 0x3138, 0x3139, 0x3141, 0x3142, 0x3143, 0x3145, 0x3146, 0x3147, 0x3148, 0x3149, 0x314a, 0x314b, 0x314c, 0x314d, 0x314e]
    private let juns: [Int] = [0x314f, 0x3150, 0x3151, 0x3152, 0x3153, 0x3154, 0x3155, 0x3156, 0x3157, 0x3158, 0x3159, 0x315a, 0x315b, 0x315c, 0x315d, 0x315e, 0x315f, 0x3160, 0x3161, 0x3162, 0x3163]
    private let jons: [Int] = [0x0000, 0x3131, 0x3132, 0x3133, 0x3134, 0x3135, 0x3136, 0x3137, 0x3139, 0x313a, 0x313b, 0x313c, 0x313d, 0x313e, 0x313f, 0x3140, 0x3141, 0x3142, 0x3144, 0x3145, 0x3146, 0x3147, 0x3148, 0x314a, 0x314b, 0x314c, 0x314d, 0x314e]
    
    weak var delegate: KeyboardViewControllerDelegate?

    func getPrevText() -> Character {
            guard let delegate = delegate else { return "\u{0000}"}
            let isDecomposable = delegate.requestDecomposableState()
            let previousCharacter = delegate.requestPreviousCharacter()
        _ = delegate.requestJustPreviousCharacter()
            if let character = previousCharacter {
                return character
            }else{ return "\u{0000}"}
            
        }
    
    func updateDecomposableState(newState: Bool) {
            delegate?.updateDecomposableState(isDecomposable: newState)
        }
    func requestDecomposable() -> Bool {
        guard let delegate = delegate else { return true}
        let isDecomposable = delegate.requestDecomposableState()
        return isDecomposable
    }
    func decomposeKoreanCharacter(_ character: Character) -> (cho: String, jung: String, jong: String) {
        let hangulSyllables = "가".unicodeScalars.first!.value..."\u{D7A3}".unicodeScalars.first!.value
        let initialConsonants = ["ㄱ", "ㄲ", "ㄴ", "ㄷ", "ㄸ", "ㄹ", "ㅁ", "ㅂ", "ㅃ", "ㅅ", "ㅆ", "ㅇ", "ㅈ", "ㅉ", "ㅊ", "ㅋ", "ㅌ", "ㅍ", "ㅎ"]
        let medialVowels = ["ㅏ", "ㅐ", "ㅑ", "ㅒ", "ㅓ", "ㅔ", "ㅕ", "ㅖ", "ㅗ", "ㅘ", "ㅙ", "ㅚ", "ㅛ", "ㅜ", "ㅝ", "ㅞ", "ㅟ", "ㅠ", "ㅡ", "ㅢ", "ㅣ"]
        let finalConsonants = ["", "ㄱ", "ㄲ", "ㄳ", "ㄴ", "ㄵ", "ㄶ", "ㄷ", "ㄹ", "ㄺ", "ㄻ", "ㄼ", "ㄽ", "ㄾ", "ㄿ", "ㅀ", "ㅁ", "ㅂ", "ㅄ", "ㅅ", "ㅆ", "ㅇ", "ㅈ", "ㅊ", "ㅋ", "ㅌ", "ㅍ", "ㅎ"]

        guard let scalarValue = character.unicodeScalars.first?.value, hangulSyllables.contains(scalarValue) else {
            return ("", "", "")
        }

        let base = scalarValue - 0xAC00
        let choIndex = Int(base / 588)
        let jungIndex = Int((base % 588) / 28)
        let jongIndex = Int(base % 28)

        return (initialConsonants[choIndex], medialVowels[jungIndex], finalConsonants[jongIndex])
    }
    /**
     * 0:""
     * 1: 모음 입력상태
     * 2: 모음 + 자음 입력상태
     * 3: 모음 + 자음 + 모음입력상태(초 중 종성)
     * 초성과 종성에 들어갈 수 있는 문자가 다르기 때문에 필요에 맞게 수정이 필요함.(chos != jons)
     */
    fileprivate var state = 0
    var textStorage: String = ""
    func afterDelete() {
        setStateZero()
        textStorage = String("")
        clear()
        state = 0
    }
    func clear() {
        cho = "\u{0000}"
        jun = "\u{0000}"
        jon = "\u{0000}"
        jonFlag = "\u{0000}"
        doubleJonFlag = "\u{0000}"
        junFlag = "\u{0000}"
    }

    func snapshot() -> Snapshot {
        Snapshot(
            cho: cho,
            jun: jun,
            jon: jon,
            jonFlag: jonFlag,
            doubleJonFlag: doubleJonFlag,
            junFlag: junFlag,
            state: state,
            textStorage: textStorage
        )
    }

    func restore(_ snapshot: Snapshot) {
        cho = snapshot.cho
        jun = snapshot.jun
        jon = snapshot.jon
        jonFlag = snapshot.jonFlag
        doubleJonFlag = snapshot.doubleJonFlag
        junFlag = snapshot.junFlag
        state = snapshot.state
        textStorage = snapshot.textStorage
    }

    func isHangulJamo(_ character: Character) -> Bool {
        let scalarValue = Int(character.unicodeScalars.first!.value)
        return chos.contains(scalarValue) || juns.contains(scalarValue) || jons.contains(scalarValue)
    }

    func makeHan() -> Character {
        if state == 0 {
            return "\u{0000}"
        }
        if state == 1 {
            return cho
        }
        let choIndex = chos.firstIndex(of: Int(cho.unicodeScalars.first!.value)) ?? -1
        let junIndex = juns.firstIndex(of: Int(jun.unicodeScalars.first!.value)) ?? -1
        let jonIndex = jons.firstIndex(of: Int(jon.unicodeScalars.first!.value)) ?? -1

        let makeResult = 0xAC00 + 28 * 21 * choIndex + 28 * junIndex + jonIndex
        return Character(UnicodeScalar(makeResult)!)
    }

    open func commit(_ c: Character) -> Int {
        let cInt = Int(c.unicodeScalars.first!.value)
        print("Committing character: \(c) with unicode: \(cInt) in state: \(state)")
        
        if !chos.contains(cInt) && !juns.contains(cInt) && !jons.contains(cInt) {
            setStateZero()
            textStorage = String(c)
            clear()
            state = 0
            print("Non-Hangul character committed: \(c). State reset to 0. TextStorage: \(textStorage)")
            return 0
        }
        
        switch state {
        case 0:
            if juns.contains(cInt) { //ㅏ
                setStateZero()
                textStorage = String(c)
                clear()
                print("State 0, vowel: \(c). TextStorage: \(textStorage)")
            } else { // ㅂ
                state = 1
                cho = c
                textStorage = String(cho)
                print("State 0, consonant: \(c). Moving to state 1. TextStorage: \(textStorage)")
            }
        case 1: // ㅂ
            if chos.contains(cInt) { // ㅂㅂ
                setStateZero()
                textStorage = String(c)
                clear()
                cho = c
                print("State 1, double consonant: \(c). Resetting state. TextStorage: \(textStorage)")
            } else { // 바
                state = 2
                jun = c
                textStorage = String(makeHan())
                print("State 1, forming syllable with vowel: \(c). Moving to state 2. TextStorage: \(textStorage)")
                return 1 // 앞의 텍스트 지우기
            }
        case 2: //바
            if jons.contains(cInt) {
                jon = c
                textStorage = String(makeHan())
                state = 3
                print("State 2, final consonant: \(c). Moving to state 3. TextStorage: \(textStorage)")
                return 1
            } else { //바ㅏ
                setStateZero()
                textStorage = String(c)
                clear()
                state = 0
                print("State 2, vowel after syllable: \(c). Resetting state. TextStorage: \(textStorage)")
                if chos.contains(cInt) {
                    state = 1
                    cho = c
                    print("State 2, new consonant after reset: \(c). Moving to state 1. TextStorage: \(textStorage)")
                }
            }
        case 3: //받
            if jons.contains(cInt) {
                if doubleJonEnable(c) { // 밟
                    textStorage = String(makeHan())
                    print("State 3, double final consonant: \(c). TextStorage: \(textStorage)")
                    return 1
                } else { //발ㄹ
                    setStateZero()
                    textStorage = String(c)
                    clear()
                    state = 1
                    cho = c
                    textStorage = String(cho)
                    print("State 3, invalid double consonant: \(c). Resetting state. TextStorage: \(textStorage)")
                }
            } else if chos.contains(cInt) {
                setStateZero()
                textStorage = String(c)
                clear()
                state = 1
                cho = c
                textStorage = String(cho)
                print("State 3, new consonant: \(c). Resetting state. TextStorage: \(textStorage)")
            } else {
                var temp: Character = "\u{0000}"
                if doubleJonFlag == "\u{0000}" {
                    temp = jon
                    jon = "\u{0000}"
                    setStateZero()
                    print("State 3, single final consonant: \(temp). Resetting state. TextStorage: \(textStorage)")
                } else {
                    temp = doubleJonFlag
                    jon = jonFlag
                    setStateZero()
                    print("State 3, double final consonant flag: \(temp). Resetting state. TextStorage: \(textStorage)")
                }
                state = 2
                clear()
                cho = temp
                jun = c
                textStorage = removeFirstHangulSyllable(textStorage)
                textStorage.append(String(makeHan()))
                print("State 3, appended Hangul syllable: \(makeHan()). TextStorage: \(textStorage)")
                return 2
            }
        default:
            break
        }
        print("Commit finished with state: \(state). TextStorage: \(textStorage)")
        return 0
    }


    func removeFirstHangulSyllable(_ string: String) -> String {
        if string.isEmpty {
            return string
        }
        
        var index = string.startIndex
        let firstSyllable = string[index]
        
        if firstSyllable.unicodeScalars.first?.value ?? 0 >= 0xAC00 && firstSyllable.unicodeScalars.first?.value ?? 0 <= 0xD7A3 {
            index = string.index(after: index)
        } else {
            while index < string.endIndex &&
                  ((string[index].unicodeScalars.first?.value ?? 0 < 0xAC00) ||
                   (string[index].unicodeScalars.first?.value ?? 0 > 0xD7A3)) {
                index = string.index(after: index)
            }
        }
        
        // Check if the index is at the end of the string
        if index == string.endIndex {
            return ""
        }
        
        return String(string[index...])
    }


    func commitSpace() {
        setStateZero()
        textStorage.append(" ")
    }

    open func setStateZero() {
        if state == 0 {
            return
        }
        if state == 1 {
            state = 1
            return
        }
        textStorage.append(String(makeHan()))
        state = 0
        clear()
    }
    open func removeFinalConsonant(hangul: Character) -> Character {
        let unicode = hangul.unicodeScalars.first!.value
        let base: UInt32 = 0xAC00
        let choIndex = (unicode - base) / (21 * 28)
        let junIndex = ((unicode - base) % (21 * 28)) / 28
        let result = base + choIndex * 21 * 28 + junIndex * 28
        return Character(UnicodeScalar(result)!)
    }
    func isDoubleJong(_ jong: Character) -> Bool {
        // 이중 종성 리스트
        let doubleJongs: [Character] = ["ㄳ", "ㄵ", "ㄶ", "ㄺ", "ㄻ", "ㄼ", "ㄽ", "ㄾ", "ㄿ", "ㅀ", "ㅄ"]
        return doubleJongs.contains(jong)
    }
    func splitDoubleJong(_ jong: Character) -> (first: Character, second: Character)? {
        switch jong {
        case "ㄳ": return ("ㄱ", "ㅅ")
        case "ㄵ": return ("ㄴ", "ㅈ")
        case "ㄶ": return ("ㄴ", "ㅎ")
        case "ㄺ": return ("ㄹ", "ㄱ")
        case "ㄻ": return ("ㄹ", "ㅁ")
        case "ㄼ": return ("ㄹ", "ㅂ")
        case "ㄽ": return ("ㄹ", "ㅅ")
        case "ㄾ": return ("ㄹ", "ㅌ")
        case "ㄿ": return ("ㄹ", "ㅍ")
        case "ㅀ": return ("ㄹ", "ㅎ")
        case "ㅄ": return ("ㅂ", "ㅅ")
        default: return nil
        }
    }
    func isHangulSyllable(_ character: Character) -> Bool {
        let unicode = character.unicodeScalars.first!.value
        return (unicode >= 0xAC00 && unicode <= 0xD7A3)
    }

    open func delete() {
        let isDecomposable = delegate?.requestDecomposableState()
        let prevText = getPrevText()
        let (prevCho, prevJung, prevJong): (String, String, String?) = decomposeKoreanCharacter(prevText)
        let justPrevText = delegate?.requestJustPreviousCharacter()
        let (_, _, _): (String, String, String?) = decomposeKoreanCharacter(justPrevText ?? "\u{0000}")

            switch state {
            case 0:
                if !textStorage.isEmpty {
                    textStorage.removeLast()
                }
                
            case 1:
               
                var temp : Character = "\u{0000}"
                
                if isDecomposable == true && prevText != "\n" && prevText != " " && isHangulSyllable(prevText){
                    if ((prevJong?.isEmpty) != nil) && jons.contains(Int(cho.unicodeScalars.first!.value)) || chos.contains(Int(cho.unicodeScalars.first!.value)){
                        if let prevJong = prevJong, !prevJong.isEmpty {
                            jon = Character(prevJong)
                        } else {
                            // prevJong이 nil이거나 빈 문자열인 경우를 처리합니다.
                            // 예를 들어, jon에 기본값을 설정하거나 오류를 반환할 수 있습니다.
                            jon = Character("\u{0000}")
                        }
                        cho = Character(prevCho)
                        jun = Character(prevJung)
                        state = 3
                        textStorage = String(makeHan())
                        doubleJonFlag = "\u{0000}"
                    } else {
                        if jons.contains(Int(cho.unicodeScalars.first!.value)) != true {
                            cho = Character(prevCho)
                            jun = Character(prevJung)
                            state = 2
                            textStorage = String(makeHan())
                            break
                        }
                            state = 3
                            temp = cho
                            cho = Character(prevCho)
                            jun = Character(prevJung)
                        jon = prevJong?.isEmpty == false ? Character(prevJong!) : "\u{0000}"
                            textStorage = String(makeHan())
                        }
//                    }
                }else{
                    cho = "\u{0000}"
                    state = 0
                    textStorage = ""
                }
            case 2:
                let prevText = getPrevText()
                var temp : Character = "\u{0000}"
                let (prevCho, prevJung, prevJong): (String, String, String) = decomposeKoreanCharacter(prevText)

                

                if junFlag != "\u{0000}" {
                    jun = junFlag
                    junFlag = "\u{0000}"
                    state = 2
                    textStorage = String(makeHan())
                } else if isDecomposable == true && prevText != "\n" && prevText != " " && isHangulSyllable(prevText) {
                    if prevJong.isEmpty {
                        let choUnicode = Int(cho.unicodeScalars.first!.value)
                        if jons.contains(choUnicode){
                            temp = jon
                            jon = cho
                            cho = Character(prevCho)
                            jun = Character(prevJung)
                            state = 3
                            textStorage = String(makeHan())
                            break
                        } else {
                            state = 1
                            jun = "\u{0000}"
                            textStorage = String(cho)
                            break
                        }
                    } else {
                        jon = Character(prevJong)
                        if doubleJonEnable(cho) == true {
                            state = 3
                            cho = Character(prevCho)
                            jun = Character(prevJung)
                            textStorage = String(makeHan())
                            break
                        }
                        jun = "\u{0000}"
                        junFlag = "\u{0000}"
                        jon = "\u{0000}"
                        state = 1
                        textStorage = String(cho)
                    }
                } else {
                        jun = "\u{0000}"
                        junFlag = "\u{0000}"
                        jon = "\u{0000}"
                        state = 1
                        textStorage = String(cho)
                    }
            case 3:
                let (prevCho, prevJung, prevJong): (String, String, String) = decomposeKoreanCharacter(Character(textStorage))
                let validPrevJong = prevJong.isEmpty ? "\u{0000}" : prevJong
                var doubleJongState = isDoubleJong(Character(validPrevJong))
                
                if doubleJongState == false {
                    jon = "\u{0000}"
                    jonFlag = "\u{0000}"
                    state = 2
                } else {
                    let jong = splitDoubleJong(Character(prevJong))
                    state = 3
                    cho = Character(prevCho)
                    jun = Character(prevJung)
                    jon = jong!.first
                    textStorage = String(makeHan())
                    commit(jong!.second)

                    jon = jonFlag
                    doubleJonFlag = "\u{0000}"
                }
                textStorage = String(makeHan())
            default:
                break
            }
        }
    
    func doubleJunEnable(_ c: Character) -> Bool {
        switch jun {
        case "ㅗ":
            if c == "ㅏ" {
                junFlag = jun
                jun = "ㅘ"
                return true
            }
            if c == "ㅐ" {
                junFlag = jun
                jun = "ㅙ"
                return true
            }
            if c == "ㅣ" {
                junFlag = jun
                jun = "ㅚ"
                return true
            }
            return false
        case "ㅜ":
            if c == "ㅓ" {
                junFlag = jun
                jun = "ㅝ"
                return true
            }
            if c == "ㅔ" {
                junFlag = jun
                jun = "ㅞ"
                return true
            }
            if c == "ㅣ" {
                junFlag = jun
                jun = "ㅟ"
                return true
            }
            return false
        case "ㅡ":
            if c == "ㅣ" {
                junFlag = jun
                jun = "ㅢ"
                return true
            }
            return false
        default:
            return false
        }
    }

    func doubleJonEnable(_ c: Character) -> Bool {
        jonFlag = jon
        doubleJonFlag = c
        switch jon {
        case "ㄱ":
            if c == "ㅅ" {
                jon = "ㄳ"
                return true
            }
            return false
        case "ㄴ":
            if c == "ㅈ" {
                jon = "ㄵ"
                return true
            }
            if c == "ㅎ" {
                jon = "ㄶ"
                return true
            }
            return false
        case "ㄹ":
            if c == "ㄱ" {
                jon = "ㄺ"
                return true
            }
            if c == "ㅁ" {
                jon = "ㄻ"
                return true
            }
            if c == "ㅂ" {
                jon = "ㄼ"
                return true
            }
            if c == "ㅅ" {
                jon = "ㄽ"
                return true
            }
            if c == "ㅌ" {
                jon = "ㄾ"
                return true
            }
            if c == "ㅍ" {
                jon = "ㄿ"
                return true
            }
            if c == "ㅎ" {
                jon = "ㅀ"
                return true
            }
            return false
        case "ㅂ":
            if c == "ㅅ" {
                jon = "ㅄ"
                return true
            }
            return false
        default:
            return false
        }
    }

    func junAvailable() -> Bool {
        return !["ㅙ", "ㅞ", "ㅢ", "ㅐ", "ㅔ", "ㅛ", "ㅒ", "ㅖ"].contains(jun)
    }

    func isDoubleJun() -> Bool {
        return ["ㅙ", "ㅞ", "ㅚ", "ㅝ", "ㅟ", "ㅘ", "ㅢ"].contains(jun)
    }
}
