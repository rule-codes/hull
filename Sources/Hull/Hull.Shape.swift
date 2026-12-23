public import Polygon
public import Segment

extension Hull {
    @frozen public enum Shape {
        case point(Vertex)
        case segment(Segment<Vertex>)
        case polygon(Polygon<Vertex>)
    }
}

extension Hull.Shape: Equatable where Vertex: Equatable {}
extension Hull.Shape: Hashable where Vertex: Hashable {}
extension Hull.Shape: Sendable where Vertex: Sendable {}
