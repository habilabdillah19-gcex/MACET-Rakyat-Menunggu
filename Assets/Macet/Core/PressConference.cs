namespace Macet.Core
{
    /// <summary>
    /// What the fictional official says to the microphones. Every line is made up for this game:
    /// it mocks how power dodges a question, and never repeats what a real person said.
    /// </summary>
    public static class PressConference
    {
        /// <summary>Short enough for the speech bubble while playing.</summary>
        public static readonly string[] AfterHit =
        {
            "Itu bukan sepatu, itu aspirasi.",
            "Saya tidak kena. Mobil saya yang kena.",
            "Sepatu ini akan kami kaji dulu.",
            "Terima kasih atas masukannya.",
            "Kami bentuk panitia pencari pasangannya.",
            "Lemparan ini tanda rakyat bersemangat.",
            "Ukurannya salah. Saya pakai nomor 42.",
            "Tadi itu simulasi. Berjalan lancar."
        };

        public static readonly string[] AfterPass =
        {
            "Kemacetan ini bukti ekonomi bergerak. Pelan, tapi bergerak.",
            "Hujan sepatu ini di luar prakiraan cuaca. Kami sudah menegur awannya.",
            "Saya merasakan penderitaan rakyat. Tadi AC mobil saya sempat mati dua menit.",
            "Sepatunya akan kami resmikan minggu depan. Jalannya ditutup dulu, ya.",
            "Rombongan kami tidak panjang. Jalannya saja yang kurang panjang.",
            "Solusinya sudah ada: rakyat berangkat kemarin supaya sampai hari ini."
        };

        public static readonly string[] AfterFail =
        {
            "Lihat, tidak ada yang kena. Artinya rakyat puas.",
            "Yang macet itu perasaan. Jalan saya lancar.",
            "Pengawal sebanyak ini demi kenyamanan rakyat. Rakyat yang mana, sedang didata.",
            "Jalan ini kami tutup supaya tidak macet. Lihat, jalan yang ditutup lancar.",
            "Kalau menunggu satu jam, anggap saja bonus waktu bersama keluarga.",
            "Kami mendengar klakson Anda. Nadanya bagus."
        };

        public static string Hit(int level, int hits) { return Pick(AfterHit, level * 3 + hits); }

        public static string Closing(LevelResult result)
        {
            return Pick(result.Passed ? AfterPass : AfterFail, result.Level + result.Score / 50);
        }

        static string Pick(string[] lines, int number) { return lines[number % lines.Length]; }
    }
}
