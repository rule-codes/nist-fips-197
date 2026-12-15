public import NIST_FIPS

extension NIST.FIPS.`197` {
    public enum Field {}
}

extension NIST.FIPS.`197`.Field {
    @inlinable
    public static func double(_ value: UInt8) -> UInt8 {
        (value << 1) ^ (0x1b & (0 &- (value >> 7)))
    }

    @inlinable
    public static func multiply(_ left: UInt8, _ right: UInt8) -> UInt8 {
        var left = left
        var right = right
        var product: UInt8 = 0
        for _ in 0..<8 {
            product ^= left & (0 &- (right & 1))
            left = double(left)
            right >>= 1
        }
        return product
    }

    @inlinable
    public static func inverse(_ value: UInt8) -> UInt8 {
        let power2 = multiply(value, value)
        let power3 = multiply(power2, value)
        let power12 = multiply(multiply(power3, power3), multiply(power3, power3))
        let power15 = multiply(power12, power3)
        var power240 = power15
        for _ in 0..<4 {
            power240 = multiply(power240, power240)
        }
        return multiply(multiply(power240, power12), power2)
    }

    @inlinable
    public static func substitute(_ value: UInt8) -> UInt8 {
        let inverted = inverse(value)
        return inverted ^ inverted.rotated(1) ^ inverted.rotated(2) ^ inverted.rotated(3) ^ inverted.rotated(4) ^ 0x63
    }

    @inlinable
    public static func inverseSubstitute(_ value: UInt8) -> UInt8 {
        inverse(value.rotated(1) ^ value.rotated(3) ^ value.rotated(6) ^ 0x05)
    }
}

extension UInt8 {
    @usableFromInline
    func rotated(_ count: UInt8) -> UInt8 {
        (self << count) | (self >> (8 - count))
    }
}
