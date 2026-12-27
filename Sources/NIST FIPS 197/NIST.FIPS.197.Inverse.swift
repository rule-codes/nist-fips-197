internal import NIST_FIPS

extension NIST.FIPS.`197` {
    struct Inverse {
        var bytes: InlineArray<16, UInt8>

        init(_ block: NIST.FIPS.`197`.Block) {
            let columns = block.columns
            bytes = InlineArray(repeating: 0)
            for index in 0..<16 {
                bytes[index] = UInt8(truncatingIfNeeded: columns[index / 4] >> UInt32(8 * (index % 4)))
            }
        }
    }
}

extension NIST.FIPS.`197`.Inverse {
    var block: NIST.FIPS.`197`.Block {
        var columns = InlineArray<4, UInt32>(repeating: 0)
        for index in 0..<16 {
            columns[index / 4] |= UInt32(bytes[index]) << UInt32(8 * (index % 4))
        }
        return NIST.FIPS.`197`.Block(columns)
    }

    mutating func inverseSubstitute() {
        for index in 0..<16 {
            bytes[index] = NIST.FIPS.`197`.Field.inverseSubstitute(bytes[index])
        }
    }

    mutating func inverseShiftRows() {
        let state = bytes
        for row in 1..<4 {
            for column in 0..<4 {
                bytes[row + 4 * ((column + row) % 4)] = state[row + 4 * column]
            }
        }
    }

    mutating func inverseMixColumns() {
        for column in 0..<4 {
            let a0 = bytes[4 * column]
            let a1 = bytes[4 * column + 1]
            let a2 = bytes[4 * column + 2]
            let a3 = bytes[4 * column + 3]
            let field = NIST.FIPS.`197`.Field.self
            bytes[4 * column] =
                field.multiply(a0, 0x0e) ^ field.multiply(a1, 0x0b) ^ field.multiply(a2, 0x0d) ^ field.multiply(a3, 0x09)
            bytes[4 * column + 1] =
                field.multiply(a0, 0x09) ^ field.multiply(a1, 0x0e) ^ field.multiply(a2, 0x0b) ^ field.multiply(a3, 0x0d)
            bytes[4 * column + 2] =
                field.multiply(a0, 0x0d) ^ field.multiply(a1, 0x09) ^ field.multiply(a2, 0x0e) ^ field.multiply(a3, 0x0b)
            bytes[4 * column + 3] =
                field.multiply(a0, 0x0b) ^ field.multiply(a1, 0x0d) ^ field.multiply(a2, 0x09) ^ field.multiply(a3, 0x0e)
        }
    }

    mutating func decrypt(_ key: NIST.FIPS.`197`.Key) {
        for step in 0...14 {
            let round = 14 - step
            guard round <= key.rounds else { continue }
            if round < key.rounds {
                inverseShiftRows()
                inverseSubstitute()
            }
            for column in 0..<4 {
                let word = unsafe key.storage.schedule[4 * round + column]
                bytes[4 * column] ^= UInt8(truncatingIfNeeded: word >> 24)
                bytes[4 * column + 1] ^= UInt8(truncatingIfNeeded: word >> 16)
                bytes[4 * column + 2] ^= UInt8(truncatingIfNeeded: word >> 8)
                bytes[4 * column + 3] ^= UInt8(truncatingIfNeeded: word)
            }
            if round < key.rounds, round > 0 {
                inverseMixColumns()
            }
        }
    }
}
