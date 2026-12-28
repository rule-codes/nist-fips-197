import NIST_FIPS_197
import Testing

@Suite
struct `NIST.FIPS.197 ACVP Tests` {

    static func blocks(_ text: String) throws -> [NIST.FIPS.`197`.Block] {
        let bytes = hex(text)
        return try stride(from: 0, to: bytes.count, by: 16).map { start in
            try NIST.FIPS.`197`.Block(Array(bytes[start..<min(start + 16, bytes.count)]))
        }
    }

    static func bytes(_ blocks: [NIST.FIPS.`197`.Block]) -> [UInt8] {
        blocks.flatMap(\.bytes)
    }

    static func next(key: [UInt8], previous: [UInt8], last: [UInt8]) -> [UInt8] {
        let feedback = (previous + last).suffix(key.count)
        return zip(key, feedback).map { $0 ^ $1 }
    }

    static func steps(of chain: ACVP.Chain) throws -> [ACVP.Step] {
        var key = hex(chain.key)
        var input = hex(chain.input)
        var steps: [ACVP.Step] = []
        for _ in chain.steps.indices {
            let schedule = try NIST.FIPS.`197`.Key(key)
            var block = try NIST.FIPS.`197`.Block(input)
            var previous = block
            for _ in 0..<1000 {
                previous = block
                if chain.isEncryption {
                    schedule.encrypt(&block)
                } else {
                    schedule.decrypt(&block)
                }
            }
            let output = block.bytes
            steps.append(
                ACVP.Step(
                    key: text(key),
                    plaintext: text(chain.isEncryption ? input : output),
                    ciphertext: text(chain.isEncryption ? output : input)
                )
            )
            key = next(key: key, previous: previous.bytes, last: output)
            input = output
        }
        return steps
    }

    static func text(_ bytes: [UInt8]) -> String {
        let digits = Array("0123456789ABCDEF")
        return String(bytes.flatMap { [digits[Int($0 >> 4)], digits[Int($0 & 0x0f)]] })
    }

    @Test
    func `the sample files hold every case`() {
        #expect(ACVP.ECB.samples.count == 2138)
        #expect(ACVP.ECB.chains.count == 6)
        #expect(ACVP.ECB.chains.allSatisfy { $0.steps.count == 100 })
    }

    @Test(arguments: ACVP.ECB.samples)
    func `each block gives the output NIST states`(sample: ACVP.Sample) throws {
        let key = try NIST.FIPS.`197`.Key(hex(sample.key))
        var blocks = try Self.blocks(sample.input)
        for index in blocks.indices {
            if sample.isEncryption {
                key.encrypt(&blocks[index])
            } else {
                key.decrypt(&blocks[index])
            }
        }
        #expect(Self.bytes(blocks) == hex(sample.output))
    }

    @Test(arguments: ACVP.ECB.samples.filter(\.isEncryption))
    func `blocks encrypted together give the output NIST states`(sample: ACVP.Sample) throws {
        let key = try NIST.FIPS.`197`.Key(hex(sample.key))
        var blocks = try Self.blocks(sample.input)
        var span = blocks.mutableSpan
        key.encrypt(&span)
        #expect(Self.bytes(blocks) == hex(sample.output))
    }

    @Test(arguments: ACVP.ECB.chains)
    func `a Monte Carlo chain gives every step NIST states`(chain: ACVP.Chain) throws {
        #expect(try Self.steps(of: chain) == chain.steps)
    }
}
