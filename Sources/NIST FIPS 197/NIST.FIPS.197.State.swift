public import NIST_FIPS

extension NIST.FIPS.`197` {
    @usableFromInline
    typealias Plane = SIMD2<UInt64>
}

extension NIST.FIPS.`197` {
    @usableFromInline
    struct State: Sendable {
        @usableFromInline var p0: NIST.FIPS.`197`.Plane
        @usableFromInline var p1: NIST.FIPS.`197`.Plane
        @usableFromInline var p2: NIST.FIPS.`197`.Plane
        @usableFromInline var p3: NIST.FIPS.`197`.Plane
        @usableFromInline var p4: NIST.FIPS.`197`.Plane
        @usableFromInline var p5: NIST.FIPS.`197`.Plane
        @usableFromInline var p6: NIST.FIPS.`197`.Plane
        @usableFromInline var p7: NIST.FIPS.`197`.Plane

        @inlinable @inline(__always)
        init(
            p0: NIST.FIPS.`197`.Plane,
            p1: NIST.FIPS.`197`.Plane,
            p2: NIST.FIPS.`197`.Plane,
            p3: NIST.FIPS.`197`.Plane,
            p4: NIST.FIPS.`197`.Plane,
            p5: NIST.FIPS.`197`.Plane,
            p6: NIST.FIPS.`197`.Plane,
            p7: NIST.FIPS.`197`.Plane
        ) {
            self.p0 = p0
            self.p1 = p1
            self.p2 = p2
            self.p3 = p3
            self.p4 = p4
            self.p5 = p5
            self.p6 = p6
            self.p7 = p7
        }
    }
}

extension NIST.FIPS.`197`.State {
    @inlinable @inline(__always)
    init(columns: InlineArray<32, UInt32>) {
        var w0 = Self.word(columns, block: 0, half: 0)
        var w1 = Self.word(columns, block: 1, half: 0)
        var w2 = Self.word(columns, block: 2, half: 0)
        var w3 = Self.word(columns, block: 3, half: 0)
        var w4 = Self.word(columns, block: 0, half: 1)
        var w5 = Self.word(columns, block: 1, half: 1)
        var w6 = Self.word(columns, block: 2, half: 1)
        var w7 = Self.word(columns, block: 3, half: 1)
        Self.transpose(&w0, &w1, &w2, &w3, &w4, &w5, &w6, &w7)
        self.init(p0: w0, p1: w1, p2: w2, p3: w3, p4: w4, p5: w5, p6: w6, p7: w7)
    }

    @inlinable @inline(__always)
    var columns: InlineArray<32, UInt32> {
        var w0 = p0
        var w1 = p1
        var w2 = p2
        var w3 = p3
        var w4 = p4
        var w5 = p5
        var w6 = p6
        var w7 = p7
        Self.transpose(&w0, &w1, &w2, &w3, &w4, &w5, &w6, &w7)
        var result = InlineArray<32, UInt32>(repeating: 0)
        Self.unword(w0, into: &result, block: 0, half: 0)
        Self.unword(w1, into: &result, block: 1, half: 0)
        Self.unword(w2, into: &result, block: 2, half: 0)
        Self.unword(w3, into: &result, block: 3, half: 0)
        Self.unword(w4, into: &result, block: 0, half: 1)
        Self.unword(w5, into: &result, block: 1, half: 1)
        Self.unword(w6, into: &result, block: 2, half: 1)
        Self.unword(w7, into: &result, block: 3, half: 1)
        return result
    }

    @inlinable @inline(__always)
    static func word(_ columns: InlineArray<32, UInt32>, block: Int, half: Int) -> NIST.FIPS.`197`.Plane {
        let low = 4 * block + half
        let high = 16 + low
        return NIST.FIPS.`197`.Plane(
            spread(columns[low]) | spread(columns[low + 2]) << 8,
            spread(columns[high]) | spread(columns[high + 2]) << 8
        )
    }

