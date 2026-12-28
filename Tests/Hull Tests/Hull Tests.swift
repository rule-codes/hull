import Hull
import Random
import Testing

struct `Hull Tests` {
    typealias Plane = Point<2, Double>

    static func points(_ pairs: [(Double, Double)]) -> [Plane] { pairs.map { Point(x: $0.0, y: $0.1) } }

    @Test func `a square drops the points inside it and on its edges`() throws {
        let hull = try Hull(Self.points([(1, 1), (2, 2), (0, 1), (0, 0), (2, 0), (1, 0), (0, 2), (2, 2)]))
        #expect(hull.shape == .polygon(try Polygon(vertices: Self.points([(0, 0), (2, 0), (2, 2), (0, 2)]))))
    }

    @Test func `points on a line give a segment`() throws {
        let hull = try Hull(Self.points([(1, 1), (3, 3), (0, 0), (2, 2)]))
        #expect(hull.shape == .segment(Segment(from: Point(x: 0, y: 0), to: Point(x: 3, y: 3))))
    }

    @Test func `equal points give a point`() throws {
        let hull = try Hull(Self.points([(1, 2), (1, 2), (1, 2)]))
        #expect(hull.shape == .point(Point(x: 1, y: 2)))
    }

    @Test func `no points, points without a place and too wide a spread are refused`() {
        #expect(throws: Hull<Plane>.Error.empty) { try Hull<Plane>([]) }
        #expect(throws: Hull<Plane>.Error.nonfinite) { try Hull(Self.points([(0, .infinity)])) }
        #expect(throws: Hull<Plane>.Error.nonfinite) { try Hull(Self.points([(.nan, 0)])) }
        #expect(throws: Hull<Plane>.Error.spread) { try Hull(Self.points([(1e300, 0), (0, 1e-300)])) }
    }

    @Test func `the widest spread taken is 696 powers of two, and one more is refused`() throws {
        let widest = Self.points([(0, 1), (0x1p696, 0), (0x1p696, 1)])
        #expect(try Hull(widest).corners == widest)
        #expect(throws: Hull<Plane>.Error.spread) { try Hull(Self.points([(0, 1), (0x1p697, 0)])) }
    }

    @Test(arguments: [.leastNonzeroMagnitude, 1e-200, 1, 1e200, 1e307]) func `size does not matter`(size: Double) throws {
        let corners = Self.points([(0, 0), (4 * size, 0), (4 * size, 4 * size), (0, 4 * size)])
        let hull = try Hull(corners + Self.points([(size, size), (2 * size, 0)]))
        #expect(hull.corners == corners)
    }

    @Test func `a point one rounding step off a line is a corner`() throws {
        let above = Self.points([(0, 0), (0.5, 0.5.nextUp), (1, 1)])
        let below = Self.points([(0, 0), (0.5, 0.5.nextDown), (1, 1)])
        #expect(try Hull(above).corners == [above[0], above[2], above[1]])
        #expect(try Hull(below).corners == below)
    }

    @Test func `every point is in the hull, and the hull of the hull is the hull`() throws {
        var source = Random.Splitmix64(seed: 7)
        for extent in [2, 5, 1 << 20, 1 << 50] {
            for count in [1, 2, 3, 4, 10, 200] {
                let points = (0..<count).map { _ in
                    Plane(x: source.whole(below: extent), y: source.whole(below: extent))
                }
                let hull = try Hull(points)
                #expect(Set(points).isSuperset(of: hull.corners))
                #expect(try Hull(hull.corners.shuffled(using: &source)) == hull)
                #expect(try Hull(points.shuffled(using: &source)) == hull)
                guard case .polygon(let polygon) = hull.shape else { continue }
                for edge in polygon.edges {
                    #expect(points.allSatisfy { Self.side($0, of: edge) >= 0 })
                    #expect(polygon.vertices.count { Self.side($0, of: edge) == 0 } == 2)
                }
            }
        }
    }

    static func side(_ point: Plane, of edge: Segment<Plane>) -> Int128 {
        let (x, y) = (Int128(edge.start.x), Int128(edge.start.y))
        return (Int128(edge.end.x) - x) * (Int128(point.y) - y) - (Int128(edge.end.y) - y) * (Int128(point.x) - x)
    }

    @Test func `the sum of two rectangles is a rectangle`() throws {
        let first = try Hull(Self.points([(0, 0), (2, 0), (2, 1), (0, 1)]))
        let second = try Hull(Self.points([(10, 20), (13, 20), (13, 25), (10, 25)]))
        let sum = try first.sum(second)
        #expect(sum.corners == Self.points([(10, 20), (15, 20), (15, 26), (10, 26)]))
        #expect(try second.sum(first) == sum)
    }

    @Test func `a sum takes shapes of every dimension`() throws {
        let square = try Hull(Self.points([(0, 0), (1, 0), (1, 1), (0, 1)]))
        let segment = try Hull(Self.points([(0, 0), (1, 1)]))
        let point = try Hull(Self.points([(5, 5)]))
        #expect(try square.sum(segment).corners == Self.points([(0, 0), (1, 0), (2, 1), (2, 2), (1, 2), (0, 1)]))
        #expect(try square.sum(point).corners == Self.points([(5, 5), (6, 5), (6, 6), (5, 6)]))
        let far = try Hull(Self.points([(.greatestFiniteMagnitude, 0)]))
        #expect(throws: Hull<Plane>.Error.nonfinite) { try far.sum(far) }
    }
}
