using UnityEngine;

/// <summary>
/// Attach this script to your Main Camera in Unity
/// It will automatically set the camera to use a transparent background
/// and can receive commands from Flutter to configure transparency
/// </summary>
public class TransparentCameraController : MonoBehaviour
{
    private Camera mainCamera;

    void Start()
    {
        mainCamera = GetComponent<Camera>();
        if (mainCamera == null)
        {
            mainCamera = Camera.main;
        }

        // Set transparent background on start
        SetTransparentBackground();
    }

    /// <summary>
    /// Called from Flutter via UnitySendMessage
    /// Sets the camera to only render the character (no background)
    /// </summary>
    public void SetTransparentBackground()
    {
        if (mainCamera != null)
        {
            // Use Skybox mode with null skybox = renders nothing in background
            // This allows Flutter background to show through
            mainCamera.clearFlags = CameraClearFlags.Skybox;
            RenderSettings.skybox = null; // No skybox = transparent
            
            // Ensure camera renders with alpha
            mainCamera.backgroundColor = new Color(0, 0, 0, 0);
            
            Debug.Log("✅ Camera set to Skybox mode with null skybox (transparent)");
        }
        else
        {
            Debug.LogWarning("⚠️ Main Camera not found!");
        }
    }

    /// <summary>
    /// Optional: Set a custom background color with transparency
    /// </summary>
    public void SetBackgroundColor(string colorHex)
    {
        if (mainCamera != null && ColorUtility.TryParseHtmlString(colorHex, out Color color))
        {
            mainCamera.clearFlags = CameraClearFlags.SolidColor;
            mainCamera.backgroundColor = color;
            Debug.Log($"✅ Camera background set to: {colorHex}");
        }
    }
}