    @inlinable @inline(__always)
    static func unword(
        _ word: NIST.FIPS.`197`.Plane,
        into columns: inout InlineArray<32, UInt32>,
        block: Int,
        half: Int
    ) {
        let low = 4 * block + half
        let high = 16 + low
        columns[low] = gather(word[0])
        columns[low + 2] = gather(word[0] >> 8)
        columns[high] = gather(word[1])
        columns[high + 2] = gather(word[1] >> 8)
    }

    @inlinable @inline(__always)
    static func spread(_ column: UInt32) -> UInt64 {
        var value = UInt64(column)
        value = (value | value << 16) & 0x0000_FFFF_0000_FFFF
        return (value | value << 8) & 0x00FF_00FF_00FF_00FF
    }

    @inlinable @inline(__always)
    static func gather(_ value: UInt64) -> UInt32 {
        var value = value & 0x00FF_00FF_00FF_00FF
        value = (value | value >> 8) & 0x0000_FFFF_0000_FFFF
        return UInt32(truncatingIfNeeded: value | value >> 16)
    }

    @inlinable @inline(__always)
    static func transpose(
        _ w0: inout NIST.FIPS.`197`.Plane,
        _ w1: inout NIST.FIPS.`197`.Plane,
        _ w2: inout NIST.FIPS.`197`.Plane,
        _ w3: inout NIST.FIPS.`197`.Plane,
        _ w4: inout NIST.FIPS.`197`.Plane,
        _ w5: inout NIST.FIPS.`197`.Plane,
        _ w6: inout NIST.FIPS.`197`.Plane,
        _ w7: inout NIST.FIPS.`197`.Plane
    ) {
        exchange(&w0, &w1, mask: 0x5555_5555_5555_5555, distance: 1)
        exchange(&w2, &w3, mask: 0x5555_5555_5555_5555, distance: 1)
        exchange(&w4, &w5, mask: 0x5555_5555_5555_5555, distance: 1)
        exchange(&w6, &w7, mask: 0x5555_5555_5555_5555, distance: 1)
        exchange(&w0, &w2, mask: 0x3333_3333_3333_3333, distance: 2)
        exchange(&w1, &w3, mask: 0x3333_3333_3333_3333, distance: 2)
        exchange(&w4, &w6, mask: 0x3333_3333_3333_3333, distance: 2)
        exchange(&w5, &w7, mask: 0x3333_3333_3333_3333, distance: 2)
        exchange(&w0, &w4, mask: 0x0F0F_0F0F_0F0F_0F0F, distance: 4)
        exchange(&w1, &w5, mask: 0x0F0F_0F0F_0F0F_0F0F, distance: 4)
        exchange(&w2, &w6, mask: 0x0F0F_0F0F_0F0F_0F0F, distance: 4)
        exchange(&w3, &w7, mask: 0x0F0F_0F0F_0F0F_0F0F, distance: 4)
    }

    @inlinable @inline(__always)
    static func exchange(
        _ lower: inout NIST.FIPS.`197`.Plane,
        _ upper: inout NIST.FIPS.`197`.Plane,
        mask: UInt64,
        distance: UInt64
    ) {
        let difference = ((lower &>> distance) ^ upper) & NIST.FIPS.`197`.Plane(repeating: mask)
        upper ^= difference
        lower ^= difference &<< distance
    }
}

extension NIST.FIPS.`197`.State {
    @inlinable @inline(__always)
    mutating func add(_ key: borrowing InlineArray<120, NIST.FIPS.`197`.Plane>, round: Int) {
        let base = 8 * round
        p0 ^= key[base]
        p1 ^= key[base + 1]
        p2 ^= key[base + 2]
        p3 ^= key[base + 3]
        p4 ^= key[base + 4]
        p5 ^= key[base + 5]
        p6 ^= key[base + 6]
        p7 ^= key[base + 7]
    }

