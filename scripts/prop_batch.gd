extends Node3D
## Static primitive compositions are merged per material to keep prop draw calls bounded.
var tools_by_material: Dictionary={}
func mesh(shape: Mesh,position: Vector3,material: Material,scale_value: Vector3=Vector3.ONE,rotation_value: Vector3=Vector3.ZERO) -> void:
	if not tools_by_material.has(material):
		var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES);tool.set_material(material);tools_by_material[material]=tool
	var transform:=Transform3D(Basis.from_euler(rotation_value).scaled(scale_value),position)
	for surface in range(shape.get_surface_count()): tools_by_material[material].append_from(shape,surface,transform)
func box(position: Vector3,size: Vector3,material: Material,rotation_value: Vector3=Vector3.ZERO) -> void:
	var shape:=BoxMesh.new();shape.size=size;mesh(shape,position,material,Vector3.ONE,rotation_value)
func ball(position: Vector3,size: Vector3,material: Material) -> void:
	var shape:=SphereMesh.new();shape.radial_segments=16;shape.rings=8;mesh(shape,position,material,size)
func rod(a: Vector3,b: Vector3,radius: float,material: Material,top_radius: float=-1) -> void:
	var shape:=CylinderMesh.new();shape.radial_segments=16;shape.height=a.distance_to(b);shape.bottom_radius=radius;shape.top_radius=radius if top_radius<0 else top_radius
	var rotation_value: Vector3=Basis(Quaternion(Vector3.UP,(b-a).normalized())).get_euler()
	mesh(shape,(a+b)*.5,material,Vector3.ONE,rotation_value)
func finish(layer: int=1,shadows: bool=true) -> void:
	for material in tools_by_material:
		var instance:=MeshInstance3D.new();instance.mesh=tools_by_material[material].commit();instance.layers=layer
		instance.gi_mode=GeometryInstance3D.GI_MODE_STATIC
		if not shadows: instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)
	tools_by_material.clear()
