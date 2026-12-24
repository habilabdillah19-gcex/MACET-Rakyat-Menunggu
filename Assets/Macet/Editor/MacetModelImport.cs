using System;
using UnityEditor;
using UnityEngine;

namespace Macet.Editor
{
    /// <summary>Import settings for the game's models and textures. The model hierarchy must stay, markers live in it.</summary>
    sealed class MacetModelImport : AssetPostprocessor
    {
        const string Textures = "Assets/Macet/Textures/";

        void OnPreprocessModel()
        {
            if (!assetPath.StartsWith("Assets/Macet/Models/", StringComparison.Ordinal)) return;
            var importer = (ModelImporter)assetImporter;
            importer.preserveHierarchy = true;
            importer.importCameras = false;
            importer.importLights = false;
            importer.importAnimation = false;
            importer.animationType = ModelImporterAnimationType.None;
            importer.isReadable = false;
            importer.meshCompression = ModelImporterMeshCompression.Low;
        }

        void OnPreprocessTexture()
        {
            if (!assetPath.StartsWith(Textures, StringComparison.Ordinal)) return;
            var importer = (TextureImporter)assetImporter;
            string file = assetPath.Substring(Textures.Length);
            importer.maxTextureSize = 1024;
            importer.anisoLevel = 4;
            if (file.Contains("_N."))
                importer.textureType = TextureImporterType.NormalMap;
            else if (file == "Leaves.png")
            {
                importer.alphaIsTransparency = true;
                importer.mipMapsPreserveCoverage = true;
                importer.alphaTestReferenceValue = 0.45f;
            }
            else if (file == "Sky.hdr")
            {
                importer.maxTextureSize = 2048;
                importer.mipmapEnabled = false;
                importer.wrapModeV = TextureWrapMode.Clamp;
            }
            else if (file == "SkyReflection.hdr")
            {
                importer.textureShape = TextureImporterShape.TextureCube;
                importer.generateCubemap = TextureImporterGenerateCubemap.Cylindrical;
                importer.maxTextureSize = 256;
                var settings = new TextureImporterSettings();
                importer.ReadTextureSettings(settings);
                settings.cubemapConvolution = TextureImporterCubemapConvolution.Specular;
                importer.SetTextureSettings(settings);
            }
        }
    }
}