    @inlinable @inline(__always)
    mutating func substitute() {
        let x0 = p7
        let x1 = p6
        let x2 = p5
        let x3 = p4
        let x4 = p3
        let x5 = p2
        let x6 = p1
        let x7 = p0

        let y14 = x3 ^ x5
        let y13 = x0 ^ x6
        let y9 = x0 ^ x3
        let y8 = x0 ^ x5
        let t0 = x1 ^ x2
        let y1 = t0 ^ x7
        let y4 = y1 ^ x3
        let y12 = y13 ^ y14
        let y2 = y1 ^ x0
        let y5 = y1 ^ x6
        let y3 = y5 ^ y8
        let t1 = x4 ^ y12
        let y15 = t1 ^ x5
        let y20 = t1 ^ x1
        let y6 = y15 ^ x7
        let y10 = y15 ^ t0
        let y11 = y20 ^ y9
        let y7 = x7 ^ y11
        let y17 = y10 ^ y11
        let y19 = y10 ^ y8
        let y16 = t0 ^ y11
        let y21 = y13 ^ y16
        let y18 = x0 ^ y16

        let t2 = y12 & y15
        let t3 = y3 & y6
        let t4 = t3 ^ t2
        let t5 = y4 & x7
        let t6 = t5 ^ t2
        let t7 = y13 & y16
        let t8 = y5 & y1
        let t9 = t8 ^ t7
        let t10 = y2 & y7
        let t11 = t10 ^ t7
        let t12 = y9 & y11
        let t13 = y14 & y17
        let t14 = t13 ^ t12
        let t15 = y8 & y10
        let t16 = t15 ^ t12
        let t17 = t4 ^ t14
        let t18 = t6 ^ t16
        let t19 = t9 ^ t14
        let t20 = t11 ^ t16
        let t21 = t17 ^ y20
        let t22 = t18 ^ y19
        let t23 = t19 ^ y21
        let t24 = t20 ^ y18

        let t25 = t21 ^ t22
        let t26 = t21 & t23
        let t27 = t24 ^ t26
        let t28 = t25 & t27
        let t29 = t28 ^ t22
        let t30 = t23 ^ t24
        let t31 = t22 ^ t26
        let t32 = t31 & t30
        let t33 = t32 ^ t24
        let t34 = t23 ^ t33
        let t35 = t27 ^ t33
        let t36 = t24 & t35
        let t37 = t36 ^ t34
        let t38 = t27 ^ t36
        let t39 = t29 & t38
        let t40 = t25 ^ t39

        let t41 = t40 ^ t37
        let t42 = t29 ^ t33
        let t43 = t29 ^ t40
        let t44 = t33 ^ t37
        let t45 = t42 ^ t41
        let z0 = t44 & y15
        let z1 = t37 & y6
        let z2 = t33 & x7
        let z3 = t43 & y16
        let z4 = t40 & y1
        let z5 = t29 & y7
        let z6 = t42 & y11
        let z7 = t45 & y17
        let z8 = t41 & y10
        let z9 = t44 & y12
        let z10 = t37 & y3
        let z11 = t33 & y4
        let z12 = t43 & y13
        let z13 = t40 & y5
        let z14 = t29 & y2
        let z15 = t42 & y9
        let z16 = t45 & y14
        let z17 = t41 & y8

        let t46 = z15 ^ z16
        let t47 = z10 ^ z11
        let t48 = z5 ^ z13
        let t49 = z9 ^ z10
        let t50 = z2 ^ z12
        let t51 = z2 ^ z5
        let t52 = z7 ^ z8
        let t53 = z0 ^ z3
        let t54 = z6 ^ z7
        let t55 = z16 ^ z17
        let t56 = z12 ^ t48
        let t57 = t50 ^ t53
        let t58 = z4 ^ t46
        let t59 = z3 ^ t54
        let t60 = t46 ^ t57
        let t61 = z14 ^ t57
        let t62 = t52 ^ t58
        let t63 = t49 ^ t58
        let t64 = z4 ^ t59
        let t65 = t61 ^ t62
        let t66 = z1 ^ t63
        let s0 = t59 ^ t63
        let s6 = t56 ^ ~t62
        let s7 = t48 ^ ~t60
        let t67 = t64 ^ t65
        let s3 = t53 ^ t66
        let s4 = t51 ^ t66
        let s5 = t47 ^ t65
        let s1 = t64 ^ ~s3
        let s2 = t55 ^ ~t67

        p7 = s0
        p6 = s1
        p5 = s2
        p4 = s3
        p3 = s4
        p2 = s5
        p1 = s6
        p0 = s7
    }

