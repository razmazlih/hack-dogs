extends RefCounted
## A continuous indexed surface from the sand bank to the far headlands.
## Build fine triangles only in the 5 m of breaking surf. The rows thin out
## towards open water, with one shared vertex at every change of spacing.
const SHORE := -112.5
const SECTIONS := 2048

static func create() -> ArrayMesh:
    var positions := PackedVector3Array()
    var triangles := PackedInt32Array()
    var line := PackedFloat32Array()
    for i in range(SECTIONS+1):
        var t := i*2./SECTIONS-1.
        line.append(t*(203.+887.*pow(absf(t),19.)))
    var prior := -1
    var stride := 1
    var total := 0
    # End distance from the eastern edge, rows in strip, alongshore stride.
    # Quad counts matter more than offshore resolution in the vertical view.
    var from := 0.
    for strip in [[5.4,18,1],[12.4,10,4],[29.4,13,8],[128.,50,8],[241.,17,16],[1420.,17,32]]:
        var distance: float=strip[0]
        var count: int=strip[1]
        var skip: int=strip[2]
        var ratio:=int(float(skip)/stride)
        for j in range(0 if prior<0 else 1,count+1):
            var x := SHORE-lerpf(from,distance,float(j)/count)
            var row := positions.size()
            for i in range(0,SECTIONS+1,skip):
                positions.append(Vector3(x,0.,line[i]))
            if prior>=0:
                var sections := int(float(SECTIONS)/skip)
                triangles.resize(total+sections*(ratio+1)*3)
                for i in sections:
                    var b := row+i
                    var a := prior+i*ratio
                    # Subdivide the shared edge into the previous row's
                    # intervals. This also closes the strip without T-junctions.
                    for k in ratio:
                        triangles[total]=a+k
                        triangles[total+1]=a+k+1
                        triangles[total+2]=b
                        total+=3
                    triangles[total]=b
                    triangles[total+1]=a+ratio
                    triangles[total+2]=b+1
                    total+=3
            prior=row
            stride=skip
            ratio=1
        from=distance
    var normals := PackedVector3Array()
    normals.resize(positions.size())
    normals.fill(Vector3.UP)
    var buffers := []
    buffers.resize(Mesh.ARRAY_MAX)
    buffers[Mesh.ARRAY_VERTEX]=positions
    buffers[Mesh.ARRAY_NORMAL]=normals
    buffers[Mesh.ARRAY_INDEX]=triangles
    var mesh:=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,buffers)
    return mesh
