using UnityEngine;
using UnityEngine.UI;

public class DamageFlash : MonoBehaviour
{
    public Image flashImage;
    public float flashSpeed = 5f;
    public Color flashColor = new Color(1, 0, 0, 0.5f);

    private bool damaged;

    void Awake()
    {
        flashImage = GetComponent<Image>();
    }

    public void TriggerFlash()
    {
        damaged = true;
    }

    void Update()
    {
        if (damaged)
        {
            flashImage.color = flashColor;
        }
        else
        {
            flashImage.color = Color.Lerp(flashImage.color, Color.clear, flashSpeed * Time.deltaTime);
        }

        damaged = false;
    }
}
