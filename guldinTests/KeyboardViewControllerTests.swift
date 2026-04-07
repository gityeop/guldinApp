import XCTest
import UIKit

@MainActor
final class KeyboardViewControllerTests: XCTestCase {
    func testTypingKeepsOptionKeyDefaultColorWhenFunctionModeIsOff() throws {
        let controller = makeRecordingController()
        let stackView = try keyboardStackView(in: controller)
        let key = try key(withDefaultCharacter: "ㄱ", in: stackView)
        let initialColor = try XCTUnwrap(controller.functionButton.backgroundColor)

        key.sendActions(for: .touchUpInside)

        assertEqualColor(controller.functionButton.backgroundColor, initialColor)
    }

    func testTypingNumberKeepsOptionKeyActiveColorWhenFunctionModeIsOn() throws {
        let controller = makeRecordingController(isNumberPad: true)
        let stackView = try keyboardStackView(in: controller)
        let key = try key(withDefaultCharacter: "1", in: stackView)

        controller.isFunctionMode = true
        let initialColor = try XCTUnwrap(controller.functionButton.backgroundColor)

        key.sendActions(for: .touchUpInside)

        assertEqualColor(controller.functionButton.backgroundColor, initialColor)
    }

    func testHorizontalGapRoutesToNearestHangulKey() throws {
        let controller = makeController()
        let stackView = try keyboardStackView(in: controller)
        let leftKey = try key(withDefaultCharacter: "ㄱ", in: stackView)
        let rightKey = try key(withDefaultCharacter: "ㄴ", in: stackView)

        let leftFrame = frame(of: leftKey, in: stackView)
        let rightFrame = frame(of: rightKey, in: stackView)
        let point = CGPoint(x: rightFrame.minX - 1, y: rightFrame.midY)

        XCTAssertTrue(stackView.hitTest(point, with: nil) === rightKey)
    }

    func testVerticalGapRoutesToNearestHangulKey() throws {
        let controller = makeController()
        let stackView = try keyboardStackView(in: controller)
        let upperKey = try key(withDefaultCharacter: "ㄱ", in: stackView)
        let lowerKey = try key(withDefaultCharacter: "ㄹ", in: stackView)

        let upperFrame = frame(of: upperKey, in: stackView)
        let lowerFrame = frame(of: lowerKey, in: stackView)
        let point = CGPoint(x: lowerFrame.midX, y: lowerFrame.minY - 1)

        XCTAssertTrue(stackView.hitTest(point, with: nil) === lowerKey)
    }

    func testOutsideExpandedFramesDoesNotHitAnyKey() throws {
        let controller = makeController()
        let stackView = try keyboardStackView(in: controller)
        let firstKey = try key(withDefaultCharacter: "ㄱ", in: stackView)
        let firstKeyFrame = frame(of: firstKey, in: stackView)
        let point = CGPoint(x: 1, y: firstKeyFrame.midY)

        XCTAssertNil(stackView.hitTest(point, with: nil))
    }

    func testHorizontalGapRoutesToNearestNumberPadKey() throws {
        let controller = makeController(isNumberPad: true)
        let stackView = try keyboardStackView(in: controller)
        let leftKey = try key(withDefaultCharacter: "1", in: stackView)
        let rightKey = try key(withDefaultCharacter: "2", in: stackView)

        let rightFrame = frame(of: rightKey, in: stackView)
        let point = CGPoint(x: rightFrame.minX - 1, y: rightFrame.midY)

        XCTAssertTrue(stackView.hitTest(point, with: nil) === rightKey)
    }

    func testAlphabetThirdRowHasNoSpacerBetweenMAndBackspace() throws {
        let controller = makeController(isAlphabetPad: true)
        let stackView = try keyboardStackView(in: controller)
        let thirdRow = try XCTUnwrap(stackView.arrangedSubviews[safe: 2] as? UIStackView)
        let keyCharacters = thirdRow.arrangedSubviews.compactMap { ($0 as? KeyCap)?.defaultCharacter }
        let mIndex = try arrangedSubviewIndex(of: "m", in: thirdRow)
        let backspaceIndex = try arrangedSubviewIndex(of: "⌫", in: thirdRow)

        XCTAssertEqual(keyCharacters, ["z", "x", "c", "v", "b", "n", "m", "⌫"])
        XCTAssertEqual(thirdRow.arrangedSubviews.count, 9)
        XCTAssertEqual(backspaceIndex - mIndex, 1)
    }

