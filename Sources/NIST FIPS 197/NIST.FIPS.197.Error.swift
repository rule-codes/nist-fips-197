public import NIST_FIPS

extension NIST.FIPS.`197` {
    public enum Error: Swift.Error, Equatable, Sendable {
        case keyLength(Int)
    }
}
