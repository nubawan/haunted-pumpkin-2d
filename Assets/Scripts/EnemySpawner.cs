using UnityEngine;
using System.Collections;
using System.Collections.Generic;

public class EnemySpawner : MonoBehaviour
{
    public GameObject zombiePrefab;
    public GameObject batPrefab;
    public Transform enemyParent;

    public float minSpawnTime = 2f;
    public float maxSpawnTime = 5f;

    private int zombieKillCount = 0;

    void Start()
    {
    }

    IEnumerator SpawnZombieRoutine()
    {
        while (true)
        {
            float waitTime = Random.Range(minSpawnTime, maxSpawnTime);
            yield return new WaitForSeconds(waitTime);

            SpawnZombie();

            // Spawn bat after every 4 zombies killed
            if (zombieKillCount > 0 && zombieKillCount % 4 == 0)
            {
                SpawnBat();
            }
        }
    }
    public IEnumerator SpawnWave(int zombieCount, int batCount)
    {
        List<Vector3> usedPositions = new List<Vector3>();

        for (int i = 0; i < zombieCount; i++)
        {
            Vector3 pos;
            int attempts = 0;
            do
            {
                pos = new Vector3(Random.Range(-8f, 8f), -2.7f, 0f); // Z = 0
                attempts++;
            } while (usedPositions.Exists(p => Vector3.Distance(p, pos) < 1f) && attempts < 10);

            usedPositions.Add(pos);

            GameObject zombie = Instantiate(zombiePrefab, pos, Quaternion.identity, enemyParent);
            zombie.name = "Zombie";

            yield return new WaitForSeconds(Random.Range(0.5f, 1.5f));
        }

        for (int i = 0; i < batCount; i++)
        {
            Vector3 pos = new Vector3(Random.Range(-6f, 6f), 1.5f, 0f); // Z = 0
            Instantiate(batPrefab, pos, Quaternion.identity, enemyParent).name = "Bat";
            yield return new WaitForSeconds(Random.Range(1f, 2f));
        }
    }



    void SpawnZombie()
    {
        Debug.Log("Zombie spawned");
        Vector3 spawnPos = new Vector3(Random.Range(-8f, 8f), -2.7f, 0f); // z=0
        GameObject zombie = Instantiate(zombiePrefab, spawnPos, Quaternion.identity, enemyParent);
        zombie.name = "Zombie";
    }


    void SpawnBat()
    {
        Debug.Log("Bat spawned");
        Vector3 spawnPos = new Vector3(Random.Range(-6f, 6f), 1.5f, 0f); // z=0
        GameObject bat = Instantiate(batPrefab, spawnPos, Quaternion.identity, enemyParent);
        bat.name = "Bat";
    }


    // Call this when a zombie is defeated
    public void ZombieKilled()
    {
        zombieKillCount++;
    }
    void Die()
    {
        FindObjectOfType<EnemySpawner>().ZombieKilled();
        Destroy(gameObject);
    }

}
