#if Mesh
    public import Polygon
    public import Segment

    @usableFromInline
    struct Surface<Scalar: BinaryFloatingPoint> {
        @usableFromInline let frame: Frame<Scalar>
        @usableFromInline var triangles: [Triangle] = []
        @usableFromInline var owners: [Segment<Int>: Int] = [:]
    }

    extension Surface {
        @inlinable
        init(frame: Frame<Scalar>, base: (Int, Int, Int), apex: Int) {
            self.frame = frame
            let isAbove = frame.volume(base.0, base.1, base.2, apex) > 0
            let (first, second, third) = isAbove ? (base.0, base.2, base.1) : base
            append(Triangle(first, second, third))
            append(Triangle(second, first, apex))
            append(Triangle(third, second, apex))
            append(Triangle(first, third, apex))
            distribute(Array(frame.positions.indices), from: 0)
        }

        @inlinable
        mutating func append(_ triangle: Triangle) {
            for edge in triangle.edges { owners[edge] = triangles.count }
            triangles.append(triangle)
        }

        @inlinable
        func height(of point: Int, above triangle: Int) -> Scalar {
            let corners = triangles[triangle].corners
            return frame.volume(corners.0, corners.1, corners.2, point)
        }

        @inlinable
        mutating func distribute(_ points: [Int], from start: Int) {
            for point in points {
                for index in triangles.indices[start...] {
                    let height = height(of: point, above: index)
                    guard height > 0 else { continue }
                    triangles[index].outside.append((point, height))
                    break
                }
            }
        }

        @inlinable
        mutating func grow() {
            var index = 0
            while index < triangles.count {
                if let farthest = triangles[index].outside.max(by: { $0.height < $1.height }) {
                    raise(to: farthest.point, from: index)
                }
                index += 1
            }
        }

        @inlinable
        mutating func raise(to apex: Int, from start: Int) {
            var outline: [Segment<Int>] = []
            var orphans: [Int] = []
            var visible = [start]
            triangles[start].isRemoved = true
            while let index = visible.popLast() {
                orphans.append(contentsOf: triangles[index].outside.map(\.point))
                triangles[index].outside = []
                for edge in triangles[index].edges {
                    guard let neighbour = owners[edge.reversed], !triangles[neighbour].isRemoved else { continue }
                    if height(of: apex, above: neighbour) > 0 {
                        triangles[neighbour].isRemoved = true
                        visible.append(neighbour)
                    } else {
                        outline.append(edge)
                    }
                }
            }
            let first = triangles.count
            for edge in outline { append(Triangle(edge.start, edge.end, apex)) }
            distribute(orphans, from: first)
        }

        @inlinable
        var faces: [Polygon<Int>] {
            var isTaken = triangles.map(\.isRemoved)
            var faces: [[Int]] = []
            for index in triangles.indices where !isTaken[index] {
                isTaken[index] = true
                var points: Set<Int> = []
                var pending = [index]
                while let current = pending.popLast() {
                    for edge in triangles[current].edges {
                        points.insert(edge.start)
                        guard let neighbour = owners[edge.reversed], !isTaken[neighbour] else { continue }
                        let corners = triangles[neighbour].corners
                        let isCoplanar = [corners.0, corners.1, corners.2].allSatisfy { height(of: $0, above: index) == 0 }
                        guard isCoplanar else { continue }
                        isTaken[neighbour] = true
                        pending.append(neighbour)
                    }
                }
                faces.append(face(through: points.sorted(), as: triangles[index]))
            }
            faces.sort { $0.lexicographicallyPrecedes($1) }
            return faces.map { Polygon($0[0], $0[1], $0[2], remaining: Array($0.dropFirst(3))) }
        }

        @inlinable
        func face(through points: [Int], as triangle: Triangle) -> [Int] {
            let (first, second, third) = triangle.corners
            for axis in Frame<Scalar>.Axis.allCases {
                let area = frame.area(first, second, third, along: axis)
                guard area != 0 else { continue }
                let loop = frame.loop(points, along: axis)
                return area > 0 ? loop : loop.prefix(1) + loop.dropFirst().reversed()
            }
            preconditionFailure("A triangle of a surface has an area along some axis")
        }
    }
#endif
