public import NIST_FIPS

extension NIST.FIPS.`197` {
    typealias Plane = InlineArray<16, UInt32>
}

extension NIST.FIPS.`197` {
    struct State {
        var p0: NIST.FIPS.`197`.Plane
        var p1: NIST.FIPS.`197`.Plane
        var p2: NIST.FIPS.`197`.Plane
        var p3: NIST.FIPS.`197`.Plane
        var p4: NIST.FIPS.`197`.Plane
        var p5: NIST.FIPS.`197`.Plane
        var p6: NIST.FIPS.`197`.Plane
        var p7: NIST.FIPS.`197`.Plane

        init() {
            p0 = InlineArray(repeating: 0)
            p1 = InlineArray(repeating: 0)
            p2 = InlineArray(repeating: 0)
            p3 = InlineArray(repeating: 0)
            p4 = InlineArray(repeating: 0)
            p5 = InlineArray(repeating: 0)
            p6 = InlineArray(repeating: 0)
            p7 = InlineArray(repeating: 0)
        }
    }
}

extension NIST.FIPS.`197`.State {
    static let blocks = 32

    init(_ blocks: RawSpan) {
        self.init()
        for lane in 0..<((blocks.byteCount + 16) / 32) {
            let first = 32 * lane
            p0[lane] = blocks.load(fromByteOffset: first, as: UInt32.self, .littleEndian)
            p2[lane] = blocks.load(fromByteOffset: first + 4, as: UInt32.self, .littleEndian)
            p4[lane] = blocks.load(fromByteOffset: first + 8, as: UInt32.self, .littleEndian)
            p6[lane] = blocks.load(fromByteOffset: first + 12, as: UInt32.self, .littleEndian)
            let second = first + 16
            guard second < blocks.byteCount else { return }
            p1[lane] = blocks.load(fromByteOffset: second, as: UInt32.self, .littleEndian)
            p3[lane] = blocks.load(fromByteOffset: second + 4, as: UInt32.self, .littleEndian)
            p5[lane] = blocks.load(fromByteOffset: second + 8, as: UInt32.self, .littleEndian)
            p7[lane] = blocks.load(fromByteOffset: second + 12, as: UInt32.self, .littleEndian)
        }
    }

    func write(to blocks: inout MutableRawSpan) {
        for lane in 0..<((blocks.byteCount + 16) / 32) {
            let first = 32 * lane
            blocks.storeBytes(of: p0[lane], toByteOffset: first, as: UInt32.self, .littleEndian)
            blocks.storeBytes(of: p2[lane], toByteOffset: first + 4, as: UInt32.self, .littleEndian)
            blocks.storeBytes(of: p4[lane], toByteOffset: first + 8, as: UInt32.self, .littleEndian)
            blocks.storeBytes(of: p6[lane], toByteOffset: first + 12, as: UInt32.self, .littleEndian)
            let second = first + 16
            guard second < blocks.byteCount else { return }
            blocks.storeBytes(of: p1[lane], toByteOffset: second, as: UInt32.self, .littleEndian)
            blocks.storeBytes(of: p3[lane], toByteOffset: second + 4, as: UInt32.self, .littleEndian)
            blocks.storeBytes(of: p5[lane], toByteOffset: second + 8, as: UInt32.self, .littleEndian)
            blocks.storeBytes(of: p7[lane], toByteOffset: second + 12, as: UInt32.self, .littleEndian)
        }
    }

