import XCTest

final class HangulCompositionSessionTests: XCTestCase {
    func testSessionRewindsAcrossConnectedHangulText() {
        let maker = HangulMaker()
        var session = HangulCompositionSession()

        type("ㄱㅏㅇㅇㅏㅈㅣ", with: maker, session: &session)

        XCTAssertEqual(session.visibleText, "강아지")
        XCTAssertEqual(
            rewindAll(with: maker, session: &session),
            ["강앚", "강아", "강ㅇ", "강", "가", "ㄱ", ""]
        )
    }

    func testSessionDoesNotCrossExistingTextBoundary() {
        let maker = HangulMaker()
        var session = HangulCompositionSession()

        type("ㄱㅏㅇ", with: maker, session: &session)
        let existingText = session.visibleText

        maker.afterDelete()
        session.reset()

        type("ㅇㅏㅈㅣ", with: maker, session: &session)

        XCTAssertEqual(existingText + session.visibleText, "강아지")
        XCTAssertEqual(
            rewindAll(with: maker, session: &session).map { existingText + $0 },
            ["강앚", "강아", "강ㅇ", "강"]
        )
        XCTAssertNil(session.popLastStep())
    }

    private func type(
        _ input: String,
        with maker: HangulMaker,
        session: inout HangulCompositionSession
    ) {
        for character in input {
            let result = maker.commit(character)

            guard maker.isHangulJamo(character), !maker.textStorage.isEmpty else {
                session.reset()
                continue
            }

            session.recordStep(
                result: result,
                insertedText: maker.textStorage,
                snapshot: maker.snapshot()
            )
        }
    }

    private func rewindAll(
        with maker: HangulMaker,
        session: inout HangulCompositionSession
    ) -> [String] {
        var outputs: [String] = []

        while let step = session.popLastStep() {
            if let previousSnapshot = step.previous?.snapshot {
                maker.restore(previousSnapshot)
            } else {
                maker.afterDelete()
            }

            outputs.append(step.previous?.visibleText ?? "")
        }

        return outputs
    }
}
