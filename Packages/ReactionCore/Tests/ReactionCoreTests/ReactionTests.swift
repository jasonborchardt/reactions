import Foundation
import ReactionCore
import XCTest

final class ReactionTests: XCTestCase {
    func testSavedEffectIDsRemainReadable() throws {
        let savedIDs = Data(#"["perfect","power-up","denied"]"#.utf8)
        XCTAssertEqual(
            try JSONDecoder().decode([Reaction].self, from: savedIDs),
            [.perfect, .powerUp, .denied]
        )
    }
}
