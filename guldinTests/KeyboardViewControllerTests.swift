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
        try XCTUnwrap(controller.view.subviews.first(where: { $0 is UIStackView }) as? UIStackView)
    }

    private func key(withDefaultCharacter defaultCharacter: String, in view: UIView) throws -> KeyCap {
        try XCTUnwrap(
            findKey(withDefaultCharacter: defaultCharacter, in: view),
            "Missing key \(defaultCharacter)"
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
