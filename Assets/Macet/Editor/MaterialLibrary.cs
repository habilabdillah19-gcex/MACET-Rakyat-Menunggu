using System;
using System.Collections.Generic;
using System.IO;
using UnityEditor;
using UnityEngine;
using UnityEngine.Rendering;

namespace Macet.Editor
{
    /// <summary>
    /// Turns Materials/materials.json into Standard materials and puts them on imported models.
    /// The Blender scripts read the same file, so previews and game share one set of values.
    /// </summary>
    public sealed class MaterialLibrary
    {
        const string Table = "Assets/Macet/Materials/materials.json";
        const string Textures = "Assets/Macet/Textures/";

        [Serializable]
        sealed class Spec
        {
            public string name = "";
            public float[] color = { 1f, 1f, 1f };
            public float smoothness = 0f, metallic = 0f, emission = 0f;
            public string albedo = "", normal = "";
            public bool cutout = false, smoothnessInAlpha = false;
        }

        [Serializable]
        sealed class SpecFile { public Spec[] materials = new Spec[0]; }

        readonly Dictionary<string, Material> materials = new Dictionary<string, Material>();

        public MaterialLibrary(string folder)
        {
            Directory.CreateDirectory(folder);
            AssetDatabase.Refresh();
            foreach (Spec spec in JsonUtility.FromJson<SpecFile>(File.ReadAllText(Table)).materials)
            {
                string path = folder + spec.name + ".mat";
                var material = AssetDatabase.LoadAssetAtPath<Material>(path);
                if (material == null)
                {
                    material = new Material(Shader.Find("Standard"));
                    AssetDatabase.CreateAsset(material, path);
                }
                Fill(material, spec);
                EditorUtility.SetDirty(material);
                materials.Add(spec.name, material);
            }
        }

        public Material this[string name] { get { return materials[name]; } }

        static Texture2D Texture(string file)
        {
            var texture = AssetDatabase.LoadAssetAtPath<Texture2D>(Textures + file);
            if (texture == null) throw new InvalidOperationException("Texture not imported: " + file);
            return texture;
        }

        static void Fill(Material m, Spec spec)
        {
            // The table holds linear values, material colours are entered in sRGB.
            Color tint = new Color(spec.color[0], spec.color[1], spec.color[2]).gamma;
            m.color = tint;
            m.enableInstancing = true;
            m.SetFloat("_Metallic", spec.metallic);
            m.SetFloat("_Glossiness", spec.smoothness);
            if (!string.IsNullOrEmpty(spec.albedo)) m.mainTexture = Texture(spec.albedo);
            if (!string.IsNullOrEmpty(spec.normal))
            {
                m.SetTexture("_BumpMap", Texture(spec.normal));
                m.EnableKeyword("_NORMALMAP");
            }
            if (spec.smoothnessInAlpha)
            {
                m.SetFloat("_GlossMapScale", spec.smoothness);
                m.SetFloat("_SmoothnessTextureChannel", 1f);
                m.EnableKeyword("_SMOOTHNESS_TEXTURE_ALBEDO_CHANNEL_A");
            }
            if (spec.cutout)
            {
                m.SetFloat("_Mode", 1f);
                m.SetFloat("_Cutoff", 0.45f);
                m.SetOverrideTag("RenderType", "TransparentCutout");
                m.EnableKeyword("_ALPHATEST_ON");
                m.renderQueue = (int)RenderQueue.AlphaTest;
            }
            if (spec.emission > 0f)
            {
                m.SetColor("_EmissionColor", tint * Mathf.Min(spec.emission, 1.5f));
                m.EnableKeyword("_EMISSION");
                m.globalIlluminationFlags = MaterialGlobalIlluminationFlags.None;
            }
        }

        /// <summary>Replaces every imported material by the one with the same name.</summary>
        public void Apply(GameObject model)
        {
            foreach (MeshRenderer renderer in model.GetComponentsInChildren<MeshRenderer>(true))
            {
                Material[] slots = renderer.sharedMaterials;
                for (int i = 0; i < slots.Length; i++)
                {
                    Material found;
                    string name = slots[i] == null ? "(none)" : slots[i].name;
                    if (!materials.TryGetValue(name, out found))
                        throw new InvalidOperationException("Material '" + name + "' of " + model.name + " is not in materials.json");
                    slots[i] = found;
                }
                renderer.sharedMaterials = slots;
            }
        }
    }
}
