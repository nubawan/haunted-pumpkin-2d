using UnityEngine;
using System.Collections;
using UnityEngine.UI;
using TMPro;

public class WaveManager : MonoBehaviour
{
    public EnemySpawner spawner;
    public TextMeshProUGUI waveText;

    private int currentWave = 0;
    private int enemiesAlive = 0;

    void Start()
    {
        StartCoroutine(StartNextWave());
    }

    IEnumerator StartNextWave()
    {
        while (true)
        {
            currentWave++;
            waveText.text = "Wave " + currentWave;

            int zombieCount = 2 + currentWave;
            int batCount = (currentWave % 2 == 0) ? 1 + currentWave / 2 : 0; // harder waves

            enemiesAlive = zombieCount + batCount;

            StartCoroutine(spawner.SpawnWave(zombieCount, batCount));

            yield return new WaitUntil(() => enemiesAlive <= 0);
            yield return new WaitForSeconds(2f); // short delay before next wave
        }
    }

    public void EnemyDied()
    {
        enemiesAlive--;
    }
}