    func testHangulRowsInsertSpacerBetweenConsonantsAndVowels() throws {
        let controller = makeController()
        let stackView = try keyboardStackView(in: controller)
        let firstRow = try XCTUnwrap(stackView.arrangedSubviews[safe: 0] as? UIStackView)
        let characters = firstRow.arrangedSubviews.map { ($0 as? KeyCap)?.defaultCharacter }
        let consonantKey = try key(withDefaultCharacter: "ㄴ", in: firstRow)
        let vowelKey = try key(withDefaultCharacter: "ㅢ", in: firstRow)
        let consonantFrame = frame(of: consonantKey, in: stackView)
        let vowelFrame = frame(of: vowelKey, in: stackView)

        XCTAssertEqual(characters, ["ㄱ", "ㄴ", nil, "ㅢ", "⌫"])
        XCTAssertEqual(firstRow.arrangedSubviews.count, 5)
        XCTAssertGreaterThan(vowelFrame.minX - consonantFrame.maxX, 20)
    }

    func testHangulConsonantVowelGapRoutesTouchToNearestVowelKey() throws {
        let controller = makeController()
        let stackView = try keyboardStackView(in: controller)
        let consonantKey = try key(withDefaultCharacter: "ㄴ", in: stackView)
        let vowelKey = try key(withDefaultCharacter: "ㅢ", in: stackView)
        let consonantFrame = frame(of: consonantKey, in: stackView)
        let vowelFrame = frame(of: vowelKey, in: stackView)
        let gap = vowelFrame.minX - consonantFrame.maxX
        let point = CGPoint(x: consonantFrame.maxX + gap * 0.75, y: vowelFrame.midY)

        XCTAssertTrue(stackView.hitTest(point, with: nil) === vowelKey)
    }

    func testHangulRowsCanDisableSpacerBetweenConsonantsAndVowels() throws {
        let controller = makeController(usesHangulSpacer: false)
        let stackView = try keyboardStackView(in: controller)
        let firstRow = try XCTUnwrap(stackView.arrangedSubviews[safe: 0] as? UIStackView)
        let characters = firstRow.arrangedSubviews.map { ($0 as? KeyCap)?.defaultCharacter }

        XCTAssertEqual(characters, ["ㄱ", "ㄴ", "ㅢ", "⌫"])
        XCTAssertEqual(firstRow.arrangedSubviews.count, 4)
    }

    func testAlphabetLastRowMatchesHangulLastRowHeight() throws {
        let hangulController = makeController()
        let alphabetController = makeController(isAlphabetPad: true)
        let hangulStackView = try keyboardStackView(in: hangulController)
        let alphabetStackView = try keyboardStackView(in: alphabetController)
        let hangulLastRow = try XCTUnwrap(hangulStackView.arrangedSubviews.last as? UIStackView)
        let alphabetLastRow = try XCTUnwrap(alphabetStackView.arrangedSubviews.last as? UIStackView)

        XCTAssertEqual(alphabetLastRow.frame.height, hangulLastRow.frame.height, accuracy: 0.5)
    }

    func testAlphabetThirdRowStartsWithShiftIconButton() throws {
        let controller = makeController(isAlphabetPad: true)
        let stackView = try keyboardStackView(in: controller)
        let thirdRow = try XCTUnwrap(stackView.arrangedSubviews[safe: 2] as? UIStackView)
        let shiftButton = try XCTUnwrap(thirdRow.arrangedSubviews.first as? KeyCap)

        XCTAssertEqual(shiftButton.keyType, .shift)
        XCTAssertNil(shiftButton.currentTitle)
        XCTAssertNotNil(shiftButton.image(for: .normal))
    }

    func testAlphabetLastRowStartsWithPadSwitchButton() throws {
        let controller = makeController(isAlphabetPad: true)
        let stackView = try keyboardStackView(in: controller)
        let lastRow = try XCTUnwrap(stackView.arrangedSubviews.last as? UIStackView)
        let firstButton = try XCTUnwrap(lastRow.arrangedSubviews.first as? KeyCap)

        XCTAssertEqual(firstButton.keyType, .switchKeyPad)
        XCTAssertEqual(firstButton.currentTitle, "⌘")
    }

