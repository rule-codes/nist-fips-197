public import NIST_FIPS

extension NIST.FIPS.`197` {
    public struct Key: Sendable {
        var schedule: InlineArray<60, UInt32>

        var planes: InlineArray<120, UInt32>

        public let rounds: Int

        public init(_ bytes: [UInt8]) throws(NIST.FIPS.`197`.Error) {
            let words = bytes.count / 4
            guard bytes.count == 16 || bytes.count == 24 || bytes.count == 32 else {
                throw .keyLength(bytes.count)
            }
            rounds = words + 6
            schedule = InlineArray(repeating: 0)
            for index in 0..<words {
                schedule[index] =
                    UInt32(bytes[4 * index]) << 24 | UInt32(bytes[4 * index + 1]) << 16
                    | UInt32(bytes[4 * index + 2]) << 8 | UInt32(bytes[4 * index + 3])
            }
            var constant: UInt8 = 0x01
            for index in words..<(4 * (rounds + 1)) {
                var word = schedule[index - 1]
                if index % words == 0 {
                    word = Self.substitute((word << 8) | (word >> 24)) ^ (UInt32(constant) << 24)
                    constant = NIST.FIPS.`197`.Field.double(constant)
                } else if words > 6, index % words == 4 {
                    word = Self.substitute(word)
                }
                schedule[index] = schedule[index - words] ^ word
            }
            planes = InlineArray(repeating: 0)
            for round in 0...rounds {
                var state = NIST.FIPS.`197`.State()
                state.p0[0] = schedule[4 * round].byteSwapped
                state.p1[0] = schedule[4 * round].byteSwapped
                state.p2[0] = schedule[4 * round + 1].byteSwapped
                state.p3[0] = schedule[4 * round + 1].byteSwapped
                state.p4[0] = schedule[4 * round + 2].byteSwapped
                state.p5[0] = schedule[4 * round + 2].byteSwapped
                state.p6[0] = schedule[4 * round + 3].byteSwapped
                state.p7[0] = schedule[4 * round + 3].byteSwapped
                state.transpose(lanes: 1)
                let times = round == rounds ? 0 : (4 - round % 4) % 4
                planes[8 * round] = NIST.FIPS.`197`.State.shiftRows(state.p0[0], times: times)
                planes[8 * round + 1] = NIST.FIPS.`197`.State.shiftRows(state.p1[0], times: times)
                planes[8 * round + 2] = NIST.FIPS.`197`.State.shiftRows(state.p2[0], times: times)
                planes[8 * round + 3] = NIST.FIPS.`197`.State.shiftRows(state.p3[0], times: times)
                planes[8 * round + 4] = NIST.FIPS.`197`.State.shiftRows(state.p4[0], times: times)
                planes[8 * round + 5] = NIST.FIPS.`197`.State.shiftRows(state.p5[0], times: times)
                planes[8 * round + 6] = NIST.FIPS.`197`.State.shiftRows(state.p6[0], times: times)
                planes[8 * round + 7] = NIST.FIPS.`197`.State.shiftRows(state.p7[0], times: times)
            }
        }
    }
}

extension NIST.FIPS.`197`.Key {
    static func substitute(_ word: UInt32) -> UInt32 {
        var result: UInt32 = 0
        for shift in stride(from: 24, through: 0, by: -8) {
            let byte = NIST.FIPS.`197`.Field.substitute(UInt8(truncatingIfNeeded: word >> UInt32(shift)))
            result |= UInt32(byte) << UInt32(shift)
        }
        return result
    }

    func add(round: Int, to state: inout NIST.FIPS.`197`.Block) {
        for column in 0..<4 {
            let word = schedule[4 * round + column]
            state.storage[4 * column] ^= UInt8(truncatingIfNeeded: word >> 24)
            state.storage[4 * column + 1] ^= UInt8(truncatingIfNeeded: word >> 16)
            state.storage[4 * column + 2] ^= UInt8(truncatingIfNeeded: word >> 8)
            state.storage[4 * column + 3] ^= UInt8(truncatingIfNeeded: word)
        }
    }
}

extension NIST.FIPS.`197`.Key {
    public func encrypt(_ block: inout NIST.FIPS.`197`.Block) {
        var span = block.storage.mutableSpan
        encrypt(&span)
    }

    public func encrypt(_ blocks: inout MutableSpan<UInt8>) {
        precondition(blocks.count % 16 == 0, "AES encrypts whole blocks of 16 bytes")
        let size = 16 * NIST.FIPS.`197`.State.blocks
        for offset in stride(from: 0, to: blocks.count, by: size) {
            var batch = blocks._mutatingExtracting(offset..<min(offset + size, blocks.count))
            var bytes = batch.mutableBytes
            var state = NIST.FIPS.`197`.State(bytes.bytes)
            state.encrypt(planes.span, rounds: rounds, lanes: (bytes.byteCount + 16) / 32)
            state.write(to: &bytes)
        }
    }

    public func decrypt(_ block: inout NIST.FIPS.`197`.Block) {
        add(round: rounds, to: &block)
        for round in stride(from: rounds - 1, through: 1, by: -1) {
            block.inverseShiftRows()
            block.inverseSubstitute()
            add(round: round, to: &block)
            block.inverseMixColumns()
        }
        block.inverseShiftRows()
        block.inverseSubstitute()
        add(round: 0, to: &block)
    }

    public func encrypt(_ bytes: [UInt8]) throws(NIST.FIPS.`197`.Error) -> [UInt8] {
        var block = try NIST.FIPS.`197`.Block(bytes)
        encrypt(&block)
        return block.bytes
    }

    public func decrypt(_ bytes: [UInt8]) throws(NIST.FIPS.`197`.Error) -> [UInt8] {
        var block = try NIST.FIPS.`197`.Block(bytes)
        decrypt(&block)
        return block.bytes
    }
}
