extends RefCounted
## One indexed surface per animal. A section carries a centre point, two radii,
## an optional articulation weight and an optional local colour.
var _st := SurfaceTool.new()
var _n := 0

func _init() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish() -> ArrayMesh:
	_st.generate_normals()
	return _st.commit()

func _put(p: Vector3, uv: Vector2, part: int, bias: float, shade: Color) -> void:
	_st.set_uv(uv)
	_st.set_uv2(Vector2(part,bias))
	_st.set_color(shade)
	_st.add_vertex(p)
	_n += 1

func _quad(n: int, width: int) -> void:
	for i in [n,n+width,n+1,n+1,n+width,n+width+1]:
		_st.add_index(i)

func tube(rings: Array, sides: int, shade: Color, part: int, axis := Vector3.RIGHT) -> void:
	var ref := axis
	for j in rings.size():
		var row: Array = rings[j]
		var tangent: Vector3 = rings[mini(rings.size()-1,j+1)][0]-rings[maxi(0,j-1)][0]
		tangent = tangent.normalized()
		if absf(tangent.dot(ref))>.997: ref = Vector3.UP
		var b := tangent.cross(ref).normalized()
		ref = b.cross(tangent).normalized()
		for i in sides+1:
			var u := float(i)/sides
			var v := float(j)/(rings.size()-1)
			var a := TAU*u
			var p: Vector3 = row[0]+cos(a)*row[1]*ref+sin(a)*row[2]*b
			_put(p,Vector2(u,v),part,row[3] if row.size()>3 else v,row[4] if row.size()>4 else shade)
			if i>0 and j>0: _quad(_n-sides-3,sides+1)

func oval(p: Vector3, radii: Vector3, shade: Color, part: int, bias := 0., sides := 7, rows := 4, turn := Basis.IDENTITY) -> void:
	for j in rows+1:
		var v := float(j)/rows
		var r := maxf(.001,sin(v*PI))
		for i in sides+1:
			var u := float(i)/sides
			var d := Vector3(r*cos(u*TAU),r*sin(u*TAU),-cos(v*PI))
			_put(p+turn*(radii*d),Vector2(u,v),part,bias,shade)
			if i>0 and j>0: _quad(_n-sides-3,sides+1)

func triangle(a: Vector3, b: Vector3, c: Vector3, shade: Color, part: int, bias := 0.) -> void:
	var n := _n
	_put(a,Vector2(0,0),part,bias,shade)
	_put(b,Vector2(1,0),part,bias,shade)
	_put(c,Vector2(.5,1),part,bias,shade)
	for k in [n,n+1,n+2]: _st.add_index(k)

func strip(points: Array, shade: Color, part: int) -> void:
	for j in points.size():
		var row: Array = points[j]
		for edge in 2:
			_put(row[edge],Vector2(float(edge),float(j)/(points.size()-1)),part,row[2],shade)
		if j>0: _quad(_n-4,2)
