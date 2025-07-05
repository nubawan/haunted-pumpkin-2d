using UnityEngine;
using UnityEngine.SceneManagement;
using TMPro;
using System.Collections; 

public class PlayerHealth : MonoBehaviour
{
    private DamageFlash damageFlash;
    private CameraShake cameraShake;

    public int maxHealth = 5;
    private int currentHealth;

    public GameObject gameOverUI;
    public TextMeshProUGUI healthText;

    void Start()
    {
        currentHealth = maxHealth;
        damageFlash = FindObjectOfType<DamageFlash>();
        cameraShake = Camera.main.GetComponent<CameraShake>();

        if (gameOverUI != null)
            gameOverUI.SetActive(false);

        Time.timeScale = 1f;
        UpdateHealthUI();
    }

    public void TakeDamage(int amount)
    {
        damageFlash?.TriggerFlash();
        cameraShake?.Shake();

        currentHealth -= amount;
        UpdateHealthUI();

        if (currentHealth <= 0)
        {
            GameOver();
        }
    }

    public void ResetHealth()
    {
        currentHealth = maxHealth;
        UpdateHealthUI();
    }

    void UpdateHealthUI()
    {
        if (healthText != null)
            healthText.text = "Health: " + currentHealth;
    }

    void GameOver()
    {
        if (gameOverUI != null)
            gameOverUI.SetActive(true);

        StartCoroutine(FreezeAfterDelay(0.1f));
    }

    IEnumerator FreezeAfterDelay(float delay)
    {
        yield return new WaitForSecondsRealtime(delay);
        Time.timeScale = 0f;
    }

    public void RestartGame()
    {
        Debug.Log("Restart pressed");
        Time.timeScale = 1f;
        SceneManager.LoadScene(SceneManager.GetActiveScene().name);
    }

    public void GoToMainMenu()
    {
        Time.timeScale = 1f;
        SceneManager.LoadScene("MainMenu");
    }
}
