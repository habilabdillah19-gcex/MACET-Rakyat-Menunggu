class_name Pages
extends RefCounted
## The texts behind the settings screen.


static func privacy() -> String:
	return """Game ini tidak mengumpulkan data apa pun.

Tidak ada akun, iklan, pelacak, atau pembelian. Game berjalan tanpa internet dan tidak meminta izin apa pun.

Yang disimpan hanya level, skor, dan pengaturan. Semuanya tetap di perangkat ini dan ikut terhapus saat game dihapus."""


static func about() -> String:
	return """Puk-Ketimpuk versi %s

Game satir tentang warga yang menunggu macet demi iring-iringan pejabat.

Semua tokoh dan peristiwa di game ini fiktif. Game ini tidak terkait dengan produsen kendaraan mana pun. Kalau ada yang mirip, itu kebetulan. Jangan melempar apa pun ke orang atau kendaraan sungguhan.""" % ProjectSettings.get_setting("application/config/version")


static func credits() -> String:
	return """Peta dan gedung: © kontributor OpenStreetMap (ODbL) dan Overture Maps

Model sepatu: © 2021 Shopify (CC BY 4.0), diubah

Bahan permukaan dan langit: Poly Haven dan ambientCG (CC0)

Bentuk kepala dan wajah: GNM Head, © Google LLC (Apache License 2.0), diubah. Bukan wajah orang nyata

Badan, kulit, dan rambut orang: MakeHuman (CC0)

Rekaman gerak orang: CMU Graphics Lab Motion Capture Database (mocap.cs.cmu.edu), dibuat dengan dana NSF EIA-0196217

Huruf: Bungee dan Archivo (SIL Open Font License 1.1)

Dibuat dengan Godot Engine

%s""" % Engine.get_license_text().replace("\n\n", "\r").replace("\n", " ").replace("\r", "\n\n")
