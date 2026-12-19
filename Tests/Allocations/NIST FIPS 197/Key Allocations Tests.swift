#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import NIST_FIPS_197
    import Testing

    extension Allocations {
        static let key: NIST.FIPS.`197`.Key = {
            do throws(NIST.FIPS.`197`.Error) {
                return try NIST.FIPS.`197`.Key(Array(0..<16))
            } catch {
                preconditionFailure("a key of 16 bytes is valid")
            }
        }()

        static let bytes: [UInt8] = Array(0..<16)

        @Test
        func `Key.count reads the rounds`() {
            Self.record("NIST.FIPS.`197`.Key.count", expected: 0) {
                Benchmark.consume(Self.key.count)
            }
        }

        @Test
        func `Key.encrypt(_:) of a block makes no allocation`() {
            var block = NIST.FIPS.`197`.Block()
            Self.record("NIST.FIPS.`197`.Key.encrypt(_: inout NIST.FIPS.`197`.Block)", expected: 0) {
                Self.key.encrypt(&block)
            }
            Benchmark.consume(block)
        }

        @Test
        func `Key.decrypt(_:) of a block makes no allocation`() {
            var block = NIST.FIPS.`197`.Block()
            Self.record("NIST.FIPS.`197`.Key.decrypt(_: inout NIST.FIPS.`197`.Block)", expected: 0) {
                Self.key.decrypt(&block)
            }
            Benchmark.consume(block)
        }

        @Test
        func `Key.encrypt(_:) of a span makes no allocation`() {
            var storage = InlineArray<16, UInt8>(repeating: 0)
            var span = storage.mutableSpan
            Self.record("NIST.FIPS.`197`.Key.encrypt(_: inout MutableSpan<UInt8>)", expected: 0) {
                Self.key.encrypt(&span)
            }
        }

        @Test
        func `Key.encrypt(_:) of bytes returns one array`() {
            Self.record("NIST.FIPS.`197`.Key.encrypt(_: [UInt8])", expected: 1) {
                Benchmark.consume(Self.key.encrypt(Self.bytes))
            }
        }

        @Test
        func `Key.decrypt(_:) of bytes returns one array`() {
            Self.record("NIST.FIPS.`197`.Key.decrypt(_: [UInt8])", expected: 1) {
                Benchmark.consume(Self.key.decrypt(Self.bytes))
            }
        }
    }
#endif
