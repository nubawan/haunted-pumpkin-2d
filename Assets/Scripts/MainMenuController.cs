using UnityEngine;
using UnityEngine.SceneManagement;

public class MainMenuController : MonoBehaviour
{
    public void OnPlayPressed()
    {
        SceneManager.LoadScene("Instructions");
    }

    public void OnOptionsPressed()
    {
        Debug.Log("Options button pressed");
    }
    public void OnCreditsPressed()
    {
        SceneManager.LoadScene("Credits");
    }

    public void OnQuitPressed()
    {
        Application.Quit();
#if UNITY_EDITOR
        UnityEditor.EditorApplication.isPlaying = false;
#endif
    }
}
