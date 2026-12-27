public import Vector

@usableFromInline
struct Frame<Scalar: BinaryFloatingPoint> {
    @usableFromInline let positions: [Vector<3, Scalar>]
}

extension Frame {
    @inlinable
    init?(_ vectors: some Swift.Collection<Vector<3, Scalar>>) {
        var lowest = Int.max
        var highest = Int.min
        for vector in vectors {
            for position in 0..<3 {
                let value = vector.components[position]
                guard value != 0 else { continue }
                let exponent = Int(clamping: value.exponent)
                lowest = min(lowest, exponent &- value.significandWidth)
                highest = max(highest, exponent &+ 1)
            }
        }
        var shift = 0
        if lowest <= highest {
            shift = Int(clamping: Scalar.leastNonzeroMagnitude.exponent) / 3 &- lowest
            let largest = 3 &* (highest &+ shift) &+ 6
            guard largest <= Int(clamping: Scalar.greatestFiniteMagnitude.exponent) else { return nil }
        }
        positions = vectors.map { vector in
            vector.map { Scalar(sign: .plus, exponent: Scalar.Exponent(clamping: shift), significand: $0) }
        }
    }

    @inlinable
    func position(_ number: Int) -> Vector<3, Scalar> { positions[number] }

    @inlinable
    func volume(_ first: Int, _ second: Int, _ third: Int, _ apex: Int) -> Scalar {
        guard apex != first, apex != second, apex != third else { return 0 }
        let origin = position(first)
        return Exact.determinant(
            Exact(position(second), minus: origin),
            Exact(position(third), minus: origin),
            Exact(position(apex), minus: origin)
        )
    }

    @inlinable
    func area(_ first: Int, _ second: Int, _ third: Int, along axis: Axis) -> Scalar {
        guard third != first, third != second else { return 0 }
        let origin = position(first)
        return Exact.determinant(
            Exact(position(second), minus: origin),
            Exact(position(third), minus: origin),
            Exact(axis.vector, minus: Vector(repeating: 0))
        )
    }

    @inlinable
    func loop<Indices: BidirectionalCollection<Int>>(_ indices: Indices, along axis: Axis) -> [Int] {
        guard indices.count > 1 else { return Array(indices) }
        var loop: [Int] = []
        loop.reserveCapacity(2 &* indices.count)
        extend(&loop, through: indices, along: axis)
        extend(&loop, through: indices.reversed(), along: axis)
        return loop
    }

    @inlinable
    func extend(_ loop: inout [Int], through indices: some Swift.Sequence<Int>, along axis: Axis) {
        let start = loop.count
        for index in indices {
            while let last = loop.popLast() {
                guard loop.count > start, let before = loop.last, area(before, last, index, along: axis) <= 0 else {
                    loop.append(last)
                    break
                }
            }
            loop.append(index)
        }
        _ = loop.popLast()
    }
}
