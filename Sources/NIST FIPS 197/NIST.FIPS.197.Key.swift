internal import CPU
public import NIST_FIPS

extension NIST.FIPS.`197` {
    public struct Key: Sendable {
        let storage: Storage

        public let rounds: Int

        public init(_ bytes: [UInt8]) throws(NIST.FIPS.`197`.Error) {
            CPU.Secret.mark(bytes.span.bytes)
            let storage = Storage()
            self.storage = storage
            switch bytes.count {
            case 16:
                rounds = 10
                storage.expand(bytes, words: 4, rounds: 10)

            case 24:
                rounds = 12
                storage.expand(bytes, words: 6, rounds: 12)

            case 32:
                rounds = 14
                storage.expand(bytes, words: 8, rounds: 14)

            default:
                throw .keyLength(bytes.count)
            }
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
        let keys = unsafe storage.planes.span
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