    @inlinable @inline(__always)
    static func shift(_ plane: NIST.FIPS.`197`.Plane) -> NIST.FIPS.`197`.Plane {
        let row0 = plane & NIST.FIPS.`197`.Plane(repeating: 0x0000_0000_0000_FFFF)
        let row1 =
            ((plane &>> 4) & NIST.FIPS.`197`.Plane(repeating: 0x0000_0000_0FFF_0000))
            | ((plane &<< 12) & NIST.FIPS.`197`.Plane(repeating: 0x0000_0000_F000_0000))
        let row2 =
            ((plane &>> 8) & NIST.FIPS.`197`.Plane(repeating: 0x0000_00FF_0000_0000))
            | ((plane &<< 8) & NIST.FIPS.`197`.Plane(repeating: 0x0000_FF00_0000_0000))
        let row3 =
            ((plane &>> 12) & NIST.FIPS.`197`.Plane(repeating: 0x000F_0000_0000_0000))
            | ((plane &<< 4) & NIST.FIPS.`197`.Plane(repeating: 0xFFF0_0000_0000_0000))
        return row0 | row1 | row2 | row3
    }

    @inlinable @inline(__always)
    mutating func shiftRows() {
        p0 = Self.shift(p0)
        p1 = Self.shift(p1)
        p2 = Self.shift(p2)
        p3 = Self.shift(p3)
        p4 = Self.shift(p4)
        p5 = Self.shift(p5)
        p6 = Self.shift(p6)
        p7 = Self.shift(p7)
    }

    @inlinable @inline(__always)
    mutating func mixColumns() {
        let r0 = Self.up(p0)
        let r1 = Self.up(p1)
        let r2 = Self.up(p2)
        let r3 = Self.up(p3)
        let r4 = Self.up(p4)
        let r5 = Self.up(p5)
        let r6 = Self.up(p6)
        let r7 = Self.up(p7)
        let t0 = p0 ^ r0
        let t1 = p1 ^ r1
        let t2 = p2 ^ r2
        let t3 = p3 ^ r3
        let t4 = p4 ^ r4
        let t5 = p5 ^ r5
        let t6 = p6 ^ r6
        let t7 = p7 ^ r7
        p0 = t7 ^ r0 ^ Self.half(t0)
        p1 = t0 ^ t7 ^ r1 ^ Self.half(t1)
        p2 = t1 ^ r2 ^ Self.half(t2)
        p3 = t2 ^ t7 ^ r3 ^ Self.half(t3)
        p4 = t3 ^ t7 ^ r4 ^ Self.half(t4)
        p5 = t4 ^ r5 ^ Self.half(t5)
        p6 = t5 ^ r6 ^ Self.half(t6)
        p7 = t6 ^ r7 ^ Self.half(t7)
    }

    @inlinable @inline(__always)
    static func up(_ plane: NIST.FIPS.`197`.Plane) -> NIST.FIPS.`197`.Plane {
        (plane &>> 16) &+ (plane &<< 48)
    }

    @inlinable @inline(__always)
    static func half(_ plane: NIST.FIPS.`197`.Plane) -> NIST.FIPS.`197`.Plane {
        (plane &>> 32) &+ (plane &<< 32)
    }

    @inlinable @inline(__always)
    mutating func encrypt(_ key: borrowing InlineArray<120, NIST.FIPS.`197`.Plane>, rounds: Int) {
        add(key, round: 0)
        for round in 1..<rounds {
            substitute()
            shiftRows()
            mixColumns()
            add(key, round: round)
        }
        substitute()
        shiftRows()
        add(key, round: rounds)
    }
}
