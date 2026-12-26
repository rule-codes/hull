public import Vector

@usableFromInline
struct Exact<Scalar: BinaryFloatingPoint> {
    @usableFromInline let rounded: Vector<3, Scalar>
    @usableFromInline let lost: Vector<3, Scalar>
}

extension Exact {
    @inlinable
    init(_ end: Vector<3, Scalar>, minus start: Vector<3, Scalar>) {
        rounded = end - start
        var lost = Vector<3, Scalar>(repeating: 0)
        for position in 0..<3 {
            lost.components[position] = Sum.pair(end.components[position], -start.components[position]).lost
        }
        self.lost = lost
    }

    @inlinable
    static func determinant(_ first: Self, _ second: Self, _ third: Self) -> Scalar {
        let (a, b, c) = (first.rounded, second.rounded, third.rounded)
        let estimate = a.cross(b).dot(c)
        let x = ((a.y * b.z).magnitude + (a.z * b.y).magnitude) * c.x.magnitude
        let y = ((a.z * b.x).magnitude + (a.x * b.z).magnitude) * c.y.magnitude
        let z = ((a.x * b.y).magnitude + (a.y * b.x).magnitude) * c.z.magnitude
        let largestError = 4 * Scalar.ulpOfOne * (x + y + z)
        guard estimate.magnitude <= largestError, largestError > 0 else { return estimate }
        var sum = Sum<Scalar>()
        for a in [first.rounded, first.lost] where a != .zero {
            for b in [second.rounded, second.lost] where b != .zero {
                for c in [third.rounded, third.lost] where c != .zero {
                    sum.add(a.x, b.y, c.z)
                    sum.add(a.y, b.z, c.x)
                    sum.add(a.z, b.x, c.y)
                    sum.add(-a.x, b.z, c.y)
                    sum.add(-a.y, b.x, c.z)
                    sum.add(-a.z, b.y, c.x)
                }
            }
        }
        return sum.rounded
    }
}
