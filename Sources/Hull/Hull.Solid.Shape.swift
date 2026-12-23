#if Mesh
    public import Mesh

    extension Hull.Solid {
        @frozen public enum Shape {
            case flat(Hull)
            case mesh(Mesh<Vertex>)
        }
    }

    extension Hull.Solid.Shape: Equatable where Vertex: Equatable {}
    extension Hull.Solid.Shape: Hashable where Vertex: Hashable {}
    extension Hull.Solid.Shape: Sendable where Vertex: Sendable {}
#endif
