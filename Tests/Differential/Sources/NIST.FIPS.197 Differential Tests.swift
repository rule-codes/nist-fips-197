import Byte
import Foundation
import NIST_FIPS_197
import Test_Differential
import Testing

@Suite
struct `NIST.FIPS.197 Differential Tests` {
    static let count = ProcessInfo.processInfo.environment["DIFFERENTIAL_INPUTS"].flatMap(UInt.init) ?? 10_000

    static let seed =
        ProcessInfo.processInfo.environment["DIFFERENTIAL_SEED"].flatMap(UInt64.init)
        ?? .random(in: .min ... .max)

    static func bytes(_ input: [Byte], from start: Int, count: Int) -> [UInt8] {
        guard !input.isEmpty else { return [UInt8](repeating: 0, count: count) }
        return (start..<start + count).map { input[$0 % input.count].bitPattern &+ UInt8(truncatingIfNeeded: $0 / input.count &* 167) }
    }

    static func compare(_ name: Test::Test.Differential.Libcrypto.Cipher.Name, key length: Int) throws {
        let reference = try Test::Test.Differential.Libcrypto.Cipher(name)
        print("\(name): \(count) inputs, seed \(seed)")
        try Test::Test.Differential.check(Test::Test.Property(count: Cardinal(count), seed: seed), block: 16) { input in
            let secret = bytes(input, from: 0, count: length)
            let plain = bytes(input, from: length, count: max(1, input.count / 16) * 16)
            do throws(NIST.FIPS.`197`.Error) {
                let key = try NIST.FIPS.`197`.Key(secret)
                var many: [NIST.FIPS.`197`.Block] = []
                var one: [UInt8] = []
                var back: [UInt8] = []
                for start in stride(from: 0, to: plain.count, by: 16) {
                    let block = Array(plain[start..<start + 16])
                    many.append(try NIST.FIPS.`197`.Block(block))
                    let enciphered = try key.encrypt(block)
                    one += enciphered
                    back += try key.decrypt(block)
                }
                var span = many.mutableSpan
                key.encrypt(&span)
                return (one + many.flatMap(\.bytes) + back).map { Byte(bitPattern: $0) }
            } catch {
                return []
            }
        } against: { (input: [Byte]) throws(Test::Test.Differential.Libcrypto.Error) in
            let secret = bytes(input, from: 0, count: length).map { Byte(bitPattern: $0) }
            let plain = bytes(input, from: length, count: max(1, input.count / 16) * 16).map { Byte(bitPattern: $0) }
            let enciphered = try reference.encrypt(plain, key: secret)
            return enciphered + enciphered + (try reference.decrypt(plain, key: secret))
        }
    }

    @Test
    func `AES-128 is libcrypto's`() throws {
        try Self.compare(.aes128ECB, key: 16)
    }

    @Test
    func `AES-192 is libcrypto's`() throws {
        try Self.compare(.aes192ECB, key: 24)
    }

    @Test
    func `AES-256 is libcrypto's`() throws {
        try Self.compare(.aes256ECB, key: 32)
    }
}
