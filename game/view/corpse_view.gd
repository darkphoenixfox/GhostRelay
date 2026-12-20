## One of her old bodies (D-288): where it fell, as her fall left it. The
## relay put her mind in a new one; this one stays, and what it carried that
## the new body doesn't lies beside it as items.
extends Node3D

const Body = preload("res://game/view/body.gd")
const FighterView = preload("res://game/view/fighter_view.gd")
const ContactShadow = preload("res://game/view/contact_shadow.gd")
const FIGHTER_LAYER := 2


func setup(c: Dictionary) -> void:
	position = Vector3(float(c.x), 0.0, float(c.z))
	rotation.y = atan2(float(c.fx), float(c.fz))
	var body := Body.new()
	add_child(body)
	var suit := str(c.get("costume", ""))
	body.build({}, suit if Body.has_outfit(suit) else "kunoichi")
	for m: MeshInstance3D in body.parts.values():
		m.layers = 1 | FIGHTER_LAYER
	var player := AnimationPlayer.new()
	body.get_child(0).add_child(player)
	player.root_node = NodePath("..")
	player.add_animation_library("", FighterView._moves())
	player.play("fall")
	player.seek(player.current_animation_length, true)
	player.pause()
	var contact := ContactShadow.new()
	add_child(contact)
	contact.skeleton = body.skeleton
