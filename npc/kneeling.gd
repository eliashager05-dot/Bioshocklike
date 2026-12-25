class_name Kneeling
extends SkeletonModifier3D
## Folds the lower legs back, so that any figure with the common skeleton kneels upright, whatever clip is playing.

var _shins: Array[int] = []
var _body: Node3D


## Returns how far the model has to be lowered for the knees to touch the ground.
static func give(model: Node, body: Node3D) -> float:
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	var kneeling := Kneeling.new()
	kneeling._body = body
	var knee := 0.45
	for side: String in ["R", "L"]:
		var bone := maxi(skeleton.find_bone("shin." + side), skeleton.find_bone("shin_" + side))
		kneeling._shins.append(bone)
		knee = skeleton.get_bone_global_rest(bone).origin.y
	skeleton.add_child(kneeling)
	return 0.07 - knee


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	var space := (skeleton.global_basis.inverse() * _body.global_basis).orthonormalized()
	for bone in _shins:
		var pose := skeleton.get_bone_global_pose(bone)
		pose.basis = Basis((space * Vector3.RIGHT).normalized(), deg_to_rad(-86.0)) * pose.basis
		skeleton.set_bone_global_pose(bone, pose)
