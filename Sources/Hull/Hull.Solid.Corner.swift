#if Mesh
    public import Point
    public import Segment
    public import Vector

    extension Hull.Solid {
        @usableFromInline
        struct Corner<Scalar: BinaryFloatingPoint> {
            @usableFromInline let place: Point<3, Scalar>
            @usableFromInline let scaled: Point<3, Scalar>
            @usableFromInline var neighbours: [(number: Int, offset: Point<3, Scalar>)] = []
            @usableFromInline var area = Vector<3, Scalar>(repeating: 0)
            @usableFromInline var isFixed = false

            @inlinable
            init(place: Point<3, Scalar>, shifted shift: Scalar.Exponent) {
                self.place = place
                self.scaled = Point(
                    coordinates: place.coordinates.map { Scalar(sign: .plus, exponent: shift, significand: $0) }
                )
            }
        }
    }

    extension Hull.Solid.Corner {
        @inlinable
        mutating func join(_ number: Int, at end: Point<3, Scalar>, _ area: Vector<3, Scalar>) {
            neighbours.append((number, Point(coordinates: end.coordinates - scaled.coordinates)))
            self.area += area
        }

        @inlinable
        func isSpare(within limit: Scalar) -> Bool {
            guard !isFixed else { return false }
            let highest = limit * area.length
            if area.length > 0, neighbours.allSatisfy({ $0.offset.coordinates.dot(area).magnitude <= highest }) { return true }
            let here = Point<3, Scalar>(repeating: 0)
            for (index, start) in neighbours.enumerated() {
                for end in neighbours[..<index]
                where Segment(from: start.offset, to: end.offset).distance(to: here) <= limit { return true }
            }
            return false
        }
    }
#endif
