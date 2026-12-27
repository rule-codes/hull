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
        let points = try Self.distinct(points) { ($0.x, $0.y) < ($1.x, $1.y) }
        guard let frame = Frame(points.lazy.map { Vector(x: $0.x, y: $0.y, z: 0) }) else { throw .spread }
        try self.init(points, in: frame, along: .z)
    }

    @inlinable
    public func sum<Scalar: BinaryFloatingPoint>(_ other: Self) throws(Error) -> Self where Vertex == Point<2, Scalar> {
        try Self(Self.sums(corners, other.corners))
    }
}

extension Hull {
    @inlinable
    init<Scalar: BinaryFloatingPoint>(
        _ points: [Vertex],
        in frame: Frame<Scalar>,
        along axis: Frame<Scalar>.Axis
    ) throws(Error) {
        let loop = frame.loop(points.indices, along: axis).map { points[$0] }
        guard let first = loop.first, let last = loop.last else { throw .empty }
        let shape: Shape
        do throws(Polygon<Vertex>.Error) {
            shape = .polygon(try Polygon(vertices: loop))
        } catch {
            shape = loop.count == 1 ? .point(first) : .segment(Segment(from: first, to: last))
        }
        self.init(validated: shape)
    }

    @inlinable
    static func distinct<let N: Int, Scalar: BinaryFloatingPoint>(
        _ points: [Vertex],
        by isBefore: (Vertex, Vertex) -> Bool
    ) throws(Error) -> [Vertex] where Vertex == Point<N, Scalar> {
        for point in points {
            let components = point.coordinates.components
            for position in components.indices where !components[position].isFinite { throw .nonfinite }
        }
        var result = points.sorted(by: isBefore)
        var last: Vertex?
        result.removeAll { point in
            defer { last = point }
            return point == last
        }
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
