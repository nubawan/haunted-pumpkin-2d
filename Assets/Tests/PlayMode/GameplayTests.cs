using System;
using System.Collections;
using System.Reflection;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;
using Object = UnityEngine.Object;

// Runs against the real MainScene. Game scripts live in Assembly-CSharp, which an asmdef
// cannot reference, so they are reached by name.
public class GameplayTests
{
    const BindingFlags Any = BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Instance;

    static Type T(string name) => Type.GetType(name + ", Assembly-CSharp", true);
    static object Get(object o, string field) => o.GetType().GetField(field, Any).GetValue(o);
    static void Call(object o, string method, params object[] args) => o.GetType().GetMethod(method, Any).Invoke(o, args);

    GameObject player;

    [UnitySetUp]
    public IEnumerator LoadMainScene()
    {
        Time.timeScale = 1f;
        SceneManager.LoadScene("MainScene");
        yield return null;
        yield return null;

        player = GameObject.Find("PlayerPumpkin");
        Assert.IsNotNull(player, "PlayerPumpkin missing from MainScene");

        // Stop the wave loop (and the spawn coroutine it owns) so random enemies don't interfere.
        ((MonoBehaviour)Object.FindAnyObjectByType(T("WaveManager"))).StopAllCoroutines();
        foreach (var e in GameObject.FindGameObjectsWithTag("Enemy")) Object.Destroy(e);
        yield return null;
    }

    [UnityTest]
    public IEnumerator BatTouchingPlayer_DamagesPlayer()
    {
        var spawner = Object.FindAnyObjectByType(T("EnemySpawner"));
        var batPrefab = (GameObject)Get(spawner, "batPrefab");
        var health = player.GetComponent(T("PlayerHealth"));
        int before = (int)Get(health, "currentHealth");

        Object.Instantiate(batPrefab, player.transform.position + Vector3.right * 1.5f, Quaternion.identity);
        yield return new WaitForSeconds(1.5f);

        Assert.Less((int)Get(health, "currentHealth"), before, "bat reached the player but dealt no damage");
    }

    [UnityTest]
    public IEnumerator TouchMove_FingerHeldStill_KeepsMoving()
    {
        var movement = player.GetComponent(T("PumpkinMovement"));
        // One swipe event, then the finger rests (TouchPhase.Stationary sends nothing more).
        Call(movement, "SetMoveDirection", 1f);
        float x0 = player.transform.position.x;

        yield return new WaitForSeconds(0.3f);

        Assert.Greater(player.transform.position.x, x0 + 0.5f, "pumpkin stopped although the finger is still down");
    }

    [UnityTest]
    public IEnumerator MissedBullet_IsDestroyed()
    {
        var movement = player.GetComponent(T("PumpkinMovement"));
        var bulletPrefab = (GameObject)Get(movement, "bulletPrefab");

        var bullet = Object.Instantiate(bulletPrefab, new Vector3(0f, 50f, 0f), Quaternion.identity);
        Call(bullet.GetComponent(T("Bullet")), "SetDirection", Vector2.right);

        yield return new WaitForSeconds(4f);

        Assert.IsTrue(bullet == null, "bullet that hit nothing is still alive");
    }

    [TearDown]
    public void ResetTime() => Time.timeScale = 1f;
}