    func testKeyboardUsesIOSKeyboardBackgroundAndSystemKeyColors() throws {
        let controller = makeController(isAlphabetPad: true)
        let stackView = try keyboardStackView(in: controller)
        let contentView = try keyboardContentView(in: controller)
        let shiftButton = try key(withKeyType: .shift, in: stackView)
        let returnButton = try button(withTitle: "↵", in: stackView)

        assertEqualColor(controller.view.backgroundColor, .clear)
        assertEqualColor(contentView.backgroundColor, .clear)
        assertEqualColor(shiftButton.backgroundColor, expectedKeyboardSystemKeyColor())
        assertEqualColor(returnButton.backgroundColor, expectedKeyboardSystemKeyColor())
        XCTAssertFalse(controller.view.isOpaque)
        XCTAssertTrue(contentView.superview === controller.view)
        XCTAssertTrue(stackView.superview === contentView)
    }

    func testAlphabetBottomRowWidthsMatchHangulBottomRowWidths() throws {
        let hangulController = makeController()
        let alphabetController = makeController(isAlphabetPad: true)
        let hangulStackView = try keyboardStackView(in: hangulController)
        let alphabetStackView = try keyboardStackView(in: alphabetController)

        let hangulCommand = try key(withKeyType: .switchKeyPad, in: hangulStackView)
        let alphabetCommand = try key(withKeyType: .switchKeyPad, in: alphabetStackView)
        let hangulSpace = try key(withKeyType: .space, in: hangulStackView)
        let alphabetSpace = try key(withKeyType: .space, in: alphabetStackView)
        let hangulReturn = try button(withTitle: "↵", in: hangulStackView)
        let alphabetReturn = try button(withTitle: "↵", in: alphabetStackView)

        XCTAssertEqual(frame(of: hangulCommand, in: hangulStackView).width, frame(of: alphabetCommand, in: alphabetStackView).width, accuracy: 0.5)
        XCTAssertEqual(frame(of: hangulSpace, in: hangulStackView).width, frame(of: alphabetSpace, in: alphabetStackView).width, accuracy: 0.5)
        XCTAssertEqual(hangulController.functionButton.frame.width, alphabetController.functionButton.frame.width, accuracy: 0.5)
        XCTAssertEqual(frame(of: hangulReturn, in: hangulStackView).width, frame(of: alphabetReturn, in: alphabetStackView).width, accuracy: 0.5)
    }

    func testShiftTogglesAlphabetKeysToUppercase() throws {
        let controller = makeRecordingController(isAlphabetPad: true)
        let stackView = try keyboardStackView(in: controller)
        let shiftButton = try key(withKeyType: .shift, in: stackView)

        shiftButton.sendActions(for: .touchUpInside)
        controller.view.layoutIfNeeded()

        let shiftedStackView = try keyboardStackView(in: controller)
        XCTAssertNotNil(findKey(withDefaultCharacter: "Q", in: shiftedStackView))
        XCTAssertNil(findKey(withDefaultCharacter: "q", in: shiftedStackView))
    }

    func testShiftTurnsOffAfterTypingSingleAlphabetCharacter() throws {
        let controller = makeRecordingController(isAlphabetPad: true)
        let stackView = try keyboardStackView(in: controller)
        let shiftButton = try key(withKeyType: .shift, in: stackView)

        shiftButton.sendActions(for: .touchUpInside)
        controller.view.layoutIfNeeded()

        let shiftedStackView = try keyboardStackView(in: controller)
        let shiftedQKey = try key(withDefaultCharacter: "Q", in: shiftedStackView)
        shiftedQKey.sendActions(for: .touchUpInside)
        controller.view.layoutIfNeeded()

        let resetStackView = try keyboardStackView(in: controller)
        XCTAssertNotNil(findKey(withDefaultCharacter: "q", in: resetStackView))
        XCTAssertNil(findKey(withDefaultCharacter: "Q", in: resetStackView))
    }

    func testAlphabetSecondRowLeadingSpacerRoutesTouchToAKey() throws {
        let controller = makeController(isAlphabetPad: true)
        let stackView = try keyboardStackView(in: controller)
        let spacer = try view(withAccessibilityIdentifier: "alphabet-row2-leading", in: stackView)
        let aKey = try key(withDefaultCharacter: "a", in: stackView)
        let point = frame(of: spacer, in: stackView).center

        XCTAssertTrue(stackView.hitTest(point, with: nil) === aKey)
    }

