import XCTest
import UIKit
@testable import guldin

@MainActor
final class KeyboardLifecycleNotificationTests: XCTestCase {
    func testHostLifecycleNotificationsResetTransientStateAndAllowTypingAgain() throws {
        let controller = makeController()
        controller.isFunctionMode = true
        controller.functionCount = 12
        controller.lastDocumentContext = "abc"
        controller.lastCursorPosition = 3
        controller.isDecomposable = true
        controller.currentHangul.textStorage = "ㄱ"

        NotificationCenter.default.post(name: .NSExtensionHostDidEnterBackground, object: nil)

        XCTAssertFalse(controller.isFunctionMode)
        XCTAssertEqual(controller.functionCount, 0)
        XCTAssertNil(controller.lastDocumentContext)
        XCTAssertNil(controller.lastCursorPosition)
        XCTAssertFalse(controller.isDecomposable)
        XCTAssertEqual(controller.currentHangul.textStorage, "")

        NotificationCenter.default.post(name: .NSExtensionHostDidBecomeActive, object: nil)
        controller.view.layoutIfNeeded()

        let key = try key(withDefaultCharacter: "ㄱ", in: controller)
        key.sendActions(for: .touchUpInside)

        XCTAssertEqual(controller.processedInputs, ["ㄱ"])
        XCTAssertEqual(controller.literalInputs, [])
    }

    func testHostWillResignActiveResetsTransientStateAndTypingResumesAfterDidBecomeActive() throws {
        let controller = makeController()
        controller.isFunctionMode = true
        controller.functionCount = 7
        controller.lastDocumentContext = "xyz"
        controller.lastCursorPosition = 3
        controller.isDecomposable = true
        controller.currentHangul.textStorage = "ㄴ"

        NotificationCenter.default.post(name: NSNotification.Name.NSExtensionHostWillResignActive, object: nil)

        XCTAssertFalse(controller.isFunctionMode)
        XCTAssertEqual(controller.functionCount, 0)
        XCTAssertNil(controller.lastDocumentContext)
        XCTAssertNil(controller.lastCursorPosition)
        XCTAssertFalse(controller.isDecomposable)
        XCTAssertEqual(controller.currentHangul.textStorage, "")

        NotificationCenter.default.post(name: .NSExtensionHostDidBecomeActive, object: nil)
        controller.view.layoutIfNeeded()

        let key = try key(withDefaultCharacter: "ㄱ", in: controller)
        key.sendActions(for: .touchUpInside)

        XCTAssertEqual(controller.processedInputs, ["ㄱ"])
        XCTAssertEqual(controller.literalInputs, [])
    }

    func testHostDidBecomeActiveRestoresKeyboardPresentationWithoutDuplicatingLayout() throws {
        let controller = makeController()
        let initialStackView = try keyboardStackView(in: controller)
        let heightConstraint = try XCTUnwrap(keyboardHeightConstraint(in: controller))
        let contentView = try keyboardContentView(in: controller)

        controller.view.backgroundColor = .red
        contentView.backgroundColor = .red
        heightConstraint.constant = 312

        NotificationCenter.default.post(name: .NSExtensionHostDidBecomeActive, object: nil)
        controller.view.layoutIfNeeded()

        let updatedStackView = try keyboardStackView(in: controller)
        let updatedContentView = try keyboardContentView(in: controller)

        XCTAssertTrue(initialStackView === updatedStackView)
        XCTAssertEqual(stackViewCount(in: controller.view), 1)
        XCTAssertEqual(heightConstraint.constant, 240, accuracy: 0.5)
        assertEqualColor(controller.view.backgroundColor, .clear)
        assertEqualColor(updatedContentView.backgroundColor, .clear)
        XCTAssertFalse(controller.view.isOpaque)
        XCTAssertTrue(updatedContentView.superview === controller.view)
        XCTAssertTrue(updatedStackView.superview === updatedContentView)
        XCTAssertEqual(updatedContentView.frame.maxY, controller.view.bounds.maxY, accuracy: 0.5)
        XCTAssertEqual(updatedContentView.frame.height, 240, accuracy: 0.5)
        XCTAssertEqual(updatedContentView.frame.minY, controller.view.bounds.maxY - 240, accuracy: 0.5)
        XCTAssertEqual(keyboardHeightConstraintCount(in: controller), 1)
    }

    private func makeController() -> InputRecordingKeyboardViewController {
        let controller = InputRecordingKeyboardViewController()
        controller.loadViewIfNeeded()
        controller.view.frame = CGRect(x: 0, y: 0, width: 390, height: 260)
        controller.view.layoutIfNeeded()
        return controller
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

    private func key(withDefaultCharacter defaultCharacter: String, in controller: KeyboardViewController) throws -> KeyCap {
        let stackView = try keyboardStackView(in: controller)
        return try XCTUnwrap(findKey(withDefaultCharacter: defaultCharacter, in: stackView))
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

    private func stackViewCount(in view: UIView) -> Int {
        let currentCount = view is UIStackView ? 1 : 0
        return currentCount + view.subviews.reduce(0) { $0 + stackViewCount(in: $1) }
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

}

private final class InputRecordingKeyboardViewController: KeyboardViewController {
    private(set) var processedInputs: [String] = []
    private(set) var literalInputs: [String] = []

    override func processInput(_ input: String) {
        processedInputs.append(input)
    }

    override func processLiteralInput(_ input: String) {
        literalInputs.append(input)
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
