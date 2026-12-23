extension Hull {
    // UNFROZEN: a new way to fail joins as the package grows.
    public enum Error: Swift::Error, Equatable {
        case empty
        case nonfinite
        case spread
    }
}