    func testAlphabetSecondRowTrailingSpacerRoutesTouchToLKey() throws {
        let controller = makeController(isAlphabetPad: true)
        let stackView = try keyboardStackView(in: controller)
        let spacer = try view(withAccessibilityIdentifier: "alphabet-row2-trailing", in: stackView)
        let lKey = try key(withDefaultCharacter: "l", in: stackView)
        let point = frame(of: spacer, in: stackView).center

        XCTAssertTrue(stackView.hitTest(point, with: nil) === lKey)
    }

    func testRepeatedViewWillAppearDoesNotRecreateKeyboardStackViewWhenLayoutIsUnchanged() throws {
        let controller = makeController()
        let initialStackView = try keyboardStackView(in: controller)

        controller.viewWillAppear(false)
        controller.viewWillAppear(false)

        let updatedStackView = try keyboardStackView(in: controller)

        XCTAssertTrue(initialStackView === updatedStackView)
        XCTAssertEqual(stackViewCount(in: controller.view), 1)
    }

    func testRepeatedViewWillAppearKeepsSingleKeyboardHeightConstraint() throws {
        let controller = makeController()

        XCTAssertEqual(keyboardHeightConstraintCount(in: controller), 1)

        controller.viewWillAppear(false)
        controller.viewWillAppear(false)

        XCTAssertEqual(keyboardHeightConstraintCount(in: controller), 1)
    }

    func testViewWillAppearRestoresKeyboardPresentationWhenLayoutIsUnchanged() throws {
        let controller = makeController()
        let heightConstraint = try XCTUnwrap(keyboardHeightConstraint(in: controller))
        let contentView = try keyboardContentView(in: controller)

        controller.view.backgroundColor = .red
        contentView.backgroundColor = .red
        heightConstraint.constant = 312

        controller.viewWillAppear(false)

        XCTAssertEqual(heightConstraint.constant, 240, accuracy: 0.5)
        assertEqualColor(controller.view.backgroundColor, .clear)
        assertEqualColor(contentView.backgroundColor, .clear)
        XCTAssertFalse(controller.view.isOpaque)
        XCTAssertEqual(keyboardHeightConstraintCount(in: controller), 1)
    }

    func testKeyboardPresentationDisablesInputViewSelfSizing() {
        let controller = makeController()

        XCTAssertEqual(controller.inputView?.allowsSelfSizing, false)
    }

    func testKeyboardContentViewBottomPinsWhenHostViewIsTallerThanKeyboard() throws {
        let controller = makeController()
        let contentView = try keyboardContentView(in: controller)

        XCTAssertEqual(contentView.frame.maxY, controller.view.bounds.maxY, accuracy: 0.5)
        XCTAssertEqual(contentView.frame.height, 240, accuracy: 0.5)
        XCTAssertEqual(contentView.frame.minY, controller.view.bounds.maxY - 240, accuracy: 0.5)
    }

    func testKeyboardContentViewBottomPinsWhenHostViewIsOversized() throws {
        let controller = makeController()
        controller.view.frame = CGRect(x: 0, y: 0, width: 390, height: 444)
        controller.viewDidLayoutSubviews()
        controller.view.layoutIfNeeded()
        let contentView = try keyboardContentView(in: controller)

        XCTAssertEqual(contentView.frame.height, 240, accuracy: 0.5)
        XCTAssertEqual(contentView.frame.maxY, controller.view.bounds.maxY, accuracy: 0.5)
        XCTAssertEqual(contentView.frame.minY, controller.view.bounds.maxY - 240, accuracy: 0.5)
    }

    func testViewWillDisappearResetsTransientKeyboardState() throws {
        let controller = makeController()
        controller.isFunctionMode = true
        controller.functionCount = 42
        controller.lastDocumentContext = "abc"
        controller.lastCursorPosition = 7
        controller.isDecomposable = true
        controller.currentHangul.textStorage = "ㄱ"

        controller.viewWillDisappear(false)

        XCTAssertFalse(controller.isFunctionMode)
        XCTAssertEqual(controller.functionCount, 0)
        XCTAssertNil(controller.lastDocumentContext)
        XCTAssertNil(controller.lastCursorPosition)
        XCTAssertFalse(controller.isDecomposable)
        XCTAssertEqual(controller.currentHangul.textStorage, "")
    }

