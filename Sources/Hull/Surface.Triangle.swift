#if Mesh
    public import Segment

    extension Surface {
        @usableFromInline
        struct Triangle {
            @usableFromInline let corners: (Int, Int, Int)
            @usableFromInline var outside: [(point: Int, height: Scalar)] = []
            @usableFromInline var isRemoved = false

            @inlinable
            init(_ first: Int, _ second: Int, _ third: Int) { corners = (first, second, third) }
        }
    }

    extension Surface.Triangle {
        @inlinable
        var edges: [Segment<Int>] {
            [
                Segment(from: corners.0, to: corners.1),
                Segment(from: corners.1, to: corners.2),
                Segment(from: corners.2, to: corners.0),
            ]
        }
    }
#endif
