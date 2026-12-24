using System;
using System.IO;
using Macet.Core;
using UnityEngine;

namespace Macet
{
    /// <summary>Versioned JSON save in the app's private storage.</summary>
    public sealed class SaveStore
    {
        readonly string path;

        public SaveStore(string path) { this.path = path; }

        public static string DefaultPath { get { return Path.Combine(Application.persistentDataPath, "macet-save.json"); } }

        /// <summary>Returns null when there is no readable save. A damaged file is kept beside the new one.</summary>
        public SaveData Load()
        {
            if (!File.Exists(path)) return null;
            try
            {
                return JsonUtility.FromJson<SaveData>(File.ReadAllText(path));
            }
            catch (Exception e)
            {
                Debug.LogWarning("Save could not be read, starting fresh: " + e.Message);
                try { File.Copy(path, path + ".damaged", true); }
                catch (Exception copyError) { Debug.LogWarning(copyError.Message); }
                return null;
            }
        }

        /// <summary>Writes to a temporary file first, so a crash cannot leave half a save.</summary>
        public void Save(SaveData data)
        {
            try
            {
                string temp = path + ".tmp";
                File.WriteAllText(temp, JsonUtility.ToJson(data));
                if (!File.Exists(path)) { File.Move(temp, path); return; }
                try { File.Replace(temp, path, null); }
                catch (IOException) { File.Copy(temp, path, true); File.Delete(temp); }
            }
            catch (Exception e)
            {
                Debug.LogError("Save failed: " + e.Message);
            }
        }
    }
}