    func testViewWillAppearCancelsPressedKeyInteractionsAfterAppSwitch() throws {
        let controller = makeController()
        let stackView = try keyboardStackView(in: controller)
        let key = try key(withDefaultCharacter: "ㄱ", in: stackView)
        let defaultColor = try XCTUnwrap(key.backgroundColor)

        key.sendActions(for: .touchDown)
        XCTAssertNotEqual(key.backgroundColor?.rgbaComponents, defaultColor.rgbaComponents)

        controller.viewWillAppear(false)

        assertEqualColor(key.backgroundColor, defaultColor)
    }

    func testInitialAndForegroundLayoutsUseSameContentHeight() throws {
        let controller = makeController()
        let initialContentView = try keyboardContentView(in: controller)
        let initialFrame = initialContentView.frame

        NotificationCenter.default.post(name: .NSExtensionHostDidBecomeActive, object: nil)
        controller.view.layoutIfNeeded()

        let updatedContentView = try keyboardContentView(in: controller)
        XCTAssertEqual(updatedContentView.frame.height, initialFrame.height, accuracy: 0.5)
        XCTAssertEqual(updatedContentView.frame.minY, initialFrame.minY, accuracy: 0.5)
        XCTAssertEqual(updatedContentView.frame.maxY, initialFrame.maxY, accuracy: 0.5)
    }

    private func makeController(
        isAlphabetPad: Bool = false,
        isNumberPad: Bool = false,
        usesHangulSpacer: Bool? = nil
    ) -> KeyboardViewController {
        let controller = KeyboardViewController()
        configure(controller, isAlphabetPad: isAlphabetPad, isNumberPad: isNumberPad, usesHangulSpacer: usesHangulSpacer)
        return controller
    }

    private func makeRecordingController(
        isAlphabetPad: Bool = false,
        isNumberPad: Bool = false,
        usesHangulSpacer: Bool? = nil
    ) -> RecordingKeyboardViewController {
        let controller = RecordingKeyboardViewController()
        configure(controller, isAlphabetPad: isAlphabetPad, isNumberPad: isNumberPad, usesHangulSpacer: usesHangulSpacer)
        return controller
    }

    private func configure(
        _ controller: KeyboardViewController,
        isAlphabetPad: Bool,
        isNumberPad: Bool,
        usesHangulSpacer: Bool?
    ) {
        controller.loadViewIfNeeded()
        controller.view.frame = CGRect(x: 0, y: 0, width: 390, height: 260)

        if let usesHangulSpacer {
            controller.usesHangulConsonantVowelSpacer = usesHangulSpacer
            controller.setupKeyboardLayout()
        }

        if isAlphabetPad || isNumberPad {
            controller.isAlphabetPad = isAlphabetPad
            controller.isNumberPad = isNumberPad
            controller.setupKeyboardLayout()
        }

        controller.view.layoutIfNeeded()
    }

    private func assertEqualColor(
        _ color: UIColor?,
        _ expectedColor: UIColor?,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let traitCollection = UITraitCollection(userInterfaceStyle: .light)
        let resolvedColor = color?.resolvedColor(with: traitCollection)
        let resolvedExpectedColor = expectedColor?.resolvedColor(with: traitCollection)

        XCTAssertEqual(
            resolvedColor?.rgbaComponents,
            resolvedExpectedColor?.rgbaComponents,
            file: file,
            line: line
        )
    }

    private func keyboardStackView(in controller: KeyboardViewController) throws -> UIStackView {
        try XCTUnwrap(
            findView(withAccessibilityIdentifier: "keyboard-stack-view", in: controller.view) as? UIStackView
        )
    }

    private func keyboardContentView(in controller: KeyboardViewController) throws -> UIView {
        try XCTUnwrap(
            findView(withAccessibilityIdentifier: "keyboard-content-view", in: controller.view)
        )
    }

    private func stackViewCount(in view: UIView) -> Int {
        let currentCount = view is UIStackView ? 1 : 0
        return currentCount + view.subviews.reduce(0) { $0 + stackViewCount(in: $1) }
    }

