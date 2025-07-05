using UnityEngine;
using UnityEngine.SceneManagement;

public class InstructionsController : MonoBehaviour
{
    public void OnContinuePressed()
    {
        SceneManager.LoadScene("MainScene");
    }
}
