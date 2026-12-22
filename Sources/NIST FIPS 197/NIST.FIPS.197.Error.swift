public import NIST_FIPS

extension NIST.FIPS.`197` {
    public enum Error: Swift.Error, Equatable {
        case keyLength(Int)
    }
}

extension NIST.FIPS.`197`.Error: Swift.Hashable {}
