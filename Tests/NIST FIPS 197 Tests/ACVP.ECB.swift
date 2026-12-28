extension ACVP {
    enum ECB {}
}

extension ACVP.ECB {

    static let samples: [ACVP.Sample] = [
        samples01,
        samples02,
        samples03,
        samples04,
        samples05,
        samples06,
        samples07,
        samples08,
        samples09,
        samples10,
        samples11,
        samples12,
        samples13,
        samples14,
        samples15,
        samples16,
        samples17,
        samples18,
        samples19,
        samples20,
        samples21,
        samples22,
    ].flatMap { $0 }

    static let chains: [ACVP.Chain] = [
        chain01,
        chain02,
        chain03,
        chain04,
        chain05,
        chain06,
    ].flatMap { $0 }
}
