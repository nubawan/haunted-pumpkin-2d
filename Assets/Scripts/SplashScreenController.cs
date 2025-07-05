using UnityEngine;
using UnityEngine.SceneManagement;

public class SplashScreenController : MonoBehaviour
{
    [Tooltip("Name of the next scene to load")]
    public string nextScene = "MainMenu";
    [Tooltip("Seconds to wait on splash")]
    public float delay = 2f;

    void Start()
    {
        Invoke(nameof(LoadNext), delay);
    }

    void LoadNext()
    {
        SceneManager.LoadScene(nextScene);
    }
}
