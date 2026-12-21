class_name UIUtil
extends RefCounted
## Helper tata letak Control supaya anchor + offset selalu konsisten.
##
## Kenapa ini perlu: `Control.set_anchors_preset()` hanya mengubah anchor dan
## mempertahankan posisi layar saat itu. Pola lama:
##     c.set_anchors_preset(Control.PRESET_CENTER)
##     c.position = Vector2(-170, -40)
## karena itu menaruh konten di posisi absolut (-170, -40) — pojok kiri atas,
## terpotong — bukan di tengah layar. Itulah sebabnya menu, panel, dan HUD
## melenceng jauh dari layar.
##
## Di Godot (Control::_size_changed):
##     posisi_layar = anchor * ukuran_parent + offset
## Helper ini mengartikan `offset` sebagai posisi relatif terhadap titik anchor:
##   - anchor 0.0 (kiri/atas)   -> offset = tepi kiri/atas kontrol
##   - anchor 0.5 (tengah)      -> offset = titik tengah kontrol (0,0 = tengah layar)
##   - anchor 1.0 (kanan/bawah) -> offset = tepi kanan/bawah kontrol (negatif = masuk)

## Tempatkan `c` memakai anchor preset. Lihat tabel di atas untuk arti `offset`.
## `min_size` = ukuran awal (mis. lebar panel); konten yang lebih besar mengembang
## otomatis ke arah yang benar sesuai arah anchor.
static func place(c: Control, preset: Control.LayoutPreset, offset: Vector2 = Vector2.ZERO, min_size: Vector2 = Vector2.ZERO) -> Control:
	c.set_anchors_preset(preset, true)
	if min_size != Vector2.ZERO:
		c.custom_minimum_size = min_size
	# Sumbu X
	if is_equal_approx(c.anchor_left, 0.5):
		c.grow_horizontal = Control.GROW_DIRECTION_BOTH
		c.offset_left = offset.x - min_size.x * 0.5
		c.offset_right = offset.x + min_size.x * 0.5
	elif is_equal_approx(c.anchor_left, 1.0):
		c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		c.offset_right = offset.x
		c.offset_left = offset.x - min_size.x
	else:
		c.grow_horizontal = Control.GROW_DIRECTION_END
		c.offset_left = offset.x
		c.offset_right = offset.x + min_size.x
	# Sumbu Y
	if is_equal_approx(c.anchor_top, 0.5):
		c.grow_vertical = Control.GROW_DIRECTION_BOTH
		c.offset_top = offset.y - min_size.y * 0.5
		c.offset_bottom = offset.y + min_size.y * 0.5
	elif is_equal_approx(c.anchor_top, 1.0):
		c.grow_vertical = Control.GROW_DIRECTION_BEGIN
		c.offset_bottom = offset.y
		c.offset_top = offset.y - min_size.y
	else:
		c.grow_vertical = Control.GROW_DIRECTION_END
		c.offset_top = offset.y
		c.offset_bottom = offset.y + min_size.y
	return c

## Buat `c` mengisi seluruh parent (opsional dengan margin seragam).
static func fill(c: Control, margin: float = 0.0) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_left = margin
	c.offset_top = margin
	c.offset_right = -margin
	c.offset_bottom = -margin
	c.grow_horizontal = Control.GROW_DIRECTION_END
	c.grow_vertical = Control.GROW_DIRECTION_END
	return c