    private func key(withDefaultCharacter defaultCharacter: String, in view: UIView) throws -> KeyCap {
        try XCTUnwrap(
            findKey(withDefaultCharacter: defaultCharacter, in: view),
            "Missing key \(defaultCharacter)"
        )
    }

    private func key(withKeyType keyType: KeyCap.KeyType, in view: UIView) throws -> KeyCap {
        try XCTUnwrap(
            findKey(withKeyType: keyType, in: view),
            "Missing key with type \(keyType)"
        )
    }

    private func button(withTitle title: String, in view: UIView) throws -> UIButton {
        try XCTUnwrap(
            findButton(withTitle: title, in: view),
            "Missing button with title \(title)"
        )
    }

    private func view(withAccessibilityIdentifier identifier: String, in view: UIView) throws -> UIView {
        try XCTUnwrap(
            findView(withAccessibilityIdentifier: identifier, in: view),
            "Missing view with accessibility identifier \(identifier)"
        )
    }

    private func findKey(withDefaultCharacter defaultCharacter: String, in view: UIView) -> KeyCap? {
        if let key = view as? KeyCap, key.defaultCharacter == defaultCharacter {
            return key
        }

        for subview in view.subviews {
            if let key = findKey(withDefaultCharacter: defaultCharacter, in: subview) {
                return key
            }
        }

        return nil
    }

    private func findKey(withKeyType keyType: KeyCap.KeyType, in view: UIView) -> KeyCap? {
        if let key = view as? KeyCap, key.keyType == keyType {
            return key
        }

        for subview in view.subviews {
            if let key = findKey(withKeyType: keyType, in: subview) {
                return key
            }
        }

        return nil
    }

    private func findView(withAccessibilityIdentifier identifier: String, in view: UIView) -> UIView? {
        if view.accessibilityIdentifier == identifier {
            return view
        }

        for subview in view.subviews {
            if let matchingView = findView(withAccessibilityIdentifier: identifier, in: subview) {
                return matchingView
            }
        }

        return nil
    }

    private func findButton(withTitle title: String, in view: UIView) -> UIButton? {
        if let button = view as? UIButton, button.currentTitle == title {
            return button
        }

        for subview in view.subviews {
            if let button = findButton(withTitle: title, in: subview) {
                return button
            }
        }

        return nil
    }

    private func frame(of view: UIView, in container: UIView) -> CGRect {
        container.convert(view.bounds, from: view)
    }

    private func arrangedSubviewIndex(of defaultCharacter: String, in rowStack: UIStackView) throws -> Int {
        try XCTUnwrap(
            rowStack.arrangedSubviews.firstIndex(where: {
                ($0 as? KeyCap)?.defaultCharacter == defaultCharacter
            }),
            "Missing arranged subview \(defaultCharacter)"
        )
    }

    private func keyboardHeightConstraintCount(in controller: KeyboardViewController) -> Int {
        controller.view.constraints.filter {
            $0.firstAttribute == .height &&
            abs($0.constant - 240) < 0.5 &&
            (($0.firstItem as? UIView) === controller.view || ($0.secondItem as? UIView) === controller.view)
        }.count
    }

    private func keyboardHeightConstraint(in controller: KeyboardViewController) -> NSLayoutConstraint? {
        controller.view.constraints.first {
            $0.firstAttribute == .height &&
            (($0.firstItem as? UIView) === controller.view || ($0.secondItem as? UIView) === controller.view)
        }
    }

    private func expectedKeyboardSystemKeyColor() -> UIColor {
        UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark
                ? UIColor(red: 95 / 255, green: 99 / 255, blue: 106 / 255, alpha: 0.96)
                : UIColor(red: 170 / 255, green: 176 / 255, blue: 187 / 255, alpha: 0.96)
        }
    }
}

private extension CGRect {
    var center: CGPoint {
        CGPoint(x: midX, y: midY)
    }
}

private final class RecordingKeyboardViewController: KeyboardViewController {
    override func processInput(_ input: String) {}

    override func processLiteralInput(_ input: String) {}
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        guard indices.contains(index) else {
            return nil
        }

        return self[index]
    }
}

private extension UIColor {
    var rgbaComponents: [CGFloat]? {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0

        guard getRed(&red, green: &green, blue: &blue, alpha: &alpha) else {
            return nil
        }

        return [red, green, blue, alpha]
    }
}
