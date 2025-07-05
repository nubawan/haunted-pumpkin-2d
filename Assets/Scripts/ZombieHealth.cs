using UnityEngine;

public class ZombieHealth : MonoBehaviour
{
    public float maxHealth = 100f;
    public float currentHealth;
    [HideInInspector] public bool lowHealthTriggered = false;

    void Start()
    {
        currentHealth = maxHealth;
    }

    public void TakeDamage(float amount)
    {
        currentHealth -= amount;

        if (currentHealth <= 0)
        {
            ScoreManager.instance.AddScore(1);
            Destroy(gameObject);
        }
    }
}
