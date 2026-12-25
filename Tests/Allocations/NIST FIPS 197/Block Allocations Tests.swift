#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import NIST_FIPS_197
    import Testing

    extension Allocations {
        @Test
        func `Block.bytes returns one array`() throws {
            let block = try NIST.FIPS.`197`.Block(Self.bytes)
            Self.record("NIST.FIPS.`197`.Block.bytes", expected: 1) {
                Benchmark.consume(block.bytes)
            }
        }
    }
#endif
