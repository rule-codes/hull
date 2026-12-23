public import Point
public import Vector

@usableFromInline
struct Frame<Scalar: BinaryFloatingPoint> {
    @usableFromInline let positions: [Vector<3, Scalar>]
}

extension Frame {
    @inlinable
    init?<let N: Int>(_ points: [Point<N, Scalar>]) {
        var lowest = Int.max
        var highest = Int.min
        for point in points {
            for position in 0..<N {
                let value = point.coordinates.components[position]
                guard value != 0 else { continue }
                let exponent = Int(value.exponent)
                lowest = min(lowest, exponent - value.significandWidth)
                highest = max(highest, exponent + 1)
            }
        }
        var shift = 0
        if lowest <= highest {
            shift = Int(Scalar.leastNonzeroMagnitude.exponent) / 3 - lowest
            guard 3 * (highest + shift) + 6 <= Int(Scalar.greatestFiniteMagnitude.exponent) else { return nil }
        }
        positions = points.map { point in
            var scaled = Vector<3, Scalar>(repeating: 0)
            for position in 0..<N {
                scaled.components[position] = Scalar(
                    sign: .plus,
                    exponent: Scalar.Exponent(shift),
                    significand: point.coordinates.components[position]
                )
            }
            return scaled
        }
    }

    @inlinable
    func volume(_ first: Int, _ second: Int, _ third: Int, _ apex: Int) -> Scalar {
        let origin = positions[first]
        return Exact.determinant(
            Exact(positions[second], minus: origin),
            Exact(positions[third], minus: origin),
            Exact(positions[apex], minus: origin)
        )
    }

    @inlinable
    func area(_ first: Int, _ second: Int, _ third: Int, along axis: Axis) -> Scalar {
        let origin = positions[first]
        return Exact.determinant(
            Exact(positions[second], minus: origin),
            Exact(positions[third], minus: origin),
            Exact(axis.vector, minus: Vector(repeating: 0))
        )
    }

    @inlinable
    func loop(_ indices: [Int], along axis: Axis) -> [Int] {
        guard indices.count > 1 else { return indices }
        return chain(indices, along: axis).dropLast() + chain(indices.reversed(), along: axis).dropLast()
    }

    @inlinable
    func chain(_ indices: [Int], along axis: Axis) -> [Int] {
        var chain: [Int] = []
        for index in indices {
            while let last = chain.last, let previous = chain.dropLast().last,
                area(previous, last, index, along: axis) <= 0
            {
                chain.removeLast()
            }
            chain.append(index)
        }
        return chain
    }
}
