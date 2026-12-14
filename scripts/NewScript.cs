
using Godot;

public partial class NewScript : Sprite2D
{
	[Export] public float Speed = 300f;

	public override void _Ready()
	{
		// Начальная позиция в центре поля
		Position = new Vector2(540, 540);
	}

	public override void _Process(double delta)
	{
		Vector2 direction = Input.GetVector(
			"ui_left",
			"ui_right",
			"ui_up",
            "ui_down"
		);

		Position += direction * Speed * (float)delta;

		// Границы поля 1080x1080
		float halfWidth = Texture.GetWidth() * Scale.X / 2;
		float halfHeight = Texture.GetHeight() * Scale.Y / 2;

		Position = new Vector2(
			Mathf.Clamp(Position.X, halfWidth, 1080 - halfWidth),
			Mathf.Clamp(Position.Y, halfHeight, 1080 - halfHeight)
		);
	}
}