    @inline(never)
    mutating func transpose(lanes: Int) {
        precondition(lanes <= 16)
        for lane in 0..<lanes {
            var w0 = p0[lane]
            var w1 = p1[lane]
            var w2 = p2[lane]
            var w3 = p3[lane]
            var w4 = p4[lane]
            var w5 = p5[lane]
            var w6 = p6[lane]
            var w7 = p7[lane]
            Self.exchange(&w0, &w1, mask: 0x5555_5555, distance: 1)
            Self.exchange(&w2, &w3, mask: 0x5555_5555, distance: 1)
            Self.exchange(&w4, &w5, mask: 0x5555_5555, distance: 1)
            Self.exchange(&w6, &w7, mask: 0x5555_5555, distance: 1)
            Self.exchange(&w0, &w2, mask: 0x3333_3333, distance: 2)
            Self.exchange(&w1, &w3, mask: 0x3333_3333, distance: 2)
            Self.exchange(&w4, &w6, mask: 0x3333_3333, distance: 2)
            Self.exchange(&w5, &w7, mask: 0x3333_3333, distance: 2)
            Self.exchange(&w0, &w4, mask: 0x0F0F_0F0F, distance: 4)
            Self.exchange(&w1, &w5, mask: 0x0F0F_0F0F, distance: 4)
            Self.exchange(&w2, &w6, mask: 0x0F0F_0F0F, distance: 4)
            Self.exchange(&w3, &w7, mask: 0x0F0F_0F0F, distance: 4)
            p0[lane] = w0
            p1[lane] = w1
            p2[lane] = w2
            p3[lane] = w3
            p4[lane] = w4
            p5[lane] = w5
            p6[lane] = w6
            p7[lane] = w7
        }
    }

    @inline(__always)
    static func exchange(_ lower: inout UInt32, _ upper: inout UInt32, mask: UInt32, distance: UInt32) {
        let difference = ((lower &>> distance) ^ upper) & mask
        upper ^= difference
        lower ^= difference &<< distance
    }
}

extension NIST.FIPS.`197`.State {
    @inline(never)
    mutating func add(_ key: Span<UInt32>, round: Int, lanes: Int) {
        precondition(lanes <= 16)
        let k0 = key[8 * round]
        let k1 = key[8 * round + 1]
        let k2 = key[8 * round + 2]
        let k3 = key[8 * round + 3]
        let k4 = key[8 * round + 4]
        let k5 = key[8 * round + 5]
        let k6 = key[8 * round + 6]
        let k7 = key[8 * round + 7]
        for lane in 0..<lanes {
            p0[lane] ^= k0
            p1[lane] ^= k1
            p2[lane] ^= k2
            p3[lane] ^= k3
            p4[lane] ^= k4
            p5[lane] ^= k5
            p6[lane] ^= k6
            p7[lane] ^= k7
        }
    }

    @inline(never)
    mutating func substitute(lanes: Int) {
        precondition(lanes <= 16)
        for lane in 0..<lanes {
            let x0 = p7[lane]
            let x1 = p6[lane]
            let x2 = p5[lane]
            let x3 = p4[lane]
            let x4 = p3[lane]
            let x5 = p2[lane]
            let x6 = p1[lane]
            let x7 = p0[lane]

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

            p7[lane] = s0
            p6[lane] = s1
            p5[lane] = s2
            p4[lane] = s3
            p3[lane] = s4
            p2[lane] = s5
            p1[lane] = s6
            p0[lane] = s7
        }
    }

    @inline(never)
    mutating func mixColumns(shiftedBy shift: Int, lanes: Int) {
        switch shift {
        case 0: mix(shiftedBy: 0, lanes: lanes)
        case 1: mix(shiftedBy: 1, lanes: lanes)
        case 2: mix(shiftedBy: 2, lanes: lanes)
        default: mix(shiftedBy: 3, lanes: lanes)
        }
    }

