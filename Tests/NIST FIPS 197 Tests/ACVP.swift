import Testing

enum ACVP {

    static let repository = "https://github.com/usnistgov/ACVP-Server"
    static let commit = "3adf0837732eab0f801b387692b2db2166687208"
    static let licence = "the notice of NIST, the source, with a copy in Fixtures/ACVP LICENSE"

    struct Sample: Sendable, CustomTestStringConvertible {
        let id: Int
        let isEncryption: Bool
        let key: String
        let input: String
        let output: String

        var testDescription: String { "\(id): \(key.count * 4)-bit key" }
    }

    struct Step: Sendable, Equatable {
        let key: String
        let plaintext: String
        let ciphertext: String
    }

    struct Chain: Sendable, CustomTestStringConvertible {
        let id: Int
        let isEncryption: Bool
        let key: String
        let input: String
        let steps: [Step]

        var testDescription: String { "\(id): \(key.count * 4)-bit key" }
    }
}
