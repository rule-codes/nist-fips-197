public import NIST_FIPS

extension NIST.FIPS.`197` {
    public struct Block: Sendable {
        @usableFromInline
        var storage: InlineArray<16, UInt8>

        public init() {
            storage = InlineArray(repeating: 0)
        }

        public init(_ bytes: [UInt8]) {
            precondition(bytes.count == 16, "an AES block is 16 bytes")
            storage = InlineArray(repeating: 0)
            for index in 0..<16 {
                storage[index] = bytes[index]
            }
        }
    }
}

extension NIST.FIPS.`197`.Block {
    mutating func substitute() {
        for index in 0..<16 {
            storage[index] = NIST.FIPS.`197`.Field.substitute(storage[index])
        }
    }

    mutating func inverseSubstitute() {
        for index in 0..<16 {
            storage[index] = NIST.FIPS.`197`.Field.inverseSubstitute(storage[index])
        }
    }

    mutating func shiftRows() {
        let state = storage
        for row in 1..<4 {
            for column in 0..<4 {
                storage[row + 4 * column] = state[row + 4 * ((column + row) % 4)]
            }
        }
    }

    mutating func inverseShiftRows() {
        let state = storage
        for row in 1..<4 {
            for column in 0..<4 {
                storage[row + 4 * ((column + row) % 4)] = state[row + 4 * column]
            }
        }
    }

    mutating func mixColumns() {
        for column in 0..<4 {
            let a0 = storage[4 * column]
            let a1 = storage[4 * column + 1]
            let a2 = storage[4 * column + 2]
            let a3 = storage[4 * column + 3]
            let all = a0 ^ a1 ^ a2 ^ a3
            storage[4 * column] = a0 ^ all ^ NIST.FIPS.`197`.Field.double(a0 ^ a1)
            storage[4 * column + 1] = a1 ^ all ^ NIST.FIPS.`197`.Field.double(a1 ^ a2)
            storage[4 * column + 2] = a2 ^ all ^ NIST.FIPS.`197`.Field.double(a2 ^ a3)
            storage[4 * column + 3] = a3 ^ all ^ NIST.FIPS.`197`.Field.double(a3 ^ a0)
        }
    }

    mutating func inverseMixColumns() {
        for column in 0..<4 {
            let a0 = storage[4 * column]
            let a1 = storage[4 * column + 1]
            let a2 = storage[4 * column + 2]
            let a3 = storage[4 * column + 3]
            let field = NIST.FIPS.`197`.Field.self
            storage[4 * column] =
                field.multiply(a0, 0x0e) ^ field.multiply(a1, 0x0b) ^ field.multiply(a2, 0x0d) ^ field.multiply(a3, 0x09)
            storage[4 * column + 1] =
                field.multiply(a0, 0x09) ^ field.multiply(a1, 0x0e) ^ field.multiply(a2, 0x0b) ^ field.multiply(a3, 0x0d)
            storage[4 * column + 2] =
                field.multiply(a0, 0x0d) ^ field.multiply(a1, 0x09) ^ field.multiply(a2, 0x0e) ^ field.multiply(a3, 0x0b)
            storage[4 * column + 3] =
                field.multiply(a0, 0x0b) ^ field.multiply(a1, 0x0d) ^ field.multiply(a2, 0x09) ^ field.multiply(a3, 0x0e)
        }
    }
}

extension NIST.FIPS.`197`.Block {
    public var bytes: [UInt8] {
        var result: [UInt8] = []
        result.reserveCapacity(16)
        for index in 0..<16 {
            result.append(storage[index])
        }
        return result
    }
}

extension NIST.FIPS.`197`.Block: Equatable {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        var difference: UInt8 = 0
        for index in 0..<16 {
            difference |= lhs.storage[index] ^ rhs.storage[index]
        }
        return difference == 0
    }
}
