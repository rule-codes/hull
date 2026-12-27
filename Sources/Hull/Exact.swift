public import Vector

@usableFromInline
struct Exact<Scalar: BinaryFloatingPoint> {
    @usableFromInline let rounded: Vector<3, Scalar>
    @usableFromInline let lost: Vector<3, Scalar>
}

extension Exact {
    @inlinable
    init(_ end: Vector<3, Scalar>, minus start: Vector<3, Scalar>) {
        var (rounded, lost) = (end, end)
        for position in 0..<3 {
            let pair = Sum.pair(end.components[position], -start.components[position])
            rounded.components[position] = pair.rounded
            lost.components[position] = pair.lost
        }
        self.rounded = rounded
        self.lost = lost
    }

    @inlinable
    static func determinant(_ first: Self, _ second: Self, _ third: Self) -> Scalar {
        let (a, b, c) = (first.rounded, second.rounded, third.rounded)
        let x = (plus: a.y * b.z, minus: a.z * b.y)
        let y = (plus: a.z * b.x, minus: a.x * b.z)
        let z = (plus: a.x * b.y, minus: a.y * b.x)
        let estimate = (x.plus - x.minus) * c.x + (y.plus - y.minus) * c.y + (z.plus - z.minus) * c.z
        let size =
            (x.plus.magnitude + x.minus.magnitude) * c.x.magnitude
            + (y.plus.magnitude + y.minus.magnitude) * c.y.magnitude
            + (z.plus.magnitude + z.minus.magnitude) * c.z.magnitude
        let twice = Scalar.ulpOfOne + Scalar.ulpOfOne
        let largestError = (twice + twice) * size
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
