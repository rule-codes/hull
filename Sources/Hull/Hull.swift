public import Point
public import Polygon
public import Segment
public import Vector

public struct Hull<Vertex> {
    public let shape: Shape

    @usableFromInline
    init(validated shape: Shape) { self.shape = shape }
}

extension Hull {
    @inlinable
    public var corners: [Vertex] {
        switch shape {
        case .point(let point): [point]
        case .segment(let segment): [segment.start, segment.end]
        case .polygon(let polygon): polygon.vertices
        }
    }
}

extension Hull {
    @inlinable
    public init<Scalar: BinaryFloatingPoint>(_ points: [Vertex]) throws(Error) where Vertex == Point<2, Scalar> {
        let points = try Self.distinct(points)
        guard let frame = Frame(points) else { throw .spread }
        self.init(points, in: frame, along: .z)
    }

    @inlinable
    public func sum<Scalar: BinaryFloatingPoint>(_ other: Self) throws(Error) -> Self where Vertex == Point<2, Scalar> {
        try Self(Self.sums(corners, other.corners))
    }
}

extension Hull {
    @inlinable
    init<Scalar: BinaryFloatingPoint>(_ points: [Vertex], in frame: Frame<Scalar>, along axis: Frame<Scalar>.Axis) {
        let loop = frame.loop(Array(points.indices), along: axis).map { points[$0] }
        let shape: Shape =
            switch loop.count {
            case 1: .point(loop[0])
            case 2: .segment(Segment(from: loop[0], to: loop[1]))
            default: .polygon(Polygon(loop[0], loop[1], loop[2], remaining: Array(loop.dropFirst(3))))
            }
        self.init(validated: shape)
    }

    @inlinable
    static func distinct<let N: Int, Scalar: BinaryFloatingPoint>(
        _ points: [Vertex]
    ) throws(Error) -> [Vertex] where Vertex == Point<N, Scalar> {
        guard !points.isEmpty else { throw .empty }
        for point in points {
            for position in 0..<N where !point.coordinates.components[position].isFinite { throw .nonfinite }
        }
        let sorted = points.sorted { first, second in
            for position in 0..<N {
                let (left, right) = (first.coordinates.components[position], second.coordinates.components[position])
                if left != right { return left < right }
            }
            return false
        }
        var result: [Vertex] = []
        result.reserveCapacity(sorted.count)
        for point in sorted where point != result.last { result.append(point) }
        return result
    }

    @inlinable
    static func sums<let N: Int, Scalar: BinaryFloatingPoint>(
        _ first: [Vertex],
        _ second: [Vertex]
    ) -> [Vertex] where Vertex == Point<N, Scalar> {
        first.flatMap { left in second.map { right in Point(coordinates: left.coordinates + right.coordinates) } }
    }
}

extension Hull: Equatable where Vertex: Equatable {}
extension Hull: Hashable where Vertex: Hashable {}
extension Hull: Sendable where Vertex: Sendable {}
