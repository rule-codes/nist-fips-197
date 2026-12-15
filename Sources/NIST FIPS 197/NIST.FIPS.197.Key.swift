public import NIST_FIPS

extension NIST.FIPS.`197` {
    public struct Key: Sendable {
        @usableFromInline
        var schedule: InlineArray<60, UInt32>

        @usableFromInline
        var planes: InlineArray<120, NIST.FIPS.`197`.Plane>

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
            planes = InlineArray(repeating: NIST.FIPS.`197`.Plane())
            for round in 0...rounds {
                var columns = InlineArray<32, UInt32>(repeating: 0)
                for index in 0..<32 {
                    columns[index] = schedule[4 * round + index % 4].byteSwapped
                }
                let state = NIST.FIPS.`197`.State(columns: columns)
                planes[8 * round] = state.p0
                planes[8 * round + 1] = state.p1
                planes[8 * round + 2] = state.p2
                planes[8 * round + 3] = state.p3
                planes[8 * round + 4] = state.p4
                planes[8 * round + 5] = state.p5
                planes[8 * round + 6] = state.p6
                planes[8 * round + 7] = state.p7
            }
        }
    }
}

extension NIST.FIPS.`197`.Key {
    public var count: Int { (rounds - 6) * 4 }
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

    @inlinable
    public func encrypt(_ blocks: inout MutableSpan<UInt8>) {
        precondition(blocks.count % 16 == 0, "AES encrypts whole blocks of 16 bytes")
        var offset = 0
        while offset < blocks.count {
            let count = min(8, (blocks.count - offset) / 16)
            var columns = InlineArray<32, UInt32>(repeating: 0)
            for column in 0..<(4 * count) {
                let index = offset + 4 * column
                columns[column] =
                    UInt32(blocks[index]) | UInt32(blocks[index + 1]) << 8
                    | UInt32(blocks[index + 2]) << 16 | UInt32(blocks[index + 3]) << 24
            }
            var state = NIST.FIPS.`197`.State(columns: columns)
            state.encrypt(planes, rounds: rounds)
            columns = state.columns
            for column in 0..<(4 * count) {
                let index = offset + 4 * column
                let word = columns[column]
                blocks[index] = UInt8(truncatingIfNeeded: word)
                blocks[index + 1] = UInt8(truncatingIfNeeded: word >> 8)
                blocks[index + 2] = UInt8(truncatingIfNeeded: word >> 16)
                blocks[index + 3] = UInt8(truncatingIfNeeded: word >> 24)
            }
            offset += 128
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

    public func encrypt(_ bytes: [UInt8]) -> [UInt8] {
        var block = NIST.FIPS.`197`.Block(bytes)
        encrypt(&block)
        return block.bytes
    }

    public func decrypt(_ bytes: [UInt8]) -> [UInt8] {
        var block = NIST.FIPS.`197`.Block(bytes)
        decrypt(&block)
        return block.bytes
    }
}
