using UnityEngine;

public class EnemyHealth : MonoBehaviour
{
    public int maxHits = 2;
    private int currentHits;
    public int maxClicksToKill = 2;
    private int currentClickCount = 0;

    private EnemySpawner spawner;
    private Transform player;

    void Start()
    {
        currentHits = maxHits;
        spawner = FindObjectOfType<EnemySpawner>();
        player = GameObject.FindGameObjectWithTag("Player")?.transform;
    }

    void OnMouseDown()
    {
        currentClickCount++;

        if (currentClickCount >= maxClicksToKill)
        {
            KillEnemy();
        }
    }

    public void TakeDamage(Vector2 bulletDirection)
    {
        if (player == null) return;

        Vector2 toEnemy = (transform.position - player.position).normalized;
        float dot = Vector2.Dot(bulletDirection, toEnemy);

        if (dot < 0.5f) return; // bullet not facing enemy

        currentHits--;

        if (currentHits <= 0)
        {
            KillEnemy();
        }
    }

    void KillEnemy()
    {
        if (spawner != null)
            spawner.ZombieKilled();

        FindObjectOfType<WaveManager>()?.EnemyDied();

        ScoreManager.instance?.AddScore(1);
        Destroy(gameObject);
    }
}
