public import NIST_FIPS

extension NIST.FIPS.`197` {
    public struct Block: Sendable, BitwiseCopyable {
        @usableFromInline
        var first: UInt64

        @usableFromInline
        var second: UInt64

        public init(_ bytes: [UInt8]) throws(NIST.FIPS.`197`.Error) {
            guard bytes.count == 16 else {
                throw .blockLength(bytes.count)
            }
            var bits: UInt128 = 0
            for byte in bytes {
                bits = bits << 8 | UInt128(byte)
            }
            self.init(bits)
        }

        @inlinable
        public init(_ bits: UInt128) {
            first = UInt64(truncatingIfNeeded: bits >> 64).byteSwapped
            second = UInt64(truncatingIfNeeded: bits).byteSwapped
        }
    }
}

extension NIST.FIPS.`197`.Block {
    @inline(__always)
    init(_ columns: InlineArray<4, UInt32>) {
        first = UInt64(columns[1]) << 32 | UInt64(columns[0])
        second = UInt64(columns[3]) << 32 | UInt64(columns[2])
    }

    var columns: InlineArray<4, UInt32> {
        @inline(__always)
        get {
            [
                UInt32(truncatingIfNeeded: first),
                UInt32(truncatingIfNeeded: first >> 32),
                UInt32(truncatingIfNeeded: second),
                UInt32(truncatingIfNeeded: second >> 32),
            ]
        }
    }
}

extension NIST.FIPS.`197`.Block {
    public var bytes: [UInt8] {
        let bits = UInt128(self)
        var result: [UInt8] = []
        result.reserveCapacity(16)
        for index in 0..<16 {
            result.append(UInt8(truncatingIfNeeded: bits >> UInt128(120 - 8 * index)))
        }
        return result
    }
}

extension UInt128 {
    @inlinable
    public init(_ block: NIST.FIPS.`197`.Block) {
        self = UInt128(block.first.byteSwapped) << 64 | UInt128(block.second.byteSwapped)
    }
}

extension NIST.FIPS.`197`.Block: Equatable {
    @inlinable
    public static func == (lhs: Self, rhs: Self) -> Bool {
        ((lhs.first ^ rhs.first) | (lhs.second ^ rhs.second)) == 0
    }
}

extension NIST.FIPS.`197`.Block: Hashable {
    @inlinable
    public func hash(into hasher: inout Hasher) {
        hasher.combine(first)
        hasher.combine(second)
    }
}
