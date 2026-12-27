internal import CPU
import NIST_FIPS

extension NIST.FIPS.`197`.Key {
    @safe
    final class Storage: Sendable {
        // SAFETY: written only by `expand`, which `Key.init` calls before it shares the storage, and by `deinit`
        nonisolated(unsafe) private(set) var schedule = InlineArray<60, UInt32>(repeating: 0)

        // SAFETY: as `schedule`
        nonisolated(unsafe) private(set) var planes = InlineArray<15, InlineArray<8, UInt32>>(
            repeating: InlineArray(repeating: 0)
        )

        deinit {
            unsafe CPU.Secret.wipe(&schedule)
            unsafe CPU.Secret.wipe(&planes)
        }
    }
}

extension NIST.FIPS.`197`.Key.Storage {
    func expand(_ bytes: [UInt8], words: Int, rounds: Int) {
        var window = InlineArray<8, UInt32>(repeating: 0)
        defer { CPU.Secret.wipe(&window) }
        for index in 0..<32 {
            guard index < bytes.count else { break }
            window[index / 4] = window[index / 4] << 8 | UInt32(bytes[index])
        }
        var constant: UInt8 = 0x01
        var word: UInt32 = 0
        for index in 0..<(4 * (rounds + 1)) {
            if index >= words {
                if index % words == 0 {
                    word = NIST.FIPS.`197`.Key.substitute((word << 8) | (word >> 24)) ^ (UInt32(constant) << 24)
                    constant = NIST.FIPS.`197`.Field.double(constant)
                } else if words > 6, index % words == 4 {
                    word = NIST.FIPS.`197`.Key.substitute(word)
                }
                window[index % words] ^= word
            }
            word = window[index % words]
            unsafe schedule[index] = word
        }
        for round in 0...rounds {
            var state = NIST.FIPS.`197`.State()
            state.p0[0] = unsafe schedule[4 * round].byteSwapped
            state.p1[0] = unsafe schedule[4 * round].byteSwapped
            state.p2[0] = unsafe schedule[4 * round + 1].byteSwapped
            state.p3[0] = unsafe schedule[4 * round + 1].byteSwapped
            state.p4[0] = unsafe schedule[4 * round + 2].byteSwapped
            state.p5[0] = unsafe schedule[4 * round + 2].byteSwapped
            state.p6[0] = unsafe schedule[4 * round + 3].byteSwapped
            state.p7[0] = unsafe schedule[4 * round + 3].byteSwapped
            state.transpose(lanes: 1)
            let times = round == rounds ? 0 : (4 - round % 4) % 4
            unsafe planes[round] = [
                NIST.FIPS.`197`.State.shiftRows(state.p0[0], times: times),
                NIST.FIPS.`197`.State.shiftRows(state.p1[0], times: times),
                NIST.FIPS.`197`.State.shiftRows(state.p2[0], times: times),
                NIST.FIPS.`197`.State.shiftRows(state.p3[0], times: times),
                NIST.FIPS.`197`.State.shiftRows(state.p4[0], times: times),
                NIST.FIPS.`197`.State.shiftRows(state.p5[0], times: times),
                NIST.FIPS.`197`.State.shiftRows(state.p6[0], times: times),
                NIST.FIPS.`197`.State.shiftRows(state.p7[0], times: times),
            ]
            CPU.Secret.wipe(&state)
        }
    }
}
