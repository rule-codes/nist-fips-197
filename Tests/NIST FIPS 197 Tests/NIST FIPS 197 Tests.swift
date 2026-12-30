import Testing

@testable import NIST_FIPS_197

extension NIST.FIPS.`197` {
    @Suite
    struct Test {

        struct Vector: Sendable, CustomTestStringConvertible {
            let name: String
            let key: String
            let plaintext: String
            let ciphertext: String

            var testDescription: String { name }
        }

        static let vectors: [Vector] = [
            Vector(
                name: "Appendix B, AES-128",
                key: "2b7e151628aed2a6abf7158809cf4f3c",
                plaintext: "3243f6a8885a308d313198a2e0370734",
                ciphertext: "3925841d02dc09fbdc118597196a0b32"
            ),
            Vector(
                name: "Appendix C.1, AES-128",
                key: "000102030405060708090a0b0c0d0e0f",
                plaintext: "00112233445566778899aabbccddeeff",
                ciphertext: "69c4e0d86a7b0430d8cdb78070b4c55a"
            ),
            Vector(
                name: "Appendix C.2, AES-192",
                key: "000102030405060708090a0b0c0d0e0f1011121314151617",
                plaintext: "00112233445566778899aabbccddeeff",
                ciphertext: "dda97ca4864cdfe06eaf70a0ec0d7191"
            ),
            Vector(
                name: "Appendix C.3, AES-256",
                key: "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f",
                plaintext: "00112233445566778899aabbccddeeff",
                ciphertext: "8ea2b7ca516745bfeafc49904b496089"
            ),
        ]

        @Test(arguments: vectors)
        func `the cipher gives the standard's ciphertext`(_ vector: Vector) throws {
            let key = try Key(hex(vector.key))
            #expect(try key.encrypt(hex(vector.plaintext)) == hex(vector.ciphertext))
        }

        @Test(arguments: vectors)
        func `the inverse cipher gives the standard's plaintext`(_ vector: Vector) throws {
            let key = try Key(hex(vector.key))
            #expect(try key.decrypt(hex(vector.ciphertext)) == hex(vector.plaintext))
        }

        @Test
        func `the key expansion of Appendix A ends in the standard's last round keys`() throws {
            let aes128 = try Key(hex("2b7e151628aed2a6abf7158809cf4f3c"))
            #expect(aes128.rounds == 10)
            #expect(unsafe aes128.storage.schedule[40] == 0xd014_f9a8)
            #expect(unsafe aes128.storage.schedule[43] == 0xb663_0ca6)
            let aes192 = try Key(hex("8e73b0f7da0e6452c810f32b809079e562f8ead2522c6b7b"))
            #expect(aes192.rounds == 12)
            #expect(unsafe aes192.storage.schedule[51] == 0x0100_2202)
            let aes256 = try Key(hex("603deb1015ca71be2b73aef0857d77811f352c073b6108d72d9810a30914dff4"))
            #expect(aes256.rounds == 14)
            #expect(unsafe aes256.storage.schedule[59] == 0x706c_631e)
        }

        @Test
        func `the S-box has the standard's values and its inverse undoes it`() {
            #expect(Field.substitute(0x00) == 0x63)
            #expect(Field.substitute(0x53) == 0xed)
            #expect(Field.substitute(0xff) == 0x16)
            var seen = Set<UInt8>()
            for value in UInt8.min...UInt8.max {
                seen.insert(Field.substitute(value))
                #expect(Field.inverseSubstitute(Field.substitute(value)) == value)
            }
            #expect(seen.count == 256)
        }

        @Test
        func `multiplication in the field agrees with section 4.2`() {
            #expect(Field.multiply(0x57, 0x83) == 0xc1)
            #expect(Field.multiply(0x57, 0x13) == 0xfe)
            for value in UInt8(1)...UInt8.max {
                #expect(Field.multiply(value, Field.inverse(value)) == 1)
            }
            #expect(Field.inverse(0) == 0)
        }

        @Test(arguments: [16, 24, 32])
        func `blocks encrypted together equal each block encrypted alone`(_ count: Int) throws {
            var generator = SystemRandomNumberGenerator()
            let key = try Key((0..<count).map { _ in UInt8.random(in: .min ... .max, using: &generator) })
            for blocks in Array(0...9) + [31, 32, 33, 65] {
                let plaintext = (0..<blocks).map { _ in Block(UInt128.random(in: .min ... .max, using: &generator)) }
                var ciphertext = plaintext
                var span = ciphertext.mutableSpan
                key.encrypt(&span)
                for block in 0..<blocks {
                    #expect(try ciphertext[block].bytes == key.encrypt(plaintext[block].bytes))
                    #expect(try key.decrypt(ciphertext[block].bytes) == plaintext[block].bytes)
                }
            }
        }

        @Test
        func `a block holds the bits of its bytes, the first byte the most significant`() throws {
            let bits: UInt128 = 0x0011_2233_4455_6677_8899_aabb_ccdd_eeff
            let bytes = hex("00112233445566778899aabbccddeeff")
            #expect(Block(bits).bytes == bytes)
            #expect(try UInt128(Block(bytes)) == bits)
        }

        @Test(arguments: 0..<128)
        func `blocks that differ in one bit are unequal`(_ bit: Int) {
            let bits: UInt128 = 0x0011_2233_4455_6677_8899_aabb_ccdd_eeff
            #expect(Block(bits) == Block(bits))
            #expect(Block(bits).hashValue == Block(bits).hashValue)
            #expect(Block(bits) != Block(bits ^ (1 << UInt128(bit))))
        }

        @Test(arguments: [0, 15, 17, 23, 31, 33])
        func `a key of another length is refused`(_ count: Int) {
            #expect(throws: Error.keyLength(count)) { try Key([UInt8](repeating: 0, count: count)) }
        }

        @Test(arguments: [0, 15, 17, 32])
        func `a block of another length is not encrypted`(_ count: Int) throws {
            let key = try Key([UInt8](repeating: 0, count: 16))
            #expect(throws: Error.blockLength(count)) { try key.encrypt([UInt8](repeating: 0, count: count)) }
        }

        @Test(arguments: [0, 15, 17, 32])
        func `a block of another length is not decrypted`(_ count: Int) throws {
            let key = try Key([UInt8](repeating: 0, count: 16))
            #expect(throws: Error.blockLength(count)) { try key.decrypt([UInt8](repeating: 0, count: count)) }
        }
    }
}
