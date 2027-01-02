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
            var triangles = [
                Triangle(first, second, third),
                Triangle(second, first, apex),
                Triangle(third, second, apex),
                Triangle(first, third, apex),
            ]
            distribute(frame.positions.indices, over: &triangles)
            append(triangles)
        }

        @inlinable
        subscript(number: Int) -> Triangle {
            get { triangles[number] }
            _modify { yield &triangles[number] }
        }

        @inlinable
        mutating func append(_ new: [Triangle]) {
            for triangle in new {
                for edge in triangle.edges { owners[edge] = triangles.count }
                triangles.append(triangle)
            }
        }

        @inlinable
        func height(of point: Int, above triangle: Triangle) -> Scalar {
            let corners = triangle.corners
            return frame.volume(corners.0, corners.1, corners.2, point)
        }

        @inlinable
        func distribute(_ points: some Swift::Sequence<Int>, over new: inout [Triangle]) {
            for point in points {
                for index in new.indices {
                    let height = height(of: point, above: new[index])
                    guard height > 0 else { continue }
                    new[index].outside.append((point, height))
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
            var new: [Triangle] = []
            var orphans: [Int] = []
            var visible = [start]
            self[start].isRemoved = true
            while let index = visible.popLast() {
                orphans.append(contentsOf: self[index].outside.map({ $0.point }))
                self[index].outside = []
                for edge in self[index].edges {
                    guard let neighbour = owners[edge.reversed], !self[neighbour].isRemoved else { continue }
                    if height(of: apex, above: self[neighbour]) > 0 {
                        self[neighbour].isRemoved = true
                        visible.append(neighbour)
                    } else {
                        new.append(Triangle(edge.start, edge.end, apex))
                    }
                }
            }
            distribute(orphans, over: &new)
            append(new)
        }

        @inlinable
        mutating func faces() -> [Polygon<Int>] {
            var faces: [[Int]] = []
            for index in triangles.indices where !self[index].isRemoved {
                self[index].isRemoved = true
                let first = self[index]
                var points: Set<Int> = []
                var pending = [index]
                while let current = pending.popLast() {
                    for edge in self[current].edges {
                        points.insert(edge.start)
                        guard let neighbour = owners[edge.reversed], !self[neighbour].isRemoved else { continue }
                        let corners = self[neighbour].corners
                        let isCoplanar = [corners.0, corners.1, corners.2].allSatisfy { height(of: $0, above: first) == 0 }
                        guard isCoplanar else { continue }
                        self[neighbour].isRemoved = true
                        pending.append(neighbour)
                    }
                }
                faces.append(face(through: points.sorted(), as: first))
            }
            faces.sort { $0.lexicographicallyPrecedes($1) }
            return faces.map { Polygon(turning: $0) }
        }

        @inlinable
        func face(through points: [Int], as triangle: Triangle) -> [Int] {
            let (first, second, third) = triangle.corners
            var axis = Frame<Scalar>.Axis.z
            var area = frame.area(first, second, third, along: axis)
            for other in [Frame<Scalar>.Axis.x, .y] where area == 0 {
                axis = other
                area = frame.area(first, second, third, along: axis)
            }
            let loop = frame.loop(points, along: axis)
            return area > 0 ? loop : loop.prefix(1) + loop.dropFirst().reversed()
        }
    }

    extension Polygon {
        @inlinable
        init(turning loop: [Point]) {
            do throws(Error) {
                try self.init(vertices: loop)
            } catch {
                preconditionFailure("The loop of a face holds the three corners of a triangle")
            }
        }
    }
#endif
