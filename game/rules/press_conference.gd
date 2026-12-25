class_name PressConference
extends RefCounted
## What the fictional official says to the microphones. Every line is made up for this game:
## it mocks how power dodges a question, and never repeats what a real person said.

## Short enough for the pill while playing.
const AFTER_HIT: Array[String] = [
	"Itu bukan sepatu, itu aspirasi.",
	"Saya tidak kena. Mobil saya yang kena.",
	"Sepatu ini akan kami kaji dulu.",
	"Terima kasih atas masukannya.",
	"Kami bentuk panitia pencari pasangannya.",
	"Lemparan ini tanda rakyat bersemangat.",
	"Ukurannya salah. Saya pakai nomor 42.",
	"Tadi itu simulasi. Berjalan lancar.",
]

const AFTER_PASS: Array[String] = [
	"Kemacetan ini bukti ekonomi bergerak. Pelan, tapi bergerak.",
	"Hujan sepatu ini di luar prakiraan cuaca. Kami sudah menegur awannya.",
	"Saya merasakan penderitaan rakyat. Tadi AC mobil saya sempat mati dua menit.",
	"Sepatunya akan kami resmikan minggu depan. Jalannya ditutup dulu, ya.",
	"Rombongan kami tidak panjang. Jalannya saja yang kurang panjang.",
	"Solusinya sudah ada: rakyat berangkat kemarin supaya sampai hari ini.",
]

const AFTER_FAIL: Array[String] = [
	"Lihat, tidak ada yang kena. Artinya rakyat puas.",
	"Yang macet itu perasaan. Jalan saya lancar.",
	"Pengawal sebanyak ini demi kenyamanan rakyat. Rakyat yang mana, sedang didata.",
	"Jalan ini kami tutup supaya tidak macet. Lihat, jalan yang ditutup lancar.",
	"Kalau menunggu satu jam, anggap saja bonus waktu bersama keluarga.",
	"Kami mendengar klakson Anda. Nadanya bagus.",
]


static func hit(level: int, hits: int) -> String:
	return _pick(AFTER_HIT, level * 3 + hits)


static func closing(result: GameSession.LevelResult) -> String:
	return _pick(AFTER_PASS if result.passed else AFTER_FAIL, result.level + int(result.score / 50.0))


static func _pick(lines: Array[String], number: int) -> String:
	return lines[number % lines.size()]