    @inline(__always)
    mutating func mix(shiftedBy shift: UInt32, lanes: Int) {
        precondition(lanes <= 16)
        for lane in 0..<lanes {
            let q0 = p0[lane]
            let q1 = p1[lane]
            let q2 = p2[lane]
            let q3 = p3[lane]
            let q4 = p4[lane]
            let q5 = p5[lane]
            let q6 = p6[lane]
            let q7 = p7[lane]
            let r0 = Self.rotate(q0, rows: 1, columns: shift)
            let r1 = Self.rotate(q1, rows: 1, columns: shift)
            let r2 = Self.rotate(q2, rows: 1, columns: shift)
            let r3 = Self.rotate(q3, rows: 1, columns: shift)
            let r4 = Self.rotate(q4, rows: 1, columns: shift)
            let r5 = Self.rotate(q5, rows: 1, columns: shift)
            let r6 = Self.rotate(q6, rows: 1, columns: shift)
            let r7 = Self.rotate(q7, rows: 1, columns: shift)
            let t0 = q0 ^ r0
            let t1 = q1 ^ r1
            let t2 = q2 ^ r2
            let t3 = q3 ^ r3
            let t4 = q4 ^ r4
            let t5 = q5 ^ r5
            let t6 = q6 ^ r6
            let t7 = q7 ^ r7
            p0[lane] = t7 ^ r0 ^ Self.rotate(t0, rows: 2, columns: 2 * shift)
            p1[lane] = t0 ^ t7 ^ r1 ^ Self.rotate(t1, rows: 2, columns: 2 * shift)
            p2[lane] = t1 ^ r2 ^ Self.rotate(t2, rows: 2, columns: 2 * shift)
            p3[lane] = t2 ^ t7 ^ r3 ^ Self.rotate(t3, rows: 2, columns: 2 * shift)
            p4[lane] = t3 ^ t7 ^ r4 ^ Self.rotate(t4, rows: 2, columns: 2 * shift)
            p5[lane] = t4 ^ r5 ^ Self.rotate(t5, rows: 2, columns: 2 * shift)
            p6[lane] = t5 ^ r6 ^ Self.rotate(t6, rows: 2, columns: 2 * shift)
            p7[lane] = t6 ^ r7 ^ Self.rotate(t7, rows: 2, columns: 2 * shift)
        }
    }

    @inline(__always)
    static func rotate(_ plane: UInt32, rows: UInt32, columns: UInt32) -> UInt32 {
        let down = plane &>> (8 * rows)
        let turned = down | plane &<< (32 - 8 * rows)
        let distance = 2 * (columns % 4)
        guard distance > 0 else { return turned }
        let mask: UInt32 = (0xFF >> distance) * 0x0101_0101
        let right = (turned &>> distance) & mask
        let left = (turned &<< (8 - distance)) & ~mask
        return right | left
    }

    static func shiftRows(_ plane: UInt32, times: Int) -> UInt32 {
        var result: UInt32 = 0
        for row in 0..<UInt32(4) {
            let distance = 2 * (row * UInt32(times) % 4)
            let bits = (plane >> (8 * row)) & 0xFF
            let turned = (bits >> distance | bits << (8 - distance)) & 0xFF
            result |= turned << (8 * row)
        }
        return result
    }

    @inline(never)
    mutating func shiftRowsTwice(lanes: Int) {
        precondition(lanes <= 16)
        for lane in 0..<lanes {
            p0[lane] = Self.exchangeNibbles(p0[lane])
            p1[lane] = Self.exchangeNibbles(p1[lane])
            p2[lane] = Self.exchangeNibbles(p2[lane])
            p3[lane] = Self.exchangeNibbles(p3[lane])
            p4[lane] = Self.exchangeNibbles(p4[lane])
            p5[lane] = Self.exchangeNibbles(p5[lane])
            p6[lane] = Self.exchangeNibbles(p6[lane])
            p7[lane] = Self.exchangeNibbles(p7[lane])
        }
    }

    @inline(__always)
    static func exchangeNibbles(_ plane: UInt32) -> UInt32 {
        let right = (plane &>> 4) & 0x0F00_0F00
        let left = (plane &<< 4) & 0xF000_F000
        return plane & 0x00FF_00FF | right | left
    }

    mutating func encrypt(_ key: Span<UInt32>, rounds: Int, lanes: Int) {
        transpose(lanes: lanes)
        add(key, round: 0, lanes: lanes)
        for round in 1..<rounds {
            substitute(lanes: lanes)
            mixColumns(shiftedBy: round % 4, lanes: lanes)
            add(key, round: round, lanes: lanes)
        }
        substitute(lanes: lanes)
        if rounds % 4 == 2 { shiftRowsTwice(lanes: lanes) }
        add(key, round: rounds, lanes: lanes)
        transpose(lanes: lanes)
    }
}
