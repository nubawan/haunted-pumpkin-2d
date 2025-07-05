using UnityEngine;

public class BatMovement : MonoBehaviour
{
    public float speed = 2.5f; // Bats can be a bit faster
    private Transform target;
    private Vector3 originalScale;

    void Start()
    {
        GameObject player = GameObject.Find("PlayerPumpkin");
        if (player != null)
        {
            target = player.transform;
        }

        originalScale = transform.localScale;
    }

    void Update()
    {
        if (target == null) return;

        transform.position = Vector2.MoveTowards(transform.position, target.position, speed * Time.deltaTime);

        Vector3 newScale = originalScale;
        newScale.x *= (target.position.x < transform.position.x) ? -1 : 1;
        transform.localScale = newScale;
    }
}
