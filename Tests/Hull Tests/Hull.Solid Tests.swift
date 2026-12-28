#if Mesh
    import Hull
    import Random
    import Testing

    struct `Hull.Solid Tests` {
        typealias Space = Point<3, Double>

        static func box(_ lower: Space, _ upper: Space) -> [Space] {
            Mesh<Space>.box(lower: lower, upper: upper).vertices
        }

        static func onCircle(_ slope: Double) -> (x: Double, y: Double) {
            ((1 - slope * slope) / (1 + slope * slope), 2 * slope / (1 + slope * slope))
        }

        static func height(_ point: Space, above face: Polygon<Space>) -> Int128 {
            turn(face.vertices[0], face.vertices[1], face.vertices[2], point)
        }

        static func turn(_ origin: Space, _ first: Space, _ second: Space, _ third: Space) -> Int128 {
            let rows = [first, second, third].map { corner in
                (
                    Int128(corner.x) - Int128(origin.x),
                    Int128(corner.y) - Int128(origin.y),
                    Int128(corner.z) - Int128(origin.z)
                )
            }
            let (a, b, c) = (rows[0], rows[1], rows[2])
            let x = (a.1 * b.2 - a.2 * b.1) * c.0
            let y = (a.2 * b.0 - a.0 * b.2) * c.1
            let z = (a.0 * b.1 - a.1 * b.0) * c.2
            return x + y + z
        }

        static func check(_ points: [Space], source: inout Random.Splitmix64) throws {
            let hull = try Hull.Solid(points)
            #expect(Set(points).isSuperset(of: hull.corners))
            #expect(try Hull.Solid(hull.corners.shuffled(using: &source)) == hull)
            #expect(try Hull.Solid(points.shuffled(using: &source)) == hull)
            guard case .mesh(let mesh) = hull.shape else { return }
            #expect(mesh.isWatertight)
            #expect(mesh.disagreeing.isEmpty)
            let sides = mesh.faces.reduce(0) { $0 + $1.vertexCount }
            #expect(mesh.vertices.count + mesh.faces.count == sides / 2 + 2)
            for face in mesh.faces {
                let polygon = face.map { mesh.vertices[Int(bitPattern: $0)] }
                #expect(points.allSatisfy { height($0, above: polygon) <= 0 })
                #expect(mesh.vertices.count { height($0, above: polygon) == 0 } == polygon.vertexCount)
            }
        }

        @Test func `a grid cube has eight corners and six square faces`() throws {
            let grid: [Space] = (0..<1000).map { index in
                let (x, y, z) = (index % 10, index / 10 % 10, index / 100)
                return Space(x: Double(x), y: Double(y), z: Double(z))
            }
            let hull = try Hull.Solid(grid + grid)
            guard case .mesh(let mesh) = hull.shape else {
                Issue.record("A cube is a mesh")
                return
            }
            #expect(Set(mesh.vertices) == Set(Self.box(Point(x: 0, y: 0, z: 0), Point(x: 9, y: 9, z: 9))))
            #expect(mesh.faces.map(\.vertexCount) == [4, 4, 4, 4, 4, 4])
            #expect(try mesh.volume() == 729)
            var source = Random.Splitmix64(seed: 1)
            try Self.check(grid, source: &source)
        }

        @Test func `every point is in the hull, and the hull of the hull is the hull`() throws {
            var source = Random.Splitmix64(seed: 11)
            for extent in [2, 3, 6, 1 << 12, 1 << 38] {
                for count in [1, 2, 3, 4, 5, 8, 20, 100] {
                    for _ in 0..<5 {
                        let points = (0..<count).map { _ in
                            Space(
                                x: source.whole(below: extent),
                                y: source.whole(below: extent),
                                z: source.whole(below: extent)
                            )
                        }
                        try Self.check(points, source: &source)
                    }
                }
            }
        }

        @Test func `points one step off a slanted plane keep the hull closed and convex`() throws {
            var source = Random.Splitmix64(seed: 3)
            for _ in 0..<20 {
                let points = (0..<60).map { _ in
                    let (x, y) = (source.whole(below: 1 << 36), source.whole(below: 1 << 36))
                    return Space(x: x, y: y, z: 3 * x + 5 * y + source.whole(below: 2))
                }
                try Self.check(points, source: &source)
            }
        }

        @Test func `four points almost in one plane turn as whole numbers say`() throws {
            var source = Random.Splitmix64(seed: 9310)
            for _ in 0..<2000 {
                let (a, b) = (source.whole(below: 1 << 30), source.whole(below: 1 << 30))
                let points = (0..<4).map { _ in
                    let x = source.whole(below: 1 << 20)
                    let y = x + source.whole(below: 4)
                    return Space(x: x, y: y, z: a * x + b * y + source.whole(below: 2))
                }
                let isFlat = Self.turn(points[0], points[1], points[2], points[3]) == 0
                switch try Hull.Solid(points).shape {
                case .flat: #expect(isFlat)
                case .mesh: #expect(!isFlat)
                }
                try Self.check(points, source: &source)
            }
        }

        @Test func `points with rounded coordinates give one hull in any order`() throws {
            var source = Random.Splitmix64(seed: 5)
            let points = (0..<216).map { index in
                let (x, y, z) = (0.1 * Double(index % 6), 0.1 * Double(index / 6 % 6), 0.1 * Double(index / 36))
                return Space(x: 0.6 * x - 0.8 * y, y: 0.8 * x + 0.6 * y, z: z + 0.3 * x)
            }
            let hull = try Hull.Solid(points)
            guard case .mesh(let mesh) = hull.shape else {
                Issue.record("A turned grid is a mesh")
                return
            }
            #expect(mesh.isWatertight)
            #expect(try Hull.Solid(points.shuffled(using: &source)) == hull)
            #expect(try Hull.Solid(hull.corners) == hull)
        }

        @Test func `a sphere keeps every point`() throws {
            let ball = try Mesh<Space>.sphere(radius: 1, meridians: 24, parallels: 12)
            let hull = try Hull.Solid(ball.vertices)
            #expect(Set(hull.corners) == Set(ball.vertices))
        }

        @Test func `points in a plane, on a line or in one place give a flat hull`() throws {
            let square: [(Double, Double)] = [(0, 0), (2, 0), (2, 2), (0, 2), (1, 1), (1, 0)]
            let upright = square.map { Space(x: 1, y: $0.0, z: $0.1) }
            let slanted = square.map { Space(x: $0.0, y: $0.1, z: $0.0 + $0.1) }
            for points in [upright, slanted] {
                guard case .flat(let flat) = try Hull.Solid(points).shape, case .polygon(let polygon) = flat.shape else {
                    Issue.record("Points in a plane give a polygon")
                    return
                }
                #expect(polygon.vertices == Array(points.prefix(4)))
            }
            let line = try Hull.Solid((0..<5).map { Space(x: 1, y: Double($0), z: Double($0)) })
            #expect(line.corners == [Point(x: 1, y: 0, z: 0), Point(x: 1, y: 4, z: 4)])
            #expect(try Hull.Solid([Space(x: 1, y: 2, z: 3)]).corners == [Point(x: 1, y: 2, z: 3)])
            #expect(throws: Hull<Space>.Error.empty) { try Hull<Space>.Solid([]) }
            #expect(throws: Hull<Space>.Error.spread) {
                try Hull.Solid([Space(x: 1e300, y: 0, z: 0), Space(x: 0, y: 1e-300, z: 0)])
            }
        }

        @Test func `within a tolerance, a turned box divided by points keeps its eight corners`() throws {
            var source = Random.Splitmix64(seed: 6597)
            for _ in 0..<20 {
                let turn = Self.onCircle(.random(in: -3...3, using: &source))
                let tilt = Self.onCircle(.random(in: -3...3, using: &source))
                let grid = (0..<64).map { index -> Space in
                    let (x, y, z) = (Double(index % 4) / 3, Double(index / 4 % 4) / 3, Double(index / 16) / 3)
                    let (u, v) = (x * turn.x - y * turn.y, x * turn.y + y * turn.x)
                    return Space(x: u, y: v * tilt.x - z * tilt.y, z: v * tilt.y + z * tilt.x)
                }
                let corners = [0, 3, 12, 15, 48, 51, 60, 63].map { grid[$0] }
                let hull = try Hull.Solid(grid, within: 1e-9)
                #expect(Set(hull.corners) == Set(corners))
                #expect(try Hull.Solid(grid.shuffled(using: &source), within: 1e-9) == hull)
            }
        }

        @Test func `within a tolerance, no point lies further outside than that, and fine curves stay`() throws {
            var source = Random.Splitmix64(seed: 7)
            let ball = try Mesh<Space>.sphere(radius: 1, meridians: 24, parallels: 12).vertices
            #expect(try Hull.Solid(ball, within: 1e-6) == Hull.Solid(ball))
            #expect(try Hull.Solid(ball, within: 0) == Hull.Solid(ball))
            let ring = (0..<1000).flatMap { index -> [Space] in
                let (x, y) = Self.onCircle(Double(index) / 1000)
                return [(x, y), (-y, x), (-x, -y), (y, -x)].flatMap { place in
                    [Space(x: place.0, y: place.1, z: 0), Space(x: place.0, y: place.1, z: 1)]
                }
            }
            let limit = 1e-5
            let hull = try Hull.Solid(ring.shuffled(using: &source), within: limit)
            #expect(hull.corners.count < ring.count / 4)
            guard case .mesh(let mesh) = hull.shape else {
                Issue.record("A cylinder is a mesh")
                return
            }
            #expect(mesh.isWatertight)
            #expect(try mesh.volume() > .pi - 4 * .pi * limit)
        }

        @Test func `a very small and a very large box keep their eight corners without tolerance`() throws {
            for side in [1e-300, 1e-170, 1e-100, 1, 1e200] {
                let box = Self.box(Point(x: 0, y: 0, z: 0), Point(x: side, y: side, z: side))
                #expect(Set(try Hull.Solid(box, within: 0).corners) == Set(box))
                let middle = Space(x: side / 2, y: side / 2, z: 0)
                #expect(Set(try Hull.Solid(box + [middle], within: 0).corners) == Set(box))
            }
        }

        @Test func `a slab thinner than the tolerance becomes flat, and flat points stay flat`() throws {
            let slab = Self.box(Point(x: 0, y: 0, z: 0), Point(x: 1, y: 1, z: 1e-6))
            guard case .flat(let flat) = try Hull.Solid(slab, within: 1e-3).shape else {
                Issue.record("A slab within the tolerance is flat")
                return
            }
            #expect(Set(slab).isSuperset(of: flat.corners))
            let square = [(0, 0), (1, 0), (1, 1), (0, 1)].map { Space(x: $0.0, y: $0.1, z: 0) }
            #expect(try Hull.Solid(square, within: 1e-3) == Hull.Solid(square))
            #expect(throws: Hull<Space>.Error.empty) { try Hull<Space>.Solid([], within: 1e-3) }
        }

        @Test func `a tolerance below zero or without end is refused`() {
            for limit in [-1, .infinity, .nan] {
                #expect(throws: Hull<Space>.Error.invalidTolerance) {
                    try Hull.Solid(Self.box(Point(x: 0, y: 0, z: 0), Point(x: 1, y: 1, z: 1)), within: limit)
                }
            }
        }

        @Test func `the sum of two boxes is a box`() throws {
            let first = try Hull.Solid(Self.box(Point(x: 0, y: 0, z: 0), Point(x: 1, y: 2, z: 3)))
            let second = try Hull.Solid(Self.box(Point(x: 10, y: 10, z: 10), Point(x: 14, y: 15, z: 16)))
            let sum = try Hull.Solid(Self.box(Point(x: 10, y: 10, z: 10), Point(x: 15, y: 17, z: 19)))
            #expect(try first.sum(second) == sum)
            #expect(try second.sum(first) == sum)
        }

        @Test func `the sum of a square and a segment is a box`() throws {
            let square = try Hull.Solid(Self.box(Point(x: 0, y: 0, z: 0), Point(x: 1, y: 1, z: 0)))
            let segment = try Hull.Solid([Space(x: 0, y: 0, z: 0), Space(x: 0, y: 0, z: 2)])
            let box = try Hull.Solid(Self.box(Point(x: 0, y: 0, z: 0), Point(x: 1, y: 1, z: 2)))
            #expect(try square.sum(segment) == box)
        }

        @Test func `single precision keeps the corners of a box`() throws {
            let box = Mesh<Point<3, Float>>.box(lower: Point(x: 0, y: 0, z: 0), upper: Point(x: 0.1, y: 0.2, z: 0.3))
            let hull = try Hull.Solid(box.vertices)
            #expect(Set(hull.corners) == Set(box.vertices))
        }
    }
#endif
