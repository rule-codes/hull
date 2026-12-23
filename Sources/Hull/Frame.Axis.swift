public import Vector

extension Frame {
    @usableFromInline
    enum Axis: CaseIterable {
        case z
        case x
        case y
    }
}

extension Frame.Axis {
    @inlinable
    var vector: Vector<3, Scalar> {
        switch self {
        case .x: Vector(x: 1, y: 0, z: 0)
        case .y: Vector(x: 0, y: 1, z: 0)
        case .z: Vector(x: 0, y: 0, z: 1)
        }
    }
}
