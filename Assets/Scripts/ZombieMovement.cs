using UnityEngine;

[RequireComponent(typeof(Rigidbody2D))]
public class ZombieMovement : MonoBehaviour
{
    public float speed = 1.5f;

    private Transform target;
    private Rigidbody2D rb;
    private Vector3 originalScale;

    void Start()
    {
        GameObject player = GameObject.FindWithTag("Player");
        if (player != null)
        {
            target = player.transform;
        }

        rb = GetComponent<Rigidbody2D>();
        originalScale = transform.localScale;
        rb.freezeRotation = true;
    }

    void FixedUpdate()
    {
        if (target == null) return;

        Vector2 direction = (target.position - transform.position).normalized;
        rb.linearVelocity = new Vector2(direction.x * speed, rb.linearVelocity.y);

        Vector3 newScale = originalScale;
        newScale.x *= (target.position.x > transform.position.x) ? -1 : 1;
        transform.localScale = newScale;
    }

    void OnTriggerEnter2D(Collider2D other)
    {
        if (other.CompareTag("Player"))
        {
            other.GetComponent<PlayerHealth>()?.TakeDamage(1);
        }
    }
}
