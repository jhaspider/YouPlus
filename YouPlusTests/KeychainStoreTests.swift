import XCTest
@testable import YouPlus

final class KeychainStoreTests: XCTestCase {

    private var original: SecretStore!
    private var memory: MemorySecretStore!

    override func setUp() {
        super.setUp()
        original = KeychainStore.backend
        memory = MemorySecretStore()
        KeychainStore.backend = memory
    }

    override func tearDown() {
        KeychainStore.backend = original
        super.tearDown()
    }

    func testSetAndGetRoundTrip() throws {
        try KeychainStore.set("sk-test-claude", for: .claudeAPIKey)
        XCTAssertEqual(KeychainStore.get(.claudeAPIKey), "sk-test-claude")
    }

    func testTwoKeysAreIndependent() throws {
        try KeychainStore.set("claude-abc", for: .claudeAPIKey)
        try KeychainStore.set("giphy-xyz", for: .giphyAPIKey)
        XCTAssertEqual(KeychainStore.get(.claudeAPIKey), "claude-abc")
        XCTAssertEqual(KeychainStore.get(.giphyAPIKey), "giphy-xyz")
    }

    func testEmptyStringClearsValue() throws {
        try KeychainStore.set("first", for: .claudeAPIKey)
        try KeychainStore.set("", for: .claudeAPIKey)
        XCTAssertNil(KeychainStore.get(.claudeAPIKey))
    }

    func testNilClearsValue() throws {
        try KeychainStore.set("first", for: .giphyAPIKey)
        try KeychainStore.set(nil, for: .giphyAPIKey)
        XCTAssertNil(KeychainStore.get(.giphyAPIKey))
    }

    func testOverwriteReplacesPrevious() throws {
        try KeychainStore.set("one", for: .claudeAPIKey)
        try KeychainStore.set("two", for: .claudeAPIKey)
        XCTAssertEqual(KeychainStore.get(.claudeAPIKey), "two")
    }

    func testHasValueReflectsStore() throws {
        XCTAssertFalse(KeychainStore.hasValue(for: .claudeAPIKey))
        try KeychainStore.set("hello", for: .claudeAPIKey)
        XCTAssertTrue(KeychainStore.hasValue(for: .claudeAPIKey))
        try KeychainStore.set(nil, for: .claudeAPIKey)
        XCTAssertFalse(KeychainStore.hasValue(for: .claudeAPIKey))
    }
}
