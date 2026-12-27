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
        func `Key.encrypt(_:) of a block makes no allocation`() throws {
            var block = try NIST.FIPS.`197`.Block(Self.bytes)
            Self.record("NIST.FIPS.`197`.Key.encrypt(_: inout NIST.FIPS.`197`.Block)", expected: 0) {
                Self.key.encrypt(&block)
            }
            Benchmark.consume(block)
        }

        @Test
        func `Key.decrypt(_:) of a block makes no allocation`() throws {
            var block = try NIST.FIPS.`197`.Block(Self.bytes)
            Self.record("NIST.FIPS.`197`.Key.decrypt(_: inout NIST.FIPS.`197`.Block)", expected: 0) {
                Self.key.decrypt(&block)
            }
            Benchmark.consume(block)
        }

        @Test
        func `Key.encrypt(_:) of a span makes no allocation`() {
            var storage = InlineArray<33, NIST.FIPS.`197`.Block>(repeating: NIST.FIPS.`197`.Block(0))
            var span = storage.mutableSpan
            Self.record("NIST.FIPS.`197`.Key.encrypt(_: inout MutableSpan<NIST.FIPS.`197`.Block>)", expected: 0) {
                Self.key.encrypt(&span)
            }
        }

        @Test
        func `Key.encrypt(_:) of bytes returns one array`() {
            Self.record("NIST.FIPS.`197`.Key.encrypt(_: [UInt8])", expected: 1) {
                do throws(NIST.FIPS.`197`.Error) {
                    Benchmark.consume(try Self.key.encrypt(Self.bytes))
                } catch {
                    preconditionFailure("a block of 16 bytes is valid")
                }
            }
        }

        @Test
        func `Key.decrypt(_:) of bytes returns one array`() {
            Self.record("NIST.FIPS.`197`.Key.decrypt(_: [UInt8])", expected: 1) {
                do throws(NIST.FIPS.`197`.Error) {
                    Benchmark.consume(try Self.key.decrypt(Self.bytes))
                } catch {
                    preconditionFailure("a block of 16 bytes is valid")
                }
            }
        }
    }
#endif
