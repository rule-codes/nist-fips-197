# nist-fips-197

Use this package when you need the block cipher AES (FIPS 197): to encrypt or decrypt one block of 16 bytes under a key of 16, 24 or 32 bytes (AES-128, AES-192, AES-256). Make a `` NIST.FIPS.`197`.Key `` from the cipher key and call `encrypt(_:)` or `decrypt(_:)` with a `` NIST.FIPS.`197`.Block `` or 16 bytes, or `encrypt(_:)` with a `MutableSpan<UInt8>` of whole blocks to encrypt them all in place, as a mode of operation does. A mode of operation, such as GCM, is in its own package (nist-sp-800-38d). The cipher is written here in Swift, with no cryptography library under it.

## Laws

- `encrypt(_:)` is Cipher() and `decrypt(_:)` is InvCipher() of FIPS 197, and each undoes the other. The tests check the example vectors of Appendices B and C for all three key lengths, and the last round keys of the key expansion examples in Appendix A.
- A key that is not 16, 24 or 32 bytes is refused with `` NIST.FIPS.`197`.Error.keyLength(_:) ``.
- The key expansion, the cipher and the inverse cipher run in time that does not depend on the key or on the data: no table is indexed and no branch taken on a secret byte. The cipher is bitsliced: it works on eight blocks at once in bit planes, with the S-box as the logic circuit of Boyar and Peralta, so one block costs as much as eight. The key expansion and the inverse cipher compute the S-box in GF(2⁸) with masks.
- The tests check that blocks encrypted together equal each block encrypted alone, for 0 to 9 blocks under random keys of each length.
- Two blocks compare equal in constant time. A key cannot be compared or printed.
- `` NIST.FIPS.`197`.Field `` is the field GF(2⁸) of section 4, with the S-box and its inverse.
