import XCTest
import UIKit
@testable import guldin

@MainActor
final class BackspaceKeyInteractionTests: XCTestCase {
    func testTapBackspaceDeletesExactlyOneCharacter() throws {
        let controller = makeController()
        let backspaceKey = try backspaceKey(in: controller)

        backspaceKey.sendActions(for: .touchUpInside)

        XCTAssertEqual(controller.deleteBackwardCallCount, 1)
        XCTAssertEqual(controller.deleteWordCallCount, 0)
    }

    func testHoldingBackspaceRepeatsCharacterDeletesWithoutDeletingWords() throws {
        let controller = makeController()
        let backspaceKey = try backspaceKey(in: controller)

        backspaceKey.sendActions(for: .touchDown)
        pumpMainRunLoop(for: 0.65)

        XCTAssertGreaterThan(controller.deleteBackwardCallCount, 0)
        XCTAssertEqual(controller.deleteWordCallCount, 0)
    }

    func testReleasingBackspaceAfterRepeatDoesNotDeleteAnExtraCharacter() throws {
        let controller = makeController()
        let backspaceKey = try backspaceKey(in: controller)

        backspaceKey.sendActions(for: .touchDown)
        pumpMainRunLoop(for: 0.65)

        let countBeforeRelease = controller.deleteBackwardCallCount
        XCTAssertGreaterThan(countBeforeRelease, 0)

        backspaceKey.sendActions(for: .touchUpInside)
        pumpMainRunLoop(for: 0.15)

        XCTAssertEqual(controller.deleteBackwardCallCount, countBeforeRelease)
        XCTAssertEqual(controller.deleteWordCallCount, 0)
    }

    func testTouchingUpOutsideStopsBackspaceRepeatImmediately() throws {
        let controller = makeController()
        let backspaceKey = try backspaceKey(in: controller)

        backspaceKey.sendActions(for: .touchDown)
        pumpMainRunLoop(for: 0.65)

        let countBeforeCancel = controller.deleteBackwardCallCount
        XCTAssertGreaterThan(countBeforeCancel, 0)

        backspaceKey.sendActions(for: .touchUpOutside)
        pumpMainRunLoop(for: 0.15)

        XCTAssertEqual(controller.deleteBackwardCallCount, countBeforeCancel)
        XCTAssertEqual(controller.deleteWordCallCount, 0)
    }

    private func makeController() -> DeletionRecordingKeyboardViewController {
        let controller = DeletionRecordingKeyboardViewController()
        controller.loadViewIfNeeded()
        controller.view.frame = CGRect(x: 0, y: 0, width: 390, height: 260)
        controller.view.layoutIfNeeded()
        return controller
    }

    private func backspaceKey(in controller: KeyboardViewController) throws -> KeyCap {
        let stackView = try XCTUnwrap(controller.view.subviews.first(where: { $0 is UIStackView }) as? UIStackView)
        return try XCTUnwrap(findKey(withDefaultCharacter: "⌫", in: stackView))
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

    private func pumpMainRunLoop(for duration: TimeInterval) {
        RunLoop.main.run(until: Date().addingTimeInterval(duration))
    }
}

private final class DeletionRecordingKeyboardViewController: KeyboardViewController {
    private(set) var deleteBackwardCallCount = 0
    private(set) var deleteWordCallCount = 0

    override func deleteBackward() {
        deleteBackwardCallCount += 1
    }

    override func deleteWord() {
        deleteWordCallCount += 1
    }

    override func processInput(_ input: String) {}

    override func processLiteralInput(_ input: String) {}
}
