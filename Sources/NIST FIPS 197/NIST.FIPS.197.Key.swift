public import NIST_FIPS

extension NIST.FIPS.`197` {
    public struct Key: Sendable {
        var schedule: InlineArray<60, UInt32>

        var planes: InlineArray<15, InlineArray<8, UInt32>>

        public let rounds: Int

        public init(_ bytes: [UInt8]) throws(NIST.FIPS.`197`.Error) {
            schedule = InlineArray(repeating: 0)
            planes = InlineArray(repeating: InlineArray(repeating: 0))
            switch bytes.count {
            case 16:
                rounds = 10
                expand(bytes, words: 4, rounds: 10)

            case 24:
                rounds = 12
                expand(bytes, words: 6, rounds: 12)

            case 32:
                rounds = 14
                expand(bytes, words: 8, rounds: 14)

            default:
                throw .keyLength(bytes.count)
            }
        }
    }
}

extension NIST.FIPS.`197`.Key {
    private mutating func expand(_ bytes: [UInt8], words: Int, rounds: Int) {
        var window = InlineArray<8, UInt32>(repeating: 0)
        for index in 0..<32 {
            guard index < bytes.count else { break }
            window[index / 4] = window[index / 4] << 8 | UInt32(bytes[index])
        }
        var constant: UInt8 = 0x01
        var word: UInt32 = 0
        for index in 0..<(4 * (rounds + 1)) {
            if index >= words {
                if index % words == 0 {
                    word = Self.substitute((word << 8) | (word >> 24)) ^ (UInt32(constant) << 24)
                    constant = NIST.FIPS.`197`.Field.double(constant)
                } else if words > 6, index % words == 4 {
                    word = Self.substitute(word)
                }
                window[index % words] ^= word
            }
            word = window[index % words]
            schedule[index] = word
        }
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
            planes[round] = [
                NIST.FIPS.`197`.State.shiftRows(state.p0[0], times: times),
                NIST.FIPS.`197`.State.shiftRows(state.p1[0], times: times),
                NIST.FIPS.`197`.State.shiftRows(state.p2[0], times: times),
                NIST.FIPS.`197`.State.shiftRows(state.p3[0], times: times),
                NIST.FIPS.`197`.State.shiftRows(state.p4[0], times: times),
                NIST.FIPS.`197`.State.shiftRows(state.p5[0], times: times),
                NIST.FIPS.`197`.State.shiftRows(state.p6[0], times: times),
                NIST.FIPS.`197`.State.shiftRows(state.p7[0], times: times),
            ]
        }
    }
}

extension NIST.FIPS.`197`.Key {
    static func substitute(_ word: UInt32) -> UInt32 {
        var result: UInt32 = 0
        for index in 0..<4 {
            let shift = UInt32(8 * index)
            result |= UInt32(NIST.FIPS.`197`.Field.substitute(UInt8(truncatingIfNeeded: word >> shift))) << shift
        }
        return result
    }
}

extension NIST.FIPS.`197`.Key {
    public func encrypt(_ block: inout NIST.FIPS.`197`.Block) {
        let columns = block.columns
        var state = NIST.FIPS.`197`.State()
        state.p0[0] = columns[0]
        state.p2[0] = columns[1]
        state.p4[0] = columns[2]
        state.p6[0] = columns[3]
        encrypt(&state, lanes: 1)
        block = NIST.FIPS.`197`.Block([state.p0[0], state.p2[0], state.p4[0], state.p6[0]])
    }

    public func encrypt(_ blocks: inout MutableSpan<NIST.FIPS.`197`.Block>) {
        for start in blocks.indices where start % 32 == 0 {
            var state = NIST.FIPS.`197`.State()
            state.load(blocks, from: start)
            let rest = (start..<blocks.count).count
            if rest < 32 {
                encrypt(&state, lanes: (rest + 1) / 2)
            } else {
                encrypt(&state, lanes: 16)
            }
            state.write(to: &blocks, from: start)
        }
    }

    func encrypt(_ state: inout NIST.FIPS.`197`.State, lanes: Int) {
        state.transpose(lanes: lanes)
        let keys = planes.span
        for round in keys.indices {
            if round > 0 {
                state.substitute(lanes: lanes)
                if round < rounds {
                    state.mixColumns(shiftedBy: round % 4, lanes: lanes)
                } else if round % 4 == 2 {
                    state.shiftRowsTwice(lanes: lanes)
                }
            }
            state.add(keys[round], lanes: lanes)
            if round == rounds { break }
        }
        state.transpose(lanes: lanes)
    }

    public func decrypt(_ block: inout NIST.FIPS.`197`.Block) {
        var state = NIST.FIPS.`197`.Inverse(block)
        state.decrypt(self)
        block = state.block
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
