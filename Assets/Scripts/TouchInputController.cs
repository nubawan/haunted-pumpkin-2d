using UnityEngine;

public class TouchInputController : MonoBehaviour
{
    public PumpkinMovement player;

    private Vector2 startTouchPos;
    private Vector2 endTouchPos;

    void Update()
    {
        if (Input.touchCount > 0)
        {
            Touch touch = Input.GetTouch(0);

            switch (touch.phase)
            {
                case TouchPhase.Began:
                    startTouchPos = touch.position;
                    break;

                case TouchPhase.Moved:
                    float deltaX = touch.position.x - startTouchPos.x;

                    if (Mathf.Abs(deltaX) > 50f) // Swipe threshold
                    {
                        player.SetMoveDirection(Mathf.Sign(deltaX)); // Left or Right
                    }
                    break;

                case TouchPhase.Ended:
                    endTouchPos = touch.position;

                    // Tap detected
                    if (Vector2.Distance(startTouchPos, endTouchPos) < 20f)
                    {
                        player.Jump(); // Tap to jump
                    }

                    player.SetMoveDirection(0); // Stop movement
                    break;
            }
        }
    }
}
